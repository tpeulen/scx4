# Tutorial: Physically Exact FRET Analysis with cgdye

This tutorial demonstrates how to use the `cgdye` package to perform physically exact FRET efficiency calculations using **Kinetic Rotamer Ensembles**.

Unlike traditional approaches that rely on precomputed "Static" or "Dynamic" regimes, `cgdye` solves the underlying **Excited State Master Equation** directly from a site-specific sampled ensemble.

## 1. Introduction

In a FRET experiment, the measured efficiency depends on the competition between three processes:
1.  **Radiative Decay** ($k_{rad}$): The donor returns to the ground state by emitting a photon.
2.  **Energy Transfer** ($k_{FRET}$): The donor transfers energy to the acceptor.
3.  **Conformational Transitions** ($M$): The dyes move between different rotameric states.

Traditional models assume either that transitions are infinitely slow (**Static**) or infinitely fast (**Dynamic**). `cgdye` uses the sampled kinetic transition matrix to solve this competition exactly.

## 2. Setup

First, we set up our protein and the dyes we want to attach.

```python
import IMP
import IMP.atom
from cgdye.labeling.attachment import attach_dyes
from cgdye.sampling.library_gen import LinkerSampler

# Load protein (hGBP1)
model = IMP.Model()
protein = IMP.atom.read_pdb("inputs/structures/1DG3.pdb", model, IMP.atom.NonWaterPDBSelector())

# Load Donor (Alexa488) and Acceptor (Alexa647 proxy)
donor_mol2 = "inputs/structures/alexa488_r48.mol2"
acceptor_mol2 = "inputs/structures/atto655.mol2"
```

## 3. Site-Specific Kinetic Sampling

Instead of using a generic rotamer library, we sample the dye's conformational space directly on the protein surface at the specific labeling site. This ensures that local steric clashes are naturally handled.

```python
# Create a sampler for the donor at residue 488
sampler_d = LinkerSampler(donor_mol2)
# (In a full script, you would attach and sample here)
# coords_d = sampler_d.sample(n_steps=5000, write_every=1)
```

The `LinkerSampler` performs a stochastic walk in the internal degrees of freedom (angles and dihedrals) of the linker, keeping the dye core rigid and bond lengths fixed.

## 4. Dynamic Clustering

We cluster the resulting trajectory into discrete states. Crucially, we track the **transitions** between these states to build a kinetic model.

```python
from cgdye.sampling.clustering import cluster_leader, cluster_assignment

# Cluster the ensemble with a 2.0 A threshold
centers = cluster_leader(coords_d, threshold=2.0)
assignments = cluster_assignment(coords_d, centers)

# Build the Transition Matrix
n_states = len(centers)
transitions = np.zeros((n_states, n_states), dtype=int)
for i in range(len(assignments) - 1):
    transitions[assignments[i], assignments[i+1]] += 1
```

## 5. Solving the Exact FRET Efficiency

Finally, we solve the master equation for the joint donor-acceptor system.

```python
from cgdye.analysis.fret import calculate_fret_exact

# Assume we have the distances and kappa2 for all state pairs
# e_exact = calculate_fret_exact(
#     dist_matrix, kappa2_matrix, 
#     p_d, p_a, # Transition matrices
#     w_d, w_a, # Stationary weights
#     R0=52.0, tau0=4.0, dt=0.1
# )
```

The exact solution is given by:
$$E = \sum_{ij} k_{FRET, ij} \cdot G_{ij}$$
where $\mathbf{G}$ is the integrated population of the excited state, solved via:
$$(\mathbf{k}_{rad} \mathbf{I} + \mathbf{K}_{FRET} - \mathbf{M}) \mathbf{G} = \mathbf{p}_0$$

## 6. Comparison with Traditional Regimes

| Regime | Assumption | Formula |
| :--- | :--- | :--- |
| **Static** | Slow movement | $\langle E \rangle = \sum w_i E_i$ |
| **Dynamic** | Fast rotation | $E(\langle \kappa^2 \rangle)$ |
| **Exact** | **Reality** | **Master Equation** |

By using the Exact approach, you avoid the systematic errors (often 10-20%) introduced by assuming extreme exchange limits.

---

## Example Usage

You can run a full comparison for hGBP1 using the provided example script:

```bash
export PYTHONPATH=$PYTHONPATH:.
python scripts/dynamic_fret_analysis.py --n-steps 1000 --threshold 3.0
```
