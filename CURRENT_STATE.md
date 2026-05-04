# cgdye Project State (2026-03-31)

## Overview

This project builds an IMP-native dye-labeling and sampling pipeline for dye attachment to proteins. The core objective is to generate **kinetic rotamer libraries** from stochastic sampling (Internal-DOF walks) that allow:
1. Computation of rotational correlation times.
2. Reconstruction of time-ordered trajectories from clustered states.
3. High-performance clash detection and statistical weighting.

## Current Architecture

### Core Modules
- `cgdye/labeling/attachment.py` — dye attachment using reference-compatible backbone frame transform
- `cgdye/topology/builder.py` — builds system CIF from MOL2+template
- `cgdye/sampling/library_gen.py` — **Kinetic Rotamer** generation (clustering + Boltzmann + transitions)
- `cgdye/sampling/scoring.py` — LJ pair scoring with CHARMM36 parameters
- `cgdye/io/rotamer_rmf.py` — RMF-based rotamer library I/O (compact and efficient)

### Scripts
- `scripts/langevin_hgbp1_site481.py` — Internal-DOF stochastic walk (angles + dihedrals)
- `scripts/generate_all_libraries.py` — Batch generate RMF rotamer libraries
- `scripts/rotamer_hgbp1_site481.py` — Rotamer library sampling from RMF files
- `scripts/rrt_hgbp1_site481.py` — internal-DOF RRT sampling for linker torsions

## What's Working

1. **Phase 0-1**: System building, topology, LJ scoring ✓
2. **Phase 2**: Stage 2 benchmark vs reference correctness ✓
3. **Phase 3-4**: RRT and Stochastic sampling (internal DOFs) ✓
4. **Phase 5**: Rotamer Library Generation
   - Core clustering logic (`cgdye/sampling/clustering.py`)
   - Boltzmann weighting (`cgdye/sampling/boltzmann.py`)
   - **RMF-based storage** (`cgdye/io/rotamer_rmf.py`) ✓
   - Library generation CLI (`scripts/generate_all_libraries.py`) ✓
5. **Phase 6: Kinetic Rotamers**
   - Transition count matrix generation during sampling ✓
   - RMF-based kinetic storage (static `transition_matrix` on root node) ✓
   - Trajectory reconstruction utility (`cgdye/sampling/kinetic.py`) ✓
   - Reconstruction CLI (`scripts/reconstruct_kinetic_trajectory.py`) ✓

## Kinetic Requirements

The rotamer library is now **kinetic**:
- Cluster transitions are tracked during sampling.
- Store a **Transition Matrix** alongside the rotamers in the RMF file.
- Enable trajectory reconstruction by hopping between clustered states.

## Next Step for Next Agent

The next agent should:

1. **Clustering Optimization**: Improve the clustering algorithm (e.g., K-means or better thresholding) to handle larger conformational ensembles.
2. **End-to-End Pipeline**: Unified CLI for protein-dye labeling + kinetic sampling.
3. **Test Infrastructure**: Restore missing template files (cx4.template.cif, etc.) to fix failing tests.
4. **Attachment Efficiency**: Further optimize `attachment.py` using `IMP.atom.Selection` for faster site resolution in very large proteins.

## Completed by Previous Agent (2026-03-31)

- **Force-field bundling**: Dye LJ parameters are now stored directly in the system mmCIF.
- **Metropolis Acceptance**: Updated `LinkerSampler.sample` to use Metropolis-Hastings acceptance based on internal energy.
- **System Abstraction**: Created `System` class in `cgdye/system.py`.
- **Rotational Correlation**: Added utility and CLI to compute correlation times from kinetic rotamer libraries.

## Key Files for Next Agent

- `scripts/rrt_hgbp1_site481.py` — linker-torsion RRT
- `scripts/rotamer_hgbp1_site481.py` — rotamer library sampling
- `scripts/langevin_hgbp1_site481.py` — fixed internal-DOF stochastic walk
- `tests/test_langevin_hgbp1_script.py` — verified test for internal-DOF sampling correctness

## Output Directories

- `output/test_runs/hgbp1_1dg3_site481/rrt/` — RRT trajectories
- `output/test_runs/hgbp1_1dg3_site481/rotamer/` — rotamer trajectories
- `cgdye/templates/rotamer/` — Kinetic Rotamer Libraries (RMF)

## PROGRESS.TXT Summary

```
[1.6] DONE | 2026-03-31 | Optional label-site side-chain stripping
[3.9] DONE | 2026-03-31 | hGBP1 site481 IMP.kinematics.RRT with custom DOFsSampler
[3.10] DONE | 2026-03-31 | Protein coarse-graining + interaction sphere
[3.12] DONE | 2026-03-31 | Rotamer approach (reference-backed)
[3.13] DONE | 2026-03-31 | Rotamer RMF annotation
[4.1] DONE | 2026-03-31 | Langevin script replacement
[4.3] DONE | 2026-03-31 | Langevin CLI
[4.4] DONE | 2026-03-31 | Langevin integration test
[6.8] DONE | 2026-03-31 | IMP speed benchmark
```

## Commands for Testing

```bash
# RRT (linker torsions only)
python scripts/rrt_hgbp1_site481.py --n-iter 200 --protein-resolution 1 --output-rmf output/test_runs/hgbp1_1dg3_site481/rrt/trajectory_n200.rmf3

# Rotamer sampling
python scripts/rotamer_hgbp1_site481.py --n-samples 20 --output-rmf output/test_runs/hgbp1_1dg3_site481/rotamer/trajectory_n20.rmf3
```
