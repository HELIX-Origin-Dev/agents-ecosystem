---
name: Research First
description: Opt-in online research gate for unfamiliar APIs, high-risk changes, or explicitly requested logged research
---

Use this skill when the user invokes `/research`, asks for a formal logged research gate, or when a change involves unfamiliar external APIs, schemas, plugins, or high-risk configuration. Routine local edits do not require a formal gate log.

## Path conventions

- Local gate logs stay git-ignored under `.opencode/research/<kebab-case-slug>.md`; canonical project findings belong in `docs/developer/research/<slug>.md`.
- Use the `research-log.md` template from your global templates directory when installed, or include Task, Sources (URL + access date + supported facts), Proposed Change, and Approval Status.

## Workflow

1. Restate the task and list what must be verified online.
2. Use web search and fetch tools to collect authoritative sources. Prefer official documentation, then upstream repositories, then reputable third-party references.
3. Create or update a local gate log at `.opencode/research/<kebab-case-slug>.md` using the global template. Cite exact URLs, access dates, and the facts each source supports.
4. Put canonical project findings in `docs/developer/research/<slug>.md` and link to them from other docs instead of duplicating them.
5. Summarize the sources, key findings, and the exact proposed change.
6. Wait for explicit user approval before editing when running a formal `/research` gate.
7. After implementation, run relevant local verification checks and update the research log with the result.

## When web research is unavailable

State the limitation plainly, note what could not be verified, and ask the user how to proceed rather than guessing undocumented behavior.
