# Agents Guide

This project uses a single MD script entrypoint and fixed output folders.

## Active workflow

- Use `scripts/md.py` for current production tests.
- Default output root for short tests: `output/trajs`

## Critical run rule

- Always clear the output folder before any rerun.
- Example pattern:
  1. Remove `output/trajs`
  2. Recreate `output/trajs`
  3. Run `scripts/md.py`

## Architecture

### Components

The system is built from **components** — each is a molecule defined by:
- MOL2 structure file
- Template CIF (feature definitions, improper centers, regions)
- Role: `fixed` (macromolecule/cage) or `mobile` (dye/ligand)

### Template CIF

The template defines:
- **Features**: `ring_core`, `linker`, regions (`bottom`, `middle`, `top`), `flex`
- **Impropers**: center atoms for `ring`, `pi`, `flat`, `orient` types
- **Region colors**: for visualization

### Builder

`cgdye/topology/builder.py` accepts multiple `--component` flags:
```
--component name=CX4,mol2=inputs/structures/cx4.mol2,template=cgdye/templates/cx4.template.cif,role=fixed
--component name=atto655,mol2=inputs/structures/atto655.mol2,template=cgdye/templates/atto655.template.cif,role=mobile
```

### Group naming

- `{name}_all` — all atoms of a component
- `{name}_ring` — ring atoms
- `{name}_linker` — linker atoms  
- `{name}_flex` — flexible atoms (released during MD)

## Physics choices

- IMP backend
- Mobile component randomized as rigid body before MD
- Initial displacement from fixed component COM
- Fixed component remains static during run
- Sphere restraint: `SPHERE_R=550.0 A`, `SPHERE_K=0.05 kcal/mol/A^2`
- Initial pre-MD structure saved to RMF as frame name `init`

## Debug checklist

- Check frame `init` when examining starting geometry
- Compare `init` with frame `0` to separate setup from dynamics
- Validate that fixed component atoms remain compact and bonded after minimization
- If needed, lower minimization iterations or inspect problematic restraints

## Archiving and Data Management

When a specific simulation set (e.g., for a particular ligand) is no longer needed in the active production cycle, follow these steps to keep the `output/` directory clean and maintain project history:

### 1. Identify Data to Archive
Locate all directories and files related to the inactive ligand in:
- `output/meta/trajs/runs/runXX/{FIXED}_{LIGAND}_imp/`
- `output/meta/analysis/runXX/{LIGAND}/`
- `output/meta/analysis/combined/{LIGAND}/`

### 2. Move to Archive
Move the identified data into the `archieve/` directory using the following structure:
- `archieve/{LIGAND_NAME}/trajs/{run_id}/`
- `archieve/{LIGAND_NAME}/analysis/{run_id}/`

**Example Command (to move a ligand's trajectory data):**
```bash
find output/meta/trajs/runs/ -type d -name "CX4_atto655amin_imp" -exec bash -c 'run=$(basename $(dirname {})); mkdir -p archieve/atto655amin/trajs/$run; mv {} archieve/atto655amin/trajs/$run/' \;
```

### 3. Update Configuration
Remove the archived ligand from the `components` list in `inputs/config.yaml`. This ensures that Snakemake and other scripts no longer attempt to simulate or analyze it.

### 4. Cleanup
After moving the data, run `snakemake --unlock` if any locks remain, and consider running `snakemake --cleanup-metadata` for any affected target files.
