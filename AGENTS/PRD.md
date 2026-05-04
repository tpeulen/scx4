# PRD: IMP-Native Dye Rotamer Library System

**Project**: cgdye rotamer extension
**Date**: 2026-03-30
**Status**: Planning

---

## Vision

Build an IMP-only system that attaches CG fluorescent dyes to protein labeling sites, samples their conformational space via RRT and Langevin dynamics, and generates kinetic rotamer libraries stored in compact mmCIF/RMF formats. This system eliminates external tool dependencies (MDAnalysis) and provides high-performance prediction of FRET observables and time-dependent kinetics (quenching, anisotropy).

## Goals

1. **Native IMP Attachment**: Rapid placement of dyes on protein structures using local backbone reference frames.
2. **Advanced Sampling**: Implement RRT (Rapidly-exploring Random Trees) for accessible volume mapping and internal-DOF stochastic walks for kinetic ensembles.
3. **Kinetic Rotamer Libraries**: Generate clustered rotamer libraries that include transition matrices for time-dependent modeling.
4. **Compact I/O**: Use mmCIF for topology/force-fields and RMF for rotamer libraries and trajectories.
5. **Data Migration**: Provide tools to convert existing reference data (PDB/DCD) to the new native formats.

## Roadmap

### Phase 0: Data Infrastructure
- [x] Convert reference dye PDBs to mmCIF structure files.
- [x] Define dye template CIF format for features and improper centers.
- [x] Create a registry of dyes with metadata (dipole, center, charges).
- [x] Implement RMF-based rotamer library I/O.

### Phase 1: Attachment & Placement
- [x] Compute local backbone reference frames (CA, N, C).
- [x] Resolve protein labeling sites from chain/residue indices.
- [x] Transform and place dye coordinates onto proteins.
- [x] Support multi-dye labeling.

### Phase 2: Topology & Scoring
- [x] Build dye connectivity and system-wide topology from mmCIF.
- [x] Encode LJ parameters (CHARMM36) in mmCIF.
- [x] Implement per-element LJ scoring with 1-2/1-3/1-4 exclusions.
- [x] Benchmark correctness against reference implementations.

### Phase 3: RRT Sampling
- [x] Implement IMP-native RRT for conformational sampling.
- [x] Define 6D transform + internal DOF configuration space.
- [x] Integration with coarse-grained protein collision detection.

### Phase 4: Kinetic Ensembles (Langevin Replacement)
- [x] Implement Internal-DOF stochastic walk (angles + dihedrals).
- [x] Generate time-ordered trajectories for kinetic analysis.
- [x] Verify rigid dye core preservation.

### Phase 5: Rotamer Generation
- [x] Implement RMSD-based conformational clustering.
- [x] Calculate Boltzmann weights for clustered states.
- [x] Generate RMF-formatted rotamer libraries.

### Phase 6: Kinetic Rotamers
- [x] Track cluster-to-cluster transitions during sampling.
- [x] Store transition matrices in RMF libraries.
- [x] Reconstruct time-ordered trajectories from libraries.

## Success Criteria

1. All 33 reference dyes loadable and attachable using pure IMP.
2. Rotamer library storage is >5x more compact than ASCII formats.
3. RRT/Stochastic sampling covers conformational diversity comparable to reference MD.
4. Generated rotamer libraries cross-validate with external references within 10% for distance distributions.
5. Zero MDAnalysis imports in core runtime code.
6. All tests pass via `pixi run test`.
