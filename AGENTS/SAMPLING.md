# Sampling Guide: MD and RBD Moves

To achieve valid docking results with IMP, the sampling protocol must explore both the local flexibility of the molecules and the global orientation of the guest relative to the host.

## Sampling Modes

The `scripts/md.py` tool supports two main sampling modes via the `--sampling-mode` flag:

### 1. Hybrid MD/MC (`hybrid_md_mc`) - **Recommended**
This mode performs alternating Molecular Dynamics (MD) and Rigid-Body Monte Carlo (RB-MC) moves.

*   **MD Moves**: Allow for local relaxation, linker flexibility, and side-chain adjustments.
*   **RB-MC Moves**: Enable large-scale translations and rotations of the entire guest molecule, which is critical for finding the correct docking pocket and orientation.

**Usage:**
```bash
python scripts/md.py \
  --system-cif output/systems/CX4_atto655.system.cif \
  --sampling-mode hybrid_md_mc \
  --md-steps 20000 \
  --mc-steps 8 \
  --rb-max-translation 0.35 \
  --rb-max-rotation-deg 4.0
```

### 2. Simple MD (`simple_md`)
This mode performed pure Molecular Dynamics without any rigid-body displacements. Use this only for local refinement of a pre-docked pose.

**Usage:**
```bash
python scripts/md.py \
  --system-cif output/systems/CX4_atto655.system.cif \
  --sampling-mode simple_md
```

## Key Configuration Options

| Option | Description | Default |
| :--- | :--- | :--- |
| `--md-steps` | Total number of MD integration steps. | 20000 |
| `--mc-steps` | Number of RB-MC trial moves performed between MD blocks. | 8 |
| `--rb-max-translation` | Maximum random displacement (Å) for an RB move. | 0.35 |
| `--rb-max-rotation-deg` | Maximum random rotation (°) for an RB move. | 4.0 |
| `--mc-temperature` | Metropolis temperature (kT) for accepting MC moves. | 2.0 |

### 3. Host Flexibility (`--fixed-flex-mode`)
By default, the host (e.g., sCX4) is kept fully rigid to serve as a stable scaffold. You can release specific side-chains (defined in the `_flex` group of the system mmCIF) to allow them to "wiggle" during MD.

*   `--fixed-flex-mode static` (Default): Host is rigid.
*   `--fixed-flex-mode flex`: Releases atoms in the `{name}_flex` group (e.g., sCX4 sulfonates).

**Usage:**
```bash
python scripts/md.py \
  --system-cif output/systems/CX4_atto655.system.cif \
  --fixed-flex-mode flex
```

## Achieving Visible MD Flexibility

If you see the guest "jumping" (RB moves) but not "wiggling" (MD moves), consider the following:

### 1. Timesscale and Steps
Conformational changes require significantly more time than high-frequency vibrations. The default `0.25fs` timestep with `1000` steps only covers `0.25ps`. For visible flexibility, you should scale up:

*   **Timestep**: Increase to `1.0fs` or `1.5fs` (safe for bead-based models).
*   **Total Steps**: Aim for at least `200,000` to `500,000` steps for docking.

### 2. Go-Restraints
By default, the guest linker atoms are slightly restrained to their starting conformation (`--go-mobile-k 3.0`). To see more "wiggle," reduce or disable this:
*   Use `--go-mobile-k 0.0` to allow the linkers to be fully flexible.
*   Use `--go-mobile-k 0.5` for a very soft restraint.

## Verification
You can verify that both types of moves are active by inspecting the log output:
*   `kinetic_energy` (KE): Should be non-zero and fluctuating, indicating active MD integration.
*   `linkerInt`: Tracks the mean internal displacement of flexible atoms. If this is very low (<0.1A), increase the steps or temperature.
*   `mcAcc`: Acceptance ratio of the global Rigid-Body moves.
