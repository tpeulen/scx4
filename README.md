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


CSP restraints:
H atoms not in contact with Ha atoms of the cage (repulsion)
3
4 (4-1, 4-2)
6
18 (18-1, 18-2)
20
21


NOESY restraints:
H atoms close to Ha of sCX4

H atoms of dye:NOESY peak class:Upperdistance
12:Strong:3.5
6:Weak:3.55
9:Medium:3.5
27:Strong:3.5
24:Weak:5
23:Medium:5
25:Medium:5
26:Medium:5


NMR naming	Atto655.mol2	H1	H2	
1	/atto655///DDS`1/C19			
2	/atto655///DDS`1/C18	/atto655///DDS`1/H17	/atto655///DDS`1/H16	
3	/atto655///DDS`1/C17	/atto655///DDS`1/H14	/atto655///DDS`1/H15	
4	/atto655///DDS`1/C16	/atto655///DDS`1/H12	/atto655///DDS`1/H13	
5	/atto655///DDS`1/C10	NA		
6	/atto655///DDS`1/C9	/atto655///DDS`1/H7		
7	/atto655///DDS`1/C8	NA		
8	/atto655///DDS`1/C5	NA		
9	/atto655///DDS`1/C4	/atto655///DDS`1/H6		
10	/atto655///DDS`1/C3	NA		
11	/atto655///DDS`1/C26	NA		
12	/atto655///DDS`1/C25	/atto655///DDS`1/H33		
13	/atto655///DDS`1/C6	NA		
14	/atto655///DDS`1/C7	NA		
15	/atto655///DDS`1/C12	/atto655///DDS`1/H8		
16	/atto655///DDS`1/C11	NA		
17	/atto655///DDS`1/C13	/atto655///DDS`1/H9		
18	/atto655///DDS`1/C14	/atto655///DDS`1/H10	/atto655///DDS`1/H11	
19	/atto655///DDS`1/C15	NA		
20	/atto655///DDS`1/C22	/atto655///DDS`1/H25	/atto655///DDS`1/H27	/atto655///DDS`1/H26
21	/atto655///DDS`1/C23	/atto655///DDS`1/H30	/atto655///DDS`1/H28	/atto655///DDS`1/H29
22	/atto655///DDS`1/C24	/atto655///DDS`1/H31	/atto655///DDS`1/H32	
23	/atto655///DDS`1/C27	/atto655///DDS`1/H34	/atto655///DDS`1/H35	
24	/atto655///DDS`1/C28	/atto655///DDS`1/H37	/atto655///DDS`1/H36	
25	/atto655///DDS`1/C29	/atto655///DDS`1/H39	/atto655///DDS`1/H38	
26	/atto655///DDS`1/C2	/atto655///DDS`1/H5	/atto655///DDS`1/H4	
27	/atto655///DDS`1/C1	/atto655///DDS`1/H3	/atto655///DDS`1/H1	/atto655///DDS`1/H2

Cx4 molecule
NMR naming	Subunit	cx4.mol2
Ha	1	/cx4///CX4`1/H61
Ha	1	/cx4///CX4`1/H57
Ha	2	/cx4///CX4`1/H58
Ha	2	/cx4///CX4`1/H62
Ha	3	/cx4///CX4`1/H60
Ha	3	/cx4///CX4`1/H64
Ha	4	/cx4///CX4`1/H63
Ha	4	/cx4///CX4`1/H59
