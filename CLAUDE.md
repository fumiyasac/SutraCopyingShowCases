@AGENTS.md

## Claude Code specifics

- Hooks are configured in `.claude/settings.json`. PreToolUse blocks edits to
  generated files, snapshots, and `.env*`. Stop runs `make verify-fast` and then
  checks for a review note under `artifacts/reviews/<key>.md`.
- Subagents (read-only): `reviewer`, `ci-triage`, `crash-triage`. Prefer the
  general-purpose `Explore` agent for broad code search.
- Skills live in `.agents/skills/<name>/SKILL.md` (added as feature work begins).
- Never run destructive git or `make reset-db` without asking.
