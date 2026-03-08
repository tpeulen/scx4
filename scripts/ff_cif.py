#!/usr/bin/env python
"""Backwards-compatible shim for cgdye mmCIF IO."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from cgdye.io.cif import read_ff_system, write_ff_system

__all__ = ["read_ff_system", "write_ff_system"]
