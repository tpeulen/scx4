# Research: IMP Rotamer Library for Dye Labeling

**Date**: 2026-03-30
**Status**: Research complete, implementation planning

---

## 1. Problem Statement

Build an IMP-native system that creates coarse-grained (CG) representations of fluorescent dyes attached to protein labeling sites, samples their accessible conformational space, and generates rotamer libraries. The system replaces MDAnalysis/FRETpredict dependencies with pure IMP, uses mmCIF for all structural/force-field data, and supports multiple sampling strategies (RRT, Langevin, MC).

---

## 2. Source Codebases Analyzed

### 2.1 IMP (`/Users/tpeulen/dev/imp`)

**Key APIs for this project:**

| Module | Classes | Purpose |
|--------|---------|---------|
| `IMP.kernel` | `Model`, `Particle`, `RestraintSet` | Core model |
| `IMP.core` | `XYZ`, `XYZR`, `RigidBody`, `Harmonic`, `Cosine`, `DistanceRestraint`, `AngleRestraint`, `DihedralRestraint`, `SoftSpherePairScore`, `ConjugateGradients`, `MonteCarlo`, `RigidBodyMover`, `BallMover` | Geometry, restraints, sampling |
| `IMP.atom` | `Hierarchy`, `Atom`, `Residue`, `Chain`, `Mass`, `read_mol2`, `read_pdb_any`, `write_pdb`, `get_by_type`, `get_leaves`, `Selection`, `Bonded`, `Bond`, `CenterOfMass`, `MolecularDynamics`, `LangevinThermostatOptimizerState` | Molecular representation, I/O, MD |
| `IMP.algebra` | `Vector3D`, `Transformation3D`, `Rotation3D`, `ReferenceFrame3D`, `Sphere3D`, `get_random_rotation_3d`, `BoundingBox3D` | Linear algebra |
| `IMP.container` | `ListPairContainer`, `ClosePairContainer`, `AllPairContainer`, `PairsRestraint` | Pair management |
| `IMP.rmf` | `create_rmf_file`, `add_hierarchies`, `save_frame`, `load_frame` | Trajectory I/O |
| `IMP.rotamer` | `RotamerLibrary`, `RotamerCalculator`, `ResidueRotamer` | Side-chain rotamers (reference only) |
| `IMP.atom` | `CHARMMParameters`, `CHARMMTopology`, `CHARMMStereochemistryRestraint` | CHARMM force field |

**Rigid body approach in cgdye**: cgdye does NOT use IMP `RigidBody` decorators. Instead, it manually moves all atom coordinates for MC steps to avoid conflicts with MD integration. This pattern should be preserved.

**Hierarchical representation**: IMP `atom.Hierarchy` provides a tree: State > Molecule > Chain > Domain/Fragment > Residue > Atom. The `Fragment` decorator enables CG beads spanning multiple atoms/residues.

### 2.2 FRETpredict (`/Users/tpeulen/dev/FRETpredict`)

**Rotamer library data format (per dye):**
- `{DYE}_{LINKER}.pdb` — topology: 2 residues (dye + linker), atoms with C/N/O/S/H elements only
- `{DYE}_{LINKER}_cutoffN.dcd` — trajectory: one frame per rotamer, coordinates in local backbone frame
- `{DYE}_{LINKER}_cutoffN_weights.txt` — population weights (one float per rotamer)
- `libraries.yml` — registry mapping human-readable names to filenames, transition dipole atoms (`mu`), center atom (`r`), charged atoms (`positive`, `negative`)

**Available dyes (33 dye+linker combos):**
- AlexaFluor: 350, 488, 532, 568, 594, 647
- ATTO: 390, 425, 465, 488, 495, 520, 610, Thio12
- Lumiprobe: Cy3b, Cy5.5, Cy7.5
- CF660R
- Linker types: C1R (Cys, 1-rotamer), C2R (Cys, 2-rotamer), C3R (Cys, 3-rotamer), L1R (Lys, 1-rotamer), B1R

**Atom counts per dye**: 49 (AF350+L1R) to 137 (CF660R+combined linker). Dye-only: 29-96 atoms. Elements: C, N, O, S, H only.

**LJ parameters (CHARMM36, 5 atom types):**

| Element | rmin/2 (A) | eps (kcal/mol) |
|---------|------------|----------------|
| C | 2.0245 | -0.0639 |
| N | 1.8929 | -0.1543 |
| O | 1.6930 | -0.1264 |
| S | 2.1000 | -0.4700 |
| H | 0.9836 | -0.0347 |

**Attachment mechanism**: Dye placed on protein via backbone frame superposition:
1. Local frame defined by protein residue CA (origin), N (x-axis), C (yz-plane)
2. All rotamer coordinates transformed by rotation matrix + translation
3. Single tensor operation places all N rotamers simultaneously

**Scoring**: LJ energy between rotamer heavy atoms and protein heavy atoms → Boltzmann weights → combined with prior population weights → partition function Z.

### 2.3 cgdye (`/Users/tpeulen/dev/cgdye`)

**System CIF format (`_ff_*` categories):**
- `_ff_system` — system name
- `_ff_component` — id, mol2_path, pdb_path, role (fixed/mobile)
- `_ff_site` — per-atom: number, id, component, atom_name, serial, radius, mass
- `_ff_group_member` — site ranges for groups
- `_ff_dof_fixed_group` — frozen groups
- `_ff_dof_rb_member` — rigid body groups
- `_ff_dof_md_fixed_member` — MD-frozen groups
- `_ff_sampling` — temperature, friction, timestep, n_steps, etc.
- `_ff_bond/angle/torsion/improper` — topology + force constants
- `_ff_nonbonded` — soft sphere params
- `_atom_site` — embedded PDBx atom records

**Template CIF format (`_cgdye_*` categories):**
- `_cgdye_template` — name
- `_cgdye_feature` — feature_id, type (dof/region), rb, md_fixed, region_color
- `_cgdye_feature_atom` — feature_id, atom_name, occurrence
- `_cgdye_improper` — center_atom, type (ring/pi/flat/orient)

**Force field (cgdye defaults):**

| Type | Key (kcal/mol) | Periodicity | Phase |
|------|----------------|-------------|-------|
| Bond (B1) | 2000 /A^2 | — | — |
| Angle (A1) | 400 /rad^2 | — | — |
| Pi torsion (T_PI) | 12 | 2 | pi |
| Linker torsion (T_LINK) | 1.5 | 3 | 0 |
| Ring improper (I_RING) | 40 | 2 | 0 |
| Pi improper (I_PI) | 180 | 2 | 0 |
| Flat improper (I_FLAT) | 120 | 2 | 0 |
| Orient improper (I_ORIENT) | 220 | 2 | 0 |

**Sampling in cgdye:**
- Hybrid MC/MD: alternating rigid-body MC + Langevin MD blocks
- Manual RB moves (no IMP RigidBody decorator)
- MC scoring: soft sphere + NMR restraints only
- Full scoring: all restraints
- Multi-restart: independent runs with random initial placement

---

## 3. Key Design Decisions

### 3.1 Dye Representation

Dye structures from FRETpredict PDB files must be migrated to a CG representation compatible with the cgdye/mmCIF system. Two levels:

1. **All-atom dye** (for scoring): Load FRETpredict PDB directly into IMP hierarchy via `IMP.atom.read_pdb_any()`. Use for LJ scoring, Boltzmann weighting, and FRET calculations.

2. **CG dye** (for sampling): Reduce to beads: one bead per rigid sub-fragment (ring core = 1 bead, flexible linker = multiple beads, charged groups = optional beads). Store CG topology in system CIF.

### 3.2 mmCIF as Single Source of Truth

All dye data (structure, force field, rotamer library metadata) must be encoded in mmCIF:
- **Dye template CIF**: Extends the `_cgdye_*` format with dye-specific metadata (transition dipole atoms, center atom, charged atoms, linker atoms, ring atoms)
- **System CIF**: Standard `_ff_*` format for the full protein+dye topology
- **Rotamer library CIF**: New `_rotamer_*` categories encoding rotamer coordinates and weights in mmCIF (replacing PDB+DCD+weights.txt triplet)

### 3.3 Sampling: RRT

Rapidly-exploring Random Tree (RRT) is a path-planning algorithm adapted for molecular sampling:

**Algorithm (for dye conformational sampling):**
1. Initialize tree with current dye configuration (root node)
2. Sample a random configuration q_rand (random rigid-body transform + optional internal DOF perturbation)
3. Find nearest node q_near in tree (by configuration distance metric)
4. Extend from q_near toward q_rand by a step delta_q (limited step size)
5. Check if new configuration q_new is collision-free (no steric clashes with protein)
6. If valid, add q_new to tree
7. Repeat until tree fills the accessible volume or reaches max iterations
8. Extract conformations from tree nodes as rotamer library

**Advantages over MC/MD:**
- Systematically explores the full accessible volume
- Naturally handles steric obstacles (protein surface)
- Produces well-distributed conformations
- No equilibration time needed

**IMP implementation approach:**
- Configuration space: rigid-body pose (6 DOF: 3 translation + 3 rotation) of dye relative to attachment site
- Optionally: internal DOF (linker torsion angles)
- Distance metric: weighted RMSD or SE(3) distance
- Collision checking: `IMP.core.SoftSpherePairScore` or excluded volume
- Tree data structure: custom Python class storing `IMP.algebra.Transformation3D` nodes

### 3.4 Sampling: Langevin

Already implemented in cgdye via `IMP.atom.MolecularDynamics` + `LangevinThermostatOptimizerState`. This will be reused directly. The dye is treated as a mobile component with ring_core frozen and linker flexible.

### 3.5 No MDAnalysis Dependency

All FRETpredict data structures must be migrated:
- PDB → `IMP.atom.read_pdb_any()` or direct mmCIF
- DCD trajectory → mmCIF rotamer category or numpy arrays loaded by IMP
- MDAnalysis atom selections → `IMP.atom.Selection`
- `distance_array` → `IMP.core.get_distance()` or direct vector math
- LJ parameters → encoded in mmCIF, applied via IMP restraints

---

## 4. Architecture Overview

```
cgdye/
├── cgdye/
│   ├── io/
│   │   ├── cif.py              # existing: system CIF I/O
│   │   ├── template_cif.py     # existing: template CIF I/O
│   │   ├── nmr_cif.py          # existing: NMR restraint CIF
│   │   └── rotamer_cif.py      # NEW: rotamer library CIF I/O
│   ├── topology/
│   │   ├── builder.py          # existing: topology builder (extend for dyes)
│   │   └── dye.py              # NEW: dye component builder (from FRETpredict PDB)
│   ├── labeling/
│   │   ├── __init__.py
│   │   ├── attachment.py       # NEW: protein attachment site resolution
│   │   └── backbone_frame.py   # NEW: local backbone frame computation
│   ├── sampling/
│   │   ├── __init__.py
│   │   ├── rrt.py              # NEW: RRT sampler
│   │   ├── langevin.py         # NEW: Langevin sampler (refactored from runner.py)
│   │   └── scoring.py          # NEW: LJ + Boltzmann scoring for rotamers
│   ├── rotamer/
│   │   ├── __init__.py
│   │   ├── library.py          # NEW: rotamer library (IMP-native)
│   │   └── generate.py         # NEW: rotamer library generation from sampling
│   └── sim/
│       └── runner.py           # existing: will be extended
├── inputs/
│   └── dyes/                   # NEW: migrated dye data in mmCIF
│       ├── dyes.cif            # dye registry + metadata
│       └── {dye}/              # per-dye directories
│           ├── structure.cif   # dye+linker structure
│           └── template.cif    # dye template with features/impropers
└── scripts/
    ├── label_protein.py        # NEW: attach dyes to protein
    ├── sample_dye_rrt.py       # NEW: RRT sampling
    └── generate_rotamers.py    # NEW: rotamer library generation
```

---

## 5. Data Migration: FRETpredict → mmCIF

### 5.1 Dye Registry CIF (`inputs/dyes/dyes.cif`)

New mmCIF categories:
```
_dye.id
_dye.name
_dye.resname
_dye.linker_type
_dye.n_atoms
_dye.center_atom       # atom name for r (dye center)
_dye.dipole_atom_1     # mu[0]
_dye.dipole_atom_2     # mu[1]
_dye.positive_atoms    # comma-separated atom names
_dye.negative_atoms    # comma-separated atom names
```

### 5.2 Per-Dye Structure CIF

Standard `_atom_site` records from the FRETpredict PDB, plus custom categories:
```
_dye_linker.atom_name
_dye_linker.element
_dye_linker.role        # "backbone_N", "backbone_CA", "backbone_C", "linker", "dye_core", "dye_peripheral"
_dye_linker.charge      # optional partial charge
```

### 5.3 Rotamer Library CIF

Replacing DCD + weights.txt:
```
loop_
_rotamer.id
_rotamer.weight
1  0.032
2  0.018
...

loop_
_rotamer_coords.rotamer_id
_rotamer_coords.atom_name
_rotamer_coords.x
_rotamer_coords.y
_rotamer_coords.z
1  C1  2.402 -15.005 10.998
1  C2  1.102 -14.525 10.128
...
```

This is more verbose than DCD but fully self-contained in a single mmCIF file and readable without external libraries.

---

## 6. RRT Algorithm Detail

### 6.1 Configuration Space

For a dye attached at a protein residue:

| DOF | Description | Range |
|-----|-------------|-------|
| theta | Polar angle from backbone normal | [0, pi] |
| phi | Azimuthal angle around CA | [0, 2*pi] |
| r | Distance from CA | [3, 20] A |
| alpha | Dye rotation axis angle 1 | [0, pi] |
| beta | Dye rotation axis angle 2 | [0, 2*pi] |
| gamma | Dye rotation around own axis | [0, 2*pi] |

Plus optional internal DOFs (linker torsions).

### 6.2 Distance Metric

SE(3) distance combining translational and rotational components:
```
d(q1, q2) = ||t1 - t2||^2 + w * ||R1 - R2||_F^2
```
where w balances translation vs rotation contribution.

### 6.3 Collision Checking

For each candidate configuration:
1. Place dye atoms via transformation
2. Compute pairwise distances between dye heavy atoms and protein heavy atoms
3. If any distance < sum of VDW radii * collision_factor (e.g., 0.75): reject
4. Otherwise: accept

Implemented via `IMP.core.SoftSpherePairScore` with a hard cutoff.

### 6.4 Tree Extraction

After RRT fills the accessible volume:
1. Cluster tree nodes by spatial proximity (k-means on translation + rotation)
2. Select representative node per cluster (highest Boltzmann weight or closest to centroid)
3. Export as rotamer library with weights proportional to cluster population

---

## 7. Boltzmann Scoring

LJ interaction between dye rotamer and protein, computed in IMP:

```python
# Per rotamer:
# For each dye-protein heavy atom pair:
#   eps_ij = sqrt(eps_dye * eps_protein)
#   rmin_ij = rmin_dye + rmin_protein
#   E_LJ = eps_ij * [(rmin_ij/r)^12 - 2*(rmin_ij/r)^6]
# E_total = sum of all pair energies
# boltzmann_weight = exp(-E_total / (R * T))
# prob = library_weight * boltzmann_weight / Z
```

Parameters from CHARMM36 (5 atom types), stored in mmCIF.
