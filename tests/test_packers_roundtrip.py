"""Synthetic PDX/GLB fixtures. No game installation or DCC software required."""

import json
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import maliang_mesh_packer as mp  # noqa: E402


VERTS = [(0, 0, 0), (1, 0, 0), (0, 1, 0)]
UV = [(0, 0), (1, 0), (0, 1)]
NORMALS = [(0, 0, 1)] * 3
TRIS = [(1, 2, 3)]
BONES = [
    {"name": "root", "ix": 0, "tx": [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0]},
    {"name": "tip", "ix": 1, "pa": 0, "tx": [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, -1, 0]},
]


def submesh(shader="silk", **kwargs):
    material = [
        ["prop", "shader", "s", [shader.encode() + b"\0"]],
        ["prop", "diff", "s", ["丝绸.dds\0".encode()]],
        ["prop", "n", "s", [b"normal.dds\0"]],
        ["prop", "spec", "s", [b"\xffproperties.dds\0"]],
        ["prop", "flags", "i", [2, 7]],
        ["prop", "scale", "f", [0.25]],
    ]
    return mp.build_pdxmesh_submesh(
        VERTS, UV, UV, NORMALS, TRIS, shader, material_props=material, bounds_pad=8,
        sfs=[0.125, 1.75], **kwargs,
    )


def fields(obj):
    return {child[1]: child for child in obj[2]}


class TestMeshRoundTrip(unittest.TestCase):
    def setUp(self):
        td = tempfile.TemporaryDirectory()
        self.addCleanup(td.cleanup)
        self.src, self.glb, self.dst = [Path(td.name) / name for name in ("old.mesh", "edit.glb", "new.mesh")]

    def export(self):
        mp.pdxmesh_to_glb(self.src, self.glb)
        raw = self.glb.read_bytes()
        self.bin_offset = 28 + struct.unpack_from("<I", raw, 12)[0]
        self.doc = json.loads(raw[20:self.bin_offset - 8])
        self.attrs = self.doc["meshes"][0]["primitives"][0]["attributes"]

    def edit_float_attribute(self, name, *values):
        acc = self.doc["accessors"][self.attrs[name]]
        view = self.doc["bufferViews"][acc["bufferView"]]
        offset = self.bin_offset + view.get("byteOffset", 0) + acc.get("byteOffset", 0)
        raw = bytearray(self.glb.read_bytes())
        struct.pack_into(f"<{len(values)}f", raw, offset, *values)
        self.glb.write_bytes(raw)

    def test_material_uv2_sfs_and_shape_round_trip_and_real_edits(self):
        second = submesh("hair")
        second[2].remove(fields(second)["u1"])
        mp.write_pdxmesh(self.src, "originalShape", [submesh(uv2s=UV), second])
        self.export()
        self.assertNotIn("TEXCOORD_1", self.doc["meshes"][0]["primitives"][1]["attributes"])
        self.assertEqual(self.doc["accessors"][self.attrs["TEXCOORD_2"]]["type"], "VEC2")
        mp.glb_to_pdxmesh(self.glb, self.dst, shader="fallback")
        self.assertEqual(self.src.read_bytes(), self.dst.read_bytes())
        self.edit_float_attribute("TEXCOORD_2", 0.625, 0.875)
        self.edit_float_attribute("POSITION", -15, 0, 0)
        mp.glb_to_pdxmesh(self.glb, self.dst)
        mesh = mp.parse_pdxmesh(self.dst.read_bytes())[1][2][0][2][0]
        self.assertEqual(fields(mesh)["u2"][3][:2], [0.625, 0.875])
        self.assertEqual(fields(fields(mesh)["aabb"])["min"][3][0], -15)

    def test_cloth_uv_after_bounds_preserves_field_order_and_edits(self):
        cloth = submesh()
        uv = fields(cloth)["u1"]
        cloth[2].remove(uv)
        cloth[2].insert(cloth[2].index(fields(cloth)["boundingsphere"]) + 1, uv)
        mp.write_pdxmesh(self.src, "cloth", [cloth])
        self.export()
        mp.glb_to_pdxmesh(self.glb, self.dst)
        self.assertEqual(self.src.read_bytes(), self.dst.read_bytes())
        self.edit_float_attribute("TEXCOORD_1", 0.125, 0.25)
        mp.glb_to_pdxmesh(self.glb, self.dst)
        uv[3][:2] = [0.125, 0.25]
        mp.write_pdxmesh(self.src, "cloth", [cloth])
        self.assertEqual(self.src.read_bytes(), self.dst.read_bytes())

    def test_legacy_bounds_integer_sfs_and_optional_version(self):
        for prefix in ("bound", ""):
            with self.subTest(prefix=prefix):
                part = submesh()
                fields(part)["sfs"][2:] = ["i", [1]]
                box = fields(part)["aabb"]
                part[2].remove(box)
                part[2].remove(fields(part)["boundingsphere"])
                for child in box[2]:
                    child[1] = prefix + child[1]
                    # Properties precede nested objects in the PDX stream.
                    part[2].insert(part[2].index(fields(part)["material"]), child)
                mp.write_pdxmesh(self.src, "legacy", [part])
                tree = mp.parse_pdxmesh(self.src.read_bytes())
                self.src.write_bytes(mp.serialize_pdxmesh(tree[1:]))
                self.export()
                mp.glb_to_pdxmesh(self.glb, self.dst)
                self.assertEqual(self.src.read_bytes(), self.dst.read_bytes())
                self.edit_float_attribute("POSITION", -23, 0, 0)
                mp.glb_to_pdxmesh(self.glb, self.dst)
                new = fields(mp.parse_pdxmesh(self.dst.read_bytes())[0][2][0][2][0])
                self.assertEqual(new[prefix + "min"][3][0], -23)
                self.assertNotIn("aabb", new)
                self.assertNotIn("boundingsphere", new)

    def test_skeleton_between_blend_shape_submeshes(self):
        layer = submesh()
        layer[2].remove(fields(layer)["material"])
        mp.write_pdxmesh(self.src, "clothes_bs", [submesh("cloth"), layer], skeleton_bones=BONES)
        tree = mp.parse_pdxmesh(self.src.read_bytes())
        children = tree[1][2][0][2]
        children.insert(1, children.pop())
        self.assertEqual([node[1] for node in children], ["mesh", "skeleton", "mesh"])
        self.src.write_bytes(mp.serialize_pdxmesh(tree))
        self.export()
        mp.glb_to_pdxmesh(self.glb, self.dst)
        self.assertEqual(self.src.read_bytes(), self.dst.read_bytes())
        mp.glb_to_pdxmesh(self.glb, self.dst, shader="fallback")
        self.assertIn(b"fallback\0", self.dst.read_bytes())
        self.assertIn(b"cloth\0", self.dst.read_bytes())

    def test_multiple_lods_independent_skins_locators_and_slot_stride(self):
        joints = [(1, 0, 0, 0), (0, 0, 0, 0), (1, 0, 0, 0)]
        first = submesh(skin_joints=joints, skin_weights=[(1, 0, 0, 0)] * 3)
        fields(fields(first)["skin"])["bones"][3] = [1]  # Still four slots per vertex.
        second = submesh(skin_joints=joints, skin_weights=[(1, 1e-9, 0, 0), (0.8, 0, 0, 0), (1, 0, 0, 0)])
        fields(fields(second)["skin"])["w"][3][-1] = -1e-11
        locator = {"name": "pin", "pa": "tip", "tx": mp._mat4_identity()}
        mp.write_pdxmesh(self.src, "close", [first], BONES, [locator])
        tree = mp.parse_pdxmesh(self.src.read_bytes())
        mp.write_pdxmesh(self.src, "far", [second], [BONES[0], dict(BONES[1], name="other")])
        tree[1][2].append(mp.parse_pdxmesh(self.src.read_bytes())[1][2][0])
        for i, shape in enumerate(tree[1][2]):
            shape[2].insert(0, ["prop", "lod", "i", [i]])
        tree[1][2].insert(0, ["prop", "lodperc", "f", [0, 32]])
        self.src.write_bytes(mp.serialize_pdxmesh(tree))
        self.export()
        self.assertEqual([n["skin"] for n in self.doc["nodes"] if "mesh" in n], [0, 1])
        parts = mp.read_glb(self.glb)["parts"]
        self.assertEqual(parts[0][7], joints)
        self.assertGreater(parts[1][8][0][1], 0)
        self.assertEqual(parts[1][8][1][0], 1)
        mp.glb_to_pdxmesh(self.glb, self.dst)
        self.assertEqual(self.src.read_bytes(), self.dst.read_bytes())
        with self.assertRaisesRegex(ValueError, "--shape"):
            mp.glb_to_pdxmesh(self.glb, self.dst, shape_name="merged")

    def test_skin_edits_and_uv_gap_fillers(self):
        mesh = submesh(uv2s=UV, skin_joints=[(0, 1, 0, 0)] * 3, skin_weights=[(0.5, 0.25, 0, 0)] * 3)
        mesh[2].remove(fields(mesh)["u1"])
        mp.write_pdxmesh(self.src, "gap", [mesh], BONES)
        self.export()
        self.assertIn("TEXCOORD_1", self.attrs)
        mp.glb_to_pdxmesh(self.glb, self.dst)
        self.assertEqual(self.src.read_bytes(), self.dst.read_bytes())
        self.edit_float_attribute("TEXCOORD_1", 0.375, 0.625)
        self.edit_float_attribute("WEIGHTS_0", 0.125, 0.875, 0, 0)
        mp.glb_to_pdxmesh(self.glb, self.dst)
        mesh = mp.parse_pdxmesh(self.dst.read_bytes())[1][2][0][2][0]
        self.assertEqual(fields(mesh)["u1"][3][:2], [0.375, 0.625])
        self.assertEqual(fields(fields(mesh)["skin"])["w"][3][:4], [0.125, 0.875, 0, 0])

    def test_cli_fallback_override_and_bounds_padding(self):
        mp.write_pdxmesh(self.src, "original", [submesh()])
        self.export()
        command = [sys.executable, mp.__file__, "import-glb", str(self.glb), "-o", str(self.dst)]
        subprocess.run([*command, "--shader", "fallback"], check=True, capture_output=True)
        self.assertEqual(self.src.read_bytes(), self.dst.read_bytes())
        subprocess.run([*command, "--override-shader", "replace", "--shape", "custom", "--bounds-pad", "5"],
                       check=True, capture_output=True)
        shape = mp.parse_pdxmesh(self.dst.read_bytes())[1][2][0]
        self.assertEqual(shape[1], "custom")
        mesh = fields(shape)["mesh"]
        mat = fields(fields(mesh)["material"])
        self.assertEqual(mat["shader"][3], [b"replace\0"])
        self.assertEqual(mat["diff"][3], ["丝绸.dds\0".encode()])
        self.assertEqual(fields(fields(mesh)["aabb"])["min"][3], [-5.0] * 3)
        # The VAT and procedural generators use the original seven-item API.
        mp.write_glb(self.glb, [("plain", VERTS, UV, UV, NORMALS, TRIS, None)])
        subprocess.run([*command, "--shader", "fallback"], check=True, capture_output=True)
        self.assertIn(b"fallback\0", self.dst.read_bytes())
        self.assertIn(b"newShape\0", self.dst.read_bytes())

    def test_reject_inconsistent_skin(self):
        mesh = submesh(skin_joints=[(0, 0, 0, 0)] * 3, skin_weights=[(1, 0, 0, 0)] * 3)
        fields(fields(mesh)["skin"])["ix"][3].pop()
        mp.write_pdxmesh(self.src, "broken", [mesh], BONES)
        with self.assertRaisesRegex(ValueError, "skin layout"):
            self.export()
        self.assertFalse(self.glb.exists())


if __name__ == "__main__":
    unittest.main()
