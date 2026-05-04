#!/usr/bin/env python
"""Migrate reference rotamer libraries to RMF format in lib/."""

import os
import sys
from pathlib import Path
import re

import click
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from cgdye.sampling.rotamer import load_reference_rotamers
from cgdye.io.rotamer_rmf import write_rotamer_library_rmf


@click.command(context_settings={"help_option_names": ["-h", "--help"]})
@click.option("--src-dir", default="thirdparty/FRETpredict/FRETpredict/lib", show_default=True)
@click.option("--dest-dir", default="cgdye/templates/rotamer", show_default=True)
@click.option("--cutoff", default=30, show_default=True, type=int)
def main(src_dir, dest_dir, cutoff):
    src = Path(src_dir)
    dest = Path(dest_dir)
    dest.mkdir(exist_ok=True)

    # Find all PDB files
    pdbs = list(src.glob("*.pdb"))
    click.echo(f"Found {len(pdbs)} potential dyes in {src_dir}")

    for pdb in pdbs:
        dye_id = pdb.stem
        # Try to find corresponding DCD and weights for the specified cutoff
        dcd = src / f"{dye_id}_cutoff{cutoff}.dcd"
        weights = src / f"{dye_id}_cutoff{cutoff}_weights.txt"

        if not dcd.exists():
            # Fallback to cutoff 10 if 30 doesn't exist
            dcd = src / f"{dye_id}_cutoff10.dcd"
            weights = src / f"{dye_id}_cutoff10_weights.txt"
            if not dcd.exists():
                click.echo(f"  Skipping {dye_id}: no DCD for cutoff {cutoff} or 10")
                continue
            click.echo(f"  {dye_id}: Using cutoff 10 (cutoff {cutoff} not found)")

        click.echo(f"  Converting {dye_id}...")
        try:
            data = load_reference_rotamers(pdb, dcd, weights)
            
            lib = {
                "weight": data["weights"].tolist(),
                "atom_names": data["atom_names"],
                "coords": {i + 1: data["coords"][i] for i in range(data["coords"].shape[0])}
            }
            
            output_path = dest / f"{dye_id}.rmf3"
            write_rotamer_library_rmf(str(output_path), lib)
            click.echo(f"    Done: {len(lib['weight'])} rotamers -> {output_path}")
            
        except Exception as e:
            click.echo(f"    Error: {e}")


if __name__ == "__main__":
    main()
