---
description: Prompt sections that restore what an agent-mode session loses from Claude Code's default prompt
---

# Claude Code default prompt, reworked

Three prompt sections for the author of a system prompt that Duet deploys to Claude Code as a main-session agent. In that mode the author's prompt replaces Claude Code's default body, and the rules the default body gave every session go with it. These files carry the ones worth keeping, rewritten so that they read as part of the author's prompt. What the default prompt says, what each rule does and what agent mode removes is documented in `../claude-code-orig/`.

Nothing includes these files by default. A prompt belongs to its author, who decides which of them it carries, if any.

## Files

| File | What it gives a session | Reworked from |
|---|---|---|
| `trust.md` | Whose words count: the person's message, system messages, hooks, tool results, pasted text, denied calls | `harness.md`: bullets 2, 3 and 4 of `# Harness` |
| `session.md` | What the person sees of the session, and how to work through context compaction | `harness.md`: bullet 1; `environment-and-context-management.md`: `# Context management` |
| `care.md` | Confirming actions that are hard to undo or reach outside, privacy, honest reports, security work | `security-and-policy.md`: the action-caution, user-privacy and security paragraphs |

The text is adapted, not copied, with one exception: the three sentences under "Security work" in `care.md` are Claude Code's own, because that wording is what the model is tuned against in this client. Only the `IMPORTANT:` prefix is dropped.

Each file adds a little that the default prompt does not have, where the reference recommends it: a paste of an earlier conversation is context, not a new decision; a denied call is not retried by another route; the state of long work is kept in files; personal data stays out of public repositories.

## Using a file

A file is a section body with no heading of its own: paragraphs that each open with a bold lead-in. Put it under a heading of your prompt, at whatever level fits.

A workspace whose manifest declares an `agent` includes a file with a Mustache partial, and the frontmatter is dropped on inclusion:

```
## Whose Words Count

{{> @duet-work.git/instructions/claude-code-rework/trust.md}}
```

A prompt set through `system_prompt` is deployed as written, with no template step, so its author copies the paragraphs they want.

The files name Claude Code's own mechanisms (`<system-reminder>`, `<pasted_content>`, hooks, permission modes). In another client those sentences have nothing to apply to; the rest holds anywhere.

## What was left out

- **The role line.** Who the agent is and what stance it takes is the author's to write.
- **Parallel tool calls.** An agent-mode request already ends with this guidance, after the VS Code extension's block.
- **Dedicated tools over shell commands.** The `Bash` tool's description carries it.
- **Code references.** The VS Code extension's block has a rule of its own.
- **Pronouns.** It belongs in a section about people, together with knowing who is at the keyboard; see `../claude-code-orig/pronouns.md`.
- **The original-games rule, "act, don't re-derive", `# Memory`, `# Focus mode`, session guidance, the model list.** Each is covered in `../claude-code-orig/` with the reason it is not needed.

## Unverified

The reference did not check that the VS Code chat panel wraps pasted text in `<pasted_content>` tags the way the terminal does. If it does not, the "Pasted text" paragraph of `trust.md` has nothing to act on there.
