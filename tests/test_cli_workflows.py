import contextlib
import io
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import maliang as ml  # noqa: E402


class CLIWorkflows(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.mod = self.root / "mod"
        self.fx = self.mod / "gfx/FX"
        self.parser = ml.build_parser()

    def cli(self, *cli_args, expected=0):
        args = self.parser.parse_args([str(a) for a in cli_args])
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            code = args.func(args)
        self.assertEqual(code, expected, buf.getvalue())
        return buf.getvalue()

    def generate(self, command, *args):
        path = self.root / "demo.shader"
        self.cli(command, "demo", *args, "-o", path)
        return ml.parse_effects(path)

    def test_new_shadows_follow_only_geometry_and_clip_overrides(self):
        pair = self.generate("new", "--from", "silk_dyn", "--set", "DYN_WIND_AMP=1.25", "--set", "SILK_SHEEN=0.55")
        self.assertIn("ML_OV_SILK_SHEEN 0.55f", pair["demo"]["defines"])
        shadow = pair["demoShadow"]["defines"]
        self.assertIn("MALIANG_CLOTH_DYN", shadow)
        self.assertIn("ML_OV_DYN_WIND_AMP 1.25f", shadow)
        self.assertNotIn("ML_OV_SILK_SHEEN 0.55f", shadow)
        self.assertNotIn("demoShadow", self.generate("new", "--from", "silk", "--no-shadow"))
        pair = self.generate("new", "--from", "silk", "--define", "MALIANG_CLOTH_DYN",
                             "--define", "MALIANG_BURN_DISSOLVE", "--set", "DYN_WIND_AMP=2")
        self.assertEqual(pair["demoShadow"]["PixelShader"], "PS_maliang_shadow_clip")
        self.assertIn("ML_OV_DYN_WIND_AMP 2.00f", pair["demoShadow"]["defines"])
        forced = self.generate("new", "--from", "maliang_court_pbr_selection", "--with-shadow")
        self.assertEqual(forced["demoShadow"]["VertexShader"], "VS_maliang_shadow")
        with self.assertRaisesRegex(SystemExit, "no synchronized shadow"):
            self.generate("compose", "--base", "volumetric_cloud", "--with-shadow")

    def test_new_vat_shadow_preserves_precision_and_encoding(self):
        pair = self.generate("new", "--from", "vat_cloth", "--define", "MALIANG_VAT_HDR",
                             "--define", "MALIANG_VAT_DUAL_ROW", "--set", "VAT_AMP=0.00001")
        for name in ["demo", "demoShadow"]:
            for macro in ("MALIANG_VAT_HDR", "MALIANG_VAT_DUAL_ROW", "ML_OV_VAT_AMP 0.00001f"):
                self.assertIn(macro, pair[name]["defines"])
        self.assertNotIn("MALIANG_VAT_PBR", pair["demoShadow"]["defines"])

    def test_numeric_validation(self):
        self.assertEqual(ml.format_hlsl_val("1.2e-6,1.5,0", "float3"), "float3(0.0000012f,1.500f,0.000f)")
        for kind, value in [("float", "NaN"), ("float", "-Inf"), ("float", "2e90"), ("int", "Inf"),
                            ("float3", "0,NaN,1"), ("float3", "0,,1,1")]:
            with self.subTest(value=value), self.assertRaises(SystemExit):
                ml.format_hlsl_val(value, kind)

    def test_compose_shadow_matches_standard_scale_and_a2c(self):
        standard = self.generate("compose", "--base", "silk")["demoShadow"]
        self.assertEqual(standard["VertexShader"], "VS_maliang_shadow")
        tail = self.generate("compose", "--domain", "cloth_dyn", "--base", "scale")["demoShadow"]
        self.assertIn("MALIANG_MYTHIC_SCALE", tail["defines"])
        self.assertIn("MALIANG_CLOTH_DYN", tail["defines"])
        for base, macro in [("hair", "MALIANG_HAIR"), ("fur", "MALIANG_FEATHER_FUR"), ("feather", "MALIANG_FEATHER")]:
            shadow = self.generate("compose", "--base", base, "--layer", "a2c")["demoShadow"]
            self.assertEqual(shadow["VertexShader"], "VS_maliang_shadow_clip")
            self.assertEqual(shadow["PixelShader"], "PS_maliang_shadow_clip")
            self.assertIn("MALIANG_SHADOW_ALPHA", shadow["defines"])
            self.assertIn("MALIANG_A2C_SHARPEN", shadow["defines"])
            self.assertIn(macro, shadow["defines"])
            self.assertNotIn("PDXMESH_DISABLE_DITHERED_OPACITY", shadow["defines"])

    def test_config_survives_module_switch_all_engines(self):
        for engine in ("ck3", "eu5", "vic3"):
            with self.subTest(engine=engine):
                mod = self.root / engine
                fx = mod / ("loading_screen/gfx/FX" if engine == "eu5" else "gfx/FX")
                install = ("install", "--engine", engine, "--mod", mod, "--with-map")
                self.cli(*install, "--modules", "pbr,volumetric")
                self.cli("--fx-dir", fx, "config", "--set", "SILK_SHEEN=0.57")
                self.assertIn("0.57f", self.cli("config", "--show", "--fx-dir", mod, "--group", "SILK"))
                self.cli("grade", "ink_celadon", "--fx-dir", mod, "--strength", "0.31")
                self.assertIn("0.31f", self.cli("config", "--show", "--fx-dir", fx, "--group", "GRADE_STRENGTH"))
                self.assertIn("Effect demoShadow", self.cli("new", "demo", "--from", "silk", "--fx-dir", mod))
                before = {f: f.read_bytes() for f in (fx / "maliang").glob("maliang_cfg_*.fxh")}
                preview = self.cli(*install, "--dry-run")
                self.assertIn("[REMOVE]", preview)
                self.assertIn("[KEEP CONFIG]", preview)
                self.assertFalse((fx / "maliang.shader").exists())
                self.cli(*install)
                self.assertFalse((fx / "maliang_pbr.shader").exists())
                self.assertFalse((fx / "maliang_vfx_volumetric.shader").exists())
                self.cli(*install, "--modules", "pbr")
                self.assertFalse((fx / "maliang.shader").exists())
                self.assertEqual(before, {f: f.read_bytes() for f in before})
                self.cli("check-mod", mod, "--engine", engine)

    def test_module_switch_refuses_customized_entry_without_partial_install(self):
        self.cli("install", "--mod", self.mod)
        mono = self.fx / "maliang.shader"
        mono.write_bytes(b"Effect third_party {}")
        for args in [("--dry-run",), ()]:
            out = self.cli("install", "--mod", self.mod, "--modules", "pbr", *args, expected=1)
            self.assertIn("CONFLICT", out)
            self.assertFalse((self.fx / "maliang_pbr.shader").exists())
            self.assertEqual(mono.read_bytes(), b"Effect third_party {}")

    def test_check_mod_validates_installed_file_and_owner_in_each_block(self):
        self.cli("install", "--mod", self.mod, "--modules", "pbr")
        asset = self.mod / "gfx/models/demo.asset"
        asset.parent.mkdir(parents=True)
        cases = [
            ("bad/maliang_pbr.shader", "maliang_silk", "ASSET_MISSING_SHADER_FILE"),
            ("maliang.shader", "maliang_silk", "ASSET_MISSING_SHADER_FILE"),
            ("maliang_pbr.shader", "maliang_vfx_volumetric_cloud", "ASSET_BAD_SHADER"),
            ("custom.shader", "maliang_silk", "ASSET_BAD_SHADER"),
        ]
        (self.fx / "custom.shader").write_text("Effect fx_dummy {}\n// Effect maliang_silk {}", encoding="utf-8")
        for filename, effect, issue in cases:
            asset.write_text('meshsettings={ shader="fx_dummy" shader_file="gfx/FX/custom.shader" }\n'
                             f'meshsettings={{ shader="{effect}"\nshader_file = "gfx/FX/{filename}" }}',
                             encoding="utf-8")
            self.assertIn(issue, self.cli("check-mod", self.mod, expected=1))
        asset.write_text('shader = "maliang_vfx_volumetric_cloud"', encoding="utf-8")
        self.assertIn("ASSET_BAD_SHADER", self.cli("check-mod", self.mod, expected=1))
        self.cli("new", "custom", "--from", "silk", "-o", self.fx / "local.shader")
        asset.write_text('shader_file="gfx/FX/local.shader" shader="typo"', encoding="utf-8")
        self.assertIn("ASSET_BAD_SHADER", self.cli("check-mod", self.mod, expected=1))
        asset.write_text('shader_file="gfx/FX/local.shader" shader="custom"', encoding="utf-8")
        self.cli("check-mod", self.mod)
        (self.fx / "maliang/maliang_materials.fxh").unlink()
        self.assertIn("MISSING_INCLUDE", self.cli("check-mod", self.mod, expected=1))

    def test_explicit_dependency_and_local_replacement(self):
        dep = self.root / "dependency"
        self.cli("install", "--mod", dep, "--modules", "pbr")
        asset = self.mod / "gfx/models/demo.asset"
        asset.parent.mkdir(parents=True)
        asset.write_text('# shader_file = "missing/maliang.shader"\n'
                         'meshsettings={ shader_file="gfx/FX/maliang_pbr.shader" shader="maliang_silk" }',
                         encoding="utf-8")
        cmd = ("check-mod", self.mod)
        self.assertIn("ASSET_MISSING_SHADER_FILE", self.cli(*cmd, expected=1))
        self.cli(*cmd, "--dependency", dep)
        self.cli(*cmd, "--fx-dir", dep / "gfx/FX")
        self.fx.mkdir()
        (self.fx / "maliang_pbr.shader").write_text("Effect maliang_local {}", encoding="utf-8")
        self.assertIn("ASSET_BAD_SHADER", self.cli(*cmd, "--dependency", dep, expected=1))

    def patches(self, action, *args, modules="B2", expected=0):
        def generate(engine, selected, game_dir):
            return [(key, rel, f"Effect {key} {{}}\n") for key in selected
                    for _, rel, _ in ml.patcher.ENGINE_PATCHES[engine][key][1]]
        with patch.object(ml.patcher, "find_game_dir", return_value=self.root), \
             patch.object(ml.patcher, "build_patches", side_effect=generate):
            return self.cli("patches", action, "--engine", "ck3", "--mod", self.mod,
                            "--modules", modules, *args, expected=expected)

    def test_patch_conflicts_block_entire_plan(self):
        self.fx.mkdir(parents=True)
        foreign = self.fx / "pdxmesh.shader"
        foreign.write_bytes(b"third-party override")
        self.assertIn("UNTRACKED", self.patches("status"))
        for action in ("install", "remove"):
            for options in [("--dry-run",), ()]:
                out = self.patches(action, *options, modules="B1,B2", expected=1)
                self.assertIn("CONFLICT", out)
                self.assertEqual(foreign.read_bytes(), b"third-party override")
                self.assertFalse((self.fx / "court_scene.shader").exists())
                self.assertFalse((self.mod / ".maliang-patches-ck3.json").exists())
        self.patches("install", "--adopt-existing", expected=1)
        self.assertEqual(foreign.read_bytes(), b"third-party override")

    def test_patch_manifest_protects_edits_and_supports_explicit_legacy_adoption(self):
        override = self.fx / "pdxmesh.shader"
        self.assertIn("[ADD B2]", self.patches("install", "--dry-run"))
        self.assertFalse(self.mod.exists())
        override.parent.mkdir(parents=True)
        legacy = b"Effect B2 {}\n"
        override.write_bytes(legacy)
        self.assertIn("--adopt-existing", self.patches("install", expected=1))
        self.patches("install", "--adopt-existing")
        self.assertIn("[INSTALLED]", self.patches("status"))
        self.patches("install", modules="B1,B2")
        override.write_bytes(b"local edit")
        self.assertIn("MODIFIED", self.patches("status"))
        for action in ("install", "remove"):
            self.patches(action, modules="B1,B2", expected=1)
            self.assertEqual(override.read_bytes(), b"local edit")
            self.assertTrue((self.fx / "court_scene.shader").exists())
        override.write_bytes(legacy)
        self.patches("remove", "--dry-run")
        self.assertTrue(override.exists())
        self.patches("remove")
        self.assertFalse(override.exists())
        self.assertIn("[INSTALLED]", self.patches("status", modules="B1"))
        self.patches("remove", modules="B1")
        self.assertFalse((self.mod / ".maliang-patches-ck3.json").exists())


if __name__ == "__main__":
    unittest.main()
