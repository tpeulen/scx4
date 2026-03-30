configfile: "inputs/config.yaml"

SYSTEM = config.get("system", {})
COMPONENTS = SYSTEM.get("components", [])
FIXED_COMP = next((c for c in COMPONENTS if c.get("role") == "fixed"), None)
FIXED_NAME = FIXED_COMP.get("name") if FIXED_COMP else None
MOBILE_COMPS = [c for c in COMPONENTS if c.get("role") == "mobile"]
MOBILE_NAMES = [c.get("name") for c in MOBILE_COMPS]

PATHS = config.get("paths", {})
INPUTS_ROOT = PATHS.get("inputs_root", "inputs")
OUTPUT_ROOT = PATHS.get("output_root", "output")
SYSTEMS_ROOT = PATHS.get("systems_root", f"{OUTPUT_ROOT}/systems")
TRAJ_ROOT = PATHS.get("traj_root", f"{SYSTEMS_ROOT}/trajs")
ANALYSIS_ROOT = config.get("analysis", {}).get("output_root", f"{SYSTEMS_ROOT}/analysis")
PYTHON = PATHS.get("python", "python")

SAMPLING = config.get("sampling", {})
BUILD = config.get("build", {})
ANALYSIS = config.get("analysis", {})

N_RUNS = int(SAMPLING.get("n_runs", 1))
RUNS = [f"run{i:02d}" for i in range(1, N_RUNS + 1)]
SEED_BASE = int(SAMPLING.get("init_seed", 20260228))
SEED_STRIDE = int(SAMPLING.get("seed_stride", 1000))

REGIONS = ANALYSIS.get("regions", ["linker", "top", "middle", "bottom"])

wildcard_constraints:
    ligand="|".join(MOBILE_NAMES) if MOBILE_NAMES else "atto655|atto655amin",
    run=r"run\d+",


def system_name():
    """Full name for the system CIF (all components joined)."""
    return "_".join([c["name"] for c in COMPONENTS])


def run_dir_name(ligand):
    """Per-run output directory name: {fixed}_{ligand}_imp."""
    return f"{FIXED_NAME}_{ligand}_imp"


def mobile_cfg(mobile_name):
    return next((c for c in MOBILE_COMPS if c["name"] == mobile_name), {})


def system_cif_path(ligand=None):
    return f"{SYSTEMS_ROOT}/{system_name()}.system.cif"


rule all:
    input:
        system_cif_path(),
        expand(
            f"{TRAJ_ROOT}/runs/{{run}}/{FIXED_NAME}_{{ligand}}_imp/rmfs/0.rmf3",
            run=RUNS,
            ligand=MOBILE_NAMES,
        ),
        expand(
            f"{TRAJ_ROOT}/runs/{{run}}/{FIXED_NAME}_{{ligand}}_imp/stat.0.out",
            run=RUNS,
            ligand=MOBILE_NAMES,
        ),
        expand(
            f"{ANALYSIS_ROOT}/{{run}}/{{ligand}}/occupancy_{{region}}.mrc",
            run=RUNS,
            ligand=MOBILE_NAMES,
            region=REGIONS,
        ),
        expand(
            f"{TRAJ_ROOT}/combined/{{ligand}}/rmfs/0.rmf3",
            ligand=MOBILE_NAMES,
        ),
        expand(
            f"{ANALYSIS_ROOT}/combined/{{ligand}}/occupancy_{{region}}.mrc",
            ligand=MOBILE_NAMES,
            region=REGIONS,
        ),
        expand(
            f"{ANALYSIS_ROOT}/combined/{{ligand}}/proj_top_{{region}}.png",
            ligand=MOBILE_NAMES,
            region=REGIONS,
        ),
        expand(
            f"{ANALYSIS_ROOT}/combined/{{ligand}}/proj_side_{{region}}.png",
            ligand=MOBILE_NAMES,
            region=REGIONS,
        ),


rule build_system_cif:
    input:
        script="scripts/build_site_system_cif.py",
    output:
        cif=f"{SYSTEMS_ROOT}/{system_name()}.system.cif",
    params:
        components=" ".join(
            f"--component name={c['name']},mol2={c['mol2']},template={c.get('template_cif', '')},role={c['role']}"
            for c in COMPONENTS
        ),
        bond_k=lambda wc: float(BUILD.get("bond_k", 2000.0)),
        angle_k=lambda wc: float(BUILD.get("angle_k", 400.0)),
        pi_dihedral_k=lambda wc: float(BUILD.get("pi_dihedral_k", 12.0)),
        linker_dihedral_k=lambda wc: float(BUILD.get("linker_dihedral_k", 1.5)),
        ring_improper_k=lambda wc: float(BUILD.get("ring_improper_k", 40.0)),
        pi_improper_k=lambda wc: float(BUILD.get("pi_improper_k", 180.0)),
        flat_improper_k=lambda wc: float(BUILD.get("flat_improper_k", 120.0)),
        orient_improper_k=lambda wc: float(BUILD.get("orient_improper_k", 220.0)),
    shell:
        "mkdir -p {SYSTEMS_ROOT} && {PYTHON} -m cgdye.topology.builder {params.components} --output-cif {output.cif} --bond-k {params.bond_k} --angle-k {params.angle_k} --pi-dihedral-k {params.pi_dihedral_k} --linker-dihedral-k {params.linker_dihedral_k} --ring-improper-k {params.ring_improper_k} --pi-improper-k {params.pi_improper_k} --flat-improper-k {params.flat_improper_k} --orient-improper-k {params.orient_improper_k}"


rule sample_ligand_run:
    input:
        md="scripts/md.py",
        system=system_cif_path(),
    output:
        rmf=f"{TRAJ_ROOT}/runs/{{run}}/{FIXED_NAME}_{{ligand}}_imp/rmfs/0.rmf3",
        stat=f"{TRAJ_ROOT}/runs/{{run}}/{FIXED_NAME}_{{ligand}}_imp/stat.0.out",
    params:
        run_dir=lambda wc: f"{TRAJ_ROOT}/runs/{wc.run}",
        ligand_run_dir=lambda wc: f"{TRAJ_ROOT}/runs/{wc.run}/{run_dir_name(wc.ligand)}",
        ligand_analysis_dir=lambda wc: f"{ANALYSIS_ROOT}/{wc.run}/{wc.ligand}",
        n_steps=lambda wc: int(SAMPLING.get("n_steps", 500000)),
        write_every=lambda wc: int(SAMPLING.get("write_every", 500)),
        sampling_mode=lambda wc: SAMPLING.get("sampling_mode", "hybrid_md_mc"),
        mc_steps=lambda wc: int(SAMPLING.get("mc_steps", 8)),
        mc_temperature=lambda wc: float(SAMPLING.get("mc_temperature", 1.0)),
        rb_max_translation=lambda wc: float(SAMPLING.get("rb_max_translation", 0.15)),
        rb_max_rotation_deg=lambda wc: float(SAMPLING.get("rb_max_rotation_deg", 2.0)),
        mobile_group=lambda wc: f"{wc.ligand}_all",
        fixed_flex_mode=lambda wc: SAMPLING.get("fixed_flex_mode", "flex"),
        init_distance_a=lambda wc: float(SAMPLING.get("init_distance_a", 62.5)),
        init_trials=lambda wc: int(SAMPLING.get("init_trials", 200)),
        nmr_cif=lambda wc: SAMPLING.get("nmr_cif", "inputs/restraints/nmr.restraints.cif"),
        nmr_strength=lambda wc: float(SAMPLING.get("nmr_strength", 0.10)),
        restraint_set=lambda wc: SAMPLING.get("restraint_set", ""),
        go_mobile_k=lambda wc: float(SAMPLING.get("go_mobile_k", 3.0)),
        go_fixed_k=lambda wc: float(SAMPLING.get("go_fixed_k", 2.0)),
        go_cutoff=lambda wc: float(SAMPLING.get("go_cutoff", 6.0)),
        friction_ps=lambda wc: float(SAMPLING.get("friction_ps", 10.0)),
        temperature_k=lambda wc: float(SAMPLING.get("temperature_k", 300.0)),
        freeze_flag=lambda wc: (
            "--freeze-mobile-rings"
            if bool(SAMPLING.get("freeze_mobile_rings", True))
            else "--no-freeze-mobile-rings"
        ),
        init_place_flag=lambda wc: (
            "--init-placement"
            if bool(SAMPLING.get("init_placement", True))
            else "--no-init-placement"
        ),
        restraint_flag=lambda wc: (
            ""
            if not SAMPLING.get("restraint_set", "")
            else f"--restraint-set {SAMPLING.get('restraint_set', '')}"
        ),
        no_min_restraint_flag=lambda wc: (
            "--no-minimum-restraint"
            if bool(SAMPLING.get("no_minimum_restraint", False))
            else ""
        ),
        com_pull_k=lambda wc: float(SAMPLING.get("com_pull_k", 0.0)),
        n_restarts=lambda wc: int(SAMPLING.get("n_restarts", 1)),
        convergence_flag=lambda wc: (
            f"--convergence-threshold {SAMPLING.get('convergence_threshold')}"
            if SAMPLING.get("convergence_threshold")
            else ""
        ),
        seed=lambda wc: SEED_BASE + RUNS.index(wc.run) * SEED_STRIDE + MOBILE_NAMES.index(wc.ligand),
    shell:
        (
            "mkdir -p {params.run_dir} && "
            "rm -rf {params.ligand_run_dir} {params.ligand_analysis_dir} && "
            "{PYTHON} scripts/md.py "
            "--system-cif {input.system} "
            "--output-root {params.run_dir} "
            "--md-steps {params.n_steps} "
            "--write-every {params.write_every} "
            "--sampling-mode {params.sampling_mode} "
            "--mc-steps {params.mc_steps} "
            "--mc-temperature {params.mc_temperature} "
            "--rb-max-translation {params.rb_max_translation} "
            "--rb-max-rotation-deg {params.rb_max_rotation_deg} "
            "--mobile-group {params.mobile_group} "
            "--fixed-flex-mode {params.fixed_flex_mode} "
            "{params.freeze_flag} "
            "{params.init_place_flag} "
            "--init-distance-a {params.init_distance_a} "
            "--init-trials {params.init_trials} "
            "--init-seed {params.seed} "
            "--nmr-cif {params.nmr_cif} "
            "--nmr-strength {params.nmr_strength} "
            "{params.restraint_flag} "
            "{params.no_min_restraint_flag} "
            "--com-pull-k {params.com_pull_k} "
            "--go-mobile-k {params.go_mobile_k} "
            "--go-fixed-k {params.go_fixed_k} "
            "--go-cutoff {params.go_cutoff} "
            "--friction-ps {params.friction_ps} "
            "--temperature-k {params.temperature_k} "
            "--n-restarts {params.n_restarts} "
            "{params.convergence_flag}"
        )


rule analyze_ligand_run:
    input:
        rmf=f"{TRAJ_ROOT}/runs/{{run}}/{FIXED_NAME}_{{ligand}}_imp/rmfs/0.rmf3",
        system=system_cif_path(),
        script="scripts/analyze_density_grids.py",
    output:
        mrc=[f"{ANALYSIS_ROOT}/{{run}}/{{ligand}}/occupancy_{region}.mrc" for region in REGIONS],
    params:
        system_name=lambda wc: run_dir_name(wc.ligand),
        resolution=lambda wc: float(ANALYSIS.get("resolution", 4.0)),
        voxel_size=lambda wc: float(ANALYSIS.get("voxel_size", 1.0)),
        bin_width=lambda wc: float(ANALYSIS.get("bin_width", 0.5)),
        max_frames=lambda wc: int(ANALYSIS.get("max_frames", 0)),
    shell:
        "{PYTHON} scripts/analyze_density_grids.py "
        "--traj-root {TRAJ_ROOT}/runs/{wildcards.run} "
        "--output-dir {ANALYSIS_ROOT}/{wildcards.run} "
        "--mobile {wildcards.ligand} "
        "--system-name {params.system_name} "
        "--resolution {params.resolution} "
        "--voxel-size {params.voxel_size} "
        "--bin-width {params.bin_width} "
        "--max-frames {params.max_frames}"


rule combine_ligand_trajs:
    input:
        rmfs=lambda wc: expand(
            f"{TRAJ_ROOT}/runs/{{run}}/{FIXED_NAME}_{wc.ligand}_imp/rmfs/0.rmf3", run=RUNS
        ),
        script="scripts/combine_trajs.py",
    output:
        rmf=f"{TRAJ_ROOT}/combined/{{ligand}}/rmfs/0.rmf3",
    params:
        input_flags=lambda wc, input: " ".join(
            f"--input-rmf {r}" for r in input.rmfs
        ),
    shell:
        "mkdir -p {TRAJ_ROOT}/combined/{wildcards.ligand}/rmfs && "
        "{PYTHON} scripts/combine_trajs.py "
        "{params.input_flags} "
        "--output-rmf {output.rmf}"


rule analyze_ligand_combined:
    input:
        rmf=f"{TRAJ_ROOT}/combined/{{ligand}}/rmfs/0.rmf3",
        system=system_cif_path(),
        script="scripts/analyze_density_grids.py",
    output:
        mrc=[f"{ANALYSIS_ROOT}/combined/{{ligand}}/occupancy_{region}.mrc" for region in REGIONS],
    params:
        system_name=lambda wc: run_dir_name(wc.ligand),
        resolution=lambda wc: float(ANALYSIS.get("resolution", 4.0)),
        voxel_size=lambda wc: float(ANALYSIS.get("voxel_size", 1.0)),
        bin_width=lambda wc: float(ANALYSIS.get("bin_width", 0.5)),
        max_frames=lambda wc: int(ANALYSIS.get("max_frames", 0)),
    shell:
        "{PYTHON} scripts/analyze_density_grids.py "
        "--traj-root {TRAJ_ROOT}/combined/{wildcards.ligand} "
        "--output-dir {ANALYSIS_ROOT}/combined "
        "--mobile {wildcards.ligand} "
        "--system-name {params.system_name} "
        "--resolution {params.resolution} "
        "--voxel-size {params.voxel_size} "
        "--bin-width {params.bin_width} "
        "--max-frames {params.max_frames}"


rule mip_projections_combined:
    input:
        mrc=expand(
            f"{ANALYSIS_ROOT}/combined/{{ligand}}/occupancy_{{region}}.mrc",
            allow_missing=True,
            region=REGIONS,
        ),
        script="scripts/mip_projections.py",
    output:
        expand(
            f"{ANALYSIS_ROOT}/combined/{{ligand}}/proj_top_{{region}}.png",
            allow_missing=True,
            region=REGIONS,
        ),
        expand(
            f"{ANALYSIS_ROOT}/combined/{{ligand}}/proj_side_{{region}}.png",
            allow_missing=True,
            region=REGIONS,
        ),
    shell:
        "{PYTHON} scripts/mip_projections.py "
        "--analysis-dir {ANALYSIS_ROOT}/combined/{wildcards.ligand} "
        "--output-dir {ANALYSIS_ROOT}/combined/{wildcards.ligand}"
