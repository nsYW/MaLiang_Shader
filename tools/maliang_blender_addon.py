bl_info = {
    "name": "MaLiang Shader Vertex Packer",
    "author": "MaLiang Shader Project",
    "version": (1, 0, 0),
    "blender": (3, 6, 0),
    "location": "View3D > Sidebar > MaLiang",
    "description": "One-click Cloth UV1_EMBED packing, GPU Billboard cloud generation, and 3D Plexus (Nodes/Edges/Facets) builder for Paradox MaLiang Shader v1.0",
    "category": "Mesh",
}

import math
import random
import bpy
from mathutils import Vector

INV_SQRT2 = 1.0 / math.sqrt(2.0)
QUAD_CORNERS = ((-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0))
QUAD_UV0 = ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))


def _ensure_uv_layers(mesh):
    uv0 = mesh.uv_layers[0] if len(mesh.uv_layers) >= 1 else mesh.uv_layers.new(name="UVMap")
    uv1 = mesh.uv_layers[1] if len(mesh.uv_layers) >= 2 else mesh.uv_layers.new(name="UVMap.001")
    return uv0, uv1


def _set_custom_normals(mesh, loop_normals):
    if hasattr(mesh, "use_auto_smooth"):
        mesh.use_auto_smooth = True
    mesh.normals_split_custom_set(loop_normals)


class MALIANG_PG_Settings(bpy.types.PropertyGroup):
    cloth_mode: bpy.props.EnumProperty(
        name="Cloth Mode",
        items=[
            ("0", "0 - Chest Breathing", "Subtle chest breathing wave"),
            ("1", "1 - Wide Sleeves (44cm)", "Fast sleeve cloth wave"),
            ("2", "2 - Robe Hem (72cm)", "Flowing lower robe hem"),
            ("3", "3 - Cloak / Ribbon (78cm)", "Large cloak/ribbon wave"),
            ("4", "4 - Hanging Beads (14cm)", "Crown/bead pendulum sway"),
            ("5", "5 - Jade Pendant (RMF)", "Gravity-aligned Rodrigues tassel"),
        ],
        default="2",
    )
    cloth_phase: bpy.props.FloatProperty(name="Phase Seed", default=0.25, min=0.0, max=1.0)
    cloth_embed: bpy.props.BoolProperty(name="Anti-Weld UV1_EMBED", default=True)
    bb_count: bpy.props.IntProperty(name="Particles", default=64, min=1, max=4096)
    bb_radius: bpy.props.FloatProperty(name="Radius (cm)", default=38.0, min=1.0, max=300.0)
    bb_size: bpy.props.FloatProperty(name="Half-Size (cm)", default=3.2, min=0.2, max=40.0)
    bb_layers: bpy.props.IntProperty(name="Layers", default=1, min=1, max=8)
    px_max_dist: bpy.props.FloatProperty(name="Max Edge Dist (cm)", default=48.0, min=2.0, max=250.0)
    px_max_nbrs: bpy.props.IntProperty(name="Max Neighbors", default=4, min=1, max=12)
    px_node_size: bpy.props.FloatProperty(name="Node Size (cm)", default=2.6, min=0.2, max=20.0)


class MALIANG_OT_PackClothUV1(bpy.types.Operator):
    bl_idname = "maliang.pack_cloth_uv1"
    bl_label = "Pack Cloth UV1_EMBED"
    bl_options = {"REGISTER", "UNDO"}

    def execute(self, context):
        obj = context.active_object
        if not obj or obj.type != "MESH":
            self.report({"ERROR"}, "Select a mesh object first.")
            return {"CANCELLED"}
        s = context.scene.maliang_settings
        mesh = obj.data
        uv0, uv1 = _ensure_uv_layers(mesh)
        zs = [v.co.z for v in mesh.vertices]
        z_min, z_max = min(zs), max(zs)
        span = max(z_max - z_min, 1e-5)
        mode_f = float(int(s.cloth_mode))
        for poly in mesh.polygons:
            for li in poly.loop_indices:
                vi = mesh.loops[li].vertex_index
                arc_s = max(0.0, min(1.0, (z_max - mesh.vertices[vi].co.z) / span))
                u0, v0 = uv0.data[li].uv.x, uv0.data[li].uv.y
                u1 = mode_f + arc_s * 0.98
                v1 = s.cloth_phase
                if s.cloth_embed:
                    u1 += (u0 - 0.5) * 0.02
                    v1 += (v0 - 0.5) * 0.02
                uv1.data[li].uv = (u1, v1)
        mesh.update()
        self.report({"INFO"}, f"Packed MaLiang Cloth UV1 (mode={s.cloth_mode}, embed={s.cloth_embed}) on {obj.name}")
        return {"FINISHED"}


class MALIANG_OT_GenBillboards(bpy.types.Operator):
    bl_idname = "maliang.gen_billboards"
    bl_label = "Generate GPU Billboard Cloud"
    bl_options = {"REGISTER", "UNDO"}

    def execute(self, context):
        s = context.scene.maliang_settings
        rng = random.Random(42)
        verts, faces, uv0_l, uv1_l, nrm_l = [], [], [], [], []
        for i in range(s.bb_count):
            ang = rng.uniform(0.0, 2.0 * math.pi)
            rad = s.bb_radius * (0.45 + 0.55 * math.sqrt(rng.random()))
            cx, cy, cz = math.cos(ang) * rad, math.sin(ang) * rad, rng.uniform(70.0, 165.0)
            base_u1 = float(i % s.bb_layers) + (i / max(1, s.bb_count)) * 0.98
            base_v1 = s.bb_size * rng.uniform(0.75, 1.30)
            bi = len(verts)
            for (kx, ky), (u0, v0) in zip(QUAD_CORNERS, QUAD_UV0):
                verts.append((cx + kx * 0.08, cy, cz + ky * 0.08))
                uv0_l.append((u0, v0))
                uv1_l.append((base_u1 + kx * 0.0004, base_v1 + ky * 0.0004))
                nrm_l.append((kx * INV_SQRT2, 0.0, ky * INV_SQRT2))
            faces.append((bi, bi + 1, bi + 2, bi + 3))

        mesh = bpy.data.meshes.new("MaLiang_Billboard_Cloud")
        mesh.from_pydata(verts, [], faces)
        uv0, uv1 = _ensure_uv_layers(mesh)
        loop_nrms = []
        for poly in mesh.polygons:
            for li in poly.loop_indices:
                vi = mesh.loops[li].vertex_index
                uv0.data[li].uv = uv0_l[vi]
                uv1.data[li].uv = uv1_l[vi]
                loop_nrms.append(nrm_l[vi])
        _set_custom_normals(mesh, loop_nrms)
        obj = bpy.data.objects.new(mesh.name, mesh)
        context.collection.objects.link(obj)
        context.view_layer.objects.active = obj
        self.report({"INFO"}, f"Created {mesh.name} ({s.bb_count} micro-quads)")
        return {"FINISHED"}


class MALIANG_OT_GenPlexus(bpy.types.Operator):
    bl_idname = "maliang.gen_plexus"
    bl_label = "Generate 3D Plexus Web"
    bl_options = {"REGISTER", "UNDO"}

    def execute(self, context):
        s = context.scene.maliang_settings
        src = context.active_object
        if src and src.type == "MESH" and len(src.data.vertices) >= 3:
            anchors = [src.matrix_world @ v.co for v in src.data.vertices]
            prefix = src.name
        else:
            anchors = [
                Vector((math.cos(i * 2.399963) * 40.0, math.sin(i * 2.399963) * 40.0, 85.0 + 90.0 * (i / 28.0)))
                for i in range(28)
            ]
            prefix = "MaLiang_Plexus"

        n = len(anchors)
        adj = {i: set() for i in range(n)}
        edges = []
        seen = set()
        for i in range(n):
            ds = sorted(((anchors[j] - anchors[i]).length, j) for j in range(n) if j != i)
            for d, j in [x for x in ds if 1e-4 < x[0] <= s.px_max_dist][: s.px_max_nbrs]:
                pair = (min(i, j), max(i, j))
                if pair not in seen:
                    seen.add(pair)
                    edges.append((pair[0], pair[1], d))
                    adj[pair[0]].add(pair[1])
                    adj[pair[1]].add(pair[0])

        def _spawn(name, verts, faces, uv0_l, uv1_l, nrm_l):
            m = bpy.data.meshes.new(name)
            m.from_pydata(verts, [], faces)
            u0, u1 = _ensure_uv_layers(m)
            ln = []
            for poly in m.polygons:
                for li in poly.loop_indices:
                    vi = m.loops[li].vertex_index
                    u0.data[li].uv = uv0_l[vi]
                    u1.data[li].uv = uv1_l[vi]
                    ln.append(nrm_l[vi])
            _set_custom_normals(m, ln)
            ob = bpy.data.objects.new(name, m)
            context.collection.objects.link(ob)

        # Nodes
        nv, nf, nu0, nu1, nn = [], [], [], [], []
        for i, p in enumerate(anchors):
            bi = len(nv)
            bu1 = (i / max(1, n)) * 0.98
            for (kx, ky), (u0, v0) in zip(QUAD_CORNERS, QUAD_UV0):
                nv.append((p.x + kx * 0.08, p.y, p.z + ky * 0.08))
                nu0.append((u0, v0))
                nu1.append((bu1 + kx * 0.0004, s.px_node_size + ky * 0.0004))
                nn.append((kx * INV_SQRT2, 0.0, ky * INV_SQRT2))
            nf.append((bi, bi + 1, bi + 2, bi + 3))
        _spawn(f"{prefix}_PlexusNodes", nv, nf, nu0, nu1, nn)

        # Edges
        ev, ef, eu0, eu1, en = [], [], [], [], []
        for ei, (ia, ib, dist) in enumerate(edges):
            pa, pb = anchors[ia], anchors[ib]
            d_ab = (pb - pa).normalized()
            bi = len(ev)
            es = (ei / max(1, len(edges))) * 0.98
            for u0, v0 in ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)):
                ev.append((pa.x, pa.y, pa.z))
                eu0.append((u0, v0))
                eu1.append((dist, es))
                en.append((d_ab.x, d_ab.y, d_ab.z))
            ef.append((bi, bi + 1, bi + 2, bi + 3))
        if ef:
            _spawn(f"{prefix}_PlexusEdges", ev, ef, eu0, eu1, en)

        # Facets (triangles from 3-cliques in adjacency graph)
        fv, ff, fu0, fu1, fn = [], [], [], [], []
        seen_tris = set()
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
                        v1 = p1 - p0
                        v2 = p2 - p0
                        d1 = v1.normalized() if v1.length > 1e-6 else Vector((1.0, 0.0, 0.0))
                        fv.append((p0.x, p0.y, p0.z))
                        fu0.append(barys[k])
                        fu1.append((v1.length, v2.length))
                        fn.append((d1.x, d1.y, d1.z))
                    ff.append((bi, bi + 1, bi + 2))
        if ff:
            _spawn(f"{prefix}_PlexusFacets", fv, ff, fu0, fu1, fn)

        self.report({"INFO"}, f"Generated Plexus web: {n} nodes, {len(edges)} edges, {len(ff)} facets")
        return {"FINISHED"}


class MALIANG_PT_Panel(bpy.types.Panel):
    bl_label = "MaLiang Shader v1.0"
    bl_idname = "MALIANG_PT_panel"
    bl_space_type = "VIEW_3D"
    bl_region_type = "UI"
    bl_category = "MaLiang"

    def draw(self, context):
        layout = self.layout
        s = context.scene.maliang_settings
        b1 = layout.box()
        b1.label(text="Cloth Dynamics (UV1_EMBED)")
        b1.prop(s, "cloth_mode")
        b1.prop(s, "cloth_phase")
        b1.prop(s, "cloth_embed")
        b1.operator("maliang.pack_cloth_uv1")

        b2 = layout.box()
        b2.label(text="GPU Billboard Particle Cloud")
        b2.prop(s, "bb_count")
        b2.prop(s, "bb_radius")
        b2.prop(s, "bb_size")
        b2.prop(s, "bb_layers")
        b2.operator("maliang.gen_billboards")

        b3 = layout.box()
        b3.label(text="3D Plexus Web (Nodes + Edges)")
        b3.prop(s, "px_max_dist")
        b3.prop(s, "px_max_nbrs")
        b3.prop(s, "px_node_size")
        b3.operator("maliang.gen_plexus")


CLASSES = (MALIANG_PG_Settings, MALIANG_OT_PackClothUV1, MALIANG_OT_GenBillboards, MALIANG_OT_GenPlexus, MALIANG_PT_Panel)


def register():
    for c in CLASSES:
        bpy.utils.register_class(c)
    bpy.types.Scene.maliang_settings = bpy.props.PointerProperty(type=MALIANG_PG_Settings)


def unregister():
    del bpy.types.Scene.maliang_settings
    for c in reversed(CLASSES):
        bpy.utils.unregister_class(c)


if __name__ == "__main__":
    register()
