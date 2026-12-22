---
name: maintain-agent-instructions
description: Edit or audit AGENTS.md, CLAUDE.md, MEMORY.md and skills for context cost - size budgets, what belongs in a root file versus a subdirectory file versus a skill, import behavior, memory load limits, the skill listing budget that drops descriptions, and the session commands that measure context. Use when writing, trimming, or moving rules in agent instruction files, or when a skill lists without its description.
---

# Maintain agent instructions

- Context is the budget every request repeats. A root `AGENTS.md` or
  `CLAUDE.md` stays under about 200 lines of rules a task cannot derive from
  the code; subdirectory rules live in that directory's `AGENTS.md`,
  workflows and reference tables in the docs or skills they describe.
- An `@import` saves nothing, because it loads at launch.
- `MEMORY.md` loads its first 200 lines or 25 KB, so its entries stay
  one-line hooks.
- `/clear` between tasks costs nothing, while `/compact` is itself a large
  request; `/context` and `/usage` measure the live split.
- Subagent tokens draw on the same usage limit as the parent.
- Claude Code lists every skill name and fits the descriptions into a budget of 1% of the context window
  (`skillListingBudgetFraction`, or `SLASH_COMMAND_TOOL_CHAR_BUDGET` in characters). On overflow it drops
  descriptions starting with the least-invoked skills, counted in `skillUsage` of `~/.claude.json`, so a skill
  that was never invoked can lose the keywords that would trigger its first invocation. Measured 2026-12-07:
  two skills at zero invocations with descriptions above 900 characters listed by name only. Keep a description to
  its trigger. Set a user, project, bundled or claude.ai skill to `"name-only"` or `"off"` in the `skillOverrides`
  object of a Claude Code settings file (`~/.claude/settings.json` at user scope); that object has no effect on the
  skills of a marketplace plugin, which load and unload as a whole through the plugin's `enabledPlugins` value or
  `/plugin`, read at session start. Read Claude Code's `/context` command for the listing's share of the context, and
  the `skill_listing` attachment of a new session's transcript for which descriptions were cut.
- The authority is https://code.claude.com/docs/en/costs, `.../memory`,
  `.../best-practices`, `.../sub-agents` and `.../skills`, read live because
  they change by release.
- An installer can undo this budget. The AWS Agent Toolkit installer, for one, appends a marked block to the global
  instruction files and writes 24 skill directories; after such an install, move the block and the directories
  behind one router skill whose description carries the triggers.

Paths that begin `scripts/`, `references/`, `examples/` or `tests/` are relative to this skill's directory, not to the project in hand. Keep the facts of your own setup beside the skill and read them when present: `references/local.md` (hosts, accounts and paths), `references/incidents.md` (edge cases met and their state) and `references/outcomes.md` (dated outcomes).
