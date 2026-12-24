import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import maliang_patcher as patcher  # noqa: E402


class TestPatcherStateMachine(unittest.TestCase):
    def test_strip_comments_preserves_strings_and_directives(self):
        src = (
            '#define FOO "http://example.com /* not comment */ #hash"\n'
            "float x = 1.0f; // trailing line comment\n"
            "/* block\n"
            "   comment */\n"
            "#ifdef BAR\n"
            "# this is a PDX hash comment\n"
            "float y = 2.0f; # inline hash comment\n"
            "#endif\n"
        )
        cleaned = patcher.strip_comments(src)
        self.assertIn('#define FOO "http://example.com /* not comment */ #hash"', cleaned)
        self.assertIn("#ifdef BAR", cleaned)
        self.assertIn("#endif", cleaned)
        self.assertNotIn("trailing line comment", cleaned)
        self.assertNotIn("block", cleaned)
        self.assertNotIn("PDX hash comment", cleaned)
        self.assertNotIn("inline hash comment", cleaned)
        self.assertIn("float x = 1.0f;", cleaned)
        self.assertIn("float y = 2.0f;", cleaned)

    def test_extract_brace_span_nested(self):
        txt = "MainCode Foo { Code [[ { inner } ]] }"
        open_idx = txt.index("{") + 1
        s, e = patcher.extract_brace_span(txt, open_idx)
        self.assertEqual(txt[s:e].strip(), "Code [[ { inner } ]]")

    def test_patch_restorescene_b5_synthetic(self):
        synthetic = (
            'Includes = {\n\t"cw/utility.fxh"\n}\n'
            "PixelShader = {\n"
            "\tMainCode PixelShader {\n"
            '\t\tInput = "VS_OUTPUT"\n'
            '\t\tOutput = "PDX_COLOR"\n'
            "\t\tCode [[\n"
            "\t\t\tPDX_MAIN\n"
            "\t\t\t{\n"
            "\t\t\t\tfloat4 color = float4(0.5, 0.5, 0.5, 1.0);\n"
            "\t\t\t\t#ifdef ALPHA\n"
            "\t\t\t\t\tcolor.rgb = RestoreScene( Input.uv );\n"
            "\t\t\t\t#else\n"
            "\t\t\t\t\tcolor = RestoreScene( Input.uv );\n"
            "\t\t\t\t#endif\n"
            "\t\t\t\treturn color;\n"
            "\t\t\t}\n"
            "\t\t]]\n"
            "\t}\n"
            "}\n"
        )
        patched = patcher.patch_restorescene(synthetic)
        self.assertIn("maliang/maliang_user_config.fxh", patched)
        self.assertIn("maliang/maliang_vanilla_core.fxh", patched)
        self.assertIn("MaliangCoreColorGrade", patched)
        self.assertNotIn("//", patched)
        self.assertNotIn("/*", patched)

    def test_parse_modules_all_three_engines(self):
        self.assertIn("B5", patcher.parse_modules("ck3", "all"))
        self.assertIn("B5", patcher.parse_modules("vic3", "all"))
        self.assertIn("B5", patcher.parse_modules("eu5", "all"))
        self.assertEqual(patcher.parse_modules("ck3", "B5"), ["B5"])
        self.assertEqual(patcher.parse_modules("ck3", "B1,B2"), ["B1", "B2"])


if __name__ == "__main__":
    unittest.main()
