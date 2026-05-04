# cgdye API Reference

The `cgdye` package provides IMP-native utilities for dye labeling, kinetic sampling, and physically exact FRET prediction.

## 1. Labeling & Attachment

### `cgdye.labeling.backbone_frame`
Computes the local reference frame for dye attachment based on protein backbone coordinates.

Methods:
- `backbone_frame(hier, chain_id, res_index)`: Get the `ReferenceFrame3D` for a specific residue.
- `backbone_frame_from_coords(ca, n, c)`: Compute the frame from CA, N, and C coordinate vectors.

### `cgdye.labeling.attachment`
Handles the physical placement of dyes onto protein structures.

Methods:
- `attach_dyes(protein, dye_specs)`: Attach multiple dyes to a protein hierarchy.
- `place_dye_from_coords(dye_hier, ca, n, c)`: Transform a dye hierarchy to a specific CA-N-C frame.

## 2. Sampling

### `cgdye.sampling.library_gen.LinkerSampler`
A high-performance stochastic sampler that operates in the internal DOF space (angles and dihedrals) of the dye linker.

Methods:
- `sample(n_steps, write_every, ...)`: Perform a stochastic walk and return a coordinate ensemble.
- `apply_config(cfg)`: Apply a set of internal angles to the dye hierarchy.

### `cgdye.sampling.kinetic`
Utilities for tracking conformational transitions and reconstructing time-ordered ensembles.

Methods:
- `build_transition_probability_matrix(counts)`: Convert transition counts into a Markov probability matrix.
- `reconstruct_trajectory(lib, n_frames, ...)`: Rehydrate a time-ordered trajectory from a kinetic rotamer library.

### `cgdye.sampling.clustering`
Conformational grouping utilities.

Methods:
- `cluster_leader(coords, threshold)`: Greedy RMSD-based clustering (Leader algorithm).
- `cluster_assignment(coords, centers)`: Map trajectory frames to cluster centroids.

## 3. Analysis

### `cgdye.analysis.fret`
Physically exact FRET efficiency calculation by solving the Excited State Master Equation.

Methods:
- `calculate_fret_exact(...)`: Solve for efficiency using transition matrices and site-specific ensembles.
- `calculate_fret_regimes(...)`: Provide comparative "Static" and "Dynamic" approximate results.

## 4. Input/Output

### `cgdye.io.rotamer_rmf`
Efficient, multi-frame RMF3 storage for rotamer libraries and kinetic data.

Methods:
- `write_rotamer_library_rmf(path, library)`: Save rotamers, weights, and transition matrices to a single `.rmf3` file.
- `read_rotamer_library_rmf(path)`: Load a kinetic library into a Python dictionary.

---

For a step-by-step guide, see the **[Exact Kinetic FRET Tutorial](../notebooks/Exact_Kinetic_FRET_Tutorial.md)**.
