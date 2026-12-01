# Installation

The native installers restore shared portable assets from `src/` and per-agent configs, instructions, skills, and plugins from `adapters/<agent>/` into native OpenCode V2, Claude Code, Codex, Cursor, Google Antigravity, and GitHub Copilot layouts. They support global, local, and per-agent mixed scope, and treat each agent's GUI and CLI surfaces as one native configuration per scope.

For authoritative discovery paths and plugin formats, see [Agent native ecosystem layouts](../developer/research/agent-native-ecosystem-layouts.md). For DCM status semantics, see [Dynamic Context Manager](../developer/research/dynamic-context-manager.md).

## Prerequisites

- **Windows:** PowerShell 7.0 or newer (`pwsh`).
- **macOS / Linux:** Bash plus either `jq` or `python3` (standard OS tools) to parse JSON manifests.
- A writable target directory for the selected scope.
- No Node.js runtime or package manager download is required.

## Commands

Run commands from the repository root.

### Windows (PowerShell 7.x)

```powershell
pwsh -NoProfile -File scripts/install.ps1 -Help
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent all -Scope global
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent opencode,claude-code -Scope local -Project ./example-project
pwsh -NoProfile -File scripts/install.ps1 -DryRun -GlobalAgent opencode,codex -LocalAgent cursor,antigravity -Project ./example-project
```

### macOS and Linux (Bash)

```bash
bash scripts/install.sh --help
bash scripts/install.sh --dry-run --agent all --scope global
bash scripts/install.sh --dry-run --agent opencode,claude-code --scope local --project ./example-project
bash scripts/install.sh --dry-run --global-agent opencode,codex --local-agent cursor,antigravity --project ./example-project
```

Remove `-DryRun` / `--dry-run` only when you intend to write to the resolved native destinations.

## Options

| PowerShell (`install.ps1`) | Bash (`install.sh`) | Argument | Behavior |
|---|---|---|---|
| `-Agent` | `--agent` | Comma-separated agent IDs or `all` | Applies one scope to the listed agents. Cannot be combined with per-scope agent flags. |
| `-Scope` | `--scope` | `global`, `local`, or `both` | Scope used with `-Agent` / `--agent`. Defaults to `both`. |
| `-GlobalAgent` | `--global-agent` | Comma-separated agent IDs or `all` | Installs the listed agents at global scope. |
| `-LocalAgent` | `--local-agent` | Comma-separated agent IDs or `all` | Installs the listed agents at local scope. |
| `-Project` | `--project` | Directory path | Project root for local scope. Defaults to the current working directory. |
| `-DryRun` | `--dry-run` | None | Prints the full write plan without changing the filesystem. |
| `-Force` | `--force` | None | Creates a timestamped backup and overwrites changed existing files. Unchanged files are skipped. |
| `-Help` | `--help`, `-h` | None | Prints usage and exits. |

When no agent-selection option is provided in an interactive terminal, the installer prompts for agents and scope.

## Supported agent IDs

| ID | Product | Surfaces reported |
|---|---|---|
| `opencode` | OpenCode V2 | CLI/TUI and Desktop GUI |
| `claude-code` | Claude Code | CLI, Desktop, VS Code, JetBrains |
| `codex` | Codex | CLI, App, IDE |
| `cursor` | Cursor | Editor and CLI |
| `antigravity` | Google Antigravity | App, CLI, IDE |
| `github-copilot` | GitHub Copilot | CLI, IDE, Editor |

GUI and CLI surfaces are reported for validation but are not installed twice. The installer writes one native tree per agent and scope.

## Install flow

```mermaid
flowchart TD
  A["Parse flags or interactive chooser"] --> B["Validate agent IDs and scopes"]
  B --> C["Load manifests"]
  C --> D["Resolve destination roots"]
  D --> E["Expand components and exclude unsafe paths"]
  E --> F["Deduplicate destinations per scope"]
  F --> G{"Dry run?"}
  G -->|"Yes"| H["Print plan and exit"]
  G -->|"No"| I{"Existing changed file?"}
  I -->|"No"| J["Write or skip unchanged"]
  I -->|"Yes and Force"| K["Back up then overwrite"]
  I -->|"Yes and no Force"| L["Skip without backup"]
  J --> M["Print summary"]
  K --> M
  L --> M
```

## Dry-run output

A dry-run reports:

- reported surfaces for each selected agent;
- for each planned file: agent, scope, source unit(s), resolved destination label, transform, and action (`create`, `unchanged`, `skip`, or `backup+overwrite`);
- any excluded source paths (reported by logical path without reading them);
- total planned destination count.

Dry-run performs no writes, no backups, and no deletions.

## Safety notes

- Credential-bearing paths are excluded by path pattern before any filesystem read.
- `.gitkeep` placeholders and empty local instruction sets are skipped so clean projects are not polluted with stub files.
- The OpenCode V2 DCM plugin (`dynamic-context-manager`) is emitted only for `opencode` at global scope.
- No absolute machine path is written into tracked config; templates use install-time substitution.
- Repository initialization, commits, and remote operations are not performed by the installer.

For collision details and backup naming, see [Scope and collision policy](scope-and-collision-policy.md).
