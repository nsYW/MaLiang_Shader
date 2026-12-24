import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


class TestPrebakedLUTs(unittest.TestCase):
    def test_verify_luts_physical_invariants(self):
        r = subprocess.run([sys.executable, str(ROOT / "tools" / "bake_luts.py"), "--verify"], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("LUT VERIFY PASS", r.stdout)


if __name__ == "__main__":
    unittest.main()
