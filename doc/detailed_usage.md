# Detailed Usage Instructions

This document provides detailed technical instructions for building systems, running ad-hoc simulations, and understanding the project's architecture.

## 1. Building System CIFs

The system is built from components (macromolecules and ligands). To build a unified mmCIF system file:

```bash
pixi run build-system
```

Or manually using the script:

```bash
python scripts/build_site_system_cif.py \
  --component name=hgbp1,mol2=inputs/structures/1DG3.mol2,role=fixed \
  --component name=alexa488,mol2=inputs/structures/alexa488_r48.mol2,role=mobile \
  --output-cif output/systems/hgbp1_alexa488.system.cif
```

## 2. Kinetic Sampling (Langevin / Internal-DOF)

To generate a time-ordered stochastic walk of the dye linker (angles + dihedrals) while keeping the protein fixed:

```bash
python scripts/langevin_hgbp1_site481.py \
  --n-steps 5000 \
  --write-every 50 \
  --step-size 0.1 \
  --output-rmf output/test_runs/hgbp1_site481_langevin.rmf3
```

## 3. Kinetic Rotamer Reconstruction

Once a kinetic rotamer library is generated (e.g., via `scripts/generate_all_libraries.py`), you can reconstruct long trajectories by sampling the transition matrix:

```bash
python scripts/reconstruct_kinetic_trajectory.py \
    --lib-rmf cgdye/templates/rotamer/alexa488.rmf3 \
    --n-frames 1000 \
    --output-rmf output/trajs/reconstructed_alexa488.rmf3
```

## 4. How Kinetic Rotamers Work

Standard rotamer libraries are static ensembles of conformations with associated Boltzmann weights. **Kinetic Rotamers** in `cgdye` extend this by capturing the time-ordered connectivity between states.

### 1. Transition Matrix
During the stochastic walk (sampling), every time the system moves from one conformation to another, the transition is recorded. After clustering these conformations into discrete "rotamer states", we build a **Transition Matrix** $T$:
- $T_{ij}$ = number of times the system jumped from state $i$ to state $j$.
- This matrix is stored as static data in the `.rmf3` library file.

### 2. Kinetic Trajectory Reconstruction
The transition counts are converted into a probability matrix $P$:
$$P_{ij} = \frac{T_{ij}}{\sum_k T_{ik}}$$
where $P_{ij}$ is the probability of moving to state $j$ given the system is currently in state $i$. By performing a random walk on this matrix, we can reconstruct a time-ordered trajectory that obeys the sampled kinetics.

### 3. Applications
- **Rotational Correlation Times**: By analyzing the decay of the transition matrix eigenvalues or performing autocorrelation analysis on reconstructed trajectories, one can estimate the rotational speed of the dye.
- **Time-Dependent FRET**: Enables modeling of quenching and anisotropy by knowing exactly how long a dye spends in specific orientations relative to the protein.

## 5. FRET Efficiency Regimes

The package supports calculating FRET efficiency in three different regimes, depending on the relative timescales of dye rotation and fluorescence lifetime:

### 1. Static Regime
Assumes dye rotation is much slower than the fluorescence lifetime. Efficiency is calculated for each rotamer pair individually and then averaged:
$$\langle E \rangle_{static} = \sum_{ij} w_{ij} \frac{1}{1 + \frac{2}{3} \frac{(r_{ij}/R_0)^6}{\kappa^2_{ij}}}$$

### 2. Dynamic Regime
Assumes dye rotation is fast enough to sample orientations, but distance remains relatively constant. This corresponds to the standard "Dynamic" regime in many models:
$$\langle E \rangle_{dynamic} = \sum_{ij} w_{ij} \frac{1}{1 + \frac{2}{3} \frac{(r_{ij}/R_0)^6}{\langle \kappa^2 \rangle}}$$

### 3. Dynamic+ Regime
Assumes both dye rotation and linker flexibility are much faster than the fluorescence lifetime. Efficiency is calculated from the average FRET rate:
$$\langle E \rangle_{dynamic+} = \frac{\langle k_{FRET} \rangle}{\langle k_{FRET} \rangle + k_{rad}}$$
where $\langle k_{FRET} \rangle \propto \langle \kappa^2 r^{-6} \rangle$.

## 6. Current System CIF Format

System files (`output/systems/*.system.cif`) now include:

- Embedded `_atom_site` coordinates so the file opens directly in PyMOL.
- Compact `_ff_site.site_no` mapping table.
- Numeric connectivity loops (`_ff_bond.n1/n2`, `_ff_angle.n1/n2/n3`, etc.).

### Visualization

To open a generated system file in PyMOL:

```bash
pymol output/systems/hgbp1_alexa488.system.cif
```

## 5. Key File Descriptions

- `scripts/md.py`: Main simulation entrypoint.
- `scripts/build_site_system_cif.py`: Build/rebuild system CIF files.
- `scripts/analyze_density_grids.py`: Occupancy/profile analysis entrypoint.
- `scripts/build_nmr_cif.py`: Restore NMR restraints from templates.
- `Snakefile`: Full run + analysis pipeline orchestration.
- `inputs/config.yaml`: Workflow settings.
- `inputs/restraints/nmr.restraints.cif`: NMR restraints (official IHM categories).

## 6. Architecture & Components

The system is built from **components** — each is a molecule defined by:
- MOL2 structure file
- Template CIF (feature definitions, improper centers, regions)
- Role: `fixed` (macromolecule/cage) or `mobile` (dye/ligand)

### Template CIF definitions:
- **Features**: `ring_core`, `linker`, regions (`bottom`, `middle`, `top`), `flex`.
- **Impropers**: center atoms for `ring`, `pi`, `flat`, `orient` types.
- **Region colors**: used for grid visualization.

## 7. Testing

The project includes unit tests to verify core functionality (I/O, topology building).

To run all tests:
```bash
pixi run test
```

Tests are located in the `tests/` directory and use `pytest`.
