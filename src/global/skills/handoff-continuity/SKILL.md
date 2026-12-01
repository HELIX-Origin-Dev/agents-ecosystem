---
name: Handoff Continuity
description: On-demand project handoff and progress tracking for multi-session work and pre-compaction checkpoints
---

Use this skill when invoking `/handoff-resume`, resuming multi-session work in a project that uses `HANDOFF.md` or `.opencode/PROGRESS.md`, or saving state before compaction. Quick single-turn tasks do not require creating or updating handoff files.

## Path conventions

`<project>/HANDOFF.md` and `<project>/.opencode/PROGRESS.md` are local-only, git-ignored files. Paths below are relative to the current project root.

## Resuming multi-session work

1. Confirm `HANDOFF.md` exists (create it as a local-only, git-ignored file only if requested or when starting a multi-session effort).
2. Read `HANDOFF.md` and `.opencode/PROGRESS.md` (if present) and treat `.opencode/PROGRESS.md` as the source of truth for unfinished work.
3. Run `git status --short --branch` and confirm `HANDOFF.md` and `.opencode/` remain ignored and untracked.
4. Locate the "Immediate Next Steps" section and confirm scope with the user if ambiguous.
5. Never attempt `git pull`, credentialed remote sync, or any other remote mutation without fresh explicit authorization in the current turn.

## Minimum HANDOFF.md contents

Keep the file concise, human-readable, and local-only:

- project purpose and runtime environment;
- core decisions and constraints (secret-name policies only, never secret values);
- current workspace state and verification status;
- completed work that affects resume decisions;
- immediate next steps with completion checkboxes;
- reference to `.opencode/PROGRESS.md` when used.

Never include webhook URLs, cookies, `.env` values, tokens, passwords, usernames, or secret values.

## Before pausing or compacting unfinished work

- Update `.opencode/PROGRESS.md` with a concise `## Compaction-ready snapshot` (active task, phase, decisions, file state, failures, next steps, verification).
- Refresh `HANDOFF.md` so its state and immediate next steps match the progress log.
- Do not paste verbose tool output as a substitute for a structured summary.
