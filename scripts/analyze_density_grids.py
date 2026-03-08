#!/usr/bin/env python
"""Backwards-compatible CLI wrapper for cgdye density analysis."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from cgdye.analysis.density import main


if __name__ == "__main__":
    main()
