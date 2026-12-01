# Codex Standards

Applies to Codex (CLI, App, IDE).

- Global instructions live at `$CODEX_HOME/AGENTS.md` (default `~/.codex/AGENTS.md`); project instructions live at `<project>/AGENTS.md` (and nested subdirectory `AGENTS.md` files).
- Native global config lives at `$CODEX_HOME/config.toml`; skills live under `$CODEX_HOME/skills/` (global) and `.codex/skills/` (project).
- Respect the project instruction byte cap (`project_doc_max_bytes`, default 32 KiB) by keeping `AGENTS.md` concise and placing specialized procedures in on-demand skills.
- Use Codex's native context compaction and hooks; never hardcode machine-specific paths in `config.toml`.
