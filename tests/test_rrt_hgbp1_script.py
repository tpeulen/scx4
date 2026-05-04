#!/usr/bin/env python3

import os
import subprocess
import tempfile
import unittest

import RMF


class TestHGBP1RRTScript(unittest.TestCase):
    def _run_case(self, extra_args):
        script = "scripts/rrt_hgbp1_site481.py"
        if not os.path.exists(script):
            self.skipTest(f"{script} not found")

        required_inputs = [
            "inputs/structures/1DG3.pdb",
            "FRETpredict/FRETpredict/lib/A48_C1R.pdb",
            "inputs/structures/alexa488_r48.mol2",
        ]
        missing = [p for p in required_inputs if not os.path.exists(p)]
        if missing:
            self.skipTest(f"Missing required input files: {missing}")

        with tempfile.TemporaryDirectory() as tmpdir:
            out_rmf = os.path.join(tmpdir, "trajectory.rmf3")
            cmd = [
                "python",
                script,
                "--n-iter",
                "4",
                "--output-rmf",
                out_rmf,
            ] + list(extra_args)
            env = os.environ.copy()
            env["PYTHONPATH"] = "."
            result = subprocess.run(
                cmd,
                env=env,
                capture_output=True,
                text=True,
                timeout=180,
            )

            self.assertEqual(result.returncode, 0, msg=result.stderr)
            self.assertIn("RRT(IMP.kinematics", result.stdout)
            self.assertTrue(os.path.exists(out_rmf))

            fh = RMF.open_rmf_file_read_only(out_rmf)
            self.assertGreater(fh.get_number_of_frames(), 1)
            return result.stdout

    def test_hgbp1_rrt_script_writes_multiframe_rmf(self):
        out = self._run_case([])
        self.assertIn("Protein obstacles: resolution=1", out)

    def test_hgbp1_rrt_script_atomistic_option(self):
        out = self._run_case(
            ["--protein-resolution", "0", "--interaction-sphere", "25.0"]
        )
        self.assertIn("Protein obstacles: resolution=0", out)

    def test_hgbp1_rrt_script_closepair_backend(self):
        out = self._run_case(["--collision-backend", "closepair"])
        self.assertIn("Collision backend: closepair", out)


if __name__ == "__main__":
    unittest.main()
