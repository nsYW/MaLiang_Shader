import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import maliang_mesh_packer as mp  # noqa: E402
import maliang_vat_packer as vp  # noqa: E402


class TestPackers(unittest.TestCase):
    def test_mesh_packer_full_self_test(self):
        self.assertEqual(mp.run_self_test(), 0)

    def test_vat_packer_self_test_and_quant8x2(self):
        r = subprocess.run([sys.executable, str(ROOT / "tools" / "maliang_vat_packer.py"), "self-test"], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("SELF-TEST PASS", r.stdout)
        for hi, lo in ((0.0, 0.0), (1.0, 1.0), (0.25, 0.75), (0.8, 0.2)):
            packed = vp.pack_quant_8x2(hi, lo)
            v = int(round(packed * 65535.0))
            rec_hi = (v >> 8) / 255.0
            rec_lo = (v & 0xFF) / 255.0
            self.assertAlmostEqual(rec_hi, hi, delta=1.0 / 255.0 + 1e-6)
            self.assertAlmostEqual(rec_lo, lo, delta=1.0 / 255.0 + 1e-6)

    def test_vat_hdr16f_dual_row_dds_layout(self):
        with tempfile.TemporaryDirectory() as td:
            out_dds = Path(td) / "test_vat.dds"
            disp = [
                [(0.0, 0.0, 0.0), (1.0, -2.0, 0.5)],
                [(0.5, 1.5, -1.0), (2.0, 0.0, 1.0)],
                [(0.0, 0.0, 0.0), (0.0, 0.0, 0.0)],
            ]
            nrms = [[(0.0, 1.0, 0.0), (0.0, 0.0, 1.0)] for _ in range(3)]
            amp, w, h = vp.write_vat_dds(disp, out_dds, hdr16f=True, frames_normals=nrms)
            self.assertAlmostEqual(amp, 2.0, places=5)
            self.assertEqual((w, h), (2, 6))
            raw = out_dds.read_bytes()
            self.assertEqual(raw[:4], b"DDS ")
            self.assertEqual(len(raw), 128 + 2 * 6 * 8)
            dds_h, dds_w = struct.unpack_from("<II", raw, 12)
            self.assertEqual((dds_w, dds_h), (2, 6))


if __name__ == "__main__":
    unittest.main()
