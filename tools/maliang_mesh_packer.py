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
  billboard : Generate GPU micro-quad particle clouds (.mesh / .glb / .obj)
  plexus    : Generate 3D Plexus 3-pass web: Nodes + Edges + Facets (.mesh / .glb / .obj)
  volume    : Generate closed 3D volumetric cloud proxy shell (.mesh / .glb / .obj)
  cloth     : Pack MALIANG_CLOTH_DYN + MALIANG_UV1_EMBED onto existing .mesh or .obj (preserves skinning!)
  inspect   : Inspect submeshes, UV channels, bone counts, and shaders of any Paradox .mesh
"""

from __future__ import annotations

import argparse
import json
import math
import random
import struct
import sys
import tempfile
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
) -> list:
    ta4 = tangents4 if tangents4 is not None else compute_uv_tangents(verts, uv0s, normals, faces_1based)
    p_flat = [c for v in verts for c in v]
    n_flat = [c for v in normals for c in v]
    ta_flat = [c for v in ta4 for c in v]
    u0_flat = [c for v in uv0s for c in v]
    u1_flat = [c for v in uv1s for c in v]
    tri_flat = [idx - 1 for tri in faces_1based for idx in tri]
    mn, mx, bs = compute_bounds(verts, pad=bounds_pad)
    return [
        "obj",
        "mesh",
        [
            ["prop", "p", "f", p_flat],
            ["prop", "n", "f", n_flat],
            ["prop", "ta", "f", ta_flat],
            ["prop", "u0", "f", u0_flat],
            ["prop", "u1", "f", u1_flat],
            ["prop", "tri", "i", tri_flat],
            ["prop", "boundingsphere", "f", list(bs)],
            ["obj", "aabb", [["prop", "min", "f", list(mn)], ["prop", "max", "f", list(mx)]]],
            ["obj", "material", [["prop", "shader", "s", [shader.encode("utf-8") + b"\x00"]]]],
        ],
    ]


def write_pdxmesh(out_path: Path, shape_name: str, submeshes: list[list]) -> None:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    tree = [
        ["prop", "pdxasset", "i", [1, 0]],
        ["obj", "object", [["obj", shape_name, submeshes]]],
        ["obj", "locator", []],
    ]
    out_path.write_bytes(serialize_pdxmesh(tree))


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


# ---------------- Standard glTF 2.0 (.glb) Writer ----------------

def write_glb(out_path: Path, parts: list[tuple[str, list, list, list, list, list, list | None]]) -> None:
    """Write a self-contained glTF 2.0 binary (.glb) preserving POSITION, NORMAL, TANGENT, TEXCOORD_0, TEXCOORD_1."""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bin_buf = bytearray()
    buffer_views = []
    accessors = []
    primitives = []

    def push_view(raw: bytes, target: int) -> int:
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)
        off = len(bin_buf)
        bin_buf.extend(raw)
        idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": off, "byteLength": len(raw), "target": target})
        return idx

    def push_acc(raw: bytes, target: int, comp_type: int, count: int, acc_type: str, mn=None, mx=None) -> int:
        bv = push_view(raw, target)
        acc: dict = {"bufferView": bv, "componentType": comp_type, "count": count, "type": acc_type}
        if mn is not None and mx is not None:
            acc["min"] = list(mn)
            acc["max"] = list(mx)
        idx = len(accessors)
        accessors.append(acc)
        return idx

    for _, verts, uv0s, uv1s, normals, faces_1based, tangents4 in parts:
        if not verts or not faces_1based:
            continue
        ta4 = tangents4 if tangents4 is not None else default_tangents(normals)
        mn, mx, _ = compute_bounds(verts)
        p_raw = struct.pack(f"<{len(verts) * 3}f", *(c for v in verts for c in v))
        n_raw = struct.pack(f"<{len(normals) * 3}f", *(c for v in normals for c in v))
        t_raw = struct.pack(f"<{len(ta4) * 4}f", *(c for v in ta4 for c in v))
        u0_raw = struct.pack(f"<{len(uv0s) * 2}f", *(c for v in uv0s for c in v))
        u1_raw = struct.pack(f"<{len(uv1s) * 2}f", *(c for v in uv1s for c in v))
        idx_flat = [i - 1 for tri in faces_1based for i in tri]
        i_raw = struct.pack(f"<{len(idx_flat)}I", *idx_flat)
        primitives.append({
            "attributes": {
                "POSITION": push_acc(p_raw, 34962, 5126, len(verts), "VEC3", mn, mx),
                "NORMAL": push_acc(n_raw, 34962, 5126, len(normals), "VEC3"),
                "TANGENT": push_acc(t_raw, 34962, 5126, len(ta4), "VEC4"),
                "TEXCOORD_0": push_acc(u0_raw, 34962, 5126, len(uv0s), "VEC2"),
                "TEXCOORD_1": push_acc(u1_raw, 34962, 5126, len(uv1s), "VEC2"),
            },
            "indices": push_acc(i_raw, 34963, 5125, len(idx_flat), "SCALAR"),
            "mode": 4,
        })

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)
    gltf = {
        "asset": {"version": "2.0", "generator": "MaLiang Shader v1.0 Vertex Packer"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": out_path.stem}],
        "meshes": [{"name": out_path.stem, "primitives": primitives}],
        "buffers": [{"byteLength": len(bin_buf)}],
        "bufferViews": buffer_views,
        "accessors": accessors,
    }
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "
    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<4sII", b"glTF", 2, total_len)
    c_json = struct.pack("<I4s", len(json_bytes), b"JSON") + json_bytes
    c_bin = struct.pack("<I4s", len(bin_buf), b"BIN\x00") + bytes(bin_buf)
    out_path.write_bytes(header + c_json + c_bin)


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

    print(f"MESH PACKER SELF-TEST PASS: billboard={len(v)}v, plexus_edges={len(ev)//4}, plexus_facets={len(fv)//3}, volume={len(vv)}v, pdxmesh=OK, glb=OK")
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

    p_in = sub.add_parser("inspect", help="Inspect submeshes, UV sets, skinning, and shaders of a Paradox .mesh")
    p_in.add_argument("mesh_file")

    args = ap.parse_args()
    if args.self_test:
        return run_self_test()
    if args.cmd == "inspect":
        return inspect_pdxmesh(Path(args.mesh_file))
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
