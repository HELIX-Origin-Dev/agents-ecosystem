# Verification Checklist

Use after meaningful changes or when running `/verify-local`.

## Local-only and secret hygiene

- [ ] No unauthorized mutating `git` or `gh` command was run
- [ ] No commit, push, pull, fetch, clone, tag, or remote change was made without fresh explicit authorization
- [ ] `HANDOFF.md`, `.opencode/`, cookie exports, and `.env*` remain ignored and untracked
- [ ] No secrets, tokens, cookies, `.env` values, passwords, usernames, or webhook URLs appear in diffs, logs, or summaries
- [ ] No machine-specific absolute paths or local-only tooling references leaked into tracked files

## Correctness and verification

- [ ] Affected files re-read to confirm intended changes
- [ ] Applicable local checks/tests ran and results are reported (unrun checks clearly noted)
- [ ] `git status --short` and `git diff --check` reviewed where applicable
- [ ] OpenCode V2 config uses V2 fields only (no V1 fields, no DCP/`prune`) when OpenCode files were touched

## Optional gates (only when requested or active)

- [ ] If a formal `/research` log was created, edits stay within its approved scope
- [ ] If the change is large or high-risk, `local-reviewer` subagent reviewed the diff
- [ ] If the project uses `.opencode/PROGRESS.md` or `HANDOFF.md` for multi-session work, they are updated concisely
