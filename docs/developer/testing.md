# Testing

Validation is dry-run only. No installed global or project-local agent configuration is modified during repository checks. Destination rules come from [Agent native ecosystem layouts](research/agent-native-ecosystem-layouts.md); DCM status boundaries come from [Dynamic Context Manager](research/dynamic-context-manager.md).

## Required commands

### Windows (PowerShell 7.x)

```powershell
pwsh -NoProfile -File scripts/install.ps1 -Help
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent all -Scope global
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent all -Scope local -Project ./example-project
pwsh -NoProfile -File scripts/install.ps1 -DryRun -GlobalAgent opencode,claude-code,codex -LocalAgent cursor,antigravity,github-copilot -Project ./example-project
```

### macOS and Linux (Bash)

```bash
bash -n scripts/install.sh
bash scripts/install.sh --help
bash scripts/install.sh --dry-run --agent all --scope global
bash scripts/install.sh --dry-run --agent all --scope local --project ./example-project
bash scripts/install.sh --dry-run --global-agent opencode,claude-code,codex --local-agent cursor,antigravity,github-copilot --project ./example-project
```

All dry-run commands must exit successfully without writing files or creating backups. GitHub Actions (`.github/workflows/ci.yml`) runs both PowerShell 7 (`PSScriptAnalyzer`, manifest/orphan/link checks, behavioral tests) and Bash (`bash -n`, `ShellCheck`, end-to-end isolated install tests) automatically on `windows-latest` and `ubuntu-latest`.

## Validation matrix

| Check | Expected result |
|---|---|
| Agent IDs | All six IDs are accepted; unknown IDs are rejected with a clear message. |
| Scope conflicts | Combining `-Agent`/`--agent` with per-scope agent flags is rejected. |
| Surfaces | Every selected agent's GUI and CLI surfaces are reported once in the plan header; destinations are deduplicated. |
| Exclusions | Credential-bearing paths and `packages/` are reported as excluded and never read. |
| Placeholder hygiene | `.gitkeep` files and empty local instruction sets are skipped; no stub files are emitted. |
| OpenCode boundary | `dynamic-context-manager` and OpenCode configs/skills appear only for `opencode` at global scope. |
| Per-agent skills | Each agent receives shared workflow skills plus its own `adapters/<agent>/global/skills/` skill only. |
| Skill labels | OpenCode retains Title Case labels; non-OpenCode destinations rewrite `name:` to lowercase kebab-case matching the directory. |
| Native layouts | Claude Code writes `CLAUDE.md` + direct `skills/agents/commands`; Codex writes `$CODEX_HOME/AGENTS.md` and `<project>/AGENTS.md`; Cursor writes `.cursor/rules/*.mdc` (`alwaysApply: true`) + `~/.cursor/skills/`; Antigravity writes `plugins/agent-ecosystem/{plugin.json,rules/AGENTS.md,skills}`; Copilot writes `$COPILOT_HOME/` and `.github/` (`copilot-instructions.md`, `*.agent.md`, `*.prompt.md`). |
| Collision planning | Unchanged files report `unchanged`; existing changed files report `skip` (no backup) by default, and `backup+overwrite` with `-Force`/`--force`. |
| Portability | No absolute machine path or username appears in tracked configs; template variables substitute at install time. |
| Native runtimes | `install.ps1` uses PowerShell 7.x built-ins only; `install.sh` uses Bash + `jq` or `python3` with no Node.js requirement. |

## Repository checks

```bash
git status --short
git diff --check
git check-ignore -v HANDOFF.md .opencode/
```
