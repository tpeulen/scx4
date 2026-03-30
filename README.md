# CX4-ATTO655 IMP Workflow

This repository provides an automated workflow for IMP-based docking simulations and analysis of the CX4 host with ATTO655 ligands.

## 🚀 Quick Start (Single Command)

To run the entire pipeline (restoring restraints, building the system, and running 5000 simulations with analysis):

```bash
pixi run full-run
```

*Prerequisite: Install [Pixi](https://pixi.sh) first.*

---

## 🛠️ Environment Setup

This project uses Pixi for foolproof dependency management and reproducible environments.

```bash
# Install dependencies and set up the environment
pixi install
```

## 📋 Common Tasks

Pixi tasks are defined for individual steps of the workflow:

| Task | Command | Description |
| :--- | :--- | :--- |
| **Restoration** | `pixi run restore-nmr` | Regenerate NMR restraints from internal templates. |
| **System Build** | `pixi run build-system` | Build the unified mmCIF system file. |
| **Simulation** | `pixi run sim-progress` | Run the full docking workflow with a progress bar. |
| **Cleanup** | `pixi run clean-meta` | Clear the active output folder (`output/meta`). |
| **Unlock** | `pixi run unlock` | Remove Snakemake directory locks if a run was interrupted. |

## 🐳 Docker Usage

For testing on Linux or other platforms without Pixi installed:

```bash
# Build the image
docker build -t cx4-imp .

# Run the test suite
docker run --rm cx4-imp
```

The Dockerfile uses the official Pixi image and runs `pixi run test` by default.

## 📖 Documentation

For detailed technical information, ad-hoc simulation scripts, and architecture details, see:

👉 **[Detailed Usage Instructions](doc/detailed_usage.md)**

---

## 📂 Project Structure

- `inputs/`: Structure files, NMR templates, and `config.yaml`.
- `output/`: Simulation trajectories and analysis results (default: `output/meta`).
- `scripts/`: Python scripts for simulation, building, and analysis.
- `cgdye/`: Core package containing topology, simulation, and analysis modules.
- `archieve/`: Storage for legacy runs and inactive components.

## ✉️ Contact

Thomas-Otavio Peulen ([thomas.peulen@tu-dortmund.de](mailto:thomas.peulen@tu-dortmund.de))
