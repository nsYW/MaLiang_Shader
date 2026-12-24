import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import maliang as ml  # noqa: E402


class TestCLIAndAudit(unittest.TestCase):
    def test_audit_passes(self):
        r = subprocess.run([sys.executable, str(ROOT / "tools" / "maliang.py"), "audit"], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("AUDIT PASS", r.stdout)

    def test_platform_parity_check(self):
        r = subprocess.run([sys.executable, str(ROOT / "tools" / "build_platforms.py"), "--check"], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("PLATFORM PARITY PASS", r.stdout)

    def test_parse_knobs_split_configs_and_rgb(self):
        knobs = ml.parse_knobs(ROOT / "gfx" / "FX" / "maliang" / "maliang_user_config.fxh")
        self.assertGreaterEqual(len(knobs), 150)
        by_name = {k["name"]: k for k in knobs}
        self.assertIn("ML_CFG_FLAME_COLOR_A", by_name)
        self.assertEqual(by_name["ML_CFG_FLAME_COLOR_A"]["type"], "float3")
        self.assertIn("ML_CFG_SILK_SHEEN", by_name)
        self.assertEqual(by_name["ML_CFG_SILK_SHEEN"]["type"], "float")
        self.assertIn("ML_CFG_GRADE_STRENGTH", by_name)

    def test_format_hlsl_val_rgb_and_scalars(self):
        self.assertEqual(ml.format_hlsl_val("1.5", "float"), "1.50f")
        self.assertEqual(ml.format_hlsl_val("4", "int"), "4")
        hex_v = ml.format_hlsl_val("#FF8000", "float3")
        self.assertEqual(hex_v, "float3(1.000f,0.220f,0.000f)")
        csv_v = ml.format_hlsl_val("0.1,0.5,2.0", "float3")
        self.assertEqual(csv_v, "float3(0.100f,0.500f,2.000f)")
        with self.assertRaises(SystemExit):
            ml.format_hlsl_val("#ZZZZZZ", "float3")

    def test_grade_dry_run(self):
        r = subprocess.run([sys.executable, str(ROOT / "tools" / "maliang.py"), "grade", "ink_celadon", "--dry-run"], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("GRADE_STRENGTH", r.stdout)

    def test_compose_shadow_clip_and_minimal_includes(self):
        with tempfile.TemporaryDirectory() as td:
            out_sh = Path(td) / "fx_unit_silk.shader"
            r = subprocess.run(
                [
                    sys.executable,
                    str(ROOT / "tools" / "maliang.py"),
                    "compose",
                    "fx_unit_silk",
                    "--domain",
                    "dqs",
                    "--base",
                    "silk",
                    "--layer",
                    "dissolve_burn",
                    "--set",
                    "ML_CFG_SILK_SHEEN=0.82",
                    "-o",
                    str(out_sh),
                ],
                capture_output=True,
                text=True,
            )
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            txt = out_sh.read_text(encoding="utf-8")
            self.assertNotIn("//", txt)
            self.assertNotIn("/*", txt)
            self.assertIn("Effect fx_unit_silk", txt)
            self.assertIn("Effect fx_unit_silkShadow", txt)
            self.assertIn("ML_OV_SILK_SHEEN 0.82f", txt)
            # Shadow must inherit burn-dissolve clip shader & macro
            sh_block = txt.split("Effect fx_unit_silkShadow")[1]
            self.assertIn("PS_maliang_shadow_clip", sh_block)
            self.assertIn("MALIANG_BURN_DISSOLVE", sh_block)
            # Minimal includes must NOT pull unused plexus/particles/form headers
            self.assertNotIn("maliang_plexus.fxh", txt)
            self.assertNotIn("maliang_particles.fxh", txt)

    def test_install_modular_dry_run(self):
        with tempfile.TemporaryDirectory() as td:
            r = subprocess.run(
                [
                    sys.executable,
                    str(ROOT / "tools" / "maliang.py"),
                    "install",
                    "--mod",
                    td,
                    "--engine",
                    "ck3",
                    "--modules",
                    "pbr,volumetric",
                    "--dry-run",
                ],
                capture_output=True,
                text=True,
            )
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            self.assertIn("maliang_pbr.shader", r.stdout)
            self.assertIn("maliang_vfx_volumetric.shader", r.stdout)
            self.assertNotIn("-> " + str(Path(td) / "gfx" / "FX" / "maliang.shader"), r.stdout)

    def test_config_roundtrip_on_temp_copy(self):
        with tempfile.TemporaryDirectory() as td:
            fx_copy = Path(td) / "FX"
            shutil.copytree(ROOT / "gfx" / "FX", fx_copy)
            r = subprocess.run(
                [
                    sys.executable,
                    str(ROOT / "tools" / "maliang.py"),
                    "--fx-dir",
                    str(fx_copy),
                    "config",
                    "--set",
                    "ML_CFG_FLAME_COLOR_A=0.10,0.65,1.00",
                    "--set",
                    "ML_CFG_SILK_SHEEN=0.77",
                ],
                capture_output=True,
                text=True,
            )
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            pbr_txt = (fx_copy / "maliang" / "maliang_cfg_pbr.fxh").read_text(encoding="utf-8")
            vfx_txt = (fx_copy / "maliang" / "maliang_cfg_vfx.fxh").read_text(encoding="utf-8")
            self.assertIn("0.77f", pbr_txt)
            self.assertIn("float3(0.100f,0.650f,1.000f)", vfx_txt)


if __name__ == "__main__":
    unittest.main()
