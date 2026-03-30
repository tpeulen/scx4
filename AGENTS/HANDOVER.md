# Handover Notes

Date: 2026-02-28

## Current state

- Active script: `md_02_change.py`
- Output root is versioned automatically from script name:
  - `md_01_change.py` -> `traj01`
  - `md_02_change.py` -> `traj02`
- `md_02_change.py` is configured to use IMP path for production runs in this workflow.
- Initial ATTO placement is randomized as a rigid body before MD.
- Current init displacement is fixed at `500 A` (`50 nm`):
  - `INIT_OFFSET_MIN = 500.0`
  - `INIT_OFFSET_MAX = 500.0`
- SCX4 is fixed during MD (not randomized as a whole).
- Sphere tether is intentionally relaxed:
  - `SPHERE_R = 550.0 A`
  - `SPHERE_K = 0.05 kcal/mol/A^2`
- Initial frame is written to RMF as `"init"` before MD loop frames.

## User requirements captured

- Always remove output folder before re-running MD.
- ATTO should start from far away and fly in from outside (>= `30 nm`).
- SCX4 SO3 groups should remain at correct starting positions (no accidental randomization artifact).

## Last full run

- Command pattern used:
  - remove `traj02`
  - recreate `traj02`
  - run `md_02_change.py`
- Run reported:
  - `host-guest COM=500.00 A`, `clashes=0` for both ATTO systems
- Output files generated:
  - `traj02/cx4_atto655_imp/traj.rmf3`
  - `traj02/cx4_atto655_imp/md.log`
  - `traj02/cx4_atto655amin_imp/traj.rmf3`
  - `traj02/cx4_atto655amin_imp/md.log`

## Open concern from user

- User still reports initialization appears wrong in visualization.
- Likely next debugging target:
  - Verify viewer frame selection (`init` frame vs later frames)
  - Verify SCX4 coordinate integrity at `init`
  - Check if any restraints/minimization rapidly collapse geometry before first inspected frame
