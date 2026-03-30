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
  --component name=CX4,mol2=inputs/structures/cx4.mol2,template=cgdye/templates/cx4.template.cif,role=fixed \
  --component name=atto655,mol2=inputs/structures/atto655.mol2,template=cgdye/templates/atto655.template.cif,role=mobile \
  --output-cif output/systems/cx4_atto655.system.cif
```

## 2. Ad-hoc Simulation

To run a single, short hybrid docking simulation (useful for testing parameters or inspecting starting geometries):

```bash
rm -rf output/trajs_inspect && mkdir -p output/trajs_inspect
python scripts/md.py \
  --system-cif output/systems/cx4_atto655.system.cif \
  --output-root output/trajs_inspect \
  --sampling-mode hybrid_md_mc \
  --nmr-cif inputs/restraints/nmr.restraints.cif \
  --fixed-flex-mode flex \
  --md-steps 1000 \
  --write-every 100 \
  --go-mobile-k 0.5
```

## 3. Sampling Protocol Details

For valid docking, prioritize `hybrid_md_mc` mode with sufficient `--md-steps` (>10,000) and increased `--write-every` to capture global orientation changes. Use `--fixed-flex-mode flex` to enable essential host flexibility.

- **`multi_restart` mode**: Runs many independent simulations and saves only the final converged states.
- **`hybrid_md_mc` mode**: Interleaves Langevin MD blocks with Rigid-Body Monte Carlo jumps.

## 4. Current System CIF Format

System files (`output/systems/*.system.cif`) now include:

- Embedded `_atom_site` coordinates so the file opens directly in PyMOL.
- Compact `_ff_site.site_no` mapping table (`site_no -> site_id/component/atom_name/pdb_serial`).
- Numeric connectivity loops (`_ff_bond.n1/n2`, `_ff_angle.n1/n2/n3`, etc.).
- Range-compressed group/DOF loops where possible.
- No explicit `_ff_exclusion` loop (derived from topology at runtime).

### Visualization

To open a generated system file in PyMOL:

```bash
pymol output/systems/cx4_atto655.system.cif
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
