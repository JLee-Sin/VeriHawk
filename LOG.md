# Log

Significant additions and changes to VeriHawk, newest first.

Every push must add an entry here. A GitHub Action checks this, using `.github/workflows/push-checks.yml`. Copy the format of the entries below: a date and title, then the author, the changes and the files.

## 2026-12-26: Claude Code agents

- **Author:** Jayden Lee-Sin, with Claude Code
- **Added:** Six Claude Code subagents, one for each part of the project: parsing, the diagram, the editor plugin, structure rules and estimates, the local model, and independent verification.
- **Files:** `.claude/agents/rtl-parser.md`, `.claude/agents/diagram-gui.md`, `.claude/agents/vim-plugin.md`, `.claude/agents/structures-estimates.md`, `.claude/agents/local-model.md`, `.claude/agents/rtl-verifier.md`

## 2026-12-26: Shorter README

- **Author:** Jayden Lee-Sin
- **Removed:** The early-development notice, the worked example and the list of related projects.
- **Files:** `README.md`

## 2026-12-26: Change log and push checks

- **Author:** Jayden Lee-Sin, with Claude Code
- **Added:** This log, with earlier commits filled in.
- **Added:** A GitHub Action that runs on every push. It fails if `LOG.md` has no new entry, or if any Python, JavaScript, Vim or shell file has a syntax error.
- **Changed:** The README now has a Contributing section that explains both checks.
- **Files:** `LOG.md`, `README.md`, `.github/workflows/push-checks.yml`, `.github/scripts/check-log.sh`, `.github/scripts/check-compile.sh`

## 2026-12-26: README and project intent

- **Author:** Jayden Lee-Sin, with Claude Code
- **Added:** A full README covering the planned features, architecture, estimates, certainty, language model, limitations and roadmap.
- **Added:** `.gitignore`, which excludes `CLAUDE.md`.
- **Files:** `README.md`, `.gitignore`
- **Commit:** `af9b6c6`

## 2026-12-24: Initial commit

- **Author:** Jayden Lee-Sin
- **Added:** The MIT license and an empty README.
- **Files:** `LICENSE`, `README.md`
- **Commit:** `3b2a4f1`
