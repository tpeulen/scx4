# Project Catch-up: CX4 Integrative Model Restoration and Improvements

**Date**: Thursday, March 19, 2026
**Status**: Restoration complete, new docking features implemented, production run active.

## 1. Restoration After Data Loss
- **Issue**: Missing NMR restraints file (`inputs/restraints/nmr.restraints.cif`) and inconsistent configuration.
- **Fix**: Re-ran the `build_nmr_cif.py` script to regenerate the CIF from internal templates and mapping tables. Successfully restored 216 restraints with NMR naming comments.
- **Verification**: Confirmed the existence and format of the restored file against the original requirements.

## 2. Ligand and Structural Alignment
- **Issue**: Multiple ligands existed in the `inputs/structures/` folder but were not all configured. `HANDOVER.md` indicated a need for much larger initial displacements (500Å) than what was in the default `inputs/config.yaml`.
- **Fix**: 
    - Added `atto655amin` as a mobile component to `inputs/config.yaml`.
    - Verified that NMR-relevant atom names match across both `atto655` and `atto655amin`.
    - Set `init_distance_a` to **500.0Å** (50 nm) for all runs to simulate dye docking from a distance.

## 3. Docking and Convergence Features (Major Improvement)
- **Issue**: Standard MD steps were insufficient to bridge the 500Å gap between host and guest. No automated stopping criteria existed for converged runs.
- **Fixes**:
    - **COM Pulling**: Implemented a harmonic center-of-mass pull restraint between the fixed host and mobile guest in `cgdye/sim/runner.py`. Controlled by the `--com-pull-k` (and `com_pull_k` in `inputs/config.yaml`) parameter.
    - **Convergence Stopping**: Added a `convergence_threshold` check in `multi_restart` mode. The simulation now monitors the average NMR score of the last 10 restarts. If it falls below the threshold (default: 1000.0), the run stops early ("stop when converged").
    - **Increased Sampling Depth**: Bumped `n_steps` to **50,000** per restart and `com_pull_k` to **10.0** to ensure the dye actually docks and satisfies restraints within the allotted time.

## 4. Current State
- **Active Workflow**: A production Snakemake run is currently active in the background.
- **Configuration**:
    - `n_runs`: 50 per ligand
    - `n_restarts`: 1000 (max)
    - `n_steps`: 50,000
    - `convergence_threshold`: 1000.0
- **Goal**: Collect 5000 converged simulation frames per ligand and generate combined occupancy grids (`.mrc`) and projection maps (`.png`).

## 5. Next Steps
- Monitor `stat.0.out` files for each run to confirm the "Converged at restart..." messages.
- Once completed, inspect `output/meta/analysis/combined/` for combined ligand density and structural distributions.

## 6. Migration to Pixi
- **Action**: Migrated project dependency management from Conda to [Pixi](https://pixi.sh).
- **Benefits**: Faster environment resolution, reproducible locks, and task-based execution.
- **Changes**:
    - Created `pixi.toml` with optimized dependency resolution (Python 3.12).
    - Added tasks: `sim`, `sim-progress`, `restore-nmr`, `unlock`, `clean-meta`.
    - Removed `environment.yml` and updated `README.md`.

## 7. Structural Cleanup and Relocation
- **Action**: Organized input and script files for better project structure.
- **Changes**:
    - Moved `config.yaml` to `inputs/config.yaml`.
    - Moved `build_nmr_cif.py` to `scripts/build_nmr_cif.py`.
    - Updated `Snakefile`, `pixi.toml`, and progress wrapper to support explicit config file paths.
    - Updated `scripts/build_nmr_cif.py` to correctly handle relative paths from its new location.
    - Archived all `atto655amin` and legacy output data to `archieve/`.

## 8. Author Metadata Update
- **Action**: Updated author email address in `pixi.toml` to `thomas.peulen@tu-dortmund.de`.

## 9. Testing Framework
- **Action**: Established a comprehensive test suite using `pytest`.
- **Coverage**:
    - **Unit Tests**:
        - `tests/test_io.py`: mmCIF topology reading/writing (round-trip).
        - `tests/test_topology.py`: Component parsing and geometry building.
        - `tests/test_nmr.py`: NMR restraint mmCIF processing.
        - `tests/test_template.py`: cgdye feature template reading/writing.
        - `tests/test_analysis.py`: Axis computation (PCA) and histogram generation.
    - **Integration Tests**:
        - `tests/test_integration.py`: End-to-end short runs for `hybrid_md_mc`, `multi_restart`, and `simple_md` modes, verifying output file generation and CLI stability.
- **Usage**: `pixi run test` executes the full suite.

## 10. Cross-Platform & Docker Support
- **Action**: Enabled explicit support for Linux environments.
- **Changes**:
    - Added `linux-64` to `platforms` in `pixi.toml` and updated `pixi.lock`.
    - Reordered channels (`conda-forge` priority) to fix Linux dependency resolution for `imp`.
    - Created `Dockerfile` based on `ghcr.io/prefix-dev/pixi:latest`.
    - Added Docker build/run instructions to `README.md`.
