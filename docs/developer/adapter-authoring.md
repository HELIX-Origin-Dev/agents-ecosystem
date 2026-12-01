# Adapter Authoring

An adapter translates canonical source units into one agent's native layout. Native paths, plugin formats, and surface-sharing rules are defined in [Agent native ecosystem layouts](research/agent-native-ecosystem-layouts.md). DCM boundaries are defined in [Dynamic Context Manager](research/dynamic-context-manager.md), and Copilot fragment rules are defined in [GitHub Copilot native adapter](research/github-copilot-native-adapter.md).

## When to add an adapter

Add an adapter when:

- a new agent needs global or local restoration;
- an existing agent changes its discovery paths or plugin manifest format;
- a surface stops sharing configuration with its sibling surfaces.

Do not add an adapter that duplicates a full asset tree. Native folders should contain only manifests and small format-specific fragments.

## Files to create

```text
adapters/<agent-id>/
├── manifest.json
├── global/
│   ├── instructions/        # Agent-specific standards merged with src/global/instructions
│   ├── skills/              # Agent-specific skills merged with src/global/skills
│   └── <native configs, hooks, plugin manifests, or plugins>
└── local/
    ├── instructions/
    ├── skills/
    └── <optional local fragments>
```

## Adapter manifest schema

| Field | Type | Required | Meaning |
|---|---|---|---|
| `id` | string | Yes | Stable lowercase ID used by `--agent`. |
| `displayName` | string | Yes | Human-readable product name. |
| `sharedConfig` | boolean | Yes | Whether GUI and CLI surfaces share one tree. |
| `surfaces` | array of strings | Yes | Surface IDs reported in plans. |
| `pluginFormat` | string | Yes | `opencode-config`, `claude-plugin`, `codex-plugin`, `cursor-plugin`, `antigravity-plugin`, or `copilot-agent-plugin`. |
| `scopes.global.root` | string | Yes | Logical global destination base. |
| `scopes.local.root` | string | Yes | Project-relative local destination base. |
| `scopes.<scope>.components` | array | Yes | Component mappings for that scope. |

### Component schema

| Field | Type | Required | Meaning |
|---|---|---|---|
| `id` | string | Yes | Stable component identifier. |
| `source` | string or array of strings | Yes | One or more logical paths under `src/` or `adapters/`. |
| `destination` | string | Yes | Relative path under the scope root (`.` resolves to the scope root itself). |
| `transform` | string | No | One of the transforms listed in [Architecture](architecture.md#transformations). Defaults to `copy`. |
| `trigger` | string | No | Optional YAML `trigger` value for `antigravity-rule` (`always_on`, `model_decision`, `glob`, or `manual`). |
| `exclusiveTo` | string | No | Agent ID that may emit this component, used for OpenCode V2-only assets. |

## Minimal example

```json
{
  "id": "example",
  "displayName": "Example Agent",
  "sharedConfig": true,
  "surfaces": ["cli", "gui"],
  "pluginFormat": "example-plugin",
  "scopes": {
    "global": {
      "root": "~/.example",
      "components": [
        {
          "id": "instructions",
          "source": "src/global/instructions",
          "destination": "AGENTS.md",
          "transform": "agents-md"
        },
        {
          "id": "skills",
          "source": "src/global/skills",
          "destination": "skills"
        }
      ]
    },
    "local": {
      "root": ".example",
      "components": [
        {
          "id": "skills",
          "source": "src/local/skills",
          "destination": "skills"
        }
      ]
    }
  }
}
```

This is a shape example only. A real adapter must use the agent's documented native paths and manifest format.

## Native layout summary

| Agent | Native global targets |
|---|---|
| OpenCode V2 | `opencode.jsonc`, `cli.json`, `opencode-standards.md`, `shell-strategies.md`, `instructions/`, `skills/`, `agents/`, `commands/`, `templates/`, and `plugins/dynamic-context-manager/`. |
| Claude Code | `CLAUDE.md` plus direct `skills/`, `agents/`, `commands/`, and `templates/` under `~/.claude/`. |
| Codex | `AGENTS.md`, `config.toml`, and `skills/` under `$CODEX_HOME` (project instructions go to `<project>/AGENTS.md`). |
| Cursor | `~/.cursor/skills/` plus `~/.cursor/plugins/local/agent-ecosystem/` (`.cursor-plugin/plugin.json`, `rules/*.mdc`, `agents/`, `commands/`). |
| Antigravity | `~/.gemini/config/plugins/agent-ecosystem/` with closed-schema `plugin.json`, `rules/AGENTS.md`, and `skills/`. |
| GitHub Copilot | `$COPILOT_HOME/` (`copilot-instructions.md`, `skills/`, `agents/*.agent.md`, `prompts/*.prompt.md`, `hooks/hooks.json`); local targets live under `.github/`. |

Standalone Antigravity rules under `rules/` (other than `AGENTS.md`/`GEMINI.md`) require YAML frontmatter with a valid `trigger` value. Copilot internal `config.json` and installed-plugin state are read-only sources, not installer targets.

## Surface handling

Set `sharedConfig: true` when official documentation confirms that GUI and CLI surfaces read the same configuration. The installer will report all `surfaces` but write one tree.

If an agent truly has separate global config per surface, set `sharedConfig: false` and declare per-surface roots explicitly. This requires a matching installer change and canonical research update before it is accepted.

## Portability requirements

- Use forward slashes in manifest logical paths.
- Do not put absolute user paths, home directories, or platform-specific drive letters in manifests.
- Use scope variables such as `~/.example` or project-relative `.example`; the installer resolves them.
- Do not copy credential-bearing filenames into any component.
- Do not port the OpenCode V2 `dynamic-context-manager` plugin implementation. Use `exclusiveTo: "opencode"` for any OpenCode-only component; other agents receive native DCM fragments.
- Keep plugin manifest versions as placeholder values; they are not product releases.

## Registration

After creating an adapter:

1. Add its ID to the installer's known adapter list and help text.
2. Add the adapter's plugin format to the documented format enum.
3. Add any new transform to the installer and to [Architecture](architecture.md#transformations).
4. Add user-facing notes to [Installation](../user/installation.md) only when behavior changes for users.
5. Update canonical research if the agent's native layout facts changed.

## Validation

### Windows (PowerShell 7.x)

```powershell
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent <agent-id> -Scope global
pwsh -NoProfile -File scripts/install.ps1 -DryRun -Agent <agent-id> -Scope local -Project ./example-project
```

### macOS and Linux (Bash)

```bash
bash -n scripts/install.sh
bash scripts/install.sh --dry-run --agent <agent-id> --scope global
bash scripts/install.sh --dry-run --agent <agent-id> --scope local --project ./example-project
```

Confirm that:

- surfaces are reported and destinations are deduplicated;
- no excluded path is read and any match is reported;
- no `.gitkeep` file or empty local instruction stub is emitted;
- no destination contains a machine-specific absolute path;
- existing changed files are reported as `skip` without `-Force`/`--force`, and `backup+overwrite` with `-Force`/`--force`.

See [Testing](testing.md) for the full validation checklist.
