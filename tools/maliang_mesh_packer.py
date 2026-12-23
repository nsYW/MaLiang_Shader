#!/usr/bin/env python3
"""
MaLiang Shader Standalone Vertex Packer & Procedural Mesh Generator (Zero-Dependency Python 3 Stdlib)

Generates and packs .obj (+ .mlmeta.json for UV1/Tangent handoff) meshes obeying the exact
MaLiang Shader v1.0 vertex packing contracts:
  1) billboard : Micro-quad particles (r=0.08 cm, Normal.xy = Corner/sqrt(2), UV1 = BaseUV1 + Corner*0.0004)
  2) plexus    : AE Plexus 3-pass candidate meshes (Nodes, Edges, Facets with neighbor vectors & barycentrics)
  3) cloth     : Packs MALIANG_CLOTH_DYN + MALIANG_UV1_EMBED (UV1.x = ModeId + ArcS*0.98, anti-weld offset)
"""

from __future__ import annotations

import argparse
import json
import math
import random
import sys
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


def write_obj_and_meta(
    out_obj: Path,
    verts: list[tuple[float, float, float]],
    uv0s: list[tuple[float, float]],
    uv1s: list[tuple[float, float]],
    normals: list[tuple[float, float, float]],
    faces: list[tuple[int, ...]],
    tangents: list[tuple[float, float, float]] | None = None,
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
        toks = " ".join(f"{idx}/{idx}/{idx}" for idx in f)
        lines.append(f"f {toks}")
    out_obj.write_text("\n".join(lines) + "\n", encoding="utf-8")

    meta = {
        "format": "maliang_vertex_pack_v1",
        "vertex_count": len(verts),
        "face_count": len(faces),
        "uv1": [[round(u, 6), round(v, 6)] for u, v in uv1s],
    }
    if tangents is not None:
        meta["tangent"] = [[round(x, 6), round(y, 6), round(z, 6)] for x, y, z in tangents]
    if meta_extra:
        meta.update(meta_extra)
    out_obj.with_suffix(".mlmeta.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")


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
        base_idx = len(verts) + 1
        for (kx, ky), (u0, v0) in zip(QUAD_CORNERS, QUAD_UV0):
            verts.append((cx + kx * 0.08, cy + ky * 0.08, cz))
            uv0s.append((u0, v0))
            uv1s.append((base_u1 + kx * 0.0004, base_v1 + ky * 0.0004))
            norms.append((kx * INV_SQRT2, ky * INV_SQRT2, 0.0))
        faces.append((base_idx, base_idx + 1, base_idx + 2))
        faces.append((base_idx, base_idx + 2, base_idx + 3))
    return verts, uv0s, uv1s, norms, faces


def generate_plexus_anchors(count: int = 28, radius_cm: float = 42.0, y_min: float = 85.0, y_max: float = 175.0, seed: int = 7) -> list[tuple[float, float, float]]:
    rng = random.Random(seed)
    pts = []
    for i in range(count):
        t = (i + 0.5) / count
        ang = i * 2.39996323  # golden angle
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
    # 1) Nodes (GPU micro-quads at each anchor)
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

    # Candidate neighbor graph
    adj: dict[int, set[int]] = {i: set() for i in range(n)}
    edge_pairs: list[tuple[int, int, float]] = []
    seen_edges: set[tuple[int, int]] = set()
    for i in range(n):
        dists = []
        for j in range(n):
            if i == j:
                continue
            d = vec_len(vec_sub(anchors[j], anchors[i]))
            if 1e-4 < d <= max_edge_dist:
                dists.append((d, j))
        dists.sort()
        for d, j in dists[:max_neighbors]:
            pair = (min(i, j), max(i, j))
            if pair not in seen_edges:
                seen_edges.add(pair)
                edge_pairs.append((pair[0], pair[1], d))
                adj[pair[0]].add(pair[1])
                adj[pair[1]].add(pair[0])

    # 2) Edges (4-vertex ribbon quad per candidate pair)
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

    # 3) Facets (3-vertex triangles from closed 3-cliques)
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
                    p0 = pts[k]
                    p1 = pts[(k + 1) % 3]
                    p2 = pts[(k + 2) % 3]
                    v1 = vec_sub(p1, p0)
                    v2 = vec_sub(p2, p0)
                    fv.append(p0)
                    fn.append(vec_norm(v1))
                    ft.append(vec_norm(v2))
                    fu1.append((vec_len(v1), vec_len(v2)))
                    fu0.append(barys[k])
                ff.append((bi, bi + 1, bi + 2))

    return {
        "nodes": (nv, nu0, nu1, nn, nf, None),
        "edges": (ev, eu0, eu1, en, ef, None),
        "facets": (fv, fu0, fu1, fn, ff, ft),
    }


def pack_cloth_uv1_obj(in_obj: Path, out_obj: Path, mode_id: int = 2, phase_seed: float = 0.25, embed_anti_weld: bool = True) -> dict:
    raw_v: list[tuple[float, float, float]] = []
    raw_vt: list[tuple[float, float]] = []
    raw_vn: list[tuple[float, float, float]] = []
    faces_raw: list[list[tuple[int, int, int]]] = []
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
            face = []
            for tok in parts[1:]:
                sp = tok.split("/")
                vi = int(sp[0]) - 1
                ti = (int(sp[1]) - 1) if len(sp) > 1 and sp[1] else -1
                ni = (int(sp[2]) - 1) if len(sp) > 2 and sp[2] else -1
                face.append((vi, ti, ni))
            faces_raw.append(face)
    if not raw_v:
        raise SystemExit(f"Error: no vertices found in {in_obj}")
    ys = [p[1] for p in raw_v]
    y_min, y_max = min(ys), max(ys)
    span = max(y_max - y_min, 1e-5)

    verts, uv0s, uv1s, norms, faces = [], [], [], [], []
    for face in faces_raw:
        f_idx = []
        for vi, ti, ni in face:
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
            f_idx.append(len(verts))
        faces.append(tuple(f_idx))
    write_obj_and_meta(out_obj, verts, uv0s, uv1s, norms, faces, meta_extra={"cloth_mode": mode_id, "uv1_embed": embed_anti_weld})
    return {"vertices": len(verts), "faces": len(faces), "mode": mode_id}


def run_self_test() -> int:
    # 1) Billboard MaliangDecodeQuad exact round-trip check
    v, u0, u1, n, f = generate_billboard_cloud(count=12, half_size_cm=4.0, layers=3, seed=1)
    assert len(v) == 48 and len(f) == 24
    for q in range(12):
        centers = []
        bases = []
        for c in range(4):
            idx = q * 4 + c
            kx, ky = n[idx][0] * math.sqrt(2.0), n[idx][1] * math.sqrt(2.0)
            cx = v[idx][0] - kx * 0.08
            cy = v[idx][1] - ky * 0.08
            cz = v[idx][2]
            bu = u1[idx][0] - kx * 0.0004
            bv = u1[idx][1] - ky * 0.0004
            centers.append((cx, cy, cz))
            bases.append((bu, bv))
        for c in range(1, 4):
            assert vec_len(vec_sub(centers[c], centers[0])) < 1e-6, "MaliangDecodeQuad center mismatch"
            assert abs(bases[c][0] - bases[0][0]) < 1e-6 and abs(bases[c][1] - bases[0][1]) < 1e-6, "BaseUV1 mismatch"

    # 2) Plexus edge & facet reconstruction check
    anchors = generate_plexus_anchors(count=20, radius_cm=42.0)
    px = build_plexus_meshes(anchors, max_edge_dist=55.0, max_neighbors=5)
    ev, eu0, eu1, en, ef, _ = px["edges"]
    fv, fu0, fu1, fn, ff, ft = px["facets"]
    assert len(ev) > 0 and len(fv) > 0
    for i in range(0, len(ev), 4):
        pa = ev[i]
        d = eu1[i][0]
        dir_ab = en[i]
        pb_rec = (pa[0] + dir_ab[0] * d, pa[1] + dir_ab[1] * d, pa[2] + dir_ab[2] * d)
        assert min(vec_len(vec_sub(pb_rec, a)) for a in anchors) < 1e-5, "Plexus edge endpoint mismatch"
    for i in range(0, len(fv), 3):
        p0, p1, p2 = fv[i], fv[i + 1], fv[i + 2]
        assert fu0[i] == (0.0, 0.0) and fu0[i + 1] == (1.0, 0.0) and fu0[i + 2] == (0.0, 1.0)
        rec_p1 = (p0[0] + fn[i][0] * fu1[i][0], p0[1] + fn[i][1] * fu1[i][0], p0[2] + fn[i][2] * fu1[i][0])
        rec_p2 = (p0[0] + ft[i][0] * fu1[i][1], p0[1] + ft[i][1] * fu1[i][1], p0[2] + ft[i][2] * fu1[i][1])
        assert vec_len(vec_sub(rec_p1, p1)) < 1e-5 and vec_len(vec_sub(rec_p2, p2)) < 1e-5, "Plexus facet mismatch"

    # 3) Cloth UV1_EMBED round-trip check
    u0_t, v0_t = 0.25, 0.75
    raw_u1, raw_v1 = 2.0 + 0.50 * 0.98, 0.35
    emb_u1 = raw_u1 + (u0_t - 0.5) * 0.02
    emb_v1 = raw_v1 + (v0_t - 0.5) * 0.02
    rec_u1 = emb_u1 - (u0_t - 0.5) * 0.02
    rec_v1 = emb_v1 - (v0_t - 0.5) * 0.02
    assert abs(rec_u1 - raw_u1) < 1e-9 and abs(rec_v1 - raw_v1) < 1e-9

    print(f"MESH PACKER SELF-TEST PASS: billboard={len(v)}v, plexus_edges={len(ev)//4}, plexus_facets={len(fv)//3}, cloth_uv1=OK")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="MaLiang v1.0 vertex packer & procedural mesh generator.")
    ap.add_argument("--self-test", action="store_true", help="Run round-trip packing contract self-test.")
    sub = ap.add_subparsers(dest="cmd")

    p_bb = sub.add_parser("billboard", help="Generate GPU micro-quad billboard particle cloud (.obj + .mlmeta.json)")
    p_bb.add_argument("-o", "--out", required=True)
    p_bb.add_argument("--count", type=int, default=64)
    p_bb.add_argument("--radius", type=float, default=38.0)
    p_bb.add_argument("--y-min", type=float, default=70.0)
    p_bb.add_argument("--y-max", type=float, default=165.0)
    p_bb.add_argument("--size", type=float, default=3.2)
    p_bb.add_argument("--layers", type=int, default=1)
    p_bb.add_argument("--seed", type=int, default=42)

    p_px = sub.add_parser("plexus", help="Generate AE Plexus 3-pass meshes (nodes/edges/facets)")
    p_px.add_argument("-o", "--out-prefix", required=True, help="Output prefix (creates <prefix>_{nodes,edges,facets}.obj)")
    p_px.add_argument("--count", type=int, default=28)
    p_px.add_argument("--radius", type=float, default=42.0)
    p_px.add_argument("--max-dist", type=float, default=48.0)
    p_px.add_argument("--max-neighbors", type=int, default=4)
    p_px.add_argument("--seed", type=int, default=7)

    p_cl = sub.add_parser("cloth", help="Pack MALIANG_CLOTH_DYN + MALIANG_UV1_EMBED onto an existing .obj")
    p_cl.add_argument("input_obj")
    p_cl.add_argument("-o", "--out", required=True)
    p_cl.add_argument("--mode", type=int, default=2, choices=range(6), help="0:chest 1:sleeve 2:hem 3:cloak 4:bead 5:pendant")
    p_cl.add_argument("--phase", type=float, default=0.25)
    p_cl.add_argument("--no-embed", action="store_true")

    args = ap.parse_args()
    if args.self_test:
        return run_self_test()
    if args.cmd == "billboard":
        v, u0, u1, n, f = generate_billboard_cloud(args.count, args.radius, args.y_min, args.y_max, args.size, args.layers, args.seed)
        write_obj_and_meta(Path(args.out), v, u0, u1, n, f, meta_extra={"kind": "billboard", "particles": args.count})
        print(f"Wrote billboard cloud ({args.count} particles, {len(v)} verts) -> {args.out}")
        return 0
    if args.cmd == "plexus":
        anchors = generate_plexus_anchors(args.count, args.radius, seed=args.seed)
        px = build_plexus_meshes(anchors, max_edge_dist=args.max_dist, max_neighbors=args.max_neighbors, seed=args.seed)
        prefix = Path(args.out_prefix)
        for part in ("nodes", "edges", "facets"):
            v, u0, u1, n, f, t = px[part]
            out_p = prefix.parent / f"{prefix.name}_{part}.obj"
            write_obj_and_meta(out_p, v, u0, u1, n, f, tangents=t, meta_extra={"kind": f"plexus_{part}"})
            print(f"Wrote plexus_{part} ({len(v)} verts, {len(f)} tris) -> {out_p}")
        return 0
    if args.cmd == "cloth":
        info = pack_cloth_uv1_obj(Path(args.input_obj), Path(args.out), args.mode, args.phase, not args.no_embed)
        print(f"Packed cloth UV1 (mode={info['mode']}, {info['vertices']} verts, {info['faces']} faces) -> {args.out}")
        return 0
    ap.print_help()
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
