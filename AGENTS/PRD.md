# PRD: IMP-Native Dye Rotamer Library System

**Project**: cgdye rotamer extension
**Date**: 2026-03-30
**Status**: Planning

---

## Vision

Build an IMP-only system that attaches CG fluorescent dyes to protein labeling sites, samples their conformational space (RRT, Langevin), scores poses (LJ/Boltzmann), and outputs rotamer libraries — all encoded in mmCIF, with no MDAnalysis dependency.

---

## Objectives

1. **RRT sampling of dye on protein in IMP** — explore accessible volume via rapidly-exploring random tree
2. **Rotamer library generation in IMP** — cluster sampled conformations, score, export as mmCIF library
3. **Langevin sampling of dye** — MD-based exploration as alternative to RRT (refactor from existing runner.py)
4. **mmCIF-native dye data** — all dye structures, force fields, and rotamer libraries stored in mmCIF
5. **FRETpredict data migration** — convert PDB/DCD/weights/YAML to mmCIF using IMP I/O only

---

## Tasks

### Phase 0: Foundation

| # | Task | Description | Files |
|---|------|-------------|-------|
| 0.1 | Create `PROGRESS.TXT` | Initialize tracking file | `PROGRESS.TXT` |
| 0.2 | Migrate one dye PDB to mmCIF | Convert `A48_C1R.pdb` from FRETpredict to `_atom_site` mmCIF using `IMP.atom.read_pdb_any()` + custom writer | `scripts/convert_dye_pdb.py`, `inputs/dyes/A48_C1R/structure.cif` |
| 0.3 | Define dye template CIF format | Extend `_cgdye_*` categories with dye-specific fields: `backbone_atoms`, `dipole_atoms`, `center_atom`, `charged_atoms`, `linker_atoms` | `inputs/dyes/A48_C1R/template.cif` |
| 0.4 | Write dye template I/O | Extend `cgdye/io/template_cif.py` to read/write dye template categories | `cgdye/io/template_cif.py` |
| 0.5 | Create dye registry CIF | Single mmCIF listing all available dyes with metadata (name, resname, linker_type, dipole atoms, center atom, charged atoms) | `inputs/dyes/dyes.cif`, `cgdye/io/rotamer_cif.py` |
| 0.6 | Migrate all FRETpredict dye PDBs | Batch convert all 33 dye PDBs to mmCIF structure files | `scripts/convert_all_dyes.py` |
| 0.7 | Write tests for Phase 0 | Round-trip tests: read PDB → write CIF → read CIF, verify atom counts, positions, template features | `tests/test_dye_io.py` |

### Phase 1: Protein Attachment

| # | Task | Description | Files |
|---|------|-------------|-------|
| 1.1 | Backbone frame computation | Given a protein hierarchy and residue selection, compute the local reference frame (CA=origin, N=x, C→yz) as `IMP.algebra.ReferenceFrame3D` | `cgdye/labeling/backbone_frame.py` |
| 1.2 | Attachment site resolver | Map user-specified residue (chain+resnum) to IMP particles, extract CA/N/C atoms | `cgdye/labeling/attachment.py` |
| 1.3 | Dye placement on protein | Transform dye+linker from local frame to protein backbone frame using `IMP.algebra.Transformation3D` | `cgdye/labeling/attachment.py` |
| 1.4 | Multi-dye attachment | Support attaching 2+ dyes at different residues on the same protein | `cgdye/labeling/attachment.py` |
| 1.5 | Write tests for Phase 1 | Test frame computation, dye placement, round-trip coordinate agreement with FRETpredict | `tests/test_attachment.py` |

### Phase 2: Dye Topology & Force Field

| # | Task | Description | Files |
|---|------|-------------|-------|
| 2.1 | Dye topology builder | From dye mmCIF structure + template, generate bonds/angles/dihedrals/impropers in `_ff_*` format | `cgdye/topology/dye.py` |
| 2.2 | LJ parameter encoding in mmCIF | Add `_ff_lj_type` category: element → rmin/2, epsilon | `cgdye/io/cif.py` |
| 2.3 | Combined protein+dye system CIF | Merge protein hierarchy with attached dye(s) into a single system CIF | `cgdye/topology/builder.py` (extend) |
| 2.4 | IMP restraint builder for dye | Create distance/angle/dihedral/improper restraints from system CIF (reuse existing pattern from runner.py) | `cgdye/sim/runner.py` (extend) |
| 2.5 | LJ pair scoring in IMP | Implement `SoftSpherePairScore` or custom pair score using CHARMM36 LJ parameters for dye-protein interactions | `cgdye/sampling/scoring.py` |
| 2.6 | Exclusion list for dye | Auto-generate 1-2/1-3/1-4 exclusions from dye bond topology | `cgdye/sampling/scoring.py` |
| 2.7 | Write tests for Phase 2 | Verify topology generation, restraint counts, LJ energy values against known FRETpredict results | `tests/test_dye_topology.py` |

### Phase 3: RRT Sampling

| # | Task | Description | Files |
|---|------|-------------|-------|
| 3.1 | RRT tree data structure | Node stores `Transformation3D`, parent index, score. Tree supports nearest-neighbor search. | `cgdye/sampling/rrt.py` |
| 3.2 | Configuration space definition | 6-DOF: (theta, phi, r) for translation + (alpha, beta, gamma) for rotation. Optionally linker torsions. | `cgdye/sampling/rrt.py` |
| 3.3 | Distance metric | SE(3) distance: `d = ||t1-t2||^2 + w * ||R1-R2||_F^2` | `cgdye/sampling/rrt.py` |
| 3.4 | Collision checker | Given a candidate transform, place dye atoms, check pairwise distances against VDW cutoff | `cgdye/sampling/rrt.py` |
| 3.5 | RRT grow step | Sample random config → find nearest → extend by step_size → collision check → add if valid | `cgdye/sampling/rrt.py` |
| 3.6 | RRT main loop | Run N iterations, collect tree, extract conformations | `cgdye/sampling/rrt.py` |
| 3.7 | RRT CLI | `scripts/sample_dye_rrt.py`: protein PDB + dye CIF + residue → RRT → RMF trajectory + stats | `scripts/sample_dye_rrt.py` |
| 3.8 | Write tests for Phase 3 | Test tree operations, collision checking, compare RRT output coverage against FRETpredict rotamer spread | `tests/test_rrt.py` |

### Phase 4: Langevin Sampling

| # | Task | Description | Files |
|---|------|-------------|-------|
| 4.1 | Refactor Langevin from runner.py | Extract MD setup (model, restraints, thermostat, integrator) into standalone module | `cgdye/sampling/langevin.py` |
| 4.2 | Dye-specific Langevin config | Ring core frozen, linker flexible, sphere restraint around attachment site | `cgdye/sampling/langevin.py` |
| 4.3 | Langevin CLI | `scripts/sample_dye_langevin.py`: protein + dye → MD → trajectory | `scripts/sample_dye_langevin.py` |
| 4.4 | Write tests for Phase 4 | Short MD run, verify energy decrease, trajectory output | `tests/test_langevin_dye.py` |

### Phase 5: Rotamer Library Generation

| # | Task | Description | Files |
|---|------|-------------|-------|
| 5.1 | Conformation clustering | Cluster sampled conformations (from RRT or Langevin) by RMSD using k-means or hierarchical | `cgdye/rotamer/generate.py` |
| 5.2 | Boltzmann scoring | LJ energy per cluster representative × population weight → Boltzmann probability | `cgdye/rotamer/generate.py` |
| 5.3 | Rotamer library CIF writer | Write `_rotamer` and `_rotamer_coords` categories to mmCIF | `cgdye/io/rotamer_cif.py` |
| 5.4 | Rotamer library CIF reader | Read rotamer library back into IMP (coordinates as numpy array, weights) | `cgdye/io/rotamer_cif.py` |
| 5.5 | Generate all libraries CLI | `scripts/generate_rotamers.py`: batch generate libraries for all dyes at all residues | `scripts/generate_rotamers.py` |
| 5.6 | Write tests for Phase 5 | Round-trip: generate library → write CIF → read CIF → verify weights, coordinates | `tests/test_rotamer_library.py` |

### Phase 6: Integration & Validation

| # | Task | Description | Files |
|---|------|-------------|-------|
| 6.1 | End-to-end pipeline test | Protein PDB → attach dye → RRT sample → cluster → rotamer library CIF → verify | `tests/test_e2e_rotamer.py` |
| 6.2 | Cross-validation with FRETpredict | Run same dye+protein through both systems, compare distance distributions and k2 values | `tests/test_cross_validation.py` |
| 6.3 | Snakemake workflow update | Add dye-rotamer rules to Snakefile | `Snakefile` |
| 6.4 | Documentation | Update AGENTS.md, SAMPLING.md, METHODS.md | `AGENTS/` |
| 6.5 | Update AGENTS.md | Add rotamer/dye labeling section to main agent guide | `agents.md` |

---

## Dependencies Between Phases

```
Phase 0 (Foundation)
    ↓
Phase 1 (Attachment) ← needs 0.2, 0.3, 0.4
    ↓
Phase 2 (Topology/FF) ← needs 0.5, 1.1-1.3
    ↓
Phase 3 (RRT) ← needs 2.3, 2.5      Phase 4 (Langevin) ← needs 2.3, 2.4
    ↓                                      ↓
Phase 5 (Rotamer Gen) ← needs 3.6 or 4.3
    ↓
Phase 6 (Integration) ← needs 5.4
```

Phases 3 and 4 are independent and can be developed in parallel.

---

## Success Criteria

1. All 33 FRETpredict dyes loadable from mmCIF into IMP
2. RRT fills dye accessible volume in < 10 min for a single residue on a 200-residue protein
3. Langevin sampling produces conformational diversity comparable to cgdye MC/MD
4. Generated rotamer libraries cross-validate with FRETpredict within 10% for distance distributions
5. Zero MDAnalysis imports in all new code — IMP and ihm only
6. All tests pass via `pixi run test`
