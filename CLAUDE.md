# CLAUDE.md

Everything an agent needs is in [AGENTS.md](AGENTS.md). Read it first.

@AGENTS.md

## For Claude in particular

- Look at what you make. `tools/strip.gd` draws a filmstrip of any class doing any move; `tools/play_shots.gd` photographs the real game with its display; `tools/overhead.gd` shows the city from above. Never report a visual change you have not looked at. One filmstrip or contact sheet per iteration is enough; say in words what it showed so the image does not need re-reading in later turns.
- Long GDScript lines are the house style in the level and mesh files. Match the file you are in.
- Before every stop, update the short "Where things stand" in AGENTS.md and the stage state in `PROGRESS.md`. Keep both short; changelog detail goes in `BUILD_STATUS.md`, never in AGENTS.md.
- Lines here can pass 400 characters. Find things with `grep -n "func name" file.gd | cut -c1-200`, then read only that range.
- Filter logs: `grep -E "^FAIL|SCRIPT ERROR|checks,|fast:" out.log | sort | uniq -c | head -20`; for a script error, `grep -A6 "SCRIPT ERROR"` gives the backtrace.
- Any bug in pure logic (data, saves, settings, swing paths, map shapes) gets a check in `tests/fast.gd`.
- The owner is Rayan. He plays the builds and sends screenshots. Tell him what changed in plain words, with no file names unless he asks.

## Session and caching rules (cost control)

- Prompt caching is automatic; protect it. Model, effort and MCP servers are chosen at session start and not switched mid-session: switching any of them invalidates the cached prefix and re-bills the whole conversation.
- Default to Sonnet at medium effort for building; Opus for planning, architecture and hard bugs; Haiku subagents for searches, log digging and test runs. Lower effort for mechanical edits.
- One task per session. `/clear` when switching to unrelated work (it costs nothing); in a long task, `/compact keep the decisions, changed files and the failing check` at a natural break, while the cache is still warm.
- Check `/usage` and `/context` when a session feels heavy instead of guessing. If `/context` shows AGENTS.md loaded twice (native plus the import above), remove the `@AGENTS.md` line.
- Disable MCP servers that are not in use (`/mcp`); prefer CLI tools such as `gh` where they exist.
- Plan before large or multi-system changes; for a small, well-scoped change, just make it and run the smallest relevant check.
- Keep AGENTS.md and this file stable during a session. Edit them at the end, in the same commit as the status update, not repeatedly mid-task.
