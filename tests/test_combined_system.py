#!/usr/bin/env python3

import os
import sys
from pathlib import Path

import IMP
import IMP.algebra
import IMP.atom
import IMP.core

sys.path.insert(0, str(Path(__file__).parent.parent))

from cgdye.io.cif import read_ff_system, write_ff_system
from cgdye.sim.dye_restraints import build_dye_restraints
from cgdye.topology.combined import build_combined_system


def test_build_combined_system_basic():
    system = build_combined_system(
        "inputs/structures/cx4.mol2",
        "inputs/structures/atto655.mol2",
        "CX4",
        "atto655",
        protein_template="cgdye/templates/cx4.template.cif",
        dye_template="cgdye/templates/atto655.template.cif",
    )
    assert system["name"] == "CX4_atto655"
    assert "CX4" in system["components"]
    assert "atto655" in system["components"]
    assert len(system["sites"]) > 0
    assert len(system["bonds"]) > 0
    assert len(system["angles"]) > 0
    assert len(system["dihedrals"]) > 0
    assert "lj_types" in system
    assert "LJ_C" in system["lj_types"]


def test_combined_system_cif_roundtrip(tmp_path):
    system = build_combined_system(
        "inputs/structures/cx4.mol2",
        "inputs/structures/atto655.mol2",
        "CX4",
        "atto655",
        protein_template="cgdye/templates/cx4.template.cif",
        dye_template="cgdye/templates/atto655.template.cif",
    )
    out = tmp_path / "combined.system.cif"
    write_ff_system(str(out), system)
    loaded = read_ff_system(str(out))
    assert loaded["name"] == "CX4_atto655"
    assert len(loaded["sites"]) == len(system["sites"])
    assert "LJ_C" in loaded.get("lj_types", {})


def test_build_dye_restraints_smoke():
    system = build_combined_system(
        "inputs/structures/cx4.mol2",
        "inputs/structures/atto655.mol2",
        "CX4",
        "atto655",
        protein_template="cgdye/templates/cx4.template.cif",
        dye_template="cgdye/templates/atto655.template.cif",
    )

    model = IMP.Model()
    site_particles = {}
    for i, s in enumerate(system["sites"]):
        p = IMP.Particle(model)
        IMP.core.XYZ.setup_particle(
            p,
            IMP.algebra.Vector3D(float(i), 0.0, 0.0),
        )
        site_particles[s["id"]] = p

    restraints = build_dye_restraints(model, system, site_particles)
    assert len(restraints) > 0
