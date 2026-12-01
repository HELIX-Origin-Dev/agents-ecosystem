# OpenCode V2 Standards

Applies to OpenCode V2 only.

## V2 Configuration Only

- Official OpenCode V2 docs (<https://opencode.ai/docs/>) are the source of truth.
- Never use deprecated V1 fields (`permission`, `bash`, `task`, `temperature`, `tools`, `disable`, `maxSteps`).
- Config uses JSONC with `$schema: https://opencode.ai/config.json`.
- Config and file changes reload automatically; use `/reload` only to force a full reload.

## Native Compaction and DCM

- Context management uses native V2 `compaction` only. Never install, enable, or invoke `opencode-dcp`, the `dcp` skill, or `prune`.
- The global `dynamic-context-manager` (DCM) plugin is on-demand only (`dcm.status`, `dcm.compact`, `dcm.setup`, `dcm.configure`, and TUI `/dcm-status`). It does not inject per-step system notes, does not auto-compact, and never duplicates native summarization.
- Current context is an estimate from the newest completed assistant step (excluding ephemeral reasoning tokens) and degrades to `unknown`. Cumulative session tokens and cost are lifetime accounting and must never be treated as current context or headroom.
- Do not call `ctx.session.contextSize()` (not an available API).
- Never edit global compaction config without DCM's verified-backup and explicit-approval flow (`dcm.setup` / `dcm.configure`).
- For detailed compaction workflows, load the `context-management` skill.
