import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parents[1] / "tools"
sys.path.insert(0, str(TOOLS))
import maliang
import maliang_vat_packer as vat


class TestVAT(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.dds = self.root / "flag.dds"

    def test_reject_invalid_frames_before_writing(self):
        good = [(0.0, 0.0, 1.0)]
        bad = [(0.0, float("nan"), 0.0)]
        for disp, normals in (
            ([], None), ([[]], None), ([good, []], None), ([bad], None),
            ([good], []), ([good], [[]]), ([good], [bad]),
        ):
            with self.subTest(disp=disp, normals=normals), self.assertRaises(ValueError):
                vat.write_vat_dds(disp, self.dds, frames_normals=normals)
            self.assertFalse(self.dds.exists())

    def test_half_precision_rounding_carries_into_exponent(self):
        # Rounding up to 0.5 must carry into the next exponent.
        vat.write_vat_dds([[(1, 0, -1)]], self.dds, True, [[(0.49999, 0, 0)]])
        self.assertEqual(struct.unpack_from("<4e", self.dds.read_bytes(), 136), (0.5, 0, 0, 1))

    def test_reject_changed_topology(self):
        paths = [self.root / f"{i}.obj" for i in range(2)]
        for path, face in zip(paths, ("1 2 3", "1 3 2")):
            path.write_text(f"v 0 0 0\nv 1 0 0\nv 1 1 0\nf {face}\n", encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "topology"):
            vat.bake_obj_sequence(paths, self.dds)
        self.assertFalse(self.dds.exists())

    def test_bake_sequence_binds_shadow_preserving_uv_seams(self):
        for fi in (0, 1):
            (self.root / f"flag{fi}.obj").write_text(
                f"v 0 0 {fi}\nv 1 0 0\nv 1 1 0\nv 0 1 0\n"
                "vt 0 0\nvt 1 0\nvt 1 1\nvt 0 1\nvt 0.5 0\n"
                "f 1/1 2/2 3/3\nf 1/5 3/3 4/4\n", encoding="utf-8")
        glb, shader = self.root / "flag.glb", self.root / "fx_flag.shader"
        subprocess.run([
            sys.executable, str(TOOLS / "maliang_vat_packer.py"), "bake-seq",
            str(self.root / "flag*.obj"), "-o", str(self.dds), "--out-mesh", str(glb),
            "--out-shader", str(shader), "--fps", "24", "--dual-row", "--hdr16f",
        ], check=True)
        self.assertEqual(struct.unpack_from("<II", self.dds.read_bytes(), 12), (4, 4))
        part = vat.packer.read_glb(glb)["parts"][0]
        self.assertEqual(part[9], "fx_flag")
        self.assertEqual(len(part[1]), 5)
        self.assertNotEqual(part[2][0], part[2][3])
        for i in (0, 3):
            self.assertAlmostEqual(part[3][i][0] - (part[2][i][0] - 0.5) * 0.02, 0.125)
        effects = maliang.parse_effects(shader)
        self.assertEqual(set(effects), {"fx_flag", "fx_flagShadow"})
        for effect in effects.values():
            self.assertTrue({
                "MALIANG_VAT_HDR", "MALIANG_VAT_DUAL_ROW", "MALIANG_UV1_EMBED",
                "ML_OV_VAT_FPS 24.0f", "ML_OV_VAT_AMP 1.0f",
            }.issubset(effect["defines"]))
