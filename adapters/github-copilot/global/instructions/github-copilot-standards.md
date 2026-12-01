# GitHub Copilot Standards

Applies to GitHub Copilot (CLI, IDE, Editor).

- Global customizations live under `$COPILOT_HOME` (default `~/.copilot/`): `copilot-instructions.md`, `instructions/*.instructions.md`, `skills/`, `agents/*.agent.md`, `prompts/*.prompt.md`, and `hooks/hooks.json`.
- Project customizations live under `.github/`: `.github/copilot-instructions.md`, `.github/instructions/*.instructions.md`, `.github/skills/`, `.github/agents/*.agent.md`, and `.github/prompts/*.prompt.md`.
- Treat `$COPILOT_HOME/config.json` and installed-plugin state as Copilot-managed read-only files; never overwrite them via the installer.
- Native Copilot compaction remains authoritative; `preCompact` hooks are notification-only.
