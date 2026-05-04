# cgdye Examples

This directory contains examples for using `cgdye` to label proteins with organic dyes and Fluorescent Proteins (FPs).

## 1. Fluorescent Protein Fusion Labeling

This example demonstrates how to automatically detect and label FP domains within a fusion protein sequence.

### Input
- `fusion_protein.pdb`: An AlphaFold-predicted structure of a fusion protein containing an eGFP domain.

### Running the Example
To automatically detect the FP and place the structural template:

```bash
pixi run cgdye label-fusion examples/fusion_protein.pdb --chain A --output examples/fusion_labeled.pdb
```

### What happens:
1.  **Sequence Analysis**: `cgdye` extracts the amino acid sequence from the PDB.
2.  **Domain Detection**: It performs local alignment against a library of known FPs (eGFP, mCherry, etc.).
3.  **Segmentation**: It uses pLDDT scores (from the B-factor column) to identify rigid cores and flexible linkers.
4.  **Structural Attachment**: It surgically attaches the high-resolution FP structural template to the detected domain coordinates.

## 2. Organic Dye Labeling (Manual)

To label a specific residue with an organic dye (e.g., Alexa 488):

```bash
pixi run cgdye label 1DG3 --residue 481 --dye Alexa488 --linker C1R --output examples/1DG3_labeled.pdb
```

## 3. Fluorescent Protein Labeling (Manual)

To manually place one or more FPs at specific residues with correct N/C-terminal orientation:

```bash
pixi run cgdye label-fp 1DG3 --site 6:eGFP:A:C --site 583:mCherry:A:N --output examples/1DG3_dual_fp.pdb
```

This example:
1. Loads the hGBP1 structure (1DG3).
2. Attaches **eGFP** to the N-terminal (residue 6) using the **C-anchor** of the FP (residue 237).
3. Attaches **mCherry** to the C-terminal (residue 583) using the **N-anchor** of the FP (residue 1).
4. Ensures the backbone direction (N→C) is preserved across the fusion.
