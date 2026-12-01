---
description: Implement a change that was prepared through the opt-in /research workflow
agent: local-build
---

Load the `research-first` and `local-only-guardrails` skills. Find the approved research log in the current project's `.opencode/research/` that matches: $ARGUMENTS

If it is missing, incomplete, or not approved, stop and run `/research $ARGUMENTS` instead. Otherwise implement only the approved change, run relevant local verification checks, update `.opencode/PROGRESS.md` and `HANDOFF.md` if present, and report the result.
