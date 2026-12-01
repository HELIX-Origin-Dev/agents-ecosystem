---
name: Context Management
description: Use DCM (dynamic-context-manager) adapters for hardware-aware context visibility, current-versus-cumulative status, and native compaction workflows across supported agents
---

Use this skill with the global DCM (`dynamic-context-manager`) plugin family when checking context usage on long sessions, tuning native compaction, before compaction, or after compaction resumes. Each supported agent keeps its own native compaction mechanism, and DCM makes no UI responsiveness guarantee.

## Non-negotiable rules

- Native compaction is the only compaction mechanism. Never use DCP, `opencode-dcp`, the `dcp` skill, any DCP plugin option, or `prune`.
- Current active context is an estimate from the newest completed assistant step (excluding ephemeral reasoning tokens) and degrades to `unknown`; cumulative session tokens and cost are lifetime accounting and must never be shown as current context or headroom.
- DCM is on-demand only: it does not inject per-step system notes, never auto-triggers compaction, never duplicates summarization, and never edits project configuration.
- Global config writes are opt-in only, require a verified backup and explicit approval, and change only values supported by the active agent's native config.
- Never put secret values, webhook URLs, cookies, `.env` values, usernames, or passwords in logs or tracked files.

## DCM surfaces

- `dcm.status` — on-demand status snapshot: current context and estimate source, model limit and occupancy percentage when matched, cumulative tokens and cost labeled as lifetime accounting, session status, hardware profile, derived guidance, local policy values, setup/configuration state, pending native compaction, and native-compaction authority.
- `dcm.compact` — explicitly queues native compaction; it does not summarize the session itself. Never call it automatically.
- `dcm.setup` — opt-in hardware-derived setup that changes only `keep.tokens` and `buffer` after a verified backup and explicit approval.
- `dcm.configure` — targeted native compaction changes under the same backup, approval, surgical-edit, verification, and rollback rules.
- OpenCode V2 TUI: the `dynamic-context-manager.status` panel opens with `/dcm-status`; no default keybind is assigned. The footer uses `ctx N (step)` for an estimate or `ctx ?` when unknown. The TUI cannot read server configuration, so its setup/config row directs users to `dcm.status`.

Do not call `ctx.session.contextSize()`; no supported plugin API returns exact current context tokens or headroom. `cache.read` is valid only inside the last completed step's request accounting, never as a standalone gauge. Local `160,000` / `140,000` / `30%` / `24,000` defaults are policy guidance, not authoritative model limits.

## Before compaction

1. Use `dcm.status` if you want a current-versus-cumulative snapshot.
2. If the project tracks unfinished work in `.opencode/PROGRESS.md` or `HANDOFF.md`, update them with a concise `## Compaction-ready snapshot` (active task, phase, decisions/constraints, file state, failures, next steps, verification) before requesting compaction. Do not paste verbose tool output.

## Requesting native compaction

When the user or the active workflow explicitly requests compaction, use `dcm.compact` where available, or the active agent's native compaction interface:

```sh
# OpenCode V2 example
opencode api post /api/session/<session id>/compact --data '{}'
```

Other agents use their documented native command or UI action. Compaction is lossy. With a 200k window, `buffer: "30%"` compacts around ~140k tokens, and `keep.tokens: 24000` retains enough recent working files to avoid immediate re-reads after compaction.

## After compaction

1. Read `.opencode/PROGRESS.md` if present.
2. Reopen files named in the snapshot before relying on their contents.
3. Use `dcm.status` if you need to verify the post-compaction estimate.
