#!/usr/bin/env python3
"""
MaLiang Offline Vertex Animation Texture (VAT) & QuantTaichi Packer
Bridges offline GPU/CPU physics simulations (Yuanming Hu's Taichi MLS-MPM / XPBD,
Blender Cloth/Fracture, Maya nCloth, Houdini) into 120 FPS Clausewitz Vertex Shaders
(`MALIANG_VAT_DEFORM` / `maliang_vfx_vat_cloth`) with ZERO Compute Shaders at runtime.

Outputs:
  - Uncompressed RGBA8 (BGRA8) or RGBA16F (.dds) VAT texture (width = vertex count, height = frame count)
  - Matching .glb (glTF 2.0) or .obj mesh with UV1.x = vertex VAT lookup coordinate and
    UV1.y = QuantTaichi 8+8-bit packed (tint_weight, phase/stiffness) compatible with `MaliangUnpackQuant8x2`.
"""

from __future__ import annotations

import argparse
import glob
import math
import struct
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import maliang_mesh_packer as packer  # noqa: E402

DDS_MAGIC = b"DDS "
DDSD_CAPS = 0x1
DDSD_HEIGHT = 0x2
DDSD_WIDTH = 0x4
DDSD_PITCH = 0x8
DDSD_PIXELFORMAT = 0x1000
DDSD_MIPMAPCOUNT = 0x20000
DDPF_ALPHAPIXELS = 0x1
DDPF_FOURCC = 0x4
DDPF_RGB = 0x40
DDSCAPS_TEXTURE = 0x1000
D3DFMT_A16B16G16R16F = 113


def pack_quant_8x2(hi: float, lo: float) -> float:
    """QuantTaichi 8+8-bit sub-float packer matching HLSL `MaliangUnpackQuant8x2`."""
    h = max(0, min(255, int(round(hi * 255.0))))
    l = max(0, min(255, int(round(lo * 255.0))))
    return (h * 256 + l) / 65535.0


def _float_to_half(val: float) -> int:
    """IEEE-754 binary32 -> binary16 encoder (stdlib only)."""
    bits = struct.unpack("<I", struct.pack("<f", val))[0]
    sign = (bits >> 16) & 0x8000
    exp = ((bits >> 23) & 0xFF) - 127 + 15
    mant = bits & 0x007FFFFF
    if exp <= 0:
        if exp < -10:
            return sign
        mant = (mant | 0x00800000) >> (1 - exp)
        return sign | ((mant + 0x00001000) >> 13)
    if exp >= 31:
        return sign | 0x7C00
    return sign | (exp << 10) | ((mant + 0x00001000) >> 13)


def read_obj_positions(path: Path) -> tuple[list[tuple[float, float, float]], list[tuple[int, int, int]]]:
    verts: list[tuple[float, float, float]] = []
    tris: list[tuple[int, int, int]] = []
    for raw in path.read_text(encoding="utf-8", errors="ignore").splitlines():
        s = raw.strip()
        if s.startswith("v "):
            p = s.split()
            verts.append((float(p[1]), float(p[2]), float(p[3])))
        elif s.startswith("f "):
            idx = [int(tok.split("/")[0]) - 1 for tok in s.split()[1:]]
            for k in range(1, len(idx) - 1):
                tris.append((idx[0], idx[k], idx[k + 1]))
    return verts, tris


def write_vat_dds(
    frames_disp: list[list[tuple[float, float, float]]],
    out_path: Path,
    hdr16f: bool = False,
) -> tuple[float, int, int]:
    """Write displacement frames [frame][vert] = (dx, dy, dz) into DDS VAT; returns (max_amp, width, height)."""
    n_frames = len(frames_disp)
    n_verts = len(frames_disp[0])
    max_abs = 1e-5
    for fr in frames_disp:
        if len(fr) != n_verts:
            raise ValueError(f"Frame vertex count mismatch: expected {n_verts}, got {len(fr)}")
        for dx, dy, dz in fr:
            max_abs = max(max_abs, abs(dx), abs(dy), abs(dz))

    inv_amp = 1.0 / max_abs
    flags = DDSD_CAPS | DDSD_HEIGHT | DDSD_WIDTH | DDSD_PITCH | DDSD_PIXELFORMAT | DDSD_MIPMAPCOUNT

    if hdr16f:
        pitch = n_verts * 8
        header = struct.pack(
            "<4s7I44s8I5I",
            DDS_MAGIC, 124, flags, n_frames, n_verts, pitch, 0, 1, b"\x00" * 44,
            32, DDPF_FOURCC, D3DFMT_A16B16G16R16F, 0, 0, 0, 0, 0,
            DDSCAPS_TEXTURE, 0, 0, 0, 0,
        )
        pix = bytearray(n_frames * n_verts * 8)
        off = 0
        for fr in frames_disp:
            for dx, dy, dz in fr:
                struct.pack_into(
                    "<4H", pix, off,
                    _float_to_half(dx * inv_amp),
                    _float_to_half(dy * inv_amp),
                    _float_to_half(dz * inv_amp),
                    _float_to_half(1.0),
                )
                off += 8
    else:
        pitch = n_verts * 4
        header = struct.pack(
            "<4s7I44s8I5I",
            DDS_MAGIC, 124, flags, n_frames, n_verts, pitch, 0, 1, b"\x00" * 44,
            32, DDPF_RGB | DDPF_ALPHAPIXELS, 0, 32,
            0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000,
            DDSCAPS_TEXTURE, 0, 0, 0, 0,
        )
        pix = bytearray(n_frames * n_verts * 4)
        off = 0
        for fr in frames_disp:
            for dx, dy, dz in fr:
                r = max(0, min(255, int(round((dx * inv_amp * 0.5 + 0.5) * 255.0))))
                g = max(0, min(255, int(round((dy * inv_amp * 0.5 + 0.5) * 255.0))))
                b = max(0, min(255, int(round((dz * inv_amp * 0.5 + 0.5) * 255.0))))
                pix[off] = b
                pix[off + 1] = g
                pix[off + 2] = r
                pix[off + 3] = 255
                off += 4

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(header + bytes(pix))
    return max_abs, n_verts, n_frames


def bake_obj_sequence(
    obj_paths: list[Path],
    out_dds: Path,
    out_mesh: Path | None = None,
    hdr16f: bool = False,
) -> tuple[float, int, int]:
    """Bake a sequence of matching-topology OBJ frames (from Taichi/Blender/Maya/Houdini) into VAT DDS + UV1-packed mesh."""
    if len(obj_paths) < 2:
        raise ValueError("Need at least 2 OBJ frames to bake a VAT sequence.")
    rest_v, tris = read_obj_positions(obj_paths[0])
    n_verts = len(rest_v)
    frames_disp: list[list[tuple[float, float, float]]] = []
    for p in obj_paths:
        fv, _ = read_obj_positions(p)
        if len(fv) != n_verts:
            raise ValueError(f"{p} has {len(fv)} vertices, expected {n_verts}")
        frames_disp.append([(fv[i][0] - rest_v[i][0], fv[i][1] - rest_v[i][1], fv[i][2] - rest_v[i][2]) for i in range(n_verts)])

    max_amp, w, h = write_vat_dds(frames_disp, out_dds, hdr16f=hdr16f)

    if out_mesh is not None:
        ys = [v[1] for v in rest_v]
        y_min, y_span = min(ys), max(max(ys) - min(ys), 1e-4)
        uv0s: list[tuple[float, float]] = []
        uv1s: list[tuple[float, float]] = []
        normals = [(0.0, 0.0, 1.0)] * n_verts
        tangents4 = [(1.0, 0.0, 0.0, 1.0)] * n_verts
        for i, (_vx, vy, _vz) in enumerate(rest_v):
            vat_u = (i + 0.5) / n_verts
            tint_w = (vy - y_min) / y_span
            uv0 = (vat_u, tint_w)
            uv1 = (vat_u, pack_quant_8x2(tint_w, 0.5))
            uv0s.append(uv0)
            uv1s.append((uv1[0] + (uv0[0] - 0.5) * 0.02, uv1[1] + (uv0[1] - 0.5) * 0.02))
        faces_1based = [(a + 1, b + 1, c + 1) for a, b, c in tris]
        if out_mesh.suffix.lower() == ".glb":
            packer.write_glb(out_mesh, [("maliang_vfx_vat_cloth", rest_v, uv0s, uv1s, normals, faces_1based, tangents4)])
        else:
            packer.write_obj_and_meta(out_mesh, rest_v, uv0s, uv1s, normals, faces_1based, tangents4, {"vat_amp": max_amp, "vat_frames": h})
    return max_amp, w, h


def generate_demo_cloth_vat(
    out_dds: Path,
    out_glb: Path,
    cols: int = 12,
    rows: int = 16,
    n_frames: int = 48,
    hdr16f: bool = False,
) -> tuple[float, int, int]:
    """Generate a seamless looping simulated silk-banner VAT + GLB (zero external deps)."""
    rest_v: list[tuple[float, float, float]] = []
    tris: list[tuple[int, int, int]] = []
    for r in range(rows):
        for c in range(cols):
            u = c / (cols - 1)
            v = r / (rows - 1)
            rest_v.append(((u - 0.5) * 28.0, 138.0 - v * 56.0, -10.0))
    for r in range(rows - 1):
        for c in range(cols - 1):
            a = r * cols + c
            b = a + 1
            d = a + cols
            e = d + 1
            tris.append((a, d, b))
            tris.append((b, d, e))

    frames_disp: list[list[tuple[float, float, float]]] = []
    tau = 2.0 * math.pi
    for fi in range(n_frames):
        phase = tau * fi / n_frames
        fr: list[tuple[float, float, float]] = []
        for r in range(rows):
            for c in range(cols):
                u = c / (cols - 1)
                v = r / (rows - 1)
                env = v * v
                dx = math.sin(phase + v * 3.8 + u * 1.4) * 3.2 * env
                dy = (math.cos(phase * 2.0 + v * 5.0) - 1.0) * 1.1 * env
                dz = (math.sin(phase - v * 5.2 + u * 2.1) * 5.4 + math.sin(phase * 2.0 - v * 8.4) * 1.6) * env
                fr.append((dx, dy, dz))
        frames_disp.append(fr)

    max_amp, w, h = write_vat_dds(frames_disp, out_dds, hdr16f=hdr16f)

    n_verts = len(rest_v)
    uv0s: list[tuple[float, float]] = []
    uv1s: list[tuple[float, float]] = []
    normals = [(0.0, 0.0, 1.0)] * n_verts
    tangents4 = [(1.0, 0.0, 0.0, 1.0)] * n_verts
    for i in range(n_verts):
        r, c = divmod(i, cols)
        uv0 = (c / (cols - 1), r / (rows - 1))
        vat_u = (i + 0.5) / n_verts
        uv1 = (vat_u, pack_quant_8x2(uv0[1], 1.0 - uv0[1]))
        uv0s.append(uv0)
        uv1s.append((uv1[0] + (uv0[0] - 0.5) * 0.02, uv1[1] + (uv0[1] - 0.5) * 0.02))
    faces_1based = [(a + 1, b + 1, c + 1) for a, b, c in tris]
    packer.write_glb(out_glb, [("maliang_vfx_vat_cloth", rest_v, uv0s, uv1s, normals, faces_1based, tangents4)])
    return max_amp, w, h


def main() -> int:
    ap = argparse.ArgumentParser(description="MaLiang Offline VAT (Taichi / Blender / Houdini) & QuantTaichi Packer")
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_seq = sub.add_parser("bake-seq", help="Bake an OBJ frame sequence (e.g. frames/cloth_*.obj) into VAT .dds + mesh")
    p_seq.add_argument("pattern", help="Glob pattern for sorted OBJ frames (e.g. sim/cloth_*.obj)")
    p_seq.add_argument("-o", "--out-dds", required=True, help="Output VAT .dds path")
    p_seq.add_argument("--out-mesh", help="Optional output UV1-packed .glb or .obj rest mesh")
    p_seq.add_argument("--hdr16f", action="store_true", help="Write RGBA16F HDR VAT (use with MALIANG_VAT_HDR)")

    p_demo = sub.add_parser("demo-cloth", help="Generate a ready-to-test looping silk banner VAT .dds + .glb")
    p_demo.add_argument("-o", "--out-dds", required=True, help="Output VAT .dds path")
    p_demo.add_argument("--out-glb", required=True, help="Output UV1-packed .glb mesh path")
    p_demo.add_argument("--hdr16f", action="store_true", help="Write RGBA16F HDR VAT")

    sub.add_parser("self-test", help="Verify QuantTaichi 8+8-bit packing, RGBA8/RGBA16F DDS VAT baking, and GLB export")

    ns = ap.parse_args()
    if ns.cmd == "bake-seq":
        paths = [Path(p) for p in sorted(glob.glob(ns.pattern))]
        amp, w, h = bake_obj_sequence(paths, Path(ns.out_dds), Path(ns.out_mesh) if ns.out_mesh else None, hdr16f=ns.hdr16f)
        print(f"Baked VAT {ns.out_dds} ({w} verts x {h} frames, ML_OV_VAT_AMP={amp:.3f}f, fmt={'RGBA16F' if ns.hdr16f else 'RGBA8'})")
        return 0
    if ns.cmd == "demo-cloth":
        amp, w, h = generate_demo_cloth_vat(Path(ns.out_dds), Path(ns.out_glb), hdr16f=ns.hdr16f)
        print(f"Generated demo VAT {ns.out_dds} + {ns.out_glb} ({w} verts x {h} frames, ML_OV_VAT_AMP={amp:.3f}f)")
        return 0

    import tempfile
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        # 1. Verify QuantTaichi 8+8-bit round-trip
        q = pack_quant_8x2(0.73, 0.29)
        qv = math.floor(q * 65535.0 + 0.5)
        hi = math.floor(qv / 256.0) / 255.0
        lo = (qv - math.floor(qv / 256.0) * 256.0) / 255.0
        assert abs(hi - 0.73) < 0.005 and abs(lo - 0.29) < 0.005

        # 2. Verify demo cloth VAT (RGBA8 + RGBA16F) and GLB output
        amp8, w8, h8 = generate_demo_cloth_vat(tmp / "vat8.dds", tmp / "cloth.glb", cols=8, rows=8, n_frames=16, hdr16f=False)
        amp16, w16, h16 = generate_demo_cloth_vat(tmp / "vat16.dds", tmp / "cloth16.glb", cols=8, rows=8, n_frames=16, hdr16f=True)
        assert (tmp / "vat8.dds").stat().st_size == 128 + w8 * h8 * 4
        assert (tmp / "vat16.dds").stat().st_size == 128 + w16 * h16 * 8
        assert (tmp / "cloth.glb").read_bytes()[:4] == b"glTF"
        assert amp8 > 1.0 and abs(amp8 - amp16) < 1e-4

        # 3. Verify OBJ sequence baking
        obj0 = tmp / "f00.obj"
        obj1 = tmp / "f01.obj"
        obj0.write_text("v 0 0 0\nv 1 0 0\nv 0 1 0\nf 1 2 3\n", encoding="utf-8")
        obj1.write_text("v 0 2 0\nv 1 3 0\nv 0 1 4\nf 1 2 3\n", encoding="utf-8")
        amp_s, ws, hs = bake_obj_sequence([obj0, obj1], tmp / "seq.dds", tmp / "seq.glb")
        assert ws == 3 and hs == 2 and abs(amp_s - 4.0) < 1e-5
    print("maliang_vat_packer.py SELF-TEST PASS: QuantTaichi 8+8-bit, RGBA8/RGBA16F VAT DDS, OBJ sequence & GLB verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
