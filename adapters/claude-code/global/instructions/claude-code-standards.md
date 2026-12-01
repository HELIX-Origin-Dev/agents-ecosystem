# Claude Code Standards

Applies to Claude Code (CLI, Desktop, VS Code, JetBrains).

- Global instructions live at `~/.claude/CLAUDE.md`; project instructions live at `./CLAUDE.md` or `./.claude/CLAUDE.md`.
- Native skills, agents, and commands live directly under `~/.claude/{skills,agents,commands}` (global) and `.claude/{skills,agents,commands}` (project).
- Use Claude Code's native context compaction (`/compact`) and native permission controls; do not install third-party context-pruning plugins.
- Keep `CLAUDE.md` concise so always-loaded context stays lean; move multi-step workflows into on-demand skills.
