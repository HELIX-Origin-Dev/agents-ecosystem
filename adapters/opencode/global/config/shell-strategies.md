# OpenCode Shell Strategies

Applies to OpenCode V2 shell execution.

- Prefer dedicated file tools (`read`, `glob`, `grep`, `edit`, `write`) over shell commands when they can do the job.
- Use the shell tool's `workdir` parameter instead of `cd` in command strings.
- Set an explicit `timeout` on long commands and `background: true` for servers, watchers, or daemons.
- Keep commands single-purpose and avoid `eval` or dynamically constructed command strings that bypass permission inspection.
- Match host shell syntax (PowerShell on Windows, POSIX shell on macOS/Linux) and quote paths with spaces or metacharacters.
- Never run interactive or blocking TUI commands (editors, pagers, `tail -f`, `watch`, `docker attach`, `kubectl exec -it`); use non-blocking alternatives.
- If a command is blocked by policy or permission rules, state why and offer a safe alternative.
