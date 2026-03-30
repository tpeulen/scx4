# ENTRY.md — Agent Loop Instructions

You are working on the **IMP Dye Rotamer Library** project. Read this file fully before starting any work.

## First Action

1. Read `AGENTS/PRD.md` for the full task breakdown and dependency graph.
2. Read `AGENTS/RESEARCH.md` for technical context (APIs, data formats, algorithms).
3. Read `PROGRESS.TXT` (or create it if missing) to see what has been completed.
4. Read `agents.md` for existing project conventions.

## Progress Tracking

**You MUST write to `PROGRESS.TXT` after completing every task.** Use this format:

```
[TASK-ID] STATUS | DATE | SUMMARY
```

Example:
```
[0.1] DONE  | 2026-03-30 | Created PROGRESS.TXT
[0.2] WIP   | 2026-03-30 | Converting A48_C1R.pdb to mmCIF, 50% done
[0.3] BLOCK | 2026-03-30 | Blocked on 0.2, need template format first
```

Status values: `DONE`, `WIP` (in progress), `BLOCK` (blocked), `SKIP` (skipped with reason), `TODO` (not started).

## Task Selection Rule

**Always pick the lowest-numbered `TODO` or `BLOCK` task that has all its dependencies marked `DONE`.** Check PRD.md dependency graph.

If all remaining tasks are blocked, stop and report in PROGRESS.TXT what is blocking.

## Code Conventions

- **IMP only**. No MDAnalysis, no MDTraj, no scipy (except for clustering in Phase 5). Use `IMP.*` and `ihm.*` APIs.
- **mmCIF for all data**. Use `ihm.format.CifReader`/`ihm.format.CifWriter` or the existing helpers in `cgdye/io/cif.py`.
- **Follow cgdye patterns**. Read existing code in `cgdye/io/`, `cgdye/topology/`, `cgdye/sim/` and mimic the style.
- **No comments** unless explicitly requested.
- **Write tests** alongside code. All tests go in `tests/`. Test file naming: `test_{module}.py`.
- **Run `pixi run test`** after completing each task to ensure nothing is broken.

## Per-Task Workflow

For each task you work on:

1. **Append to PROGRESS.TXT**: Mark task as `WIP` with a one-line description.
2. **Read relevant existing code**: Understand the patterns before writing.
3. **Implement**: Write the code. Follow existing file organization.
4. **Write tests**: At minimum a round-trip or smoke test.
5. **Run tests**: Execute `pixi run test`. Fix any failures.
6. **Update PROGRESS.TXT**: Mark task as `DONE` with summary of what was implemented and which files were created/modified.

## Key File Locations

| Purpose | Path |
|---------|------|
| Project root | `/Users/tpeulen/dev/cgdye` |
| Package | `cgdye/` |
| I/O modules | `cgdye/io/` |
| Template CIF I/O | `cgdye/io/template_cif.py` |
| System CIF I/O | `cgdye/io/cif.py` |
| Topology builder | `cgdye/topology/builder.py` |
| Simulation runner | `cgdye/sim/runner.py` |
| Existing templates | `cgdye/templates/` |
| Input structures | `inputs/structures/` |
| Tests | `tests/` |
| Scripts | `scripts/` |
| FRETpredict dye data | `/Users/tpeulen/dev/FRETpredict/FRETpredict/lib/` |
| IMP source | `/Users/tpeulen/dev/imp/` |

## Stopping Conditions

Stop the loop when:
- All tasks in PRD.md are `DONE` or `SKIP`.
- All remaining tasks are `BLOCK` and you cannot resolve the blocker.
- You have completed 3 tasks in this session (to allow review between loops).

When stopping, append a **SESSION SUMMARY** section to PROGRESS.TXT:
```
--- SESSION YYYY-MM-DD ---
Completed: [list task ids]
Next up: [lowest TODO task id and brief description]
Issues: [any blockers or notes]
---
```

## Quick Reference: IMP API Patterns

```python
import IMP
import IMP.atom
import IMP.core
import IMP.algebra

m = IMP.Model()
h = IMP.atom.read_pdb_any("file.cif", m)
atoms = IMP.atom.get_by_type(h, IMP.atom.ATOM_TYPE)
xyz = IMP.core.XYZ(atom.get_particle())
xyzr = IMP.core.XYZR.setup_particle(atom.get_particle(), radius)
sel = IMP.atom.Selection(h, chain_id="A", residue_index=452, atom_type=IMP.atom.AT_CA)
```

## Quick Reference: mmCIF Read/Write (cgdye pattern)

```python
from cgdye.io.cif import read_ff_system, write_ff_system
system = read_ff_system("path.system.cif")
write_ff_system("output.system.cif", system)
```

For new categories, use `ihm.format.CifWriter` directly:
```python
import ihm.format
with open(path, 'w') as fh:
    w = ihm.format.CifWriter(fh)
    w.start_block("my_category")
    w.loop("_my_cat.id _my_cat.value".split(),
           [[1, "hello"], [2, "world"]])
    w.end_block()
```
