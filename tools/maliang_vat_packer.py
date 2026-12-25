#!/usr/bin/env python3
"""
MaLiang Offline Vertex Animation Texture (VAT) & 8+8-Bit UV Packer
Bridges offline cloth/fracture vertex simulations into Clausewitz vertex shaders
(`MALIANG_VAT_DEFORM` / `maliang_vfx_vat_cloth`) with ZERO Compute Shaders at runtime.

Outputs:
  - Uncompressed RGBA8 (BGRA8) or RGBA16F (.dds) VAT texture (width = vertex count, height = frame count or twice that with normals)
  - Matching .mesh, .glb (glTF 2.0) or .obj mesh with UV1.x = vertex VAT lookup coordinate and
    UV1.y = 8+8-bit quantized (tint_weight, phase/stiffness) compatible with `MaliangUnpackQuant8x2`.
"""

from __future__ import annotations

import argparse
import glob
import math
import re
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
    """8+8-bit sub-float packer matching HLSL `MaliangUnpackQuant8x2`."""
    h = max(0, min(255, int(round(hi * 255.0))))
    l = max(0, min(255, int(round(lo * 255.0))))
    return (h * 256 + l) / 65535.0


def _natural_key(path: str | Path) -> list:
    return [int(tok) if tok.isdigit() else tok.lower() for tok in re.split(r"(\d+)", str(path))]


def compute_vertex_normals(
    verts: list[tuple[float, float, float]],
    tris: list[tuple[int, int, int]],
) -> list[tuple[float, float, float]]:
    acc = [[0.0, 0.0, 0.0] for _ in range(len(verts))]
    for ia, ib, ic in tris:
        p0, p1, p2 = verts[ia], verts[ib], verts[ic]
        e1 = (p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2])
        e2 = (p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2])
        nx = e1[1] * e2[2] - e1[2] * e2[1]
        ny = e1[2] * e2[0] - e1[0] * e2[2]
        nz = e1[0] * e2[1] - e1[1] * e2[0]
        for idx in (ia, ib, ic):
            acc[idx][0] += nx; acc[idx][1] += ny; acc[idx][2] += nz
    out: list[tuple[float, float, float]] = []
    for nx, ny, nz in acc:
        l = math.sqrt(nx * nx + ny * ny + nz * nz)
        out.append((nx / l, ny / l, nz / l) if l > 1e-8 else (0.0, 0.0, 1.0))
    return out


def read_obj_positions(path: Path) -> tuple[list[tuple[float, float, float]], list[tuple[int, int, int]]]:
    verts, _, _, faces = packer.load_obj_geometry(path)
    return verts, [tuple(corner[0] for corner in face) for face in faces]


def write_vat_dds(
    frames_disp: list[list[tuple[float, float, float]]],
    out_path: Path,
    hdr16f: bool = False,
    frames_normals: list[list[tuple[float, float, float]]] | None = None,
) -> tuple[float, int, int]:
    """Write displacement frames [frame][vert] = (dx, dy, dz) (and optional interleaved normals) into DDS VAT."""
    if not frames_disp or not frames_disp[0]:
        raise ValueError("VAT requires at least one frame and one vertex.")
    n_frames = len(frames_disp)
    n_verts = len(frames_disp[0])
    dual_row = frames_normals is not None
    if dual_row and len(frames_normals) != n_frames:
        raise ValueError("VAT displacement and normal frame counts differ.")
    tex_h = n_frames * 2 if dual_row else n_frames
    if n_verts > 16384 or tex_h > 16384:
        raise ValueError(f"VAT texture size {n_verts}x{tex_h} exceeds GPU 2D texture limit 16384.")
    max_abs = 1e-5
    for fi, fr in enumerate(frames_disp):
        if len(fr) != n_verts:
            raise ValueError(f"Frame vertex count mismatch: expected {n_verts}, got {len(fr)}")
        for dx, dy, dz in fr:
            if not (math.isfinite(dx) and math.isfinite(dy) and math.isfinite(dz)):
                raise ValueError(f"Non-finite displacement in frame {fi}.")
            max_abs = max(max_abs, abs(dx), abs(dy), abs(dz))
        if dual_row:
            if len(frames_normals[fi]) != n_verts:
                raise ValueError(f"Normal vertex count mismatch in frame {fi}.")
            for normal in frames_normals[fi]:
                if len(normal) != 3 or not all(math.isfinite(x) and -1.0 <= x <= 1.0 for x in normal):
                    raise ValueError(f"Invalid normal in frame {fi}.")

    inv_amp = 1.0 / max_abs
    flags = DDSD_CAPS | DDSD_HEIGHT | DDSD_WIDTH | DDSD_PITCH | DDSD_PIXELFORMAT | DDSD_MIPMAPCOUNT

    if hdr16f:
        pitch = n_verts * 8
        header = struct.pack(
            "<4s7I44s8I5I",
            DDS_MAGIC, 124, flags, tex_h, n_verts, pitch, 0, 1, b"\x00" * 44,
            32, DDPF_FOURCC, D3DFMT_A16B16G16R16F, 0, 0, 0, 0, 0,
            DDSCAPS_TEXTURE, 0, 0, 0, 0,
        )
        pix = bytearray(tex_h * n_verts * 8)
        off = 0
        for fi, fr in enumerate(frames_disp):
            for dx, dy, dz in fr:
                struct.pack_into("<4e", pix, off, dx * inv_amp, dy * inv_amp, dz * inv_amp, 1.0)
                off += 8
            if dual_row:
                for nx, ny, nz in frames_normals[fi]:
                    struct.pack_into("<4e", pix, off, nx, ny, nz, 1.0)
                    off += 8
    else:
        pitch = n_verts * 4
        header = struct.pack(
            "<4s7I44s8I5I",
            DDS_MAGIC, 124, flags, tex_h, n_verts, pitch, 0, 1, b"\x00" * 44,
            32, DDPF_RGB | DDPF_ALPHAPIXELS, 0, 32,
            0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000,
            DDSCAPS_TEXTURE, 0, 0, 0, 0,
        )
        pix = bytearray(tex_h * n_verts * 4)
        off = 0
        for fi, fr in enumerate(frames_disp):
            for dx, dy, dz in fr:
                r = max(0, min(255, int(round((dx * inv_amp * 0.5 + 0.5) * 255.0))))
                g = max(0, min(255, int(round((dy * inv_amp * 0.5 + 0.5) * 255.0))))
                b = max(0, min(255, int(round((dz * inv_amp * 0.5 + 0.5) * 255.0))))
                pix[off] = b
                pix[off + 1] = g
                pix[off + 2] = r
                pix[off + 3] = 255
                off += 4
            if dual_row:
                for nx, ny, nz in frames_normals[fi]:
                    r = max(0, min(255, int(round((nx * 0.5 + 0.5) * 255.0))))
                    g = max(0, min(255, int(round((ny * 0.5 + 0.5) * 255.0))))
                    b = max(0, min(255, int(round((nz * 0.5 + 0.5) * 255.0))))
                    pix[off] = b
                    pix[off + 1] = g
                    pix[off + 2] = r
                    pix[off + 3] = 255
                    off += 4

    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(header + bytes(pix))
    return max_abs, n_verts, tex_h


def bake_obj_sequence(
    obj_paths: list[Path],
    out_dds: Path,
    out_mesh: Path | None = None,
    hdr16f: bool = False,
    dual_row: bool = False,
    shader: str = "maliang_vfx_vat_cloth",
) -> tuple[float, int, int]:
    """Bake a sequence of matching-topology OBJ frames into VAT DDS + UV1-packed .mesh/.glb/.obj."""
    if len(obj_paths) < 2:
        raise ValueError("Need at least 2 OBJ frames to bake a VAT sequence.")
    rest_v, raw_vt0, raw_vn0, faces_raw0 = packer.load_obj_geometry(obj_paths[0])
    n_verts = len(rest_v)
    tris = [tuple(corner[0] for corner in face) for face in faces_raw0]
    if not tris or any(i < 0 or i >= n_verts for tri in tris for i in tri):
        raise ValueError(f"Invalid or missing rest-mesh faces in {obj_paths[0]}.")
    if any(ti < -1 or ti >= len(raw_vt0) or ni < -1 or ni >= len(raw_vn0)
           for tri in faces_raw0 for _, ti, ni in tri):
        raise ValueError("Invalid rest-mesh UV or normal index.")

    frames_disp: list[list[tuple[float, float, float]]] = []
    frames_nrm: list[list[tuple[float, float, float]]] = []
    for fi, p in enumerate(obj_paths):
        fv, faces = read_obj_positions(p) if fi else (rest_v, tris)
        if faces and faces != tris:
            raise ValueError(f"Face topology or vertex order changed in {p}.")
        if len(fv) != n_verts:
            raise ValueError(f"{p} has {len(fv)} vertices, expected {n_verts}")
        frames_disp.append([(fv[i][0] - rest_v[i][0], fv[i][1] - rest_v[i][1], fv[i][2] - rest_v[i][2]) for i in range(n_verts)])
        if dual_row:
            frames_nrm.append(compute_vertex_normals(fv, tris))

    max_amp, w, h = write_vat_dds(frames_disp, out_dds, hdr16f=hdr16f, frames_normals=frames_nrm if dual_row else None)

    if out_mesh is not None:
        ys = [v[1] for v in rest_v]
        y_min, y_span = min(ys), max(max(ys) - min(ys), 1e-4)
        fallback_n = compute_vertex_normals(rest_v, tris)
        uv0s: list[tuple[float, float]] = []
        uv1s: list[tuple[float, float]] = []
        # Keep UV seams and hard edges without changing the source index used to fetch VAT.
        corners = list(dict.fromkeys(corner for tri in faces_raw0 for corner in tri))
        indices = {corner: i for i, corner in enumerate(corners, 1)}
        faces_1based = [tuple(indices[corner] for corner in tri) for tri in faces_raw0]
        verts = [rest_v[i] for i, _, _ in corners]
        normals = [raw_vn0[ni] if ni >= 0 else fallback_n[i] for i, _, ni in corners]
        for i, ti, _ in corners:
            vat_u = (i + 0.5) / n_verts
            tint_w = (rest_v[i][1] - y_min) / y_span
            uv0 = raw_vt0[ti] if ti >= 0 else (vat_u, tint_w)
            uv0s.append(uv0)
            uv1s.append((vat_u + (uv0[0] - 0.5) * 0.02, pack_quant_8x2(tint_w, 0.5) + (uv0[1] - 0.5) * 0.02))
        tangents4 = packer.compute_uv_tangents(verts, uv0s, normals, faces_1based)
        ext = out_mesh.suffix.lower()
        if ext == ".mesh":
            sub = packer.build_pdxmesh_submesh(verts, uv0s, uv1s, normals, faces_1based, shader, tangents4=tangents4, bounds_pad=max_amp)
            packer.write_pdxmesh(out_mesh, f"{out_mesh.stem}Shape", [sub])
        elif ext == ".glb":
            packer.write_glb(out_mesh, [(shader, verts, uv0s, uv1s, normals, faces_1based, tangents4, None, None, shader)])
        else:
            packer.write_obj_and_meta(out_mesh, verts, uv0s, uv1s, normals, faces_1based, tangents4, {"shader": shader, "vat_hdr": hdr16f, "vat_amp": max_amp, "vat_frames": len(obj_paths), "vat_dual_row": dual_row})
    return max_amp, w, h


def generate_demo_cloth_vat(
    out_dds: Path,
    out_glb: Path,
    cols: int = 12,
    rows: int = 16,
    n_frames: int = 48,
    hdr16f: bool = False,
    shader: str = "maliang_vfx_vat_cloth",
) -> tuple[float, int, int]:
    """Generate a seamless looping simulated silk-banner VAT + GLB (zero external deps)."""
    if min(rows, cols, n_frames) < 2:
        raise ValueError("Demo requires at least two rows, columns and frames.")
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
    packer.write_glb(out_glb, [(shader, rest_v, uv0s, uv1s, normals, faces_1based, tangents4, None, None, shader)])
    return max_amp, w, h


def main() -> int:
    ap = argparse.ArgumentParser(description="MaLiang Offline VAT & 8+8-Bit UV Packer")
    sub = ap.add_subparsers(dest="cmd", required=True)

    p_seq = sub.add_parser("bake-seq", help="Bake an OBJ frame sequence (e.g. frames/cloth_*.obj) into VAT .dds + mesh")
    p_seq.add_argument("pattern", help="Glob pattern for sorted OBJ frames (e.g. sim/cloth_*.obj)")
    p_seq.add_argument("-o", "--out-dds", required=True, help="Output VAT .dds path")
    p_seq.add_argument("--out-mesh", help="Optional output UV1-packed .mesh, .glb, or .obj rest mesh")
    p_seq.add_argument("--hdr16f", action="store_true", help="Write RGBA16F HDR VAT (use with MALIANG_VAT_HDR)")
    p_seq.add_argument("--dual-row", action="store_true", help="Interleave frame normals in odd rows (use with MALIANG_VAT_DUAL_ROW)")

    p_demo = sub.add_parser("demo-cloth", help="Generate a ready-to-test looping silk banner VAT .dds + .glb")
    p_demo.add_argument("-o", "--out-dds", required=True, help="Output VAT .dds path")
    p_demo.add_argument("--out-glb", required=True, help="Output UV1-packed .glb mesh path")
    p_demo.add_argument("--hdr16f", action="store_true", help="Write RGBA16F HDR VAT")

    for command in (p_seq, p_demo):
        command.add_argument("--out-shader", type=Path, help="Generate matching Effect and Shadow (Effect name defaults to file stem)")
        command.add_argument("--effect", help="Custom Effect name for --out-shader")
        command.add_argument("--fps", type=float, help="VAT playback rate, frames per unit of shader time")

    sub.add_parser("self-test", help="Verify 8+8-bit packing, RGBA8/RGBA16F DDS VAT baking, and .mesh/GLB export")

    ns = ap.parse_args()
    if ns.cmd in ("bake-seq", "demo-cloth"):
        if ns.effect and not ns.out_shader:
            ap.error("--effect requires --out-shader")
        if ns.fps is not None and (not math.isfinite(ns.fps) or ns.fps <= 0):
            ap.error("--fps must be finite and positive")
        shader = "maliang_vfx_vat_cloth"
        if ns.out_shader:
            shader = ns.effect or ns.out_shader.stem
            if ns.out_shader.suffix.lower() != ".shader" or not re.fullmatch(r"[A-Za-z_][A-Za-z_0-9]*", shader):
                ap.error("Use a .shader path and a valid Effect identifier, e.g. --effect fx_banner")
            if shader == "maliang_vfx_vat_cloth":
                ap.error("Use a unique Effect name to avoid overriding the built-in VAT Effect")
        dual = getattr(ns, "dual_row", False)
        dds = Path(ns.out_dds)
        mesh = ns.out_mesh if ns.cmd == "bake-seq" else ns.out_glb
        formats = (".mesh", ".glb", ".obj") if ns.cmd == "bake-seq" else (".glb",)
        if dds.suffix.lower() != ".dds" or (mesh and Path(mesh).suffix.lower() not in formats):
            ap.error("Use .dds for the texture and a supported mesh extension")
        try:
            if ns.cmd == "bake-seq":
                paths = [Path(p) for p in sorted(glob.glob(ns.pattern), key=_natural_key)]
                if mesh and Path(mesh).resolve() in {p.resolve() for p in paths}:
                    ap.error("Output mesh would overwrite an input frame")
                amp, w, h = bake_obj_sequence(paths, dds, Path(mesh) if mesh else None, ns.hdr16f, dual, shader)
            else:
                amp, w, h = generate_demo_cloth_vat(dds, Path(mesh), hdr16f=ns.hdr16f, shader=shader)
        except (OSError, ValueError) as exc:
            ap.error(str(exc))
        overrides = [f"ML_OV_VAT_AMP {float(amp)}f"]
        if ns.fps is not None:
            overrides.append(f"ML_OV_VAT_FPS {ns.fps}f")
        if ns.hdr16f:
            overrides.append("MALIANG_VAT_HDR")
        if dual:
            overrides.append("MALIANG_VAT_DUAL_ROW")
        print(f"Baked VAT {dds} ({w} verts x {h} rows, frames={h // (2 if dual else 1)}, "
              f"fmt={'RGBA16F' if ns.hdr16f else 'RGBA8'}, dual_row={dual})")
        if ns.out_shader:
            import maliang
            args = ["new", shader, "--from", "vat_cloth", "-o", str(ns.out_shader)]
            for flag in overrides:
                args.extend(["--define", flag])
            return maliang.cmd_new(maliang.build_parser().parse_args(args))
        print("Apply these overrides to BOTH the VAT Effect and its Shadow, keeping MALIANG_UV1_EMBED:")
        print(" ".join(f'"{flag}"' for flag in overrides))
        print("Use --out-shader fx_banner.shader to generate a matching pair and bind the mesh.")
        return 0

    import tempfile
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        # 1. Verify 8+8-bit round-trip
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

        # 3. Verify natural sorting, OBJ sequence baking, binary .mesh & dual-row HDR16F
        assert sorted(["f10.obj", "f2.obj", "f1.obj"], key=_natural_key) == ["f1.obj", "f2.obj", "f10.obj"]
        obj0 = tmp / "f00.obj"
        obj1 = tmp / "f01.obj"
        obj0.write_text("v 0 0 0\nv 1 0 0\nv 0 1 0\nvt 0.1 0.2\nvt 0.8 0.2\nvt 0.1 0.9\nf 1/1 2/2 3/3\n", encoding="utf-8")
        obj1.write_text("v 0 2 0\nv 1 3 0\nv 0 1 4\nf 1 2 3\n", encoding="utf-8")
        amp_s, ws, hs = bake_obj_sequence([obj0, obj1], tmp / "seq.dds", tmp / "seq.mesh", hdr16f=True, dual_row=True)
        assert ws == 3 and hs == 4 and abs(amp_s - 4.0) < 1e-5
        assert (tmp / "seq.mesh").read_bytes()[:4] == b"@@b@"
        assert (tmp / "seq.dds").stat().st_size == 128 + ws * hs * 8
    print("maliang_vat_packer.py SELF-TEST PASS: 8+8-bit packing, RGBA8/RGBA16F dual-row VAT DDS, natural sort, binary .mesh & GLB verified.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
