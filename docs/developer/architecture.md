# Architecture

This repository keeps one canonical source of truth and renders it into native adapter layouts at install time. Native discovery paths and plugin rules are defined once in [Agent native ecosystem layouts](research/agent-native-ecosystem-layouts.md). DCM behavior is defined in [Dynamic Context Manager](research/dynamic-context-manager.md), and GitHub Copilot boundaries are defined in [GitHub Copilot native adapter](research/github-copilot-native-adapter.md).

## Goals

- Avoid duplicated full asset trees for six agents.
- Preserve each agent's native folder and manifest conventions.
- Handle GUI and CLI surfaces without writing the same config twice.
- Support global, local, and per-agent mixed scope.
- Make every write previewable with `--dry-run`.
- Exclude credential-bearing files before any read.

## Layers

| Layer | Path | Responsibility |
|---|---|---|
| Shared portable source | `src/global/`, `src/local/` | Agent-neutral instructions, core workflow skills, agents, commands, and templates shared across all six agents. |
| Manifests | `manifest/assets.json`, `manifest/scopes.json`, `adapters/<agent>/manifest.json` | Declare source units, exclusion patterns, scope roots, component mappings, transforms, and surfaces. |
| Per-agent adapters | `adapters/<agent>/{global,local}/` | Agent-specific configs, agent-specific instructions, agent-specific skills, native plugin manifests, and the OpenCode V2-only DCM plugin. |
| Native installers | `scripts/install.ps1` (Windows PowerShell 7.x), `scripts/install.sh` (macOS/Linux Bash) | Parse options, resolve destinations, expand multi-source components, apply exclusions and transforms, handle collisions, and write or dry-run without external runtimes. |
| Documentation | `docs/user/`, `docs/developer/` | User procedures and developer extension points, linked to canonical research. |

```mermaid
flowchart LR
  G["src/global"] --> M["manifest/assets.json"]
  L["src/local"] --> M
  M --> I["scripts/install.ps1 and scripts/install.sh"]
  S["manifest/scopes.json"] --> I
  A["adapters/*/manifest.json"] --> I
  N["adapters/*/global and local configs, instructions, skills"] --> I
  I --> O1["OpenCode native tree"]
  I --> O2["Claude Code native tree"]
  I --> O3["Codex native tree"]
  I --> O4["Cursor native tree"]
  I --> O5["Antigravity native tree"]
  I --> O6["GitHub Copilot native tree"]
```

## Canonical source tree

`src/global/` contains strictly shared, agent-neutral assets:

- `instructions/10-core-standards.md` — lean workspace, git safety, secret hygiene, proportionate verification, GitHub Pages, mdBook, HELIX hub, and org profile rules;
- `skills/` — shared on-demand workflow skills (`documentation-standards`, `github-org-profile-standards`, `github-pages-standards`, `handoff-continuity`, `helix-hub-standards`, `local-only-guardrails`, `mdbook-standards`, `release-notes`, `research-first`);
- `agents/`, `commands/`, `templates/`.

Agent-specific configs, instructions, skills, commands, and plugins live under `adapters/<agent>/{global,local}/` (for example, `adapters/opencode/global/config/opencode.jsonc` and `adapters/opencode/global/plugins/dynamic-context-manager/`).

`src/local/` holds the corresponding shared local ecosystem placeholders until project-local assets are added.

DCM reports current active context separately from cumulative session accounting; its complete status boundaries are defined in [Dynamic Context Manager](research/dynamic-context-manager.md).

Credential-bearing files are never part of the canonical tree. The exclusion rules are applied by path before any file is read.

## Manifest model

### `manifest/assets.json`

Declares canonical asset categories and exclusion patterns. It is the inventory of what may be restored.

### `manifest/scopes.json`

Declares scope names, destination-base variables, and which environment variables may be resolved at run time.

### `adapters/<agent>/manifest.json`

Declares:

- stable agent `id` and display name;
- `surfaces` list for reporting;
- `sharedConfig` flag;
- global and local destination roots;
- component mappings from canonical or adapter fragment source to native destination;
- transform name when content must be generated rather than copied unchanged;
- plugin manifest location and format.

See [Adapter authoring](adapter-authoring.md) for the schema and extension steps.

## Install pipeline

```mermaid
sequenceDiagram
  participant U as User
  participant CLI as Installer
  participant M as Manifests
  participant FS as Filesystem
  U->>CLI: flags or interactive chooser
  CLI->>CLI: validate agents and scopes
  CLI->>M: load assets, scopes, adapters
  CLI->>CLI: resolve roots and expand components
  CLI->>CLI: exclude unsafe paths and deduplicate destinations
  CLI->>FS: stat destinations
  alt dry-run
    CLI->>U: print plan
  else real install
    CLI->>FS: skip unchanged or existing files by default
    CLI->>FS: back up and overwrite when Force is set
    CLI->>FS: write new or updated content atomically
    CLI->>U: print summary
  end
```

## Transformations

Not every canonical unit is copied verbatim.

| Transform | Output | Used by |
|---|---|---|
| `copy` | Byte-for-byte copy of a source file or directory (skipping `.gitkeep`). | OpenCode assets, templates, hooks, Codex `config.toml`. |
| `plugin-manifest` | Copies a native adapter plugin manifest into the plugin destination. | Antigravity, Cursor. |
| `skill-name` | Rewrites `SKILL.md` frontmatter `name` to the parent directory name (lowercase kebab-case). | Non-OpenCode skill components. |
| `opencode-config` | Substitutes `{{OPENCODE_CONFIG_HOME}}`, `{{HOME}}`, and `{{PROJECT_ROOT}}` in OpenCode config. | OpenCode global and local config. |
| `agents-md` | Concatenates shared and per-agent Markdown instructions into one file (`CLAUDE.md`, `AGENTS.md`, `copilot-instructions.md`); skipped when empty. | Claude Code, Codex, Antigravity, GitHub Copilot. |
| `cursor-rule` | Generates a `.mdc` rule with `description` and `alwaysApply: true` frontmatter; skipped when empty. | Cursor global plugin and local `.cursor/rules/`. |
| `antigravity-rule` | Generates Markdown with YAML `trigger` frontmatter; skipped when empty. | Optional triggered Antigravity rules. |
| `agent-file` | Rewrites agent frontmatter to portable `name` and `description` (stripping OpenCode-only `mode`/`permissions`). | Claude Code, Cursor. |
| `copilot-agent` | Same portable agent frontmatter and renames `*.md` to `*.agent.md`. | GitHub Copilot. |
| `copilot-prompt` | Strips OpenCode-only `agent:` frontmatter and renames `*.md` to `*.prompt.md`. | GitHub Copilot. |

## Surface handling

Surface lists are metadata. The installer never multiplies writes by surface count. When an adapter declares `sharedConfig: true`, one destination tree is produced for the selected scope.

The OpenCode GUI plugin is an exception in form, not in scope: it is declared in the same config family while using the experimental `./gui-experimental` export. It is still written once per selected OpenCode scope.

GitHub Copilot uses native locations under `COPILOT_HOME` (`~/.copilot/`) for global scope and `.github/` for repository scope (`copilot-instructions.md`, `skills/`, `agents/*.agent.md`, `prompts/*.prompt.md`). Its internal `config.json` is a read-only source and is never an installer destination; see [GitHub Copilot native adapter](research/github-copilot-native-adapter.md).

## Safety model

- Path exclusions run before reads and before destination expansion.
- Destination deduplication uses normalized absolute paths.
- Backups are timestamped and never deleted.
- `--force` is the only path to overwrite.
- `--dry-run` short-circuits before any write or backup.
- No remote operation, credential restore, or network publication is part of the architecture.

## Extension points

- Add an agent by creating an adapter manifest and native fragments, then registering the ID in the installer's adapter loader.
- Add a canonical asset by placing it under the correct `src/global/` or `src/local/` category and updating `manifest/assets.json` if a new category is needed.
- Add a transform by implementing it in the installer and declaring its name in an adapter component.

Implementation details are in [Adapter authoring](adapter-authoring.md) and [Testing](testing.md).
