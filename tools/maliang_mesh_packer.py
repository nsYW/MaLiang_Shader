#!/usr/bin/env python3
"""
MaLiang Shader Universal Vertex Packer & Mesh Generator (Zero-Dependency Python 3 Stdlib)

DCC-agnostic mesh toolchain supporting ALL three output formats by file extension:
  - .mesh : Native Paradox Clausewitz/Jomini binary @@b@ format (CK3 / Victoria 3 / EU5)
            Drop straight into <mod>/gfx/models/ OR patch existing skinned .mesh in-place!
  - .glb  : Standard glTF 2.0 binary with POSITION + NORMAL + TANGENT + TEXCOORD_0 + TEXCOORD_1
            Imports natively with full UV1 & Tangent into Blender, Maya, 3ds Max, and C4D.
  - .obj  : Wavefront OBJ + .mlmeta.json sidecar.

Subcommands:
  billboard  : Generate GPU micro-quad particle clouds (.mesh / .glb / .obj)
  plexus     : Generate 3D Plexus 3-pass web: Nodes + Edges + Facets (.mesh / .glb / .obj)
  volume     : Generate closed 3D volumetric cloud proxy shell (.mesh / .glb / .obj)
  cloth      : Pack MALIANG_CLOTH_DYN + MALIANG_UV1_EMBED onto existing .mesh or .obj (preserves skinning!)
  export-glb : Convert Paradox .mesh -> glTF 2.0 .glb (UV0-2, materials, shapes, skins and locators)
  import-glb : Convert glTF 2.0 .glb -> Paradox .mesh (keep MaLiang extras for PDX-only metadata)
  pack-tex   : Pack PBR textures into Paradox properties.dds (R=AO,G=Spec,B=Metal,A=Rough) & RRxG normal.dds
  inspect    : Inspect submeshes, UV channels, bone counts, and shaders of any Paradox .mesh
"""

from __future__ import annotations

import argparse
import json
import math
import random
import shutil
import struct
import subprocess
import sys
import tempfile
import zlib
from pathlib import Path

INV_SQRT2 = 1.0 / math.sqrt(2.0)
QUAD_CORNERS = ((-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0))
QUAD_UV0 = ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))


def vec_sub(a: tuple[float, float, float], b: tuple[float, float, float]) -> tuple[float, float, float]:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def vec_len(v: tuple[float, float, float]) -> float:
    return math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2])


def vec_norm(v: tuple[float, float, float]) -> tuple[float, float, float]:
    l = vec_len(v)
    return (v[0] / l, v[1] / l, v[2] / l) if l > 1e-8 else (0.0, 1.0, 0.0)


def default_tangents(normals: list[tuple[float, float, float]]) -> list[tuple[float, float, float, float]]:
    out = []
    for nx, ny, nz in normals:
        up = (0.0, 0.0, 1.0) if abs(ny) > 0.95 else (0.0, 1.0, 0.0)
        tx = up[1] * nz - up[2] * ny
        ty = up[2] * nx - up[0] * nz
        tz = up[0] * ny - up[1] * nx
        t = vec_norm((tx, ty, tz))
        out.append((t[0], t[1], t[2], 1.0))
    return out


def compute_uv_tangents(
    verts: list[tuple[float, float, float]],
    uv0s: list[tuple[float, float]],
    normals: list[tuple[float, float, float]],
    faces_1based: list[tuple[int, int, int]],
) -> list[tuple[float, float, float, float]]:
    n = len(verts)
    tan1 = [[0.0, 0.0, 0.0] for _ in range(n)]
    tan2 = [[0.0, 0.0, 0.0] for _ in range(n)]
    for ia, ib, ic in faces_1based:
        i0, i1, i2 = ia - 1, ib - 1, ic - 1
        if not (0 <= i0 < n and 0 <= i1 < n and 0 <= i2 < n):
            continue
        p0, p1, p2 = verts[i0], verts[i1], verts[i2]
        u0, u1, u2 = uv0s[i0], uv0s[i1], uv0s[i2]
        x1, y1, z1 = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
        x2, y2, z2 = p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]
        s1, t1 = u1[0] - u0[0], u1[1] - u0[1]
        s2, t2 = u2[0] - u0[0], u2[1] - u0[1]
        det = s1 * t2 - s2 * t1
        if abs(det) < 1e-10:
            continue
        r = 1.0 / det
        sd = ((t2 * x1 - t1 * x2) * r, (t2 * y1 - t1 * y2) * r, (t2 * z1 - t1 * z2) * r)
        td = ((s1 * x2 - s2 * x1) * r, (s1 * y2 - s2 * y1) * r, (s1 * z2 - s2 * z1) * r)
        for idx in (i0, i1, i2):
            tan1[idx][0] += sd[0]; tan1[idx][1] += sd[1]; tan1[idx][2] += sd[2]
            tan2[idx][0] += td[0]; tan2[idx][1] += td[1]; tan2[idx][2] += td[2]
    fallback = default_tangents(normals)
    out: list[tuple[float, float, float, float]] = []
    for i in range(n):
        nx, ny, nz = normals[i]
        tx, ty, tz = tan1[i]
        ndott = nx * tx + ny * ty + nz * tz
        ox, oy, oz = tx - nx * ndott, ty - ny * ndott, tz - nz * ndott
        ol = math.sqrt(ox * ox + oy * oy + oz * oz)
        if ol < 1e-6:
            out.append(fallback[i])
        else:
            ox /= ol; oy /= ol; oz /= ol
            cx = ny * tz - nz * ty
            cy = nz * tx - nx * tz
            cz = nx * ty - ny * tx
            w = -1.0 if (cx * tan2[i][0] + cy * tan2[i][1] + cz * tan2[i][2]) < 0.0 else 1.0
            out.append((ox, oy, oz, w))
    return out


def compute_bounds(
    verts: list[tuple[float, float, float]],
    pad: float = 0.0,
) -> tuple[tuple[float, float, float], tuple[float, float, float], tuple[float, float, float, float]]:
    if not verts:
        return (0.0, 0.0, 0.0), (0.0, 0.0, 0.0), (0.0, 0.0, 0.0, max(1.0, pad))
    xs, ys, zs = [v[0] for v in verts], [v[1] for v in verts], [v[2] for v in verts]
    mn = (min(xs) - pad, min(ys) - pad, min(zs) - pad)
    mx = (max(xs) + pad, max(ys) + pad, max(zs) + pad)
    c = ((mn[0] + mx[0]) * 0.5, (mn[1] + mx[1]) * 0.5, (mn[2] + mx[2]) * 0.5)
    r = max((vec_len(vec_sub(v, c)) for v in verts), default=1.0) + pad
    return mn, mx, (c[0], c[1], c[2], max(r, 1.0))


# ---------------- Paradox Binary .mesh (@@b@) Codec ----------------

def parse_pdxmesh(data: bytes) -> list:
    if data[:4] != b"@@b@":
        raise ValueError(f"Not a Paradox @@b@ binary .mesh (got {data[:4]!r})")
    pos, n = 4, len(data)

    def read_node(depth: int) -> list:
        nonlocal pos
        items = []
        while pos < n:
            b = data[pos]
            if b == 0x5B:  # '['
                d = 0
                while pos + d < n and data[pos + d] == 0x5B:
                    d += 1
                if d <= depth:
                    return items
                pos += d
                end = data.index(0, pos)
                name = data[pos:end].decode("utf-8", errors="replace")
                pos = end + 1
                items.append(["obj", name, read_node(d)])
            elif b == 0x21:  # '!'
                pos += 1
                nlen = data[pos]
                pos += 1
                name = data[pos : pos + nlen].decode("utf-8", errors="replace")
                pos += nlen
                ptype = chr(data[pos])
                pos += 1
                cnt = struct.unpack_from("<I", data, pos)[0]
                pos += 4
                if ptype == "f":
                    vals = list(struct.unpack_from(f"<{cnt}f", data, pos))
                    pos += 4 * cnt
                elif ptype == "i":
                    vals = list(struct.unpack_from(f"<{cnt}i", data, pos))
                    pos += 4 * cnt
                elif ptype == "s":
                    vals = []
                    for _ in range(cnt):
                        slen = struct.unpack_from("<I", data, pos)[0]
                        pos += 4
                        vals.append(data[pos : pos + slen])
                        pos += slen
                else:
                    raise ValueError(f"Unsupported @@b@ property type {ptype!r} at offset {pos}")
                items.append(["prop", name, ptype, vals])
            else:
                raise ValueError(f"Unexpected byte 0x{b:02x} at offset {pos}")
        return items

    return read_node(0)


def serialize_pdxmesh(items: list) -> bytes:
    out = bytearray(b"@@b@")

    def emit(nodes: list, depth: int) -> None:
        for it in nodes:
            if it[0] == "obj":
                out.extend(b"[" * depth)
                out.extend(it[1].encode("utf-8") + b"\x00")
                emit(it[2], depth + 1)
            else:
                _, nm, ptype, vals = it
                nb = nm.encode("utf-8")
                out.append(0x21)
                out.append(len(nb))
                out.extend(nb)
                out.append(ord(ptype))
                out.extend(struct.pack("<I", len(vals)))
                if ptype == "f":
                    out.extend(struct.pack(f"<{len(vals)}f", *vals))
                elif ptype == "i":
                    out.extend(struct.pack(f"<{len(vals)}i", *vals))
                elif ptype == "s":
                    for s in vals:
                        sb = s if isinstance(s, (bytes, bytearray)) else (s.encode("utf-8") + b"\x00")
                        out.extend(struct.pack("<I", len(sb)))
                        out.extend(sb)

    emit(items, 1)
    return bytes(out)


def build_pdxmesh_submesh(
    verts: list[tuple[float, float, float]],
    uv0s: list[tuple[float, float]],
    uv1s: list[tuple[float, float]],
    normals: list[tuple[float, float, float]],
    faces_1based: list[tuple[int, int, int]],
    shader: str,
    tangents4: list[tuple[float, float, float, float]] | None = None,
    bounds_pad: float = 0.0,
    skin_joints: list[tuple[int, int, int, int]] | None = None,
    skin_weights: list[tuple[float, float, float, float]] | None = None,
    material_props: list[list] | None = None,
    uv2s: list[tuple[float, float]] | None = None,
    sfs: list[float] | None = None,
) -> list:
    ta4 = tangents4 if tangents4 is not None else compute_uv_tangents(verts, uv0s, normals, faces_1based)
    p_flat = [c for v in verts for c in v]
    n_flat = [c for v in normals for c in v]
    ta_flat = [c for v in ta4 for c in v]
    u0_flat = [c for v in uv0s for c in v]
    u1_flat = [c for v in uv1s for c in v]
    tri_flat = [idx - 1 for tri in faces_1based for idx in tri]
    mn, mx, bs = compute_bounds(verts, pad=bounds_pad)
    mat_children = list(material_props) if material_props else [["prop", "shader", "s", [shader.encode("utf-8") + b"\x00"]]]
    children: list = [
        ["prop", "p", "f", p_flat],
        ["prop", "n", "f", n_flat],
        ["prop", "ta", "f", ta_flat],
        ["prop", "u0", "f", u0_flat],
        ["prop", "u1", "f", u1_flat],
    ]
    if uv2s is not None:
        if len(uv2s) != len(verts) or any(len(v) != 2 for v in uv2s):
            raise ValueError("UV2 must have one VEC2 per vertex")
        children.append(["prop", "u2", "f", [c for v in uv2s for c in v]])
    children.append(["prop", "tri", "i", tri_flat])
    if sfs is not None:
        children.append(["prop", "sfs", "f", sfs])
    children.extend([
        ["prop", "boundingsphere", "f", list(bs)],
        ["obj", "aabb", [["prop", "min", "f", list(mn)], ["prop", "max", "f", list(mx)]]],
        ["obj", "material", mat_children],
    ])
    if skin_joints is not None and skin_weights is not None and len(skin_joints) == len(verts):
        ix_flat: list[int] = []
        w_flat: list[float] = []
        for j4, w4 in zip(skin_joints, skin_weights):
            for ji, wi in zip(j4, w4):
                if wi > 0.0:
                    ix_flat.append(int(ji))
                    w_flat.append(float(wi))
                else:
                    ix_flat.append(-1)
                    w_flat.append(0.0)
        children.append([
            "obj",
            "skin",
            [
                ["prop", "bones", "i", [4]],
                ["prop", "ix", "i", ix_flat],
                ["prop", "w", "f", w_flat],
            ],
        ])
    return ["obj", "mesh", children]


def _pdx_shape(shape_name: str, submeshes: list[list], skeleton_bones: list[dict] | None,
               lod: int | None = None, skeleton_after: int | None = None) -> list:
    shape_children = list(submeshes)
    if skeleton_bones:
        skel_nodes = []
        for b in skeleton_bones:
            b_props = [["prop", "ix", "i", [int(b["ix"])]]]
            if b.get("pa") is not None and int(b["pa"]) >= 0:
                b_props.append(["prop", "pa", "i", [int(b["pa"])]])
            b_props.append(["prop", "tx", "f", [float(x) for x in b["tx"][:12]]])
            skel_nodes.append(["obj", str(b["name"]), b_props])
        offset = skeleton_after if isinstance(skeleton_after, int) and 0 <= skeleton_after <= len(submeshes) else len(submeshes)
        shape_children.insert(offset, ["obj", "skeleton", skel_nodes])
    if lod is not None:
        shape_children.insert(0, ["prop", "lod", "i", [lod]])
    return ["obj", shape_name, shape_children]


def _write_pdx_shapes(out_path: Path, shapes: list[list], locators: list[dict] | None, header: dict) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    if "lodperc" in header:
        shapes = [["prop", "lodperc", "f", header["lodperc"]], *shapes]
    loc_nodes = []
    if locators:
        for loc in locators:
            l_props: list = [
                ["prop", "p", "f", [float(x) for x in loc.get("p", (0.0, 0.0, 0.0))]],
                ["prop", "q", "f", [float(x) for x in loc.get("q", (0.0, 0.0, 0.0, 1.0))]],
            ]
            if "tx" in loc:
                l_props.append(["prop", "tx", "f", loc["tx"]])
            if loc.get("pa"):
                l_props.append(["prop", "pa", "s", [str(loc["pa"]).encode("utf-8") + b"\x00"]])
            loc_nodes.append(["obj", str(loc["name"]), l_props])
    tree = [["obj", "object", shapes]]
    if not header.get("omit_version"):
        tree.insert(0, ["prop", "pdxasset", "i", header.get("version", [1, 0])])
    if loc_nodes or header.get("locator", True):
        tree.append(["obj", "locator", loc_nodes])
    out_path.write_bytes(serialize_pdxmesh(tree))


def write_pdxmesh(
    out_path: Path,
    shape_name: str,
    submeshes: list[list],
    skeleton_bones: list[dict] | None = None,
    locators: list[dict] | None = None,
) -> None:
    _write_pdx_shapes(out_path, [_pdx_shape(shape_name, submeshes, skeleton_bones)], locators, {})


def pack_cloth_pdxmesh(in_mesh: Path, out_mesh: Path, mode_id: int = 2, phase_seed: float = 0.25, embed_anti_weld: bool = True, shader_override: str | None = None) -> dict:
    tree = parse_pdxmesh(in_mesh.read_bytes())
    submesh_cnt = 0
    vert_total = 0

    def walk(nodes: list) -> None:
        nonlocal submesh_cnt, vert_total
        for it in nodes:
            if it[0] != "obj":
                continue
            if it[1] == "mesh":
                props = {c[1]: c for c in it[2] if c[0] == "prop"}
                if "p" not in props:
                    continue
                p = props["p"][3]
                n_verts = len(p) // 3
                if n_verts == 0:
                    continue
                ys = p[1::3]
                y_min, y_max = min(ys), max(ys)
                span = max(y_max - y_min, 1e-5)
                u0 = props["u0"][3] if "u0" in props else [0.5] * (n_verts * 2)
                u1 = []
                for vi in range(n_verts):
                    arc_s = max(0.0, min(1.0, (y_max - p[vi * 3 + 1]) / span))
                    uu = float(mode_id) + arc_s * 0.98
                    vv = max(0.0, min(1.0, phase_seed))
                    if embed_anti_weld:
                        uu += (u0[vi * 2] - 0.5) * 0.02
                        vv += (u0[vi * 2 + 1] - 0.5) * 0.02
                    u1.extend((uu, vv))
                if "u1" in props:
                    props["u1"][3] = u1
                else:
                    ins = next((i + 1 for i, c in enumerate(it[2]) if c[0] == "prop" and c[1] == "u0"), len(it[2]))
                    it[2].insert(ins, ["prop", "u1", "f", u1])
                if shader_override:
                    for c in it[2]:
                        if c[0] == "obj" and c[1] == "material":
                            for mp in c[2]:
                                if mp[0] == "prop" and mp[1] == "shader":
                                    mp[3] = [shader_override.encode("utf-8") + b"\x00"]
                submesh_cnt += 1
                vert_total += n_verts
            else:
                walk(it[2])

    walk(tree)
    out_mesh.parent.mkdir(parents=True, exist_ok=True)
    out_mesh.write_bytes(serialize_pdxmesh(tree))
    return {"submeshes": submesh_cnt, "vertices": vert_total, "mode": mode_id}


def inspect_pdxmesh(mesh_path: Path) -> int:
    tree = parse_pdxmesh(mesh_path.read_bytes())
    print(f"=== Paradox .mesh: {mesh_path.name} ({mesh_path.stat().st_size} B) ===")

    def walk(nodes: list, prefix: str = "") -> None:
        for it in nodes:
            if it[0] != "obj":
                continue
            if it[1] == "mesh":
                props = {c[1]: c for c in it[2] if c[0] == "prop"}
                nv = len(props["p"][3]) // 3 if "p" in props else 0
                nt = len(props["tri"][3]) // 3 if "tri" in props else 0
                uvs = [k for k in ("u0", "u1", "u2") if k in props]
                shader = ""
                skinned = any(c[0] == "obj" and c[1] == "skin" for c in it[2])
                for c in it[2]:
                    if c[0] == "obj" and c[1] == "material":
                        for mp in c[2]:
                            if mp[0] == "prop" and mp[1] == "shader" and mp[3]:
                                raw_s = mp[3][0]
                                shader = raw_s.decode("utf-8", errors="replace").rstrip("\x00") if isinstance(raw_s, (bytes, bytearray)) else str(raw_s)
                print(f"  {prefix}[mesh] verts={nv} tris={nt} uvs={uvs} skinned={skinned} shader={shader!r}")
            elif it[1] == "skeleton":
                print(f"  {prefix}[skeleton] bones={len(it[2])}")
            else:
                walk(it[2], f"{prefix}{it[1]}/" if it[1] not in ("object", "locator") else prefix)

    walk(tree)
    return 0


# ---------------- Matrix Helpers & Bidirectional glTF 2.0 (.glb <-> .mesh) ----------------

def _mat4_identity() -> list[float]:
    return [1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0]


def _mat4_mul(a: list[float], b: list[float]) -> list[float]:
    """Multiply two column-major 4x4 matrices (glTF / OpenGL convention)."""
    out = [0.0] * 16
    for c in range(4):
        for r in range(4):
            out[c * 4 + r] = sum(a[k * 4 + r] * b[c * 4 + k] for k in range(4))
    return out


def _mat4_inv(m: list[float]) -> list[float]:
    """Invert a column-major 4x4 matrix via Gauss-Jordan elimination."""
    rows = [[m[c * 4 + r] for c in range(4)] + [1.0 if r == c else 0.0 for c in range(4)] for r in range(4)]
    for col in range(4):
        piv = max(range(col, 4), key=lambda r: abs(rows[r][col]))
        if abs(rows[piv][col]) < 1e-12:
            return _mat4_identity()
        rows[col], rows[piv] = rows[piv], rows[col]
        div = rows[col][col]
        rows[col] = [v / div for v in rows[col]]
        for r in range(4):
            if r != col and abs(rows[r][col]) > 1e-12:
                f = rows[r][col]
                rows[r] = [rows[r][k] - f * rows[col][k] for k in range(8)]
    return [rows[r][4 + c] for c in range(4) for r in range(4)]


def _pdx_tx12_to_mat4(tx: list[float]) -> list[float]:
    if len(tx) < 12:
        return _mat4_identity()
    return [
        float(tx[0]), float(tx[1]), float(tx[2]), 0.0,
        float(tx[3]), float(tx[4]), float(tx[5]), 0.0,
        float(tx[6]), float(tx[7]), float(tx[8]), 0.0,
        float(tx[9]), float(tx[10]), float(tx[11]), 1.0,
    ]


def _mat4_to_pdx_tx12(m: list[float]) -> list[float]:
    return [
        m[0], m[1], m[2],
        m[4], m[5], m[6],
        m[8], m[9], m[10],
        m[12], m[13], m[14],
    ]


def _trs_to_mat4(t: list[float], q: list[float], s: list[float]) -> list[float]:
    qx, qy, qz, qw = q
    sx, sy, sz = s
    xx, yy, zz = qx * qx, qy * qy, qz * qz
    xy, xz, yz = qx * qy, qx * qz, qy * qz
    wx, wy, wz = qw * qx, qw * qy, qw * qz
    return [
        (1.0 - 2.0 * (yy + zz)) * sx, (2.0 * (xy + wz)) * sx, (2.0 * (xz - wy)) * sx, 0.0,
        (2.0 * (xy - wz)) * sy, (1.0 - 2.0 * (xx + zz)) * sy, (2.0 * (yz + wx)) * sy, 0.0,
        (2.0 * (xz + wy)) * sz, (2.0 * (yz - wx)) * sz, (1.0 - 2.0 * (xx + yy)) * sz, 0.0,
        t[0], t[1], t[2], 1.0,
    ]


def write_glb(
    out_path: Path,
    parts: list[tuple],
    skeleton_bones: list[dict] | None = None,
    locators: list[dict] | None = None,
    *,
    part_metadata: list[dict] | None = None,
    shapes: list[dict] | None = None,
    pdx_header: dict | None = None,
) -> None:
    """Write GLB. Keep the original part tuple API for generators and DCC plug-ins.

    For PDX round trips, part_metadata holds UV2 and PDX-only extras alongside
    the tuples. Each shape references part indices and has its own skeleton.
    """
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bin_buf = bytearray()
    buffer_views = []
    accessors = []
    primitives = {}

    def push_view(raw: bytes, target: int | None) -> int:
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)
        off = len(bin_buf)
        bin_buf.extend(raw)
        idx = len(buffer_views)
        bv: dict = {"buffer": 0, "byteOffset": off, "byteLength": len(raw)}
        if target is not None:
            bv["target"] = target
        buffer_views.append(bv)
        return idx

    def push_acc(raw: bytes, target: int | None, comp_type: int, count: int, acc_type: str, mn=None, mx=None) -> int:
        bv = push_view(raw, target)
        acc: dict = {"bufferView": bv, "componentType": comp_type, "count": count, "type": acc_type}
        if mn is not None and mx is not None:
            acc["min"] = list(mn)
            acc["max"] = list(mx)
        idx = len(accessors)
        accessors.append(acc)
        return idx

    for part_idx, part in enumerate(parts):
        part_name, verts, uv0s, uv1s, normals, faces_1based, tangents4 = part[:7]
        skin_joints = part[7] if len(part) > 7 else None
        skin_weights = part[8] if len(part) > 8 else None
        shader_name = part[9] if len(part) > 9 else None
        metadata = part_metadata[part_idx] if part_metadata else {}
        pdx = metadata.get("pdx", {})
        absent = pdx.get("absent", [])
        if not verts or not faces_1based:
            continue
        ta4 = tangents4 if tangents4 is not None else default_tangents(normals)
        mn, mx, _ = compute_bounds(verts)
        p_raw = struct.pack(f"<{len(verts) * 3}f", *(c for v in verts for c in v))
        n_raw = struct.pack(f"<{len(normals) * 3}f", *(c for v in normals for c in v))
        t_raw = struct.pack(f"<{len(ta4) * 4}f", *(c for v in ta4 for c in v))
        u0_raw = struct.pack(f"<{len(uv0s) * 2}f", *(c for v in uv0s for c in v))
        idx_flat = [i - 1 for tri in faces_1based for i in tri]
        i_raw = struct.pack(f"<{len(idx_flat)}I", *idx_flat)
        attrs: dict = {
            "POSITION": push_acc(p_raw, 34962, 5126, len(verts), "VEC3", mn, mx),
        }
        if "n" not in absent:
            attrs["NORMAL"] = push_acc(n_raw, 34962, 5126, len(normals), "VEC3")
        if "ta" not in absent:
            attrs["TANGENT"] = push_acc(t_raw, 34962, 5126, len(ta4), "VEC4")
        # glTF requires consecutive UV sets. Fill gaps only for a higher set.
        uv2s = metadata.get("uv2")
        if "u0" not in absent or "u1" not in absent or uv2s is not None:
            attrs["TEXCOORD_0"] = push_acc(u0_raw, 34962, 5126, len(uv0s), "VEC2")
            if "u0" in absent:
                pdx["filled_u0"] = True
        if "u1" not in absent or uv2s is not None:
            u1_raw = struct.pack(f"<{len(uv1s) * 2}f", *(c for v in uv1s for c in v))
            attrs["TEXCOORD_1"] = push_acc(u1_raw, 34962, 5126, len(uv1s), "VEC2")
            if "u1" in absent:
                pdx["filled_u1"] = True
        if uv2s is not None:
            u2_raw = struct.pack(f"<{len(verts) * 2}f", *(c for v in uv2s for c in v))
            attrs["TEXCOORD_2"] = push_acc(u2_raw, 34962, 5126, len(verts), "VEC2")
        if skin_joints is not None and skin_weights is not None and len(skin_joints) == len(verts):
            j_flat = [max(0, int(j)) for j4 in skin_joints for j in j4]
            w_flat = []
            for w4 in skin_weights:
                s = sum(max(0.0, float(x)) for x in w4)
                # Preserve float32 values already normalized to rounding precision.
                if abs(s - 1.0) <= 2e-7 and min(w4) >= 0.0:
                    w_flat.extend(w4)
                elif s > 1e-6:
                    w_flat.extend(max(0.0, float(x)) / s for x in w4)
                else:
                    w_flat.extend((1.0, 0.0, 0.0, 0.0))
            j_raw = struct.pack(f"<{len(j_flat)}H", *j_flat)
            w_raw = struct.pack(f"<{len(w_flat)}f", *w_flat)
            if "skin_rows" in pdx:
                pdx["skin_crc32"] = zlib.crc32(w_raw, zlib.crc32(j_raw))
            attrs["JOINTS_0"] = push_acc(j_raw, 34962, 5123, len(verts), "VEC4")
            attrs["WEIGHTS_0"] = push_acc(w_raw, 34962, 5126, len(verts), "VEC4")
        prim: dict = {
            "attributes": attrs,
            "indices": push_acc(i_raw, 34963, 5125, len(idx_flat), "SCALAR"),
            "mode": 4,
        }
        if shader_name is not None:
            prim["extras"] = {"maliang_shader": shader_name, "name": part_name}
        if pdx:
            prim.setdefault("extras", {})["maliang_pdx"] = {**pdx, "position_crc32": zlib.crc32(p_raw)}
        primitives[part_idx] = prim

    meshes: list[dict] = []
    nodes: list[dict] = []
    scene_roots: list[int] = []
    skins_arr: list[dict] = []
    bone_name_to_node: dict[str, int] = {}

    for shape in shapes or [{"indices": list(primitives), "name": out_path.stem, "skeleton": skeleton_bones}]:
        shape_prims = [primitives[i] for i in shape["indices"]]
        if not shape_prims:
            raise ValueError(f"Shape {shape['name']!r} contains no triangles")
        mesh_node = {"mesh": len(meshes), "name": shape["name"]}
        mesh = {"name": shape["name"], "primitives": shape_prims}
        if shapes:
            mesh["extras"] = {"maliang_shape": True, "lod": shape.get("lod")}
            if "skeleton_after" in shape:
                mesh["extras"]["skeleton_after"] = shape["skeleton_after"]
        meshes.append(mesh)
        scene_roots.append(len(nodes))
        nodes.append(mesh_node)
        if not shape.get("skeleton"):
            continue
        sorted_bones = sorted(shape["skeleton"], key=lambda b: int(b["ix"]))
        if [int(b["ix"]) for b in sorted_bones] != list(range(len(sorted_bones))):
            raise ValueError(f"Shape {shape['name']!r} requires contiguous bone indices starting at zero")
        ibms: list[list[float]] = [_pdx_tx12_to_mat4(b["tx"]) for b in sorted_bones]
        worlds: list[list[float]] = [_mat4_inv(m) for m in ibms]
        ix_to_pos = {int(b["ix"]): i for i, b in enumerate(sorted_bones)}
        base_idx = len(nodes)
        joint_node_indices: list[int] = []
        children_map: dict[int, list[int]] = {}
        for i, b in enumerate(sorted_bones):
            node_idx = base_idx + i
            joint_node_indices.append(node_idx)
            bone_name_to_node.setdefault(str(b["name"]), node_idx)
            pa = b.get("pa")
            if pa is not None and int(pa) in ix_to_pos:
                p_pos = ix_to_pos[int(pa)]
                local_m = _mat4_mul(ibms[p_pos], worlds[i])
                children_map.setdefault(base_idx + p_pos, []).append(node_idx)
            else:
                local_m = worlds[i]
                scene_roots.append(node_idx)
            nodes.append({"name": str(b["name"]), "matrix": [round(x, 7) for x in local_m]})
        for p_node, ch_list in children_map.items():
            nodes[p_node]["children"] = ch_list
        ibm_raw = struct.pack(f"<{len(ibms) * 16}f", *(v for m in ibms for v in m))
        ibm_acc = push_acc(ibm_raw, None, 5126, len(ibms), "MAT4")
        if any("WEIGHTS_0" in prim["attributes"] for prim in shape_prims):
            mesh_node["skin"] = len(skins_arr)
        elif shapes:
            mesh["extras"]["maliang_skeleton"] = len(skins_arr)
        skins_arr.append({"name": f"{shape['name']}_Skeleton", "joints": joint_node_indices, "inverseBindMatrices": ibm_acc})

    if locators:
        for loc in locators:
            lnode: dict = {
                "name": str(loc["name"]),
                "translation": [float(x) for x in loc.get("p", (0.0, 0.0, 0.0))],
                "rotation": [float(x) for x in loc.get("q", (0.0, 0.0, 0.0, 1.0))],
                "extras": {"maliang_locator": True},
            }
            l_idx = len(nodes)
            nodes.append(lnode)
            pa_name = loc.get("pa")
            if "tx" in loc:
                lnode["extras"]["maliang_tx"] = loc["tx"]
                lnode["extras"]["original_pq"] = lnode["translation"] + lnode["rotation"]
            if pa_name and pa_name not in bone_name_to_node:
                lnode["extras"]["maliang_parent"] = pa_name
            if pa_name and pa_name in bone_name_to_node:
                p_idx = bone_name_to_node[pa_name]
                nodes[p_idx].setdefault("children", []).append(l_idx)
            else:
                scene_roots.append(l_idx)

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)
    gltf: dict = {
        "asset": {"version": "2.0", "generator": "MaLiang Shader v1.0 Vertex Packer"},
        "scene": 0,
        "scenes": [{"nodes": scene_roots}],
        "nodes": nodes,
        "meshes": meshes,
        "buffers": [{"byteLength": len(bin_buf)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }
    if skins_arr:
        gltf["skins"] = skins_arr
    if pdx_header:
        gltf["extras"] = {"maliang_pdx": pdx_header}
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "
    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<4sII", b"glTF", 2, total_len)
    c_json = struct.pack("<I4s", len(json_bytes), b"JSON") + json_bytes
    c_bin = struct.pack("<I4s", len(bin_buf), b"BIN\x00") + bytes(bin_buf)
    out_path.write_bytes(header + c_json + c_bin)


def _decode_gltf_accessor(doc: dict, bin_data: bytes, acc_idx: int) -> list:
    acc = doc["accessors"][acc_idx]
    bv = doc["bufferViews"][acc["bufferView"]]
    base = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    comp_map = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
    type_n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[acc["type"]]
    fmt_c, comp_sz = comp_map[acc["componentType"]]
    stride = bv.get("byteStride") or (type_n * comp_sz)
    norm = bool(acc.get("normalized", False))
    norm_div = {5121: 255.0, 5123: 65535.0, 5120: 127.0, 5122: 32767.0}.get(acc["componentType"], 1.0)
    out = []
    for i in range(acc["count"]):
        off = base + i * stride
        vals = struct.unpack_from(f"<{type_n}{fmt_c}", bin_data, off)
        if norm and acc["componentType"] != 5126:
            vals = tuple(v / norm_div for v in vals)
        out.append(vals[0] if type_n == 1 else vals)
    return out


def read_glb(in_glb: Path) -> dict:
    """Parse a glTF 2.0 binary (.glb) into MaLiang submeshes, optional skeleton bones, and locators."""
    raw = in_glb.read_bytes()
    if len(raw) < 20 or raw[:4] != b"glTF":
        raise ValueError(f"Not a valid glTF 2.0 .glb file: {in_glb}")
    pos = 12
    doc: dict | None = None
    bin_data = b""
    while pos + 8 <= len(raw):
        clen, ctype = struct.unpack_from("<I4s", raw, pos)
        pos += 8
        chunk = raw[pos : pos + clen]
        pos += clen
        if ctype == b"JSON":
            doc = json.loads(chunk.decode("utf-8"))
        elif ctype == b"BIN\x00":
            bin_data = chunk
    if doc is None:
        raise ValueError(f"Missing JSON chunk in {in_glb}")

    nodes = doc.get("nodes", [])
    parent_of: dict[int, int] = {}
    for ni, nd in enumerate(nodes):
        for ch in nd.get("children", []):
            parent_of[ch] = ni

    def node_local_mat(ni: int) -> list[float]:
        nd = nodes[ni]
        if "matrix" in nd:
            return [float(x) for x in nd["matrix"]]
        return _trs_to_mat4(nd.get("translation", [0.0, 0.0, 0.0]), nd.get("rotation", [0.0, 0.0, 0.0, 1.0]), nd.get("scale", [1.0, 1.0, 1.0]))

    def node_world_mat(ni: int) -> list[float]:
        chain = []
        cur: int | None = ni
        while cur is not None:
            chain.append(cur)
            cur = parent_of.get(cur)
        m = _mat4_identity()
        for idx in reversed(chain):
            m = _mat4_mul(m, node_local_mat(idx))
        return m

    skeletons: list[list[dict]] = []
    joint_node_set: set[int] = set()
    node_to_bone_name: dict[int, str] = {}
    for skin in doc.get("skins", []):
        skeleton_bones: list[dict] = []
        skeletons.append(skeleton_bones)
        joints = skin.get("joints", [])
        joint_node_set.update(joints)
        node_to_jix = {ni: ji for ji, ni in enumerate(joints)}
        ibms_acc = skin.get("inverseBindMatrices")
        ibms = _decode_gltf_accessor(doc, bin_data, ibms_acc) if ibms_acc is not None else None
        for ji, ni in enumerate(joints):
            bname = nodes[ni].get("name") or f"bone_{ji}"
            node_to_bone_name[ni] = bname
            pa_node = parent_of.get(ni)
            pa_ix = node_to_jix[pa_node] if pa_node in node_to_jix else None
            ibm = list(ibms[ji]) if ibms is not None else _mat4_inv(node_world_mat(ni))
            skeleton_bones.append({"name": bname, "ix": ji, "pa": pa_ix, "tx": _mat4_to_pdx_tx12(ibm)})

    mesh_skin = {n["mesh"]: n["skin"] for n in nodes if "mesh" in n and "skin" in n}
    parts, part_metadata, shapes = [], [], []
    for mi, mesh in enumerate(doc.get("meshes", [])):
        start = len(parts)
        for pi, prim in enumerate(mesh.get("primitives", [])):
            attrs = prim.get("attributes", {})
            if "POSITION" not in attrs:
                continue
            if prim.get("mode", 4) != 4:
                raise ValueError(f"Mesh {mi}, primitive {pi}: only TRIANGLES are supported")
            if "JOINTS_1" in attrs or "WEIGHTS_1" in attrs:
                raise ValueError("A Paradox mesh supports up to four influences per vertex")
            if ("JOINTS_0" in attrs) != ("WEIGHTS_0" in attrs):
                raise ValueError("A skin requires both JOINTS_0 and WEIGHTS_0")
            verts = [tuple(float(c) for c in v) for v in _decode_gltf_accessor(doc, bin_data, attrs["POSITION"])]
            nv = len(verts)
            for attr, acc in attrs.items():
                if doc["accessors"][acc]["count"] != nv:
                    raise ValueError(f"Mesh {mi}, primitive {pi}: {attr} count differs from POSITION")
            normals = [tuple(float(c) for c in v) for v in _decode_gltf_accessor(doc, bin_data, attrs["NORMAL"])] if "NORMAL" in attrs else [(0.0, 1.0, 0.0)] * nv
            uv0s = [tuple(float(c) for c in v) for v in _decode_gltf_accessor(doc, bin_data, attrs["TEXCOORD_0"])] if "TEXCOORD_0" in attrs else [(0.0, 0.0)] * nv
            uv1s = [tuple(float(c) for c in v) for v in _decode_gltf_accessor(doc, bin_data, attrs["TEXCOORD_1"])] if "TEXCOORD_1" in attrs else list(uv0s)
            uv2s = _decode_gltf_accessor(doc, bin_data, attrs["TEXCOORD_2"]) if "TEXCOORD_2" in attrs else None
            if "indices" in prim:
                idx = [int(i) for i in _decode_gltf_accessor(doc, bin_data, prim["indices"])]
            else:
                idx = list(range(nv))
            if not idx or len(idx) % 3 or min(idx) < 0 or max(idx) >= nv:
                raise ValueError(f"Mesh {mi}, primitive {pi}: invalid triangle indices")
            faces = [(idx[k] + 1, idx[k + 1] + 1, idx[k + 2] + 1) for k in range(0, len(idx) - 2, 3)]
            tangents4 = [tuple(float(c) for c in v) for v in _decode_gltf_accessor(doc, bin_data, attrs["TANGENT"])] if "TANGENT" in attrs else compute_uv_tangents(verts, uv0s, normals, faces)
            sj = [tuple(int(x) for x in j4) for j4 in _decode_gltf_accessor(doc, bin_data, attrs["JOINTS_0"])] if "JOINTS_0" in attrs else None
            sw = [tuple(float(x) for x in w4) for w4 in _decode_gltf_accessor(doc, bin_data, attrs["WEIGHTS_0"])] if "WEIGHTS_0" in attrs else None
            ex = prim.get("extras") if isinstance(prim.get("extras"), dict) else {}
            sh = ex.get("maliang_shader")
            pdx = ex.get("maliang_pdx", {})
            if pdx:
                # Keep attributes added in a DCC. Omit only untouched UV gap
                # fillers and the fallback channels generated by this reader.
                absent = []
                if "boundingsphere" in pdx.get("absent", []):
                    absent.append("boundingsphere")
                if "NORMAL" not in attrs:
                    absent.append("n")
                if "TANGENT" not in attrs:
                    absent.append("ta")
                if "TEXCOORD_0" not in attrs or (pdx.get("filled_u0") and not any(x or y for x, y in uv0s)):
                    absent.append("u0")
                if "TEXCOORD_1" not in attrs or (pdx.get("filled_u1") and uv1s == uv0s):
                    absent.append("u1")
                pdx["absent"] = absent
            part_metadata.append({"uv2": uv2s, "pdx": pdx})
            parts.append((ex.get("name") or f"prim_{mi}_{pi}", verts, uv0s, uv1s, normals, faces, tangents4, sj, sw, sh))
        ex = mesh.get("extras") if isinstance(mesh.get("extras"), dict) else {}
        skin_index = mesh_skin.get(mi, ex.get("maliang_skeleton"))
        if ex.get("maliang_shape") or len(skeletons) > 1:
            shapes.append({
                "name": mesh.get("name") or f"Shape{mi}",
                "lod": ex.get("lod"),
                "skeleton_after": ex.get("skeleton_after"),
                "indices": list(range(start, len(parts))),
                "skeleton": skeletons[skin_index] if skin_index is not None else [],
            })
    if not parts:
        raise ValueError(f"No triangle primitives found in {in_glb}")
    if shapes and sum(len(s["indices"]) for s in shapes) != len(parts):
        raise ValueError("Mixed PDX and external mesh groups require separate imports")

    locators: list[dict] = []
    for ni, nd in enumerate(nodes):
        if "mesh" in nd or ni in joint_node_set:
            continue
        ex = nd.get("extras") if isinstance(nd.get("extras"), dict) else {}
        if ex.get("maliang_locator") or ("translation" in nd or "rotation" in nd):
            loc: dict = {
                "name": nd.get("name") or f"locator_{ni}",
                "p": tuple(float(x) for x in nd.get("translation", [0.0, 0.0, 0.0])[:3]),
                "q": tuple(float(x) for x in nd.get("rotation", [0.0, 0.0, 0.0, 1.0])[:4]),
            }
            pa_node = parent_of.get(ni)
            if pa_node in node_to_bone_name:
                loc["pa"] = node_to_bone_name[pa_node]
            elif "maliang_parent" in ex:
                loc["pa"] = ex["maliang_parent"]
            if "maliang_tx" in ex and list(loc["p"] + loc["q"]) == ex.get("original_pq"):
                loc["tx"] = ex["maliang_tx"]
            locators.append(loc)

    ex = doc.get("extras") if isinstance(doc.get("extras"), dict) else {}
    return {
        "parts": parts, "part_metadata": part_metadata, "shapes": shapes,
        "skeleton": skeletons[0] if skeletons else [], "locators": locators,
        "pdx_header": ex.get("maliang_pdx", {}),
    }


def _export_material(children: list) -> list:
    """Keep PDX types and order. Preserve non-UTF-8 and unterminated paths too."""
    result = []
    for item in children:
        if item[0] != "prop":
            raise ValueError(f"Unsupported nested material object {item[1]!r}")
        _, name, kind, values = item
        if kind == "s":
            encoded = []
            for raw in values:
                try:
                    encoded.append(raw[:-1].decode("utf-8") if raw.endswith(b"\0") else {"hex": raw.hex()})
                except UnicodeDecodeError:
                    encoded.append({"hex": raw.hex()})
            values = encoded
        result.append([name, kind, values])
    return result


def _import_material(properties: list, shader: str) -> list:
    result = []
    for name, kind, values in properties:
        if kind not in ("s", "f", "i"):
            raise ValueError(f"Unsupported material property type {kind!r}")
        if kind == "s":
            values = [v.encode("utf-8") + b"\0" if isinstance(v, str) else bytes.fromhex(v["hex"]) for v in values]
        if name == "shader":
            kind, values = "s", [shader.encode("utf-8") + b"\0"]
        result.append(["prop", name, kind, values])
    if not any(p[1] == "shader" for p in result):
        result.insert(0, ["prop", "shader", "s", [shader.encode("utf-8") + b"\0"]])
    return result


def pdxmesh_to_glb(in_mesh: Path, out_glb: Path) -> dict:
    """Export one glTF mesh per PDX shape and one primitive per submesh."""
    tree = parse_pdxmesh(in_mesh.read_bytes())
    parts: list[tuple] = []
    part_metadata: list[dict] = []
    shapes: list[dict] = []
    locators: list[dict] = []

    def walk(nodes: list, skeleton_bones: list[dict]) -> None:
        for it in nodes:
            if it[0] != "obj":
                continue
            if it[1] == "mesh":
                props = {c[1]: c[3] for c in it[2] if c[0] == "prop"}
                if "p" not in props or "tri" not in props:
                    raise ValueError("Mesh is missing vertex positions or triangles")
                p, tri = props["p"], props["tri"]
                nv = len(p) // 3
                if not nv or not tri or len(tri) % 3 or min(tri) < 0 or max(tri) >= nv:
                    raise ValueError("Mesh contains invalid triangle indices")
                for name, width in (("p", 3), ("n", 3), ("ta", 4), ("u0", 2), ("u1", 2), ("u2", 2)):
                    if name in props and len(props[name]) != nv * width:
                        raise ValueError(f"Mesh {name} expects {width} components per vertex")
                pdx = {
                    "absent": [k for k in ("n", "ta", "u0", "u1", "boundingsphere") if k not in props],
                    "field_order": [child[1] for child in it[2]],
                }
                for name in ("sfs", "boundingsphere", "boundmin", "boundmax", "min", "max"):
                    if name in props:
                        pdx[name] = props[name]
                if any(c[:3] == ["prop", "sfs", "i"] for c in it[2]):
                    pdx["integer_sfs"] = True
                verts = [(p[i * 3], p[i * 3 + 1], p[i * 3 + 2]) for i in range(nv)]
                n_raw = props.get("n")
                normals = [(n_raw[i * 3], n_raw[i * 3 + 1], n_raw[i * 3 + 2]) for i in range(nv)] if n_raw else [(0.0, 1.0, 0.0)] * nv
                u0_raw = props.get("u0")
                uv0s = [(u0_raw[i * 2], u0_raw[i * 2 + 1]) for i in range(nv)] if u0_raw else [(0.0, 0.0)] * nv
                u1_raw = props.get("u1")
                uv1s = [(u1_raw[i * 2], u1_raw[i * 2 + 1]) for i in range(nv)] if u1_raw else list(uv0s)
                uv2s = list(zip(props["u2"][::2], props["u2"][1::2])) if "u2" in props else None
                faces = [(tri[i] + 1, tri[i + 1] + 1, tri[i + 2] + 1) for i in range(0, len(tri) - 2, 3)]
                ta_raw = props.get("ta")
                ta4 = [(ta_raw[i * 4], ta_raw[i * 4 + 1], ta_raw[i * 4 + 2], ta_raw[i * 4 + 3]) for i in range(nv)] if ta_raw and len(ta_raw) == nv * 4 else compute_uv_tangents(verts, uv0s, normals, faces)
                sj, sw, sh = None, None, None
                for c in it[2]:
                    if c[0] == "obj" and c[1] == "skin":
                        sp = {x[1]: x[3] for x in c[2] if x[0] == "prop"}
                        bpv = int(sp["bones"][0]) if "bones" in sp and sp["bones"] else 4
                        ix_a, w_a = sp.get("ix", []), sp.get("w", [])
                        # "bones" counts active influences. Game files often
                        # store four slots per vertex even when bones == 1.
                        stride, remainder = divmod(len(ix_a), nv)
                        if remainder or len(ix_a) != len(w_a) or not 1 <= bpv <= stride <= 4:
                            raise ValueError("Unsupported skin layout: expected 1-4 slots per vertex")
                        pdx.update(bones=bpv, stride=stride)
                        sj, sw = [], []
                        for vi in range(nv):
                            j_l, w_l = [0, 0, 0, 0], [0.0, 0.0, 0.0, 0.0]
                            exceptional = False
                            for k in range(stride):
                                ji = int(ix_a[vi * stride + k])
                                wi = float(w_a[vi * stride + k])
                                if ji >= 0 and wi > 0.0:
                                    j_l[k] = ji
                                    w_l[k] = wi
                                elif ji != -1 or wi != 0.0:
                                    exceptional = True
                            # A few native assets have tiny negative weights or
                            # unnormalized rows. glTF must use positive normalized
                            # values. Keep only the exceptional source rows.
                            if exceptional or abs(sum(w_l) - 1.0) > 2e-7:
                                row = slice(vi * stride, (vi + 1) * stride)
                                pdx.setdefault("skin_rows", []).append([vi, ix_a[row], w_a[row]])
                            sj.append(tuple(j_l))
                            sw.append(tuple(w_l))
                    elif c[0] == "obj" and c[1] == "aabb":
                        pdx["aabb"] = {p[1]: p[3] for p in c[2] if p[0] == "prop"}
                    elif c[0] == "obj" and c[1] == "material":
                        pdx["material"] = _export_material(c[2])
                        for mp in c[2]:
                            if mp[0] == "prop" and mp[1] == "shader" and mp[3]:
                                rs = mp[3][0]
                                sh = rs.decode("utf-8", errors="replace").rstrip("\x00") if isinstance(rs, (bytes, bytearray)) else str(rs)
                parts.append((f"submesh_{len(parts)}", verts, uv0s, uv1s, normals, faces, ta4, sj, sw, sh))
                part_metadata.append({"uv2": uv2s, "pdx": pdx})
            elif it[1] == "skeleton":
                if skeleton_bones:
                    raise ValueError("Multiple skeletons in one PDX shape")
                for b_obj in it[2]:
                    if b_obj[0] != "obj":
                        continue
                    bp = {c[1]: c[3] for c in b_obj[2] if c[0] == "prop"}
                    skeleton_bones.append({
                        "name": b_obj[1],
                        "ix": int(bp["ix"][0]) if "ix" in bp else len(skeleton_bones),
                        "pa": int(bp["pa"][0]) if "pa" in bp else None,
                        "tx": list(bp.get("tx", [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0])),
                    })
            elif it[1] == "locator":
                for l_obj in it[2]:
                    if l_obj[0] != "obj":
                        continue
                    lp = {c[1]: c[3] for c in l_obj[2] if c[0] == "prop"}
                    pa_v = None
                    if "pa" in lp and lp["pa"]:
                        rs = lp["pa"][0]
                        pa_v = rs.decode("utf-8", errors="replace").rstrip("\x00") if isinstance(rs, (bytes, bytearray)) else str(rs)
                    locators.append({
                        "name": l_obj[1],
                        "p": tuple(lp.get("p", (0.0, 0.0, 0.0))[:3]),
                        "q": tuple(lp.get("q", (0.0, 0.0, 0.0, 1.0))[:4]),
                        "pa": pa_v,
                    })
                    if "tx" in lp:
                        locators[-1]["tx"] = lp["tx"]

    header = {"locator": False, "omit_version": not any(item[:2] == ["prop", "pdxasset"] for item in tree)}
    for item in tree:
        if item[:2] == ["prop", "pdxasset"]:
            header["version"] = item[3]
        elif item[:2] == ["obj", "locator"]:
            header["locator"] = True
            walk([item], [])
        elif item[:2] == ["obj", "object"]:
            for shape in item[2]:
                if shape[:2] == ["prop", "lodperc"]:
                    header["lodperc"] = shape[3]
                    continue
                if shape[0] != "obj":
                    continue
                start = len(parts)
                bones = []
                walk(shape[2], bones)
                lod = next((n[3][0] for n in shape[2] if n[:2] == ["prop", "lod"]), None)
                shapes.append({"name": shape[1], "lod": lod, "indices": list(range(start, len(parts))), "skeleton": bones})
                # Some blend shapes have a skeleton between two mesh nodes.
                if bones:
                    nodes = [child[1] for child in shape[2] if child[0] == "obj"]
                    if nodes[-1] != "skeleton":
                        shapes[-1]["skeleton_after"] = nodes.index("skeleton")
    if not parts:
        raise ValueError(f"No submeshes found in {in_mesh}")
    write_glb(out_glb, parts, locators=locators, part_metadata=part_metadata, shapes=shapes, pdx_header=header)
    return {"submeshes": len(parts), "bones": sum(len(s["skeleton"]) for s in shapes), "locators": len(locators)}


def _restore_pdx_fields(submesh: list, pdx: dict, bounds_pad: float) -> None:
    """Use the original bounds only when the vertex positions are untouched."""
    fields = {f[1]: f for f in submesh[2]}
    positions = fields["p"][3]
    same_positions = pdx.get("position_crc32") == zlib.crc32(
        struct.pack(f"<{len(positions)}f", *positions)
    )
    use_original_bounds = same_positions and not bounds_pad
    if use_original_bounds:
        if "boundingsphere" in pdx:
            fields["boundingsphere"][3] = pdx["boundingsphere"]
        for field in fields["aabb"][2]:
            if field[1] in pdx.get("aabb", {}):
                field[3] = pdx["aabb"][field[1]]
    if "sfs" in fields and pdx.get("integer_sfs"):
        fields["sfs"][2] = "i"
    # Older files store the box directly on the mesh instead of under aabb.
    # Refresh all representations from the new vertices after a geometry edit.
    bounds = {child[1]: child[3] for child in fields["aabb"][2]}
    legacy = {"boundmin": "min", "boundmax": "max", "min": "min", "max": "max"}
    for key, axis in legacy.items():
        if key in pdx:
            values = pdx[key] if use_original_bounds else bounds[axis]
            submesh[2].append(["prop", key, "f", values])
    optional = {"n", "ta", "u0", "u1"}
    if use_original_bounds or any(a in pdx and b in pdx for a, b in (("boundmin", "boundmax"), ("min", "max"))):
        optional.add("boundingsphere")
    absent = optional.intersection(pdx.get("absent", []))
    order = pdx.get("field_order")
    if isinstance(order, list) and "aabb" not in order:
        absent.add("aabb")
    submesh[2] = [f for f in submesh[2] if f[1] not in absent]
    # Cloth packers may insert UV1 after the bounds. Retain native ordering
    # for unchanged layouts, but let newly added channels use canonical order.
    if isinstance(order, list) and all(isinstance(key, str) for key in order):
        rank = {key: i for i, key in enumerate(order)}
        if len(order) == len(submesh[2]) and rank.keys() == {f[1] for f in submesh[2]}:
            submesh[2].sort(key=lambda f: rank[f[1]])
    # PDX properties following a nested object would belong to that object.
    submesh[2].sort(key=lambda f: f[0] == "obj")
    if "skin" in fields and "stride" in pdx:
        skin = {f[1]: f for f in fields["skin"][2]}
        stride = pdx["stride"]
        if not 1 <= pdx["bones"] <= stride <= 4:
            raise ValueError("Invalid PDX skin metadata")
        # Never overwrite weight edits or re-ordered vertices with old rows.
        if same_positions and "skin_rows" in pdx:
            ix, weights = skin["ix"][3], skin["w"][3]
            j_raw = struct.pack(f"<{len(ix)}H", *(max(0, j) for j in ix))
            w_raw = struct.pack(f"<{len(weights)}f", *weights)
            if zlib.crc32(w_raw, zlib.crc32(j_raw)) == pdx.get("skin_crc32"):
                for vi, joints, row in pdx["skin_rows"]:
                    if not 0 <= vi < len(ix) // 4 or len(joints) != stride or len(row) != stride:
                        raise ValueError("Invalid PDX skin row")
                    ix[vi * 4:vi * 4 + stride] = joints
                    weights[vi * 4:vi * 4 + stride] = row
        used = max((i % 4 + 1 for i, w in enumerate(skin["w"][3]) if w > 0.0), default=1)
        skin["bones"][3] = [max(used, pdx["bones"])]
        # If an editor added influences, retain them in the new four-slot skin.
        if used <= stride < 4:
            for k in ("ix", "w"):
                skin[k][3] = [v for i, v in enumerate(skin[k][3]) if i % 4 < stride]


def glb_to_pdxmesh(
    in_glb: Path, out_mesh: Path, shader: str | None = None, shape_name: str | None = None,
    bounds_pad: float = 0.0, *, override_shader: str | None = None,
) -> dict:
    """Use shader as fallback. override_shader replaces the effect in all submeshes."""
    data = read_glb(in_glb)
    submeshes = []
    vert_total = 0
    for part, metadata in zip(data["parts"], data["part_metadata"]):
        _nm, verts, uv0s, uv1s, normals, faces, ta4, sj, sw, sh = part
        pdx = metadata["pdx"]
        effect = override_shader if override_shader is not None else (sh if sh is not None else shader)
        # Native blend shapes can deliberately omit a material. Keep that
        # distinction unless the caller or artist explicitly supplies a shader.
        omit_material = effect is None and "material" not in pdx.get("field_order", ["material"])
        if effect is None:
            effect = "maliang_silk"
        submesh = build_pdxmesh_submesh(
            verts, uv0s, uv1s, normals, faces, effect, tangents4=ta4, bounds_pad=bounds_pad,
            skin_joints=sj, skin_weights=sw, material_props=_import_material(pdx.get("material", []), effect),
            uv2s=metadata["uv2"], sfs=pdx.get("sfs"),
        )
        if omit_material:
            submesh[2] = [f for f in submesh[2] if f[1] != "material"]
        if pdx:
            _restore_pdx_fields(submesh, pdx, bounds_pad)
        submeshes.append(submesh)
        vert_total += len(verts)
    groups = data["shapes"] or [{
        "name": f"{out_mesh.stem}Shape", "indices": range(len(submeshes)), "skeleton": data["skeleton"],
    }]
    if shape_name and len(groups) > 1:
        raise ValueError("--shape requires a single shape. Omit it to preserve the original LOD names.")
    shapes = [
        _pdx_shape(shape_name or group["name"], [submeshes[i] for i in group["indices"]],
                   group["skeleton"], group.get("lod"), group.get("skeleton_after"))
        for group in groups
    ]
    _write_pdx_shapes(out_mesh, shapes, data["locators"], data["pdx_header"])
    return {"submeshes": len(submeshes), "vertices": vert_total, "bones": sum(len(g["skeleton"]) for g in groups), "locators": len(data["locators"])}


# ---------------- Zero-Dependency PBR Texture Packer (properties.dds & RRxG normal.dds) ----------------

def _paeth(a: int, b: int, c: int) -> int:
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    return a if (pa <= pb and pa <= pc) else (b if pb <= pc else c)


def _read_png_rgba(raw: bytes) -> tuple[int, int, bytearray]:
    if raw[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("Invalid PNG header")
    pos = 8
    w = h = bd = ct = 0
    idat = bytearray()
    while pos + 8 <= len(raw):
        clen = struct.unpack_from(">I", raw, pos)[0]
        ctype = raw[pos + 4 : pos + 8]
        chunk = raw[pos + 8 : pos + 8 + clen]
        pos += 12 + clen
        if ctype == b"IHDR":
            w, h, bd, ct, _cm, _fm, il = struct.unpack(">IIBBBBB", chunk)
            if bd != 8 or il != 0 or ct not in (0, 2, 4, 6):
                raise ValueError(f"Unsupported PNG format (bitdepth={bd}, colortype={ct}, interlace={il})")
        elif ctype == b"IDAT":
            idat.extend(chunk)
        elif ctype == b"IEND":
            break
    bpp = {0: 1, 2: 3, 4: 2, 6: 4}[ct]
    stride = w * bpp
    dec = zlib.decompress(bytes(idat))
    out = bytearray(w * h * 4)
    prev = bytearray(stride)
    off = 0
    for y in range(h):
        ftype = dec[off]
        off += 1
        row = bytearray(dec[off : off + stride])
        off += stride
        if ftype == 1:
            for i in range(bpp, stride):
                row[i] = (row[i] + row[i - bpp]) & 0xFF
        elif ftype == 2:
            for i in range(stride):
                row[i] = (row[i] + prev[i]) & 0xFF
        elif ftype == 3:
            for i in range(stride):
                a = row[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + ((a + prev[i]) >> 1)) & 0xFF
        elif ftype == 4:
            for i in range(stride):
                a = row[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                row[i] = (row[i] + _paeth(a, b, c)) & 0xFF
        prev = row
        dst = y * w * 4
        if ct == 6:
            out[dst : dst + w * 4] = row
        elif ct == 2:
            for x in range(w):
                out[dst + x * 4 : dst + x * 4 + 4] = bytes((row[x * 3], row[x * 3 + 1], row[x * 3 + 2], 255))
        elif ct == 4:
            for x in range(w):
                v = row[x * 2]
                out[dst + x * 4 : dst + x * 4 + 4] = bytes((v, v, v, row[x * 2 + 1]))
        else:
            for x in range(w):
                v = row[x]
                out[dst + x * 4 : dst + x * 4 + 4] = bytes((v, v, v, 255))
    return w, h, out


def load_image_rgba(path: Path) -> tuple[int, int, bytearray]:
    """Load PNG / uncompressed TGA / uncompressed BGRA8 DDS (or any Pillow format if installed) as RGBA8."""
    raw = path.read_bytes()
    if raw[:8] == b"\x89PNG\r\n\x1a\n":
        return _read_png_rgba(raw)
    if raw[:4] == b"DDS ":
        h, w = struct.unpack_from("<II", raw, 12)
        bpp = struct.unpack_from("<I", raw, 88)[0]
        rmask = struct.unpack_from("<I", raw, 92)[0]
        if bpp == 32:
            pix = raw[128 : 128 + w * h * 4]
            out = bytearray(w * h * 4)
            if rmask == 0x00FF0000:  # BGRA -> RGBA
                for i in range(0, w * h * 4, 4):
                    out[i], out[i + 1], out[i + 2], out[i + 3] = pix[i + 2], pix[i + 1], pix[i], pix[i + 3]
            else:
                out[:] = pix
            return w, h, out
    if path.suffix.lower() == ".tga" and len(raw) >= 18 and raw[2] in (2, 3):
        id_len, _cmap, itype = raw[0], raw[1], raw[2]
        w, h, depth, desc = struct.unpack_from("<HHBB", raw, 12)
        top_origin = bool(desc & 0x20)
        ch = depth // 8
        src = raw[18 + id_len :]
        out = bytearray(w * h * 4)
        for y in range(h):
            sy = y if top_origin else (h - 1 - y)
            for x in range(w):
                si = (sy * w + x) * ch
                di = (y * w + x) * 4
                if itype == 3:
                    v = src[si]
                    out[di : di + 4] = bytes((v, v, v, 255))
                elif ch == 3:
                    out[di : di + 4] = bytes((src[si + 2], src[si + 1], src[si], 255))
                else:
                    out[di : di + 4] = bytes((src[si + 2], src[si + 1], src[si], src[si + 3]))
        return w, h, out
    try:
        from PIL import Image  # type: ignore

        im = Image.open(path).convert("RGBA")
        return im.width, im.height, bytearray(im.tobytes())
    except ImportError as exc:
        raise ValueError(f"Unsupported image format {path.name} (built-in reader supports PNG, uncompressed TGA, BGRA8 DDS; install Pillow for others)") from exc


def _resize_rgba_nn(w: int, h: int, buf: bytearray, tw: int, th: int) -> bytearray:
    if w == tw and h == th:
        return buf
    out = bytearray(tw * th * 4)
    for y in range(th):
        sy = min(h - 1, (y * h) // th)
        for x in range(tw):
            sx = min(w - 1, (x * w) // tw)
            si = (sy * w + sx) * 4
            di = (y * tw + x) * 4
            out[di : di + 4] = buf[si : si + 4]
    return out


def _downsample_rgba_2x(w: int, h: int, buf: bytearray) -> tuple[int, int, bytearray]:
    nw, nh = max(1, w // 2), max(1, h // 2)
    out = bytearray(nw * nh * 4)
    for y in range(nh):
        y0, y1 = min(h - 1, y * 2), min(h - 1, y * 2 + 1)
        for x in range(nw):
            x0, x1 = min(w - 1, x * 2), min(w - 1, x * 2 + 1)
            i00, i10, i01, i11 = (y0 * w + x0) * 4, (y0 * w + x1) * 4, (y1 * w + x0) * 4, (y1 * w + x1) * 4
            di = (y * nw + x) * 4
            for c in range(4):
                out[di + c] = (buf[i00 + c] + buf[i10 + c] + buf[i01 + c] + buf[i11 + c] + 2) >> 2
    return nw, nh, out


def write_bgra8_dds(out_path: Path, w: int, h: int, rgba: bytearray, mipmaps: bool = True, bc7: bool = False) -> tuple[int, int, int]:
    """Write an uncompressed A8R8G8B8 DDS (with optional full mipmap chain, and optional texconv BC7 pass)."""
    mips: list[tuple[int, int, bytearray]] = [(w, h, rgba)]
    if mipmaps:
        cw, ch, cb = w, h, rgba
        while cw > 1 or ch > 1:
            cw, ch, cb = _downsample_rgba_2x(cw, ch, cb)
            mips.append((cw, ch, cb))
    flags = 0x1 | 0x2 | 0x4 | 0x8 | 0x1000 | 0x20000
    caps = 0x1000 | (0x400008 if len(mips) > 1 else 0)
    header = struct.pack(
        "<4s7I44s8I5I",
        b"DDS ", 124, flags, h, w, w * 4, 0, len(mips), b"\x00" * 44,
        32, 0x41, 0, 32, 0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000,
        caps, 0, 0, 0, 0,
    )
    payload = bytearray()
    for mw, mh, mb in mips:
        bgra = bytearray(mw * mh * 4)
        for i in range(0, mw * mh * 4, 4):
            bgra[i], bgra[i + 1], bgra[i + 2], bgra[i + 3] = mb[i + 2], mb[i + 1], mb[i], mb[i + 3]
        payload.extend(bgra)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(header + bytes(payload))
    if bc7:
        tc = shutil.which("texconv")
        if tc:
            subprocess.run([tc, "-y", "-f", "BC7_UNORM", "-m", "0" if mipmaps else "1", "-o", str(out_path.parent), str(out_path)], check=False, capture_output=True)
    return w, h, len(mips)


def pack_pbr_textures(
    out_properties: Path | None = None,
    out_normal: Path | None = None,
    ao_path: Path | None = None,
    spec_path: Path | None = None,
    metal_path: Path | None = None,
    rough_path: Path | None = None,
    normal_path: Path | None = None,
    directx_normal: bool = False,
    mipmaps: bool = True,
    bc7: bool = False,
) -> dict:
    """Pack PBR maps into Paradox properties.dds (R=AO, G=Spec, B=Metal, A=Rough) and/or RRxG normal.dds."""
    res: dict = {}
    if out_properties is not None:
        loaded = {}
        w = h = 0
        for key, p in (("ao", ao_path), ("spec", spec_path), ("metal", metal_path), ("rough", rough_path)):
            if p is not None:
                iw, ih, buf = load_image_rgba(p)
                loaded[key] = (iw, ih, buf)
                if w == 0:
                    w, h = iw, ih
        if w == 0:
            w = h = 4
        defaults = {"ao": 255, "spec": 128, "metal": 0, "rough": 153}
        ch_bufs = {k: _resize_rgba_nn(*loaded[k], w, h) if k in loaded else None for k in defaults}
        rgba = bytearray(w * h * 4)
        for i in range(w * h):
            o = i * 4
            rgba[o] = ch_bufs["ao"][o] if ch_bufs["ao"] is not None else defaults["ao"]
            rgba[o + 1] = ch_bufs["spec"][o] if ch_bufs["spec"] is not None else defaults["spec"]
            rgba[o + 2] = ch_bufs["metal"][o] if ch_bufs["metal"] is not None else defaults["metal"]
            rgba[o + 3] = ch_bufs["rough"][o] if ch_bufs["rough"] is not None else defaults["rough"]
        pw, ph, pm = write_bgra8_dds(out_properties, w, h, rgba, mipmaps=mipmaps, bc7=bc7)
        res["properties"] = (pw, ph, pm)

    if out_normal is not None:
        if normal_path is None:
            raise ValueError("--normal is required when --out-normal is specified")
        nw, nh, nbuf = load_image_rgba(normal_path)
        rrxg = bytearray(nw * nh * 4)
        for i in range(0, nw * nh * 4, 4):
            nx, ny, nz = nbuf[i], nbuf[i + 1], nbuf[i + 2]
            if directx_normal:
                ny = 255 - ny
            rrxg[i] = nx      # R = Nx
            rrxg[i + 1] = nx  # G = Nx (UnpackRRxGNormal reads .g for X)
            rrxg[i + 2] = nz  # B = Nz
            rrxg[i + 3] = ny  # A = Ny_gl (UnpackRRxGNormal reads .a and negates Y)
        ow, oh, om = write_bgra8_dds(out_normal, nw, nh, rrxg, mipmaps=mipmaps, bc7=bc7)
        res["normal"] = (ow, oh, om)
    return res


# ---------------- OBJ + Sidecar Writer ----------------

def write_obj_and_meta(
    out_obj: Path,
    verts: list[tuple[float, float, float]],
    uv0s: list[tuple[float, float]],
    uv1s: list[tuple[float, float]],
    normals: list[tuple[float, float, float]],
    faces: list[tuple[int, ...]],
    tangents4: list[tuple[float, float, float, float]] | None = None,
    meta_extra: dict | None = None,
) -> None:
    out_obj.parent.mkdir(parents=True, exist_ok=True)
    lines = ["# MaLiang Shader v1.0 packed mesh (UV1/Tangent sidecar in .mlmeta.json)"]
    for x, y, z in verts:
        lines.append(f"v {x:.6f} {y:.6f} {z:.6f}")
    for u, v in uv0s:
        lines.append(f"vt {u:.6f} {v:.6f}")
    for nx, ny, nz in normals:
        lines.append(f"vn {nx:.6f} {ny:.6f} {nz:.6f}")
    for f in faces:
        lines.append("f " + " ".join(f"{idx}/{idx}/{idx}" for idx in f))
    out_obj.write_text("\n".join(lines) + "\n", encoding="utf-8")
    meta = {
        "format": "maliang_vertex_pack_v1",
        "vertex_count": len(verts),
        "face_count": len(faces),
        "uv1": [[round(u, 6), round(v, 6)] for u, v in uv1s],
    }
    if tangents4 is not None:
        meta["tangent"] = [[round(x, 6), round(y, 6), round(z, 6), round(w, 2)] for x, y, z, w in tangents4]
    if meta_extra:
        meta.update(meta_extra)
    out_obj.with_suffix(".mlmeta.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")


# ---------------- Procedural Builders ----------------

def generate_billboard_cloud(
    count: int = 64,
    radius_cm: float = 38.0,
    y_min: float = 70.0,
    y_max: float = 165.0,
    half_size_cm: float = 3.2,
    layers: int = 1,
    seed: int = 42,
) -> tuple[list, list, list, list, list]:
    rng = random.Random(seed)
    verts, uv0s, uv1s, norms, faces = [], [], [], [], []
    for i in range(count):
        ang = rng.uniform(0.0, 2.0 * math.pi)
        rad = radius_cm * (0.45 + 0.55 * math.sqrt(rng.random()))
        cx = math.cos(ang) * rad
        cy = rng.uniform(y_min, y_max)
        cz = math.sin(ang) * rad
        layer = i % max(1, layers)
        phase = (i / max(1, count)) * 0.98
        base_u1 = float(layer) + phase
        base_v1 = half_size_cm * rng.uniform(0.75, 1.30)
        bi = len(verts) + 1
        for (kx, ky), (u0, v0) in zip(QUAD_CORNERS, QUAD_UV0):
            verts.append((cx + kx * 0.08, cy + ky * 0.08, cz))
            uv0s.append((u0, v0))
            uv1s.append((base_u1 + kx * 0.0004, base_v1 + ky * 0.0004))
            norms.append((kx * INV_SQRT2, ky * INV_SQRT2, 0.0))
        faces.append((bi, bi + 1, bi + 2))
        faces.append((bi, bi + 2, bi + 3))
    return verts, uv0s, uv1s, norms, faces


def generate_plexus_anchors(count: int = 28, radius_cm: float = 42.0, y_min: float = 85.0, y_max: float = 175.0, seed: int = 7) -> list[tuple[float, float, float]]:
    rng = random.Random(seed)
    pts = []
    for i in range(count):
        t = (i + 0.5) / count
        ang = i * 2.39996323
        r = radius_cm * (0.55 + 0.45 * math.sqrt(rng.random()))
        pts.append((math.cos(ang) * r, y_min + (y_max - y_min) * t, math.sin(ang) * r))
    return pts


def build_plexus_meshes(
    anchors: list[tuple[float, float, float]],
    max_edge_dist: float = 48.0,
    max_neighbors: int = 4,
    node_size_cm: float = 2.6,
    seed: int = 7,
) -> dict[str, tuple]:
    rng = random.Random(seed)
    n = len(anchors)
    nv, nu0, nu1, nn, nf = [], [], [], [], []
    for i, (cx, cy, cz) in enumerate(anchors):
        base_u1 = (i / max(1, n)) * 0.98
        base_v1 = node_size_cm * rng.uniform(0.85, 1.25)
        bi = len(nv) + 1
        for (kx, ky), (u0, v0) in zip(QUAD_CORNERS, QUAD_UV0):
            nv.append((cx + kx * 0.08, cy + ky * 0.08, cz))
            nu0.append((u0, v0))
            nu1.append((base_u1 + kx * 0.0004, base_v1 + ky * 0.0004))
            nn.append((kx * INV_SQRT2, ky * INV_SQRT2, 0.0))
        nf.append((bi, bi + 1, bi + 2))
        nf.append((bi, bi + 2, bi + 3))

    adj: dict[int, set[int]] = {i: set() for i in range(n)}
    edge_pairs: list[tuple[int, int, float]] = []
    seen_edges: set[tuple[int, int]] = set()
    for i in range(n):
        dists = sorted((vec_len(vec_sub(anchors[j], anchors[i])), j) for j in range(n) if j != i)
        for d, j in [x for x in dists if 1e-4 < x[0] <= max_edge_dist][:max_neighbors]:
            pair = (min(i, j), max(i, j))
            if pair not in seen_edges:
                seen_edges.add(pair)
                edge_pairs.append((pair[0], pair[1], d))
                adj[pair[0]].add(pair[1])
                adj[pair[1]].add(pair[0])

    ev, eu0, eu1, en, ef = [], [], [], [], []
    for ei, (ia, ib, dist) in enumerate(edge_pairs):
        pa, pb = anchors[ia], anchors[ib]
        d_ab = vec_norm(vec_sub(pb, pa))
        edge_seed = (ei / max(1, len(edge_pairs))) * 0.98
        bi = len(ev) + 1
        for u_end, v_side in ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)):
            ev.append(pa)
            eu0.append((u_end, v_side))
            eu1.append((dist, edge_seed))
            en.append(d_ab)
        ef.append((bi, bi + 1, bi + 2))
        ef.append((bi, bi + 2, bi + 3))

    fv, fu0, fu1, fn, ft, ff = [], [], [], [], [], []
    seen_tris: set[tuple[int, int, int]] = set()
    for ia in range(n):
        for ib in adj[ia]:
            if ib <= ia:
                continue
            for ic in adj[ia].intersection(adj[ib]):
                if ic <= ib:
                    continue
                tri = (ia, ib, ic)
                if tri in seen_tris:
                    continue
                seen_tris.add(tri)
                pts = (anchors[ia], anchors[ib], anchors[ic])
                barys = ((0.0, 0.0), (1.0, 0.0), (0.0, 1.0))
                bi = len(fv) + 1
                for k in range(3):
                    p0, p1, p2 = pts[k], pts[(k + 1) % 3], pts[(k + 2) % 3]
                    v1, v2 = vec_sub(p1, p0), vec_sub(p2, p0)
                    t2 = vec_norm(v2)
                    fv.append(p0)
                    fn.append(vec_norm(v1))
                    ft.append((t2[0], t2[1], t2[2], 1.0))
                    fu1.append((vec_len(v1), vec_len(v2)))
                    fu0.append(barys[k])
                ff.append((bi, bi + 1, bi + 2))

    return {
        "nodes": (nv, nu0, nu1, nn, nf, None),
        "edges": (ev, eu0, eu1, en, ef, None),
        "facets": (fv, fu0, fu1, fn, ff, ft),
    }


def load_obj_geometry(in_obj: Path) -> tuple[list, list, list, list]:
    raw_v, raw_vt, raw_vn, faces_raw = [], [], [], []
    for line in in_obj.read_text(encoding="utf-8", errors="replace").splitlines():
        parts = line.strip().split()
        if not parts or parts[0].startswith("#"):
            continue
        if parts[0] == "v":
            raw_v.append((float(parts[1]), float(parts[2]), float(parts[3])))
        elif parts[0] == "vt":
            raw_vt.append((float(parts[1]), float(parts[2])))
        elif parts[0] == "vn":
            raw_vn.append((float(parts[1]), float(parts[2]), float(parts[3])))
        elif parts[0] == "f":
            toks = []
            for tok in parts[1:]:
                sp = tok.split("/")
                vi_raw = int(sp[0])
                vi = (len(raw_v) + vi_raw) if vi_raw < 0 else (vi_raw - 1)
                if len(sp) > 1 and sp[1]:
                    ti_raw = int(sp[1])
                    ti = (len(raw_vt) + ti_raw) if ti_raw < 0 else (ti_raw - 1)
                else:
                    ti = -1
                if len(sp) > 2 and sp[2]:
                    ni_raw = int(sp[2])
                    ni = (len(raw_vn) + ni_raw) if ni_raw < 0 else (ni_raw - 1)
                else:
                    ni = -1
                toks.append((vi, ti, ni))
            for k in range(1, len(toks) - 1):
                faces_raw.append((toks[0], toks[k], toks[k + 1]))
    if not raw_v:
        raise SystemExit(f"Error: no vertices found in {in_obj}")
    return raw_v, raw_vt, raw_vn, faces_raw


def generate_volume_proxy(
    center: tuple[float, float, float] = (0.0, -54.0, 48.0),
    radii: tuple[float, float, float] = (88.0, 96.0, 30.0),
    pad: float = 1.05,
    lon: int = 20,
    lat: int = 12,
) -> tuple[list, list, list, list, list]:
    cx, cy, cz = center
    rx, ry, rz = radii[0] * pad, radii[1] * pad, radii[2] * pad
    lon, lat = max(lon, 8), max(lat, 6)
    verts: list[tuple[float, float, float]] = []
    uv0s: list[tuple[float, float]] = []
    uv1s: list[tuple[float, float]] = []
    normals: list[tuple[float, float, float]] = []
    faces: list[tuple[int, int, int]] = []
    for j in range(lat + 1):
        v_f = j / lat
        phi = v_f * math.pi
        sp, cp = math.sin(phi), math.cos(phi)
        for i in range(lon + 1):
            u_f = i / lon
            th = u_f * 2.0 * math.pi
            st, ct = math.sin(th), math.cos(th)
            qx, qy, qz = sp * ct, cp, sp * st
            verts.append((cx + rx * qx, cy + ry * qy, cz + rz * qz))
            normals.append(vec_norm((qx / max(rx, 1e-4), qy / max(ry, 1e-4), qz / max(rz, 1e-4))))
            uv0s.append((u_f, v_f))
            uv1s.append((0.0, 1.0))
    stride = lon + 1
    for j in range(lat):
        for i in range(lon):
            a = j * stride + i + 1
            b = (j + 1) * stride + i + 1
            c = (j + 1) * stride + (i + 1) + 1
            d = j * stride + (i + 1) + 1
            if j < lat - 1:
                faces.append((a, c, b))
            if j > 0:
                faces.append((a, d, c))
    return verts, uv0s, uv1s, normals, faces


def pack_cloth_from_obj(in_obj: Path, out_path: Path, mode_id: int = 2, phase_seed: float = 0.25, embed_anti_weld: bool = True, shader: str = "maliang_silk_dyn") -> dict:
    raw_v, raw_vt, raw_vn, faces_raw = load_obj_geometry(in_obj)
    ys = [p[1] for p in raw_v]
    y_min, y_max = min(ys), max(ys)
    span = max(y_max - y_min, 1e-5)
    verts, uv0s, uv1s, norms, faces = [], [], [], [], []
    vert_map: dict[tuple[int, int, int], int] = {}
    for tri in faces_raw:
        f_idx = []
        for key in tri:
            if key not in vert_map:
                vi, ti, ni = key
                p = raw_v[vi]
                u0, v0 = raw_vt[ti] if 0 <= ti < len(raw_vt) else (0.5, 0.5)
                n = raw_vn[ni] if 0 <= ni < len(raw_vn) else (0.0, 1.0, 0.0)
                arc_s = max(0.0, min(1.0, (y_max - p[1]) / span))
                u1 = float(mode_id) + arc_s * 0.98
                v1 = max(0.0, min(1.0, phase_seed))
                if embed_anti_weld:
                    u1 += (u0 - 0.5) * 0.02
                    v1 += (v0 - 0.5) * 0.02
                verts.append(p)
                uv0s.append((u0, v0))
                uv1s.append((u1, v1))
                norms.append(n)
                vert_map[key] = len(verts)
            f_idx.append(vert_map[key])
        faces.append(tuple(f_idx))
    ta4 = compute_uv_tangents(verts, uv0s, norms, faces)
    ext = out_path.suffix.lower()
    if ext == ".mesh":
        sub = build_pdxmesh_submesh(verts, uv0s, uv1s, norms, faces, shader, tangents4=ta4, bounds_pad=24.0)
        write_pdxmesh(out_path, f"{out_path.stem}Shape", [sub])
    elif ext == ".glb":
        write_glb(out_path, [(out_path.stem, verts, uv0s, uv1s, norms, faces, ta4)])
    else:
        write_obj_and_meta(out_path, verts, uv0s, uv1s, norms, faces, tangents4=ta4, meta_extra={"cloth_mode": mode_id, "uv1_embed": embed_anti_weld})
    return {"vertices": len(verts), "faces": len(faces), "mode": mode_id}


def run_self_test() -> int:
    # 1) Billboard MaliangDecodeQuad exact round-trip check
    v, u0, u1, n, f = generate_billboard_cloud(count=12, half_size_cm=4.0, layers=3, seed=1)
    assert len(v) == 48 and len(f) == 24
    for q in range(12):
        centers, bases = [], []
        for c in range(4):
            idx = q * 4 + c
            kx, ky = n[idx][0] * math.sqrt(2.0), n[idx][1] * math.sqrt(2.0)
            centers.append((v[idx][0] - kx * 0.08, v[idx][1] - ky * 0.08, v[idx][2]))
            bases.append((u1[idx][0] - kx * 0.0004, u1[idx][1] - ky * 0.0004))
        for c in range(1, 4):
            assert vec_len(vec_sub(centers[c], centers[0])) < 1e-6
            assert abs(bases[c][0] - bases[0][0]) < 1e-6 and abs(bases[c][1] - bases[0][1]) < 1e-6

    # 2) Plexus edge & facet reconstruction check
    anchors = generate_plexus_anchors(count=20, radius_cm=42.0)
    px = build_plexus_meshes(anchors, max_edge_dist=55.0, max_neighbors=5)
    ev, eu0, eu1, en, ef, _ = px["edges"]
    fv, fu0, fu1, fn, ff, ft = px["facets"]
    assert len(ev) > 0 and len(fv) > 0
    for i in range(0, len(ev), 4):
        pa, d, dir_ab = ev[i], eu1[i][0], en[i]
        pb_rec = (pa[0] + dir_ab[0] * d, pa[1] + dir_ab[1] * d, pa[2] + dir_ab[2] * d)
        assert min(vec_len(vec_sub(pb_rec, a)) for a in anchors) < 1e-5
    for i in range(0, len(fv), 3):
        p0, p1, p2 = fv[i], fv[i + 1], fv[i + 2]
        assert fu0[i] == (0.0, 0.0) and fu0[i + 1] == (1.0, 0.0) and fu0[i + 2] == (0.0, 1.0)
        rec_p1 = (p0[0] + fn[i][0] * fu1[i][0], p0[1] + fn[i][1] * fu1[i][0], p0[2] + fn[i][2] * fu1[i][0])
        rec_p2 = (p0[0] + ft[i][0] * fu1[i][1], p0[1] + ft[i][1] * fu1[i][1], p0[2] + ft[i][2] * fu1[i][1])
        assert vec_len(vec_sub(rec_p1, p1)) < 1e-5 and vec_len(vec_sub(rec_p2, p2)) < 1e-5

    # 3) Binary Paradox .mesh round-trip + in-place cloth UV1_EMBED injection + glTF 2.0 .glb check
    with tempfile.TemporaryDirectory() as td:
        tp = Path(td)
        m_path = tp / "test_plexus.mesh"
        subs = [
            build_pdxmesh_submesh(*px["nodes"][:5], "maliang_vfx_plexus_astral_nodes", px["nodes"][5]),
            build_pdxmesh_submesh(*px["edges"][:5], "maliang_vfx_plexus_astral_edges", px["edges"][5]),
            build_pdxmesh_submesh(*px["facets"][:5], "maliang_vfx_plexus_astral_facets", px["facets"][5]),
        ]
        write_pdxmesh(m_path, "TestPlexusShape", subs)
        raw = m_path.read_bytes()
        assert serialize_pdxmesh(parse_pdxmesh(raw)) == raw, "PDXMesh binary round-trip mismatch"
        out_cloth = tp / "test_cloth.mesh"
        info = pack_cloth_pdxmesh(m_path, out_cloth, mode_id=2, phase_seed=0.4, shader_override="maliang_silk_dyn")
        assert info["submeshes"] == 3 and out_cloth.exists()
        assert b"maliang_silk_dyn\x00" in out_cloth.read_bytes()

        glb_path = tp / "test_plexus.glb"
        write_glb(glb_path, [("nodes", *px["nodes"]), ("edges", *px["edges"]), ("facets", *px["facets"])])
        gb = glb_path.read_bytes()
        magic, ver, tot = struct.unpack_from("<4sII", gb, 0)
        assert magic == b"glTF" and ver == 2 and tot == len(gb)
        jlen, jtype = struct.unpack_from("<I4s", gb, 12)
        assert jtype == b"JSON"
        doc = json.loads(gb[20 : 20 + jlen].decode("utf-8"))
        assert len(doc["meshes"][0]["primitives"]) == 3
        attrs = doc["meshes"][0]["primitives"][2]["attributes"]
        for req in ("POSITION", "NORMAL", "TANGENT", "TEXCOORD_0", "TEXCOORD_1"):
            assert req in attrs, f"Missing glTF attribute {req}"

        # 4) Volume proxy + negative-index welded OBJ + skinned mesh preservation check
        vv, vu0, vu1, vn, vf = generate_volume_proxy()
        vp = tp / "vol.mesh"
        write_pdxmesh(vp, "VolShape", [build_pdxmesh_submesh(vv, vu0, vu1, vn, vf, "maliang_vfx_volumetric_cloud")])
        assert serialize_pdxmesh(parse_pdxmesh(vp.read_bytes())) == vp.read_bytes()

        neg_obj = tp / "quad.obj"
        neg_obj.write_text("v 0 0 0\nv 1 0 0\nv 1 1 0\nv 0 1 0\nvt 0 0\nvt 1 0\nvt 1 1\nvt 0 1\nf -4/-4 -3/-3 -2/-2 -1/-1\n", encoding="utf-8")
        cinfo = pack_cloth_from_obj(neg_obj, tp / "quad.mesh")
        assert cinfo["vertices"] == 4 and cinfo["faces"] == 2, f"Expected welded 4 verts, got {cinfo}"

        # 5) Bidirectional skinned .mesh -> .glb -> .mesh round-trip (preserving UV1, skin weights, skeleton & locators)
        sk_bones = [
            {"name": "root", "ix": 0, "pa": None, "tx": [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]},
            {"name": "spine", "ix": 1, "pa": 0, "tx": [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -10.0, 0]},
        ]
        sk_locs = [{"name": "crown_anchor", "p": (0.0, 165.0, 2.0), "q": (0.0, 0.0, 0.0, 1.0), "pa": "spine"}]
        sv = [(0.0, 0.0, 0.0), (1.0, 0.0, 0.0), (0.0, 1.0, 0.0)]
        su0 = [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0)]
        su1 = [(2.15, 0.42), (2.45, 0.42), (2.85, 0.42)]
        sn = [(0.0, 0.0, 1.0)] * 3
        sf = [(1, 2, 3)]
        sj = [(0, 1, 0, 0), (1, 0, 0, 0), (1, 0, 0, 0)]
        sw = [(0.6, 0.4, 0.0, 0.0), (1.0, 0.0, 0.0, 0.0), (1.0, 0.0, 0.0, 0.0)]
        sk_mesh = tp / "skinned_in.mesh"
        write_pdxmesh(sk_mesh, "SkinnedShape", [build_pdxmesh_submesh(sv, su0, su1, sn, sf, "maliang_silk_dyn", skin_joints=sj, skin_weights=sw)], skeleton_bones=sk_bones, locators=sk_locs)
        sk_glb = tp / "skinned_rt.glb"
        ex_info = pdxmesh_to_glb(sk_mesh, sk_glb)
        assert ex_info == {"submeshes": 1, "bones": 2, "locators": 1}, f"Bad export info {ex_info}"
        sk_mesh2 = tp / "skinned_out.mesh"
        im_info = glb_to_pdxmesh(sk_glb, sk_mesh2)
        assert im_info["bones"] == 2 and im_info["locators"] == 1 and im_info["vertices"] == 3, f"Bad import info {im_info}"
        rt_data = read_glb(sk_glb)
        assert abs(rt_data["parts"][0][3][1][0] - 2.45) < 1e-5, "UV1 drifted across .mesh -> .glb"
        assert abs(rt_data["skeleton"][1]["tx"][10] - (-10.0)) < 1e-4, "Bone IBM drifted across .mesh -> .glb"

        # 6) PBR pack-tex round-trip (PNG -> properties.dds + RRxG normal.dds)
        def _write_min_png(path: Path, rgba_px: bytes, w: int = 4, h: int = 4) -> None:
            def _chk(ct: bytes, payload: bytes) -> bytes:
                return struct.pack(">I", len(payload)) + ct + payload + struct.pack(">I", zlib.crc32(ct + payload) & 0xFFFFFFFF)
            rows = b"".join(b"\x00" + rgba_px[y * w * 4 : (y + 1) * w * 4] for y in range(h))
            ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
            path.write_bytes(b"\x89PNG\r\n\x1a\n" + _chk(b"IHDR", ihdr) + _chk(b"IDAT", zlib.compress(rows)) + _chk(b"IEND", b""))

        r_png = tp / "rough.png"
        m_png = tp / "metal.png"
        n_png = tp / "norm.png"
        _write_min_png(r_png, bytes((200, 200, 200, 255)) * 16)
        _write_min_png(m_png, bytes((240, 240, 240, 255)) * 16)
        _write_min_png(n_png, bytes((180, 90, 245, 255)) * 16)
        p_dds = tp / "test_properties.dds"
        n_dds = tp / "test_normal.dds"
        tinfo = pack_pbr_textures(p_dds, n_dds, metal_path=m_png, rough_path=r_png, normal_path=n_png)
        assert tinfo["properties"] == (4, 4, 3) and tinfo["normal"] == (4, 4, 3)
        pw, ph, pbuf = load_image_rgba(p_dds)
        assert (pw, ph) == (4, 4) and (pbuf[0], pbuf[1], pbuf[2], pbuf[3]) == (255, 128, 240, 200)
        nw, nh, nbuf = load_image_rgba(n_dds)
        assert (nw, nh) == (4, 4) and (nbuf[0], nbuf[1], nbuf[2], nbuf[3]) == (180, 180, 245, 90)

    print(f"MESH PACKER SELF-TEST PASS: billboard={len(v)}v, plexus_edges={len(ev)//4}, plexus_facets={len(fv)//3}, volume={len(vv)}v, pdxmesh<->glb+skin=OK, pack-tex=OK")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="MaLiang v1.0 universal vertex packer (.mesh / .glb / .obj).")
    ap.add_argument("--self-test", action="store_true", help="Run round-trip packing, .mesh, and .glb self-tests.")
    sub = ap.add_subparsers(dest="cmd")

    p_bb = sub.add_parser("billboard", help="Generate GPU micro-quad particle cloud (.mesh / .glb / .obj)")
    p_bb.add_argument("-o", "--out", required=True, help="Output file (.mesh, .glb, or .obj)")
    p_bb.add_argument("--count", type=int, default=64)
    p_bb.add_argument("--radius", type=float, default=38.0)
    p_bb.add_argument("--y-min", type=float, default=70.0)
    p_bb.add_argument("--y-max", type=float, default=165.0)
    p_bb.add_argument("--size", type=float, default=3.2)
    p_bb.add_argument("--layers", type=int, default=1)
    p_bb.add_argument("--shader", default="maliang_vfx_particles_calm", help="Shader name for .mesh output")
    p_bb.add_argument("--seed", type=int, default=42)

    p_px = sub.add_parser("plexus", help="Generate 3D Plexus 3-pass web (.mesh / .glb / .obj prefix)")
    p_px.add_argument("-o", "--out", required=True, help="Output .mesh, .glb, or .obj prefix")
    p_px.add_argument("--count", type=int, default=28)
    p_px.add_argument("--radius", type=float, default=42.0)
    p_px.add_argument("--max-dist", type=float, default=48.0)
    p_px.add_argument("--max-neighbors", type=int, default=4)
    p_px.add_argument("--style", default="astral", choices=("astral", "head", "prism", "bounce"))
    p_px.add_argument("--seed", type=int, default=7)

    p_cl = sub.add_parser("cloth", help="Pack MALIANG_CLOTH_DYN + UV1_EMBED onto existing .mesh or .obj")
    p_cl.add_argument("input_file", help="Input .mesh (preserves skeleton & skin weights!) or .obj")
    p_cl.add_argument("-o", "--out", required=True, help="Output .mesh, .glb, or .obj")
    p_cl.add_argument("--mode", type=int, default=2, choices=range(6), help="0:chest 1:sleeve 2:hem 3:cloak 4:bead 5:pendant")
    p_cl.add_argument("--phase", type=float, default=0.25)
    p_cl.add_argument("--shader", help="Optional shader override inside .mesh material (e.g. maliang_silk_dyn)")
    p_cl.add_argument("--no-embed", action="store_true")

    p_vl = sub.add_parser("volume", help="Generate closed 3D volumetric cloud proxy shell (.mesh / .glb / .obj)")
    p_vl.add_argument("-o", "--out", required=True, help="Output file (.mesh, .glb, or .obj)")
    p_vl.add_argument("--center", default="0,-54,48", help="Ellipsoid center X,Y,Z (default portrait head-space 0,-54,48)")
    p_vl.add_argument("--radii", default="88,96,30", help="Ellipsoid half-axes RX,RY,RZ (default 88,96,30)")
    p_vl.add_argument("--pad", type=float, default=1.05, help="Facet enclosure padding multiplier (default 1.05)")
    p_vl.add_argument("--lon", type=int, default=20, help="Longitude segments (default 20)")
    p_vl.add_argument("--lat", type=int, default=12, help="Latitude segments (default 12)")
    p_vl.add_argument("--shader", default="maliang_vfx_volumetric_cloud", help="Shader name for .mesh output")
    p_vl.add_argument("--shape", help="Optional Paradox shape node name (default <stem>Shape)")

    p_ex = sub.add_parser("export-glb", help="Export Paradox .mesh -> glTF 2.0 .glb (preserves UV1, Tangents, Skinning & Locators)")
    p_ex.add_argument("input_mesh")
    p_ex.add_argument("-o", "--out", required=True, help="Output .glb path")

    p_im = sub.add_parser("import-glb", help="Import glTF 2.0 .glb -> Paradox .mesh (preserves UV1, Tangents, Skinning & Locators)")
    p_im.add_argument("input_glb")
    p_im.add_argument("-o", "--out", required=True, help="Output .mesh path")
    shader_options = p_im.add_mutually_exclusive_group()
    shader_options.add_argument("--shader", help="Fallback Effect for missing shaders (default maliang_silk for new meshes, preserve material-free blend shapes)")
    shader_options.add_argument("--override-shader", help="Replace every submesh Effect, keeping all texture paths")
    p_im.add_argument("--shape", help="Override the name of a single Paradox shape (default: preserve embedded name)")
    p_im.add_argument("--bounds-pad", type=float, default=0.0, help="Extra AABB/sphere padding in cm for displaced meshes")

    p_tx = sub.add_parser("pack-tex", help="Pack PBR maps into Paradox properties.dds & RRxG normal.dds (zero external deps)")
    p_tx.add_argument("--ao", help="AO / cavity mask image (PNG/TGA/DDS) -> properties R")
    p_tx.add_argument("--spec", help="Specular reflectance image -> properties G")
    p_tx.add_argument("--metal", help="Metalness image -> properties B")
    p_tx.add_argument("--rough", help="Roughness image -> properties A")
    p_tx.add_argument("--normal", help="Tangent-space normal map (OpenGL +Y by default) -> RRxG normal.dds")
    p_tx.add_argument("--out-properties", help="Output Paradox properties.dds path")
    p_tx.add_argument("--out-normal", help="Output Paradox RRxG normal.dds path")
    p_tx.add_argument("--directx-normal", action="store_true", help="Flip green channel for DirectX (-Y) normal inputs")
    p_tx.add_argument("--no-mipmaps", action="store_true", help="Write only top mip level")
    p_tx.add_argument("--bc7", action="store_true", help="Invoke texconv (if in PATH) for BC7 compression after writing DDS")

    p_in = sub.add_parser("inspect", help="Inspect submeshes, UV sets, skinning, and shaders of a Paradox .mesh")
    p_in.add_argument("mesh_file")

    args = ap.parse_args()
    if args.self_test:
        return run_self_test()
    if args.cmd == "inspect":
        return inspect_pdxmesh(Path(args.mesh_file))
    if args.cmd == "export-glb":
        info = pdxmesh_to_glb(Path(args.input_mesh), Path(args.out))
        print(f"Exported Paradox .mesh -> glTF 2.0 .glb ({info['submeshes']} submeshes, {info['bones']} bones, {info['locators']} locators) -> {args.out}")
        return 0
    if args.cmd == "import-glb":
        info = glb_to_pdxmesh(Path(args.input_glb), Path(args.out), shader=args.shader, shape_name=args.shape, bounds_pad=args.bounds_pad, override_shader=args.override_shader)
        print(f"Imported glTF 2.0 .glb -> Paradox .mesh ({info['submeshes']} submeshes, {info['vertices']} verts, {info['bones']} bones, {info['locators']} locators) -> {args.out}")
        return 0
    if args.cmd == "pack-tex":
        if not args.out_properties and not args.out_normal:
            raise SystemExit("Error: specify --out-properties and/or --out-normal.")
        info = pack_pbr_textures(
            out_properties=Path(args.out_properties) if args.out_properties else None,
            out_normal=Path(args.out_normal) if args.out_normal else None,
            ao_path=Path(args.ao) if args.ao else None,
            spec_path=Path(args.spec) if args.spec else None,
            metal_path=Path(args.metal) if args.metal else None,
            rough_path=Path(args.rough) if args.rough else None,
            normal_path=Path(args.normal) if args.normal else None,
            directx_normal=args.directx_normal,
            mipmaps=not args.no_mipmaps,
            bc7=args.bc7,
        )
        print(f"Packed Paradox PBR DDS textures: {info}")
        return 0
    if args.cmd == "billboard":
        out = Path(args.out)
        v, u0, u1, n, f = generate_billboard_cloud(args.count, args.radius, args.y_min, args.y_max, args.size, args.layers, args.seed)
        ext = out.suffix.lower()
        if ext == ".mesh":
            write_pdxmesh(out, f"{out.stem}Shape", [build_pdxmesh_submesh(v, u0, u1, n, f, args.shader, bounds_pad=48.0)])
        elif ext == ".glb":
            write_glb(out, [(out.stem, v, u0, u1, n, f, None)])
        else:
            write_obj_and_meta(out, v, u0, u1, n, f, meta_extra={"kind": "billboard", "particles": args.count})
        print(f"Wrote billboard cloud ({args.count} particles, {len(v)} verts) -> {out}")
        return 0
    if args.cmd == "plexus":
        anchors = generate_plexus_anchors(args.count, args.radius, seed=args.seed)
        px = build_plexus_meshes(anchors, max_edge_dist=args.max_dist, max_neighbors=args.max_neighbors, seed=args.seed)
        out = Path(args.out)
        ext = out.suffix.lower()
        if ext == ".mesh":
            subs = [
                build_pdxmesh_submesh(*px[part][:5], f"maliang_vfx_plexus_{args.style}_{part}", px[part][5], bounds_pad=48.0)
                for part in ("nodes", "edges", "facets")
                if px[part][0]
            ]
            write_pdxmesh(out, f"{out.stem}Shape", subs)
            print(f"Wrote 3-submesh Paradox Plexus .mesh ({len(subs)} submeshes) -> {out}")
        elif ext == ".glb":
            write_glb(out, [(part, *px[part]) for part in ("nodes", "edges", "facets") if px[part][0]])
            print(f"Wrote 3-primitive glTF 2.0 Plexus .glb -> {out}")
        else:
            stem = out.stem if ext == ".obj" else out.name
            for part in ("nodes", "edges", "facets"):
                v, u0, u1, n, f, t = px[part]
                out_p = out.parent / f"{stem}_{part}.obj"
                write_obj_and_meta(out_p, v, u0, u1, n, f, tangents4=t, meta_extra={"kind": f"plexus_{part}"})
                print(f"Wrote plexus_{part} ({len(v)} verts, {len(f)} tris) -> {out_p}")
        return 0
    if args.cmd == "volume":
        center = tuple(float(x) for x in args.center.split(","))
        radii = tuple(float(x) for x in args.radii.split(","))
        verts, uv0s, uv1s, normals, faces = generate_volume_proxy(center, radii, args.pad, args.lon, args.lat)
        out = Path(args.out)
        ext = out.suffix.lower()
        shape_nm = args.shape or f"{out.stem}Shape"
        if ext == ".mesh":
            write_pdxmesh(out, shape_nm, [build_pdxmesh_submesh(verts, uv0s, uv1s, normals, faces, args.shader)])
        elif ext == ".glb":
            write_glb(out, [(out.stem, verts, uv0s, uv1s, normals, faces, None)])
        else:
            write_obj_and_meta(out, verts, uv0s, uv1s, normals, faces, meta_extra={"kind": "volume_proxy", "center": list(center), "radii": [r * args.pad for r in radii]})
        print(f"Wrote 3D volumetric proxy shell ({len(verts)} verts, {len(faces)} tris, outward CCW) -> {out}")
        return 0
    if args.cmd == "cloth":
        inp, out = Path(args.input_file), Path(args.out)
        if inp.suffix.lower() == ".mesh":
            info = pack_cloth_pdxmesh(inp, out, args.mode, args.phase, not args.no_embed, args.shader)
            print(f"Patched Paradox .mesh cloth UV1 ({info['submeshes']} submeshes, {info['vertices']} verts, mode={info['mode']}) -> {out}")
        else:
            info = pack_cloth_from_obj(inp, out, args.mode, args.phase, not args.no_embed, args.shader or "maliang_silk_dyn")
            print(f"Packed cloth UV1 (mode={info['mode']}, {info['vertices']} verts, {info['faces']} faces) -> {out}")
        return 0
    ap.print_help()
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
