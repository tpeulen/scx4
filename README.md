# CX4-ATTO655 IMP Workflow

IMP-based sampling and analysis for CX4 host with ATTO655 / ATTO655-amin guests.

Repository layout convention:

- Inputs: `inputs/`
- Outputs: `output/`

## What this repository does

## 1. Documentation & Runnable Examples
All command-line examples in the `Quick start` section and `SAMPLING.md` **must be runnable** against the current repository state. When updating scripts or topology layouts, agents must verify and update these examples concurrently.

## 2. Sampling Protocol
For valid docking, prioritize `hybrid_md_mc` mode with sufficient `--md-steps` (>10,000) and increased `--write-every` to capture global orientation changes. Use `--fixed-flex-mode flex` to enable essential host flexibility.

- Builds and stores force-field style system mmCIF files in `output/systems/`
- Runs short or long MD/MC sampling with `scripts/md.py`
- Applies NMR restraints from `inputs/restraints/nmr.restraints.cif`
- Produces occupancy/profile grids with `analyze_density_grids.py`
- Supports full multi-run orchestration via `Snakefile`

## Environment setup

Create and activate the conda environment:

```bash
conda env create -f environment.yml
conda activate cx4-imp
```

If the environment already exists:

```bash
conda env update -f environment.yml --prune
conda activate cx4-imp
```

## Quick start

Build system CIFs in output:

```bash
python scripts/build_site_system_cif.py \
  --component name=CX4,mol2=inputs/structures/cx4.mol2,template=cgdye/templates/cx4.template.cif,role=fixed \
  --component name=atto655,mol2=inputs/structures/atto655.mol2,template=cgdye/templates/atto655.template.cif,role=mobile \
  --output-cif output/systems/cx4_atto655.system.cif
```

Run a short hybrid docking simulation with NMR restraints:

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

Run the configured full workflow (sampling + analysis) via Snakemake:

```bash
# 1. Update config.yaml if necessary (n_runs, n_steps, etc.)
# 2. Execute the workflow using the progress-monitoring script
python scripts/run_snakemake_with_progress.py -j 4
```

Alternatively, run standard Snakemake directly:
```bash
snakemake --cores 4
```

### Snakemake Workflow Details
The workflow performs the following steps:
1.  **Build System**: Generates the unified mmCIF system file in `output/systems/`.
2.  **Sampling**: Executes `n_runs` independent hybrid MD/MC simulations for each mobile component.
3.  **Analysis**: Produces 3D occupancy maps (`.mrc`) for both individual runs and combined trajectories.

## Current system CIF format

System files (`output/systems/*.system.cif`) now include:

- Embedded `_atom_site` coordinates so the file opens directly in PyMOL
- Compact `_ff_site.site_no` mapping table (`site_no -> site_id/component/atom_name/pdb_serial`)
- Numeric connectivity loops (`_ff_bond.n1/n2`, `_ff_angle.n1/n2/n3`, etc.)
- Range-compressed group/DOF loops where possible
- No explicit `_ff_exclusion` loop (derived from topology at runtime)

This keeps files portable while reducing repeated long site labels in topology tables.

Open in PyMOL:

```bash
pymol output/systems/cx4_atto655.system.cif
```

## Key files

- `scripts/md.py`: main simulation entrypoint
- `scripts/build_site_system_cif.py`: build/rebuild system CIF files
- `scripts/analyze_density_grids.py`: occupancy/profile analysis entrypoint
- `Snakefile`: full run + analysis pipeline
- `config.yaml`: workflow settings
- `inputs/restraints/nmr.restraints.cif`: NMR restraints (official IHM categories)

Core package modules:

- `cgdye/io/cif.py`
- `cgdye/io/nmr_cif.py`
- `cgdye/topology/builder.py`
- `cgdye/sim/runner.py`
- `cgdye/analysis/density.py`

## Cleaning simulation outputs

Keep active outputs under `output/`, archive old ad-hoc runs under `archieve/`.

Example:

```bash
mkdir -p archieve/sim_cleanup_$(date +%Y%m%d_%H%M%S)
```

Recent cleanup archive created:

- `archieve/sim_cleanup_20260301_192933`

## Molecule sources

- CX4: PubChem CID 644084
- ATTO655: ATB molid 1965133
- ATTO655-amin: ATB molid 1965778

## Notes

- `scripts/md.py` is a thin wrapper around `cgdye.sim.runner`.
- `scripts/build_site_system_cif.py` and `scripts/analyze_density_grids.py` are compatibility wrappers for `cgdye` modules.
- For reruns in a fixed output directory, clear the directory first.
