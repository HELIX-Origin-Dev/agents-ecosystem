---
description: Prepare semantic release notes using the release standards skill
agent: local-build
---

Load the `release-notes` skill. Prepare release notes for this scope: $ARGUMENTS

Use milestone records in `HANDOFF.md` (if present) and the `Unreleased` section of `CHANGELOG.md`. Do not assign a version until I explicitly declare a release. Show the Semantic Versioning bump rationale and ask for approval before editing a release section, tagging, or publishing. Enforce the `release-notes` skill's Required Emoji Map on every release-note heading (plain headings without emoji fail verification). Never include secrets, credentials, local-only paths, or fabricated details in tracked release notes.
