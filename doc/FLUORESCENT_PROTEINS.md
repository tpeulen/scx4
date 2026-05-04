# Fluorescent Protein (FP) Simulation in cgdye

`cgdye` provides a robust, IMP-native pipeline for modeling Fluorescent Protein (FP) fusions. This replaces the legacy `fpsimp` logic with a more precise, backbone-aligned attachment mechanism.

## 🧬 Core Concepts

Unlike small organic dyes, FPs are large rigid barrels (~230 residues) that are typically fused to the N- or C-terminus of a protein via a flexible amino acid linker. 

`cgdye` handles two primary workflows for FPs:
1. **Automatic Fusion Labeling**: Detecting FP domains within a long fusion sequence and placing templates.
2. **Manual Surgical Labeling**: Explicitly attaching an FP to a specific residue with correct N→C orientation.

---

## 🏗️ Attachment Orientation

To maintain physical consistency, FPs must be attached using the correct "anchor" residue to preserve the backbone direction:

- **N-terminal Fusion (`FP-Protein`)**: The FP is at the start. Its **C-terminus** must be anchored to the protein's N-terminal residue.
- **C-terminal Fusion (`Protein-FP`)**: The FP is at the end. Its **N-terminus** must be anchored to the protein's C-terminal residue.

### CLI Usage: `label-fp`
The `--site` option supports the format: `residue:fp_type:chain:anchor`

```bash
# Attach eGFP to the N-terminus (residue 6) using the FP's C-terminal anchor
pixi run cgdye label-fp 1DG3 --site 6:eGFP:A:C

# Attach mCherry to the C-terminus (residue 583) using the FP's N-terminal anchor
pixi run cgdye label-fp 1DG3 --site 583:mCherry:A:N
```

---

## 🔍 Automated Detection (`label-fusion`)

For AlphaFold models of large fusion proteins, `cgdye` can automatically segment the structure into rigid cores and flexible linkers.

```bash
pixi run cgdye label-fusion my_fusion_model.pdb --chain A
```

**How it works:**
1. **Sequence Alignment**: Uses a local library of common FPs (eGFP, mCherry, mScarlet, etc.) to find domain boundaries.
2. **pLDDT Segmentation**: Uses B-factor values (pLDDT) to identify flexible linkers between rigid domains.
3. **Template Replacement**: Replaces the (often distorted) predicted FP barrel with a high-resolution structural template, perfectly aligned to the predicted backbone.

---

## 🛠️ Supported FPs

Pre-extracted templates are located in `cgdye/templates/fp/`:
- **eGFP**: Enhanced Green Fluorescent Protein.
- **mCherry**: Red Fluorescent Protein.
- **mScarlet**: Bright Red Fluorescent Protein.
- **mTurquoise2**: Cyan Fluorescent Protein.

---

## 🚀 Advanced Sampling

Once labeled, the flexible linkers identified during segmentation can be sampled using:
- **`sample-langevin`**: Stochastic walk of the internal degrees of freedom (phi/psi/angles) of the linker, treating FPs and the protein core as rigid obstacles.
- **`sample-rotamer`**: (Experimental) Library-based sampling for common FP-linker combinations.
