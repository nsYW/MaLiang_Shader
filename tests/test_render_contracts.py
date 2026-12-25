import re
import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
FX = ROOT / "gfx/FX"
sys.path.insert(0, str(ROOT / "tools"))
import maliang as ml


class TestRenderContracts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.effects = ml.parse_effects(FX / "maliang.shader")
        cls.modules = sorted((ROOT / "presets/modules").glob("*.shader"))
        _, _, _, cls.code = ml.collect_shader_symbols(list((FX / "maliang").glob("*.fxh")))

    def test_modules_match_monolith(self):
        combined = {}
        for module in self.modules:
            effects = ml.parse_effects(module)
            self.assertFalse(combined.keys() & effects.keys(), module.name)
            combined.update(effects)
        self.assertEqual(combined, self.effects)

    def test_standard_shadow_geometry(self):
        shared = self.code["MaliangDeformStandard"]
        for call in ("ApplyBlendShapes", "MaliangSkinExactLBS", "MaliangApplyMicroMotion"):
            self.assertIn(call + "(", shared)
        for suffix in ("standard", "shadow", "shadow_clip"):
            self.assertIn("MaliangDeformStandard(", self.code["VS_maliang_" + suffix])
        flags = set(re.findall(r"#ifn?def\s+(MALIANG_\w+)", self.code["MaliangApplyMicroMotion"]))
        flags.update(("MALIANG_UV1_EMBED", "MALIANG_DQS_SKIN", "PDX_MESH_BLENDSHAPES"))
        for name, effect in self.effects.items():
            shadow = self.effects.get(name + "Shadow")
            if not shadow or effect["VertexShader"] != "VS_maliang_standard":
                continue
            with self.subTest(effect=name):
                self.assertIn(shadow["VertexShader"], ("VS_maliang_shadow", "VS_maliang_shadow_clip"))
                required = set(flags)
                if "MALIANG_CLOTH_DYN" not in effect["defines"]:
                    required.discard("MALIANG_MYTHIC_SCALE")
                self.assertEqual(required.intersection(effect["defines"]), required.intersection(shadow["defines"]))

    def test_alpha_coverage_shadows(self):
        flags = {"MALIANG_FEATHER", "MALIANG_FEATHER_FUR", "MALIANG_HAIR", "MALIANG_A2C_SHARPEN"}
        for entry in ("PS_maliang_pbr", "PS_maliang_shadow_clip"):
            self.assertIn("MaliangMaterialCoverage(", self.code[entry])
        for name, effect in self.effects.items():
            if effect.get("BlendState") != "maliang_alpha_to_coverage":
                continue
            with self.subTest(effect=name):
                shadow = self.effects[name + "Shadow"]
                self.assertEqual(shadow["VertexShader"], "VS_maliang_shadow_clip")
                self.assertEqual(shadow["PixelShader"], "PS_maliang_shadow_clip")
                self.assertIn("MALIANG_SHADOW_ALPHA", shadow["defines"])
                self.assertEqual(flags.intersection(effect["defines"]), flags.intersection(shadow["defines"]))

    def test_dual_row_vat_decodes_both_unorm_vectors(self):
        dual = self.code["MaliangApplyMicroMotion"].split("#ifdef MALIANG_VAT_DUAL_ROW")[1].split("#else")[0]
        unorm = dual.split("#ifndef MALIANG_VAT_HDR")[1].split("#endif")[0]
        for vector in ("VatDisp", "VatN"):
            self.assertRegex(unorm, rf"{vector}\s*=\s*{vector}\s*\*\s*2\.0f\s*-\s*vec3\(\s*1\.0f\s*\)")
        self.assertLess(dual.index(unorm), dual.index("MaliangSafeNormalize("))

    def test_cloud_proxy_and_step_budget(self):
        proxy = self.code["VS_maliang_vol_proxy"]
        self.assertIn("LP + BoneShift", proxy)
        self.assertIn("CameraPosition ) - BoneShift", proxy)
        cloud = self.code["PS_maliang_vol_cloud"]
        self.assertNotIn("BoneShift", cloud)
        self.assertRegex(cloud, r"FineStep\s*=\s*Span\s*/\s*float\(\s*StepCount\s*\)")
        self.assertRegex(cloud, r"for\s*\([^;]+;\s*si\s*<\s*StepCount\s*;")
        self.assertIn("min( FineStep, tFar - tCur )", cloud)

    def test_packed_tangent_channels_are_always_available(self):
        for entry in ("VS_maliang_plexus_facets", "VS_maliang_vortex"):
            self.assertIn("Input.Tangent", self.code[entry])
            self.assertNotIn("PDX_MESH_TANGENTS", self.code[entry])
        for entry in ("VS_maliang_mesh_anim", "VS_maliang_mesh_anim_shadow"):
            self.assertIn("MaliangVertexTangent( LN, Input.Tangent.xyz )", self.code[entry])
            self.assertIn("Input.Tangent.w", self.code[entry])

    def test_glsl_fallbacks_precede_math_and_track_b(self):
        for shader in [FX / "maliang.shader", *self.modules]:
            includes = ml.parse_shader_includes(shader)
            self.assertLess(includes.index("maliang/maliang_vanilla_core.fxh"),
                            includes.index("maliang/maliang_math.fxh"))
        core = (FX / "maliang/maliang_vanilla_core.fxh").read_text(encoding="utf-8").split("PixelShader")[0]
        for alias in ("rsqrt inversesqrt", "ddx_fine ddx", "ddy_fine ddy"):
            self.assertIn("#define " + alias, core)
        self.assertNotIn("asuint(", self.code["MaliangHash3"])
