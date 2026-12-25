import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from tests import compile_mock_matrix as matrix


class TestCompileMatrix(unittest.TestCase):
    def test_main_modules_and_presets(self):
        jobs = list(matrix._matrix_jobs(True))
        tags = {row[0] for row in jobs}
        self.assertEqual(len(tags), len(jobs))
        for engine in ("ck3", "vic3", "eu5"):
            for name in matrix.CORE_EFFECTS:
                for stage in ("Ve", "Pi"):
                    self.assertIn(f"{engine}__{name}__{stage}", tags)
            self.assertIn(f"{engine}__dual_hdr__maliang_vfx_vat_clothShadow__Ve", tags)
        for path in (matrix.ROOT / "presets").rglob("*.shader"):
            for name in matrix.ml.parse_effects(path):
                for stage in ("Ve", "Pi"):
                    self.assertIn(f"{path.stem}__{name}__{stage}", tags)
        for tag, profile, defines, pre, entry in jobs:
            self.assertTrue(all(line.count("#define") == 1 for line in defines.splitlines()), tag)
            self.assertIn(" main(", entry, tag)

    def test_missing_inputs_are_not_skipped(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "empty.shader"
            path.write_text("", encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "No Effects"):
                matrix._load_effects(path)
        with patch.object(matrix, "CORE_EFFECTS", ["missing_effect"]):
            with self.assertRaisesRegex(ValueError, "missing_effect"):
                next(matrix._matrix_jobs(False))
        with self.assertRaisesRegex(ValueError, "missing_entry"):
            matrix._job("test", {"VertexShader": "missing_entry"}, "VertexShader", "", {})
        with patch.object(matrix.shutil, "which", return_value=None):
            with self.assertRaisesRegex(SystemExit, "spirv-val"):
                matrix.run_matrix(do_spirv=True)
