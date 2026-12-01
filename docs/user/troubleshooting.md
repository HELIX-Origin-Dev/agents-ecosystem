# Troubleshooting

Native paths and format requirements are defined in [Agent native ecosystem layouts](../developer/research/agent-native-ecosystem-layouts.md). This page covers observed symptoms and safe checks.

## No agents selected

**Symptom:** The installer reports that no agent was selected.

**Cause:** No agent selection parameter was supplied, and interactive input was unavailable.

**Resolution:** Pass an explicit selection:

```powershell
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent all -Scope global
```

```bash
bash scripts/install.sh --dry-run --agent all --scope global
```

## Unknown agent ID

**Symptom:** The installer rejects an agent ID.

**Cause:** The ID is not one of `opencode`, `claude-code`, `codex`, `cursor`, `antigravity`, or `github-copilot`.

**Resolution:** Use the exact IDs listed in [Installation](installation.md#supported-agent-ids).

## Conflicting scope options

**Symptom:** The installer reports that `-Agent` / `--agent` cannot be combined with per-scope agent options.

**Cause:** Both `-Agent` / `--agent` and `-GlobalAgent`/`-LocalAgent` (or `--global-agent`/`--local-agent`) were passed together.

**Resolution:** Use either `-Agent` with `-Scope`, or explicit `-GlobalAgent` / `-LocalAgent` lists.

## Destination already exists

**Symptom:** A planned component is reported as `skip`.

**Cause:** The destination file exists with different content and `-Force` / `--force` was not supplied. No backup is written when skipping.

**Resolution:** Keep the existing file, or rerun with `-Force` / `--force`. A timestamped backup (`*.agent-ecosystem.bak-*`) is created before any overwrite. See [Scope and collision policy](scope-and-collision-policy.md#collision-states).

## Source path excluded

**Symptom:** A source path is reported as `excluded (never read)`.

**Cause:** The source path matched a credential, secret, or `packages/` exclusion rule in `manifest/assets.json`.

**Resolution:** Do not bypass the exclusion. Remove sensitive files from the source tree.

## OpenCode config paths look unusual

**Symptom:** Tracked `opencode.jsonc` contains a template variable before installation.

**Cause:** Canonical config uses install-time variables (`{{OPENCODE_CONFIG_HOME}}`, `{{HOME}}`, `{{PROJECT_ROOT}}`) so no machine-specific absolute path is tracked.

**Resolution:** Run the installer with the intended `OPENCODE_CONFIG_HOME`. Variables are substituted at install time. `cli.json` is global-only; there is no project-local CLI settings file.

## Plugin or customization is not discovered

**Symptom:** An installed file is present on disk but the agent does not load it.

**Checks:**

| Agent | Check |
|---|---|
| OpenCode V2 | Local plugins must be directories under `plugins/`; CLI plugins are declared in global `cli.json`; instructions are loaded from `opencode.jsonc`. |
| Claude Code | Global instructions must be `~/.claude/CLAUDE.md` (not `AGENTS.md`), and skills/agents/commands live directly under `~/.claude/{skills,agents,commands}` or `.claude/`. |
| Codex | Global instructions live at `$CODEX_HOME/AGENTS.md` and project instructions at `<project>/AGENTS.md` (not inside `.codex/`). |
| Cursor | Project rules must use `.cursor/rules/*.mdc` with YAML frontmatter (`alwaysApply: true` for always-on); global skills live in `~/.cursor/skills/`. |
| Antigravity | Native plugins live under `~/.gemini/config/plugins/<name>/` with `plugin.json`, `rules/AGENTS.md`, and `skills/`. Keep each rule file well under 24,000 bytes. |
| GitHub Copilot | Global files live under `$COPILOT_HOME` (`~/.copilot/`) and repo files under `.github/` (`copilot-instructions.md`, `skills/`, `agents/*.agent.md`, `prompts/*.prompt.md`). Internal `config.json` is not an install target. |

## Validation checklist

### Windows (PowerShell 7.x)

```powershell
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent all -Scope global
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent all -Scope local -Project ./example-project
```

### macOS and Linux (Bash)

```bash
bash -n scripts/install.sh
bash scripts/install.sh --dry-run --agent all --scope global
bash scripts/install.sh --dry-run --agent all --scope local --project ./example-project
```

These commands do not modify installed agent configuration.
