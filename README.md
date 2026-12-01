# Portable Agent Ecosystem

A portable repository for restoring a canonical agent ecosystem into native OpenCode V2, Claude Code, Codex, Cursor, Google Antigravity, and GitHub Copilot layouts.

The repository keeps shared agent-neutral assets in `src/`, per-agent configs, instructions, skills, and manifests in `adapters/<agent>/`, and renders the result through native OS installers (PowerShell 7.x on Windows, Bash on macOS/Linux) with no Node.js download required. GUI and CLI surfaces are handled as one shared configuration per scope rather than as duplicate installs.

Published documentation: [agents-ecosystem.helix-origin.club](https://agents-ecosystem.helix-origin.club). Project direction is tracked in [ROADMAP.md](ROADMAP.md).

## Why this exists

- Restore global and local instructions, skills, agents, commands, templates, and plugins from one source.
- Install into six agents using their native folder and manifest conventions.
- Preview every write with `--dry-run`.
- Skip existing changed files by default without writing backups; overwrite only with `-Force` / `--force` after creating a timestamped backup.
- Keep credential-bearing files out of the repository and out of installer output.

## Supported agents

| Agent | ID | Surfaces |
|---|---|---|
| OpenCode V2 | `opencode` | CLI/TUI and Desktop GUI |
| Claude Code | `claude-code` | CLI, Desktop, VS Code, JetBrains |
| Codex | `codex` | CLI, App, IDE |
| Cursor | `cursor` | Editor and CLI |
| Google Antigravity | `antigravity` | App, CLI, IDE |
| GitHub Copilot | `github-copilot` | CLI, IDE, Editor |

Native discovery paths and plugin formats are documented in [Agent native ecosystem layouts](docs/developer/research/agent-native-ecosystem-layouts.md).

## Quick start

### Windows (PowerShell 7.x)

```powershell
pwsh -NoProfile -File scripts/install.ps1 -Help
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent all -Scope global
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent all -Scope local -Project ./example-project
```

### macOS and Linux (Bash)

```bash
bash -n scripts/install.sh
bash scripts/install.sh --help
bash scripts/install.sh --dry-run --agent all --scope global
bash scripts/install.sh --dry-run --agent all --scope local --project ./example-project
```

Remove `-DryRun` / `--dry-run` only when you intend to write to the resolved native destinations.

### Mixed scope

```powershell
pwsh -NoProfile -File scripts/install.ps1 -DryRun `
  -GlobalAgent opencode,codex `
  -LocalAgent cursor,antigravity `
  -Project ./example-project
```

```bash
bash scripts/install.sh --dry-run \
  --global-agent opencode,codex \
  --local-agent cursor,antigravity \
  --project ./example-project
```

## Repository layout

```mermaid
flowchart LR
  S["src/global and src/local"] --> M["manifest and adapters/*"]
  M --> I["scripts/install.ps1 and scripts/install.sh"]
  I --> N["Native agent trees"]
  D["docs/"] --> R["Canonical research"]
  R --> U["User and developer guides"]
```

| Path | Purpose |
|---|---|
| `src/global/` | Shared agent-neutral instructions, workflow skills, agents, commands, and templates. |
| `src/local/` | Shared local ecosystem placeholders. |
| `manifest/` | Asset inventory, exclusions, and scope declarations. |
| `adapters/` | Per-agent native layouts, configs, agent-specific instructions, skills, plugins, and manifests. |
| `scripts/install.ps1` | Native PowerShell 7.x installer for Windows. |
| `scripts/install.sh` | Native Bash installer for macOS and Linux. |
| `docs/user/` | Installation, scope, and troubleshooting guides. |
| `docs/developer/` | Architecture, adapter authoring, testing, and canonical research. |

## Documentation

- [Published documentation site](https://agents-ecosystem.helix-origin.club)
- [Roadmap](ROADMAP.md)
- [Privacy notice](PRIVACY.md)
- [Documentation source](docs/index.md)
- [Installation](docs/user/installation.md)
- [Scope and collision policy](docs/user/scope-and-collision-policy.md)
- [Troubleshooting](docs/user/troubleshooting.md)
- [Architecture](docs/developer/architecture.md)
- [Adapter authoring](docs/developer/adapter-authoring.md)
- [Testing](docs/developer/testing.md)
- [Developer research index](docs/developer/research/README.md)
- [GitHub Copilot native adapter](docs/developer/research/github-copilot-native-adapter.md)
- [Dynamic Context Manager (DCM)](docs/developer/research/dynamic-context-manager.md)

## Safety boundaries

- Credential-bearing files are excluded before any read or copy.
- The OpenCode V2 DCM implementation (`dynamic-context-manager`) is emitted only for `opencode`; other agents receive native DCM fragments. Current context is reported separately from cumulative usage in [DCM research](docs/developer/research/dynamic-context-manager.md).
- No absolute machine path is tracked in canonical config.
- DCM is copied directly from the canonical source tree into each agent's native adapter layout; the installer performs no remote operation.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). By participating, you agree to the [Code of Conduct](CODE_OF_CONDUCT.md). Report security issues through the process in [SECURITY.md](SECURITY.md).

## License

MIT. See [LICENSE](LICENSE).
