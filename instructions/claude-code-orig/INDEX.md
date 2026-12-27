---
description: What Claude Code's default prompt gives a session, section by section
---

# Claude Code default prompt: reference for duet-core

This folder documents what Claude Code's own default system prompt tells the model, one group of sections per file. It exists for the authors of prompts that Duet deploys to Claude Code, first of all duet-core (`../duet-core/duet-core.md`).

Duet deploys a replacing agent's prompt (`keep_coding_instructions: false`) to Claude Code as a main-session agent (the `agent` setting). The prompt becomes the system prompt itself, and Claude Code's default body disappears. Whatever the default body did for a session, the prompt has to do itself, or its author decides it does not need it. An output style, by contrast, keeps the default prompt and adds its own text with little weight; the files here compare the two modes, because some of the captures were made in output-style sessions.

The parts of this analysis worth carrying into a prompt, rewritten as sections an author can include, are in `../claude-code-rework/`.

## How to read these files

Every file has the same structure: where the text lives in the request and which launch modes keep it; the text verbatim; what each instruction does; and what it means for Duet sessions, with recommendations marked as such. User-specific paths and names in the quotes are replaced with placeholders.

All of it was measured on Claude Code 2.1.332 in the VS Code extension's launch mode, from captured API requests and, where a file says so, from strings in the CLI bundle. Claude Code changes this text often, so each file ends with or points to what to re-check after an update.

## Files

The default prompt body, removed in agent mode:

- `harness.md` — the identity line, the intro line and `# Harness`: the mechanics of the session (rendering, denied tool calls, system turns and hooks, pasted content, tool choice and parallel calls, code references).
- `security-and-policy.md` — the security paragraph, the original-games rule and the other loose single-purpose lines, including which of them are added by other sources and survive agent mode.
- `pronouns.md` — the rule for referring to people whose pronouns are unknown, in English and Russian, and its weight in shared projects.
- `session-guidance.md` — `# Session-specific guidance`, assembled per session from tools, client and account.
- `memory.md` — `# Memory`, the client's auto memory, which duet-core forbids; what agent mode gains by dropping it.
- `environment-and-context-management.md` — the short `# Environment`, `# Context management` and `# Focus mode` sections of the body.

Kept in every mode, so duet-core can rely on them or has to live with them:

- `injected-context.md` — the `role: "system"` message after the first user turn and the reminders on the first user message: environment and directories, model, deferred tools, agent types, skills list, date, account and attribution notes.
- `tool-descriptions.md` — the rules carried inside tool descriptions, such as git and commit safety in `Bash`.
- `vscode-extension-context.md` — the VS Code extension's appended block, which no launch flag removes.

## Background

The measurements behind these files, in Russian, are in the DuetLab tickets that investigated chat launch and agent deployment: `@DUE069/INDEX.md` and `@DUE072/INDEX.md`.
