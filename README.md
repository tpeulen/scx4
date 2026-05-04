# cgdye: Coarse-Grained Dye Simulations in IMP

This repository provides an automated workflow for **Coarse-Grained (CG) dye simulations** using the Integrative Modeling Platform (IMP). It is designed to model the conformational space of fluorescent dyes attached to proteins, enabling the prediction of FRET observables and time-dependent phenomena.

## 🎯 Objectives

The primary goal of `cgdye` is to provide a robust, IMP-native pipeline for:
- **Sampling Accessible Volumes**: Using Rapidly-exploring Random Trees (**RRT**) to map the reach of flexible linkers.
- **Dynamic Ensembles**: Generating time-ordered trajectories via **Langevin** (internal-DOF) stochastic walks.
- **Kinetic Rotamer Libraries**: Building clustered, Boltzmann-weighted rotamer libraries that include transition matrices for kinetic modeling.
- **Time-Dependent Observables**: Enabling the calculation of **fluorescence anisotropy**, **quenching**, and distance distributions ($P(r)$).

## 🚀 Quick Start

This project uses [Pixi](https://pixi.sh) for dependency management and reproducible environments.

### 1. Environment Setup
```bash
pixi install
```

### 2. Build Example System (hGBP1 + Alexa488)
```bash
pixi run build-system
```

### 3. Run Sampling
Generate a kinetic rotamer library for a dye:
```bash
export PYTHONPATH=$PYTHONPATH:.
python scripts/generate_all_libraries.py --n-steps 5000 --cluster-threshold 0.5
```

---

## 🎨 Supported Dyes & Linkers

The repository includes pre-generated kinetic rotamer libraries for a wide range of common fluorophores. These are stored in `cgdye/templates/rotamer/`.

### Available Dye Families
- **Alexa Fluor**: 350, 488, 532, 568, 594, 647
- **ATTO**: 390, 425, 465, 488, 495, 520, 610, Thio12
- **Lumiprobe (Cy)**: Cy3b, Cy5.5, Cy7.5
- **Others**: CF660R, C3N

### Linker Naming Convention
Dye identifiers follow the pattern `Dye_Linker` (e.g., `A48_C1R`):
- **C1R, C2R, C3R**: Maleimide-functionalized covalent linkers of increasing length (C1R is shortest).
- **L1R**: Standard long reference linker (flexible).
- **B1R**: Specific branched or alternative linker geometries.

### 🏷️ Unified CLI (`cgdye`)
All tools are now available through a single entry point.

**1. Label a protein (downloads from PDB if needed)**
```bash
pixi run cgdye label 148L --residue 132 --dye Alexa647 --linker C2R
```

**2. Library-based sampling (Rotamer)**
```bash
pixi run cgdye sample-rotamer --protein-pdb inputs/structures/1DG3.pdb --residue 481 --dye Alexa488 --n-samples 500 --output-rmf traj.rmf3
```

**3. Stochastic walk sampling (Langevin)**
```bash
pixi run cgdye sample-langevin --protein-pdb inputs/structures/1DG3.pdb --residue 481 --dye Atto655 --n-steps 1000 --output-rmf walk.rmf3
```

**4. Analyze rotational correlation times**
```bash
pixi run cgdye analyze-tc cgdye/templates/rotamer/A48_C1R.rmf3 --dt 1.0
```

**5. Build all rotamer libraries**
```bash
pixi run cgdye build-lib --n-steps 5000
```

---

## 🚀 Next Steps: Fluorescent Proteins (FPs)

We are currently integrating support for **Fluorescent Proteins (FPs)** to replace the legacy `fpsimp` logic with a more robust, IMP-native implementation.

### Objectives
1.  **Automated Segmentation**: Use pLDDT scores from AlphaFold models to automatically identify rigid cores and flexible linkers.
2.  **FP Detection**: Robust sequence alignment to detect common FPs (eGFP, mCherry, etc.) within fusion sequences.
3.  **Labeling Fusion Proteins**: Automatically place FP structures at detected domains.
    ```bash
    pixi run cgdye label-fusion alphafold_model.pdb --chain A
    ```
4.  **Flexible Sampling**: Coarse-grained sampling of FPs connected by disordered flexible linkers.

---

## 📖 Examples & Documentation

Detailed guides and examples can be found in the documentation:

- [**Organic Dye Modeling**](doc/detailed_usage.md): Rotamer libraries and kinetic sampling.
- [**Fluorescent Protein Simulations**](doc/FLUORESCENT_PROTEINS.md): Fusion protein detection and N/C terminal attachment.
- [**CLI Reference**](doc/API.md): Detailed parameter descriptions.

Interactive examples are also available in the [examples/](examples/) directory.

---

## 📋 Available Tasks

| Task | Command | Description |
| :--- | :--- | :--- |
| **cgdye CLI** | `pixi run cgdye --help` | Unified entry point for labeling, analysis, and sampling. |
| **System Build** | `pixi run build-system` | Build the unified hgbp1-alexa488 system file. |
| **Simulation** | `pixi run sim-progress` | Run the full docking/sampling workflow with progress tracking. |
| **Test Suite** | `pixi run test` | Run all 100+ integration and unit tests. |
| **Cleanup** | `pixi run clean-meta` | Clear the active output folder (`output/meta`). |

## 🧪 Sampling Methods

1. **RRT (`scripts/rrt_hgbp1_site481.py`)**: Linker-torsion sampling for rapid AV mapping.
2. **Langevin (`scripts/langevin_hgbp1_site481.py`)**: Stochastic walk in angle/dihedral space for kinetic ensembles.
3. **Rotamer (`scripts/rotamer_hgbp1_site481.py`)**: Library-based sampling with high-performance clash detection.
4. **Kinetic Reconstruction**: Rehydrate time-ordered trajectories from stored transition matrices.

## 📂 Project Structure

- `cgdye/`: Core package (topology, labeling, sampling, I/O).
- `inputs/`: Structure files (`.mol2`, `.pdb`), templates, and `config.yaml`.
- `output/`: Generated rotamer libraries, RMF trajectories, and analysis results.
- `scripts/`: CLI tools for sampling, library generation, and reconstruction.
- `tests/`: Comprehensive test suite for attachment, scoring, and kinetics.

## 📖 Documentation

- **[Exact Kinetic FRET Tutorial](notebooks/Exact_Kinetic_FRET_Tutorial.md)**: A step-by-step guide to site-specific sampling and exact FRET calculation.
- **[cgdye API Reference](doc/API.md)**: Detailed documentation of the package modules and classes.
- **[Detailed Usage Instructions](doc/detailed_usage.md)**: Technical guide for building systems and running simulations.

## 📖 References

If you use the rotamer libraries provided in this repository, please cite the following:

- **Rotamer Methodology**: T. Otter et al. "FRETpredict: predicted FRET efficiencies from protein ensembles." *Communications Biology* **7**, 254 (2024). [doi:10.1038/s42003-024-05910-6](https://doi.org/10.1038/s42003-024-05910-6)
- **Rotamer Library Simulation**: D. Klose et al. "Simulation of distance distributions and orientation factors in FRET experiments using rotamer libraries." *Biophysical Journal* **120**, 4214-4226 (2021). [doi:10.1016/j.bpj.2021.09.021](https://doi.org/10.1016/j.bpj.2021.09.021)
- **Rotamer Library Approach**: K. Walczewska-Szewc and B. Corry. "A rotamer library approach to modeling the conformational space of fluorescent dyes." *Physical Chemistry Chemical Physics* **16**, 14512-14531 (2014). [doi:10.1039/C4CP01222D](https://doi.org/10.1039/C4CP01222D)

## ✉️ Contact

Thomas-Otavio Peulen ([thomas.peulen@tu-dortmund.de](mailto:thomas.peulen@tu-dortmund.de))
