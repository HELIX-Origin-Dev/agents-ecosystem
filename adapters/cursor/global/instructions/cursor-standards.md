# Cursor Standards

Applies to Cursor (Editor and CLI).

- Project rules live under `.cursor/rules/*.mdc` with YAML frontmatter (`description`, `globs`, `alwaysApply`). Use `alwaysApply: true` sparingly for core standards only.
- Skills live under `~/.cursor/skills/<skill-id>/SKILL.md` (global) and `.cursor/skills/<skill-id>/SKILL.md` (project).
- User-level global rules are managed in the Cursor Customize UI; local plugins for development live under `~/.cursor/plugins/local/`.
- Use Cursor's native `/summarize` and `/compress` commands for context management.
