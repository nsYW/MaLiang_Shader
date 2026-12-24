"""
MaLiang Shader v1.0 — Autodesk Maya Vertex Packer (Maya 2020-2025, Python 3, Zero External Deps)

How to use in Autodesk Maya (with Paradox PdxExporter):
  1) Open Maya Script Editor (Python tab), paste or load this file, and run it —
     or put it in your Maya scripts folder and run:
       import maliang_maya_packer; maliang_maya_packer.show_ui()
  2) Select your character cloth/prop mesh (skinCluster weights are preserved untouched)
     and click "Pack Cloth UV1_EMBED", or generate GPU Billboard / 3D Plexus meshes directly.

Coordinate space: Maya Y-up centimeters (matches Paradox Clausewitz/Jomini natively).
UV sets: UV0 = active primary UV set ("map1"), UV1 = second UV set ("uvSet1").
"""

from __future__ import annotations

import math
import random
import struct
from pathlib import Path

try:
    import maya.cmds as cmds
    import maya.api.OpenMaya as om2
except ImportError:  # Allows syntax-checking & import tests outside Maya
    cmds = None
    om2 = None

INV_SQRT2 = 1.0 / math.sqrt(2.0)
QUAD_CORNERS = ((-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0))
QUAD_UV0 = ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))
WIN_NAME = "MaLiangShaderPackerWindow"


def _require_maya() -> None:
    if cmds is None or om2 is None:
        raise RuntimeError("This script must be executed inside Autodesk Maya (maya.cmds / maya.api.OpenMaya).")


def _get_mesh_fn(node_name: str):
    sel = om2.MSelectionList()
    sel.add(node_name)
    dag = sel.getDagPath(0)
    if dag.node().apiType() == om2.MFn.kTransform:
        dag.extendToShape()
    return om2.MFnMesh(dag), dag


def _ensure_uv1_set(fn_mesh, uv1_name: str = "uvSet1") -> tuple[str, str]:
    uv_sets = list(fn_mesh.getUVSetNames())
    uv0_name = uv_sets[0] if uv_sets else "map1"
    if len(uv_sets) >= 2:
        return uv0_name, uv_sets[1]
    fn_mesh.createUVSet(uv1_name)
    return uv0_name, uv1_name


def pack_cloth_uv1_selected(mode_id: int = 2, phase_seed: float = 0.25, embed_anti_weld: bool = True) -> None:
    """Pack MALIANG_CLOTH_DYN + UV1_EMBED onto the selected Maya mesh while preserving skinCluster weights."""
    _require_maya()
    sel = cmds.ls(selection=True, long=True) or []
    if not sel:
        cmds.warning("MaLiang: Select a polygon mesh first.")
        return
    fn, dag = _get_mesh_fn(sel[0])
    uv0_name, uv1_name = _ensure_uv1_set(fn)
    pts = fn.getPoints(om2.MSpace.kObject)
    ys = [p.y for p in pts]
    y_min, y_max = min(ys), max(ys)
    span = max(y_max - y_min, 1e-5)

    u0_arr, v0_arr = fn.getUVs(uv0_name)
    _, uv0_ids = fn.getAssignedUVs(uv0_name)
    poly_counts, poly_verts = fn.getVertices()

    u1_vals = []
    v1_vals = []
    uv1_ids = []
    mode_f = float(mode_id)
    fv_idx = 0
    for count in poly_counts:
        for _ in range(count):
            vi = poly_verts[fv_idx]
            uid0 = uv0_ids[fv_idx] if fv_idx < len(uv0_ids) else -1
            u0 = u0_arr[uid0] if 0 <= uid0 < len(u0_arr) else 0.5
            v0 = v0_arr[uid0] if 0 <= uid0 < len(v0_arr) else 0.5
            arc_s = max(0.0, min(1.0, (y_max - pts[vi].y) / span))
            u1 = mode_f + arc_s * 0.98
            v1 = max(0.0, min(1.0, phase_seed))
            if embed_anti_weld:
                u1 += (u0 - 0.5) * 0.02
                v1 += (v0 - 0.5) * 0.02
            u1_vals.append(u1)
            v1_vals.append(v1)
            uv1_ids.append(fv_idx)
            fv_idx += 1

    fn.clearUVs(uv1_name)
    fn.setUVs(u1_vals, v1_vals, uv1_name)
    fn.assignUVs(poly_counts, uv1_ids, uv1_name)
    fn.updateSurface()
    cmds.inViewMessage(amg=f"MaLiang: Packed Cloth UV1 (mode={mode_id}, set={uv1_name}) on <hl>{dag.partialPathName()}</hl>", pos="topCenter", fade=True)


def _create_packed_maya_mesh(
    name: str,
    verts: list[tuple[float, float, float]],
    poly_counts: list[int],
    poly_connects: list[int],
    uv0s: list[tuple[float, float]],
    uv1s: list[tuple[float, float]],
    normals: list[tuple[float, float, float]],
) -> str:
    mpts = om2.MPointArray([om2.MPoint(x, y, z) for x, y, z in verts])
    fn = om2.MFnMesh()
    tr_obj = fn.create(mpts, poly_counts, poly_connects)
    dag = om2.MDagPath.getAPathTo(tr_obj)
    tr_name = cmds.rename(dag.fullPathName(), name)
    fn, dag = _get_mesh_fn(tr_name)

    uv0_name, uv1_name = _ensure_uv1_set(fn)
    fn.setUVs([u for u, _ in uv0s], [v for _, v in uv0s], uv0_name)
    fn.assignUVs(poly_counts, poly_connects, uv0_name)
    fn.setUVs([u for u, _ in uv1s], [v for _, v in uv1s], uv1_name)
    fn.assignUVs(poly_counts, poly_connects, uv1_name)

    # Lock exact custom per-face-vertex normals (preserves Corner/sqrt(2) & Plexus vectors on PdxExporter)
    n_vecs = om2.MVectorArray()
    f_ids = []
    v_ids = []
    off = 0
    for fi, cnt in enumerate(poly_counts):
        for k in range(cnt):
            vi = poly_connects[off + k]
            nx, ny, nz = normals[vi]
            n_vecs.append(om2.MVector(nx, ny, nz))
            f_ids.append(fi)
            v_ids.append(vi)
        off += cnt
    fn.setFaceVertexNormals(n_vecs, f_ids, v_ids, om2.MSpace.kObject)
    fn.updateSurface()
    return tr_name


def generate_billboard_cloud(count: int = 64, radius_cm: float = 38.0, half_size_cm: float = 3.2, layers: int = 1, seed: int = 42) -> str:
    """Create a Maya GPU micro-quad particle cloud obeying MaliangDecodeQuad."""
    _require_maya()
    rng = random.Random(seed)
    verts, uv0s, uv1s, norms, p_cnts, p_conn = [], [], [], [], [], []
    for i in range(count):
        ang = rng.uniform(0.0, 2.0 * math.pi)
        rad = radius_cm * (0.45 + 0.55 * math.sqrt(rng.random()))
        cx, cy, cz = math.cos(ang) * rad, rng.uniform(70.0, 165.0), math.sin(ang) * rad
        base_u1 = float(i % max(1, layers)) + (i / max(1, count)) * 0.98
        base_v1 = half_size_cm * rng.uniform(0.75, 1.30)
        bi = len(verts)
        for (kx, ky), (u0, v0) in zip(QUAD_CORNERS, QUAD_UV0):
            verts.append((cx + kx * 0.08, cy + ky * 0.08, cz))
            uv0s.append((u0, v0))
            uv1s.append((base_u1 + kx * 0.0004, base_v1 + ky * 0.0004))
            norms.append((kx * INV_SQRT2, ky * INV_SQRT2, 0.0))
        p_cnts.append(4)
        p_conn.extend((bi, bi + 1, bi + 2, bi + 3))
    out = _create_packed_maya_mesh("MaLiang_Billboard_Cloud", verts, p_cnts, p_conn, uv0s, uv1s, norms)
    cmds.select(out, replace=True)
    cmds.inViewMessage(amg=f"MaLiang: Created <hl>{out}</hl> ({count} micro-quads)", pos="topCenter", fade=True)
    return out


def generate_plexus_web(max_dist: float = 48.0, max_neighbors: int = 4, node_size: float = 2.6) -> tuple[str, str | None]:
    """Create 3D Plexus Nodes & Edges Maya meshes from selected mesh vertices (or procedural constellation)."""
    _require_maya()
    sel = cmds.ls(selection=True, long=True) or []
    anchors: list[tuple[float, float, float]] = []
    prefix = "MaLiang_Plexus"
    if sel:
        try:
            fn, dag = _get_mesh_fn(sel[0])
            pts = fn.getPoints(om2.MSpace.kWorld)
            if len(pts) >= 3:
                anchors = [(p.x, p.y, p.z) for p in pts]
                prefix = dag.partialPathName().split("|")[-1]
        except Exception:
            anchors = []
    if not anchors:
        anchors = [
            (math.cos(i * 2.399963) * 40.0, 85.0 + 90.0 * (i / 28.0), math.sin(i * 2.399963) * 40.0)
            for i in range(28)
        ]

    n = len(anchors)
    adj: dict[int, set[int]] = {i: set() for i in range(n)}
    edges, seen = [], set()
    for i in range(n):
        ds = []
        for j in range(n):
            if i == j:
                continue
            dx, dy, dz = anchors[j][0] - anchors[i][0], anchors[j][1] - anchors[i][1], anchors[j][2] - anchors[i][2]
            d = math.sqrt(dx * dx + dy * dy + dz * dz)
            if 1e-4 < d <= max_dist:
                ds.append((d, j))
        ds.sort()
        for d, j in ds[:max_neighbors]:
            pair = (min(i, j), max(i, j))
            if pair not in seen:
                seen.add(pair)
                edges.append((pair[0], pair[1], d))
                adj[pair[0]].add(pair[1])
                adj[pair[1]].add(pair[0])

    # Nodes
    nv, nu0, nu1, nn, npc, ncn = [], [], [], [], [], []
    for i, (cx, cy, cz) in enumerate(anchors):
        bi = len(nv)
        bu1 = (i / max(1, n)) * 0.98
        for (kx, ky), (u0, v0) in zip(QUAD_CORNERS, QUAD_UV0):
            nv.append((cx + kx * 0.08, cy + ky * 0.08, cz))
            nu0.append((u0, v0))
            nu1.append((bu1 + kx * 0.0004, node_size + ky * 0.0004))
            nn.append((kx * INV_SQRT2, ky * INV_SQRT2, 0.0))
        npc.append(4)
        ncn.extend((bi, bi + 1, bi + 2, bi + 3))
    nodes_name = _create_packed_maya_mesh(f"{prefix}_PlexusNodes", nv, npc, ncn, nu0, nu1, nn)

    # Edges
    edges_name = None
    if edges:
        ev, eu0, eu1, en, epc, ecn = [], [], [], [], [], []
        for ei, (ia, ib, dist) in enumerate(edges):
            pa, pb = anchors[ia], anchors[ib]
            dx, dy, dz = pb[0] - pa[0], pb[1] - pa[1], pb[2] - pa[2]
            inv_d = 1.0 / max(dist, 1e-6)
            d_ab = (dx * inv_d, dy * inv_d, dz * inv_d)
            es = (ei / max(1, len(edges))) * 0.98
            bi = len(ev)
            for u0, v0 in ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)):
                ev.append(pa)
                eu0.append((u0, v0))
                eu1.append((dist, es))
                en.append(d_ab)
            epc.append(4)
            ecn.extend((bi, bi + 1, bi + 2, bi + 3))
        edges_name = _create_packed_maya_mesh(f"{prefix}_PlexusEdges", ev, epc, ecn, eu0, eu1, en)

    # Facets
    facets_name = None
    fv, fu0, fu1, fn, fpc, fcn = [], [], [], [], [], []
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
                bi = len(fv)
                for k in range(3):
                    p0, p1, p2 = pts[k], pts[(k + 1) % 3], pts[(k + 2) % 3]
                    v1 = (p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2])
                    v2 = (p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2])
                    l1 = math.sqrt(v1[0] * v1[0] + v1[1] * v1[1] + v1[2] * v1[2])
                    l2 = math.sqrt(v2[0] * v2[0] + v2[1] * v2[1] + v2[2] * v2[2])
                    d1 = (v1[0] / l1, v1[1] / l1, v1[2] / l1) if l1 > 1e-6 else (1.0, 0.0, 0.0)
                    fv.append(p0)
                    fu0.append(barys[k])
                    fu1.append((l1, l2))
                    fn.append(d1)
                fpc.append(3)
                fcn.extend((bi, bi + 1, bi + 2))
    if fpc:
        facets_name = _create_packed_maya_mesh(f"{prefix}_PlexusFacets", fv, fpc, fcn, fu0, fu1, fn)

    cmds.inViewMessage(amg=f"MaLiang: Generated Plexus ({n} nodes, {len(edges)} edges, {len(fpc)} facets)", pos="topCenter", fade=True)
    return nodes_name, edges_name


def _float_to_half_py(val: float) -> int:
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


def generate_volume_proxy(rx: float = 88.0, ry: float = 96.0, rz: float = 30.0, pad: float = 1.05, lon: int = 20, lat: int = 12) -> str:
    """Create a closed 3D volumetric cloud proxy shell for maliang_vfx_volumetric_cloud*."""
    _require_maya()
    sx, sy, sz = rx * pad, ry * pad, rz * pad
    verts, uv0s, uv1s, norms, p_cnts, p_conn = [], [], [], [], [], []
    for j in range(lat + 1):
        vf = j / lat
        phi = vf * math.pi
        sp, cp = math.sin(phi), math.cos(phi)
        for i in range(lon + 1):
            uf = i / lon
            th = uf * 2.0 * math.pi
            qx, qy, qz = sp * math.cos(th), cp, sp * math.sin(th)
            verts.append((sx * qx, sy * qy, sz * qz))
            nx, ny, nz = qx / max(sx, 1e-4), qy / max(sy, 1e-4), qz / max(sz, 1e-4)
            nl = math.sqrt(nx * nx + ny * ny + nz * nz) or 1.0
            norms.append((nx / nl, ny / nl, nz / nl))
            uv0s.append((uf, vf))
            uv1s.append((0.0, 1.0))
    stride = lon + 1
    for j in range(lat):
        for i in range(lon):
            a, b = j * stride + i, (j + 1) * stride + i
            c, d = b + 1, a + 1
            if j < lat - 1:
                p_cnts.append(3); p_conn.extend((a, c, b))
            if j > 0:
                p_cnts.append(3); p_conn.extend((a, d, c))
    out = _create_packed_maya_mesh("MaLiang_Volume_Proxy", verts, p_cnts, p_conn, uv0s, uv1s, norms)
    cmds.select(out, replace=True)
    cmds.inViewMessage(amg=f"MaLiang: Created 3D Volume Proxy <hl>{out}</hl> ({len(verts)} verts)", pos="topCenter", fade=True)
    return out


def bake_vat_selected(out_dds_path: str, frame_start: int | None = None, frame_end: int | None = None, hdr16f: bool = True, dual_row: bool = True) -> str:
    """Bake timeline vertex animation of the selected Maya mesh into HDR16F/RGBA8 VAT DDS + UV1 lookup."""
    _require_maya()
    sel = cmds.ls(selection=True, long=True) or []
    if not sel:
        cmds.warning("MaLiang: Select an animated polygon mesh first.")
        return ""
    f0 = int(frame_start if frame_start is not None else cmds.playbackOptions(q=True, minTime=True))
    f1 = int(frame_end if frame_end is not None else cmds.playbackOptions(q=True, maxTime=True))
    if f1 <= f0:
        cmds.warning("MaLiang: Need at least 2 timeline frames to bake VAT.")
        return ""
    orig_t = cmds.currentTime(q=True)
    fn, dag = _get_mesh_fn(sel[0])
    frames_pos, frames_nrm = [], []
    for fr in range(f0, f1 + 1):
        cmds.currentTime(fr, edit=True)
        pts = fn.getPoints(om2.MSpace.kObject)
        nrms = fn.getVertexNormals(False, om2.MSpace.kObject)
        frames_pos.append([(p.x, p.y, p.z) for p in pts])
        frames_nrm.append([(n.x, n.y, n.z) for n in nrms])
    cmds.currentTime(orig_t, edit=True)

    rest = frames_pos[0]
    nv, nf = len(rest), len(frames_pos)
    disp = [[(fr[i][0] - rest[i][0], fr[i][1] - rest[i][1], fr[i][2] - rest[i][2]) for i in range(nv)] for fr in frames_pos]
    max_abs = max((max(abs(d[0]), abs(d[1]), abs(d[2])) for fr in disp for d in fr), default=1e-5)
    max_abs = max(max_abs, 1e-5)
    inv_amp = 1.0 / max_abs
    tex_h = nf * 2 if dual_row else nf
    flags = 0x1 | 0x2 | 0x4 | 0x8 | 0x1000 | 0x20000
    if hdr16f:
        hdr = struct.pack("<4s7I44s8I5I", b"DDS ", 124, flags, tex_h, nv, nv * 8, 0, 1, b"\x00" * 44, 32, 0x4, 113, 0, 0, 0, 0, 0, 0x1000, 0, 0, 0, 0)
        pix = bytearray(tex_h * nv * 8)
        off = 0
        for fi in range(nf):
            for dx, dy, dz in disp[fi]:
                struct.pack_into("<4H", pix, off, _float_to_half_py(dx * inv_amp), _float_to_half_py(dy * inv_amp), _float_to_half_py(dz * inv_amp), _float_to_half_py(1.0))
                off += 8
            if dual_row:
                for nx, ny, nz in frames_nrm[fi]:
                    struct.pack_into("<4H", pix, off, _float_to_half_py(nx), _float_to_half_py(ny), _float_to_half_py(nz), _float_to_half_py(1.0))
                    off += 8
    else:
        hdr = struct.pack("<4s7I44s8I5I", b"DDS ", 124, flags, tex_h, nv, nv * 4, 0, 1, b"\x00" * 44, 32, 0x41, 0, 32, 0x00FF0000, 0x0000FF00, 0x000000FF, 0xFF000000, 0x1000, 0, 0, 0, 0)
        pix = bytearray(tex_h * nv * 4)
        off = 0
        for fi in range(nf):
            for dx, dy, dz in disp[fi]:
                pix[off] = max(0, min(255, int(round((dz * inv_amp * 0.5 + 0.5) * 255.0))))
                pix[off + 1] = max(0, min(255, int(round((dy * inv_amp * 0.5 + 0.5) * 255.0))))
                pix[off + 2] = max(0, min(255, int(round((dx * inv_amp * 0.5 + 0.5) * 255.0))))
                pix[off + 3] = 255
                off += 4
            if dual_row:
                for nx, ny, nz in frames_nrm[fi]:
                    pix[off] = max(0, min(255, int(round((nz * 0.5 + 0.5) * 255.0))))
                    pix[off + 1] = max(0, min(255, int(round((ny * 0.5 + 0.5) * 255.0))))
                    pix[off + 2] = max(0, min(255, int(round((nx * 0.5 + 0.5) * 255.0))))
                    pix[off + 3] = 255
                    off += 4
    out_p = Path(out_dds_path)
    out_p.parent.mkdir(parents=True, exist_ok=True)
    out_p.write_bytes(hdr + bytes(pix))

    # Pack UV1 lookup onto selected mesh
    uv0_name, uv1_name = _ensure_uv1_set(fn)
    u0_arr, v0_arr = fn.getUVs(uv0_name)
    _, uv0_ids = fn.getAssignedUVs(uv0_name)
    poly_counts, poly_verts = fn.getVertices()
    ys = [p[1] for p in rest]
    y_min, y_span = min(ys), max(max(ys) - min(ys), 1e-4)
    u1_vals, v1_vals, uv1_ids = [], [], []
    fv_idx = 0
    for cnt in poly_counts:
        for _ in range(cnt):
            vi = poly_verts[fv_idx]
            uid0 = uv0_ids[fv_idx] if fv_idx < len(uv0_ids) else -1
            u0 = u0_arr[uid0] if 0 <= uid0 < len(u0_arr) else 0.5
            v0 = v0_arr[uid0] if 0 <= uid0 < len(v0_arr) else 0.5
            vat_u = (vi + 0.5) / nv
            tint_w = (rest[vi][1] - y_min) / y_span
            q = (max(0, min(255, int(round(tint_w * 255.0)))) * 256 + 128) / 65535.0
            u1_vals.append(vat_u + (u0 - 0.5) * 0.02)
            v1_vals.append(q + (v0 - 0.5) * 0.02)
            uv1_ids.append(fv_idx)
            fv_idx += 1
    fn.clearUVs(uv1_name)
    fn.setUVs(u1_vals, v1_vals, uv1_name)
    fn.assignUVs(poly_counts, uv1_ids, uv1_name)
    fn.updateSurface()
    cmds.inViewMessage(amg=f"MaLiang: Baked VAT {nv}x{tex_h} (max_amp={max_abs:.2f}cm) -> <hl>{out_p.name}</hl>", pos="topCenter", fade=True)
    return str(out_p)


def show_ui() -> None:
    _require_maya()
    if cmds.window(WIN_NAME, exists=True):
        cmds.deleteUI(WIN_NAME)
    win = cmds.window(WIN_NAME, title="MaLiang Shader v1.0 — Maya Vertex Packer", widthHeight=(330, 390))
    cmds.columnLayout(adjustableColumn=True, rowSpacing=6, columnAttach=("both", 10))

    cmds.frameLayout(label="Cloth Dynamics (UV1_EMBED, keeps skinCluster)", collapsable=False, marginHeight=6, marginWidth=6)
    cmds.columnLayout(adjustableColumn=True, rowSpacing=4)
    mode_menu = cmds.optionMenu(label="Mode:")
    for lbl in ("0 - Chest Breathing", "1 - Wide Sleeves (44cm)", "2 - Robe Hem (72cm)", "3 - Cloak / Ribbon (78cm)", "4 - Hanging Beads (14cm)", "5 - Jade Pendant (RMF)"):
        cmds.menuItem(label=lbl)
    cmds.optionMenu(mode_menu, edit=True, select=3)
    phase_fld = cmds.floatSliderGrp(label="Phase Seed", field=True, minValue=0.0, maxValue=1.0, value=0.25, columnWidth3=(75, 50, 160))
    embed_chk = cmds.checkBox(label="Anti-Weld UV1_EMBED (+0.02*(UV0-0.5))", value=True)
    cmds.button(
        label="Pack Cloth UV1 on Selected Mesh",
        height=28,
        command=lambda *_: pack_cloth_uv1_selected(
            cmds.optionMenu(mode_menu, q=True, select=True) - 1,
            cmds.floatSliderGrp(phase_fld, q=True, value=True),
            cmds.checkBox(embed_chk, q=True, value=True),
        ),
    )
    cmds.setParent("..")
    cmds.setParent("..")

    cmds.frameLayout(label="GPU Billboard Particle Cloud", collapsable=False, marginHeight=6, marginWidth=6)
    cmds.columnLayout(adjustableColumn=True, rowSpacing=4)
    bb_cnt = cmds.intFieldGrp(label="Particles", value1=64, columnWidth2=(90, 80))
    bb_rad = cmds.floatFieldGrp(label="Radius (cm)", value1=38.0, columnWidth2=(90, 80))
    bb_sz = cmds.floatFieldGrp(label="Half-Size (cm)", value1=3.2, columnWidth2=(90, 80))
    bb_lay = cmds.intFieldGrp(label="Layers", value1=1, columnWidth2=(90, 80))
    cmds.button(
        label="Generate GPU Billboard Cloud",
        height=28,
        command=lambda *_: generate_billboard_cloud(
            cmds.intFieldGrp(bb_cnt, q=True, value1=True),
            cmds.floatFieldGrp(bb_rad, q=True, value1=True),
            cmds.floatFieldGrp(bb_sz, q=True, value1=True),
            cmds.intFieldGrp(bb_lay, q=True, value1=True),
        ),
    )
    cmds.setParent("..")
    cmds.setParent("..")

    cmds.frameLayout(label="3D Plexus Web (Nodes + Edges + Facets)", collapsable=False, marginHeight=6, marginWidth=6)
    cmds.columnLayout(adjustableColumn=True, rowSpacing=4)
    px_dist = cmds.floatFieldGrp(label="Max Dist (cm)", value1=48.0, columnWidth2=(90, 80))
    px_nbr = cmds.intFieldGrp(label="Max Neighbors", value1=4, columnWidth2=(90, 80))
    px_sz = cmds.floatFieldGrp(label="Node Size (cm)", value1=2.6, columnWidth2=(90, 80))
    cmds.button(
        label="Generate Plexus from Selection / Constellation",
        height=28,
        command=lambda *_: generate_plexus_web(
            cmds.floatFieldGrp(px_dist, q=True, value1=True),
            cmds.intFieldGrp(px_nbr, q=True, value1=True),
            cmds.floatFieldGrp(px_sz, q=True, value1=True),
        ),
    )
    cmds.setParent("..")
    cmds.setParent("..")

    cmds.frameLayout(label="3D Volume Proxy & Offline VAT Baker", collapsable=False, marginHeight=6, marginWidth=6)
    cmds.columnLayout(adjustableColumn=True, rowSpacing=4)
    vol_rad = cmds.floatFieldGrp(label="Radii X/Y/Z", numberOfFields=3, value1=88.0, value2=96.0, value3=30.0, columnWidth4=(80, 65, 65, 65))
    cmds.button(
        label="Generate 3D Volume Proxy Shell",
        height=26,
        command=lambda *_: generate_volume_proxy(
            cmds.floatFieldGrp(vol_rad, q=True, value1=True),
            cmds.floatFieldGrp(vol_rad, q=True, value2=True),
            cmds.floatFieldGrp(vol_rad, q=True, value3=True),
        ),
    )
    vat_out = cmds.textFieldGrp(label="VAT DDS Path", text="maliang_vat.dds", columnWidth2=(85, 200))
    cmds.button(
        label="Bake Timeline VAT (.dds + UV1)",
        height=26,
        command=lambda *_: bake_vat_selected(cmds.textFieldGrp(vat_out, q=True, text=True)),
    )
    cmds.setParent("..")
    cmds.setParent("..")

    cmds.showWindow(win)


if __name__ == "__main__" and cmds is not None:
    show_ui()
