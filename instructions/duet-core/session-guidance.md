# Session-specific Guidance

Claude Code's default system prompt has a short section titled `# Session-specific guidance`. It is a list of bullets that Claude Code assembles for each session from the tools, the client and the account in use. In a Duet session today the section usually holds one or two bullets: how to handle a typed `/<skill-name>`, and how to answer questions about "ultrareview". This file quotes the section as captured, lists the other bullets the section can hold, explains what each one does, and works out what duet-core needs to carry if Duet deploys its prompt as a main-session agent, which removes the section.

Everything here was measured on Claude Code 2.1.332 in the VS Code extension's launch mode. The bullets that never appeared in a captured request were read from strings in the 2.1.332 binary. Those are marked as such, because nothing else in this file depends on reading code.

## Where it lives

The section is part of the default prompt body in the request's `system` field. It comes after the user-privacy paragraph and before `# Memory`. In Claude Code's internal list of prompt sections its id is `session_guidance`.

Which modes carry it:

- **Default mode:** present.
- **Output style mode:** present, unchanged. An output style replaces only the intro line of the default body, so this section stays in the `system` field next to the style. The style itself goes into the injected system message under `# Output Style: <name>`.
- **Agent mode (`--agent`, or the `agent` settings key) and `--system-prompt` mode:** absent. The custom prompt body replaces the whole default body, and this section goes with it.

Claude Code drops the section heading too when it has no bullets to put under it. A session without the `Skill` tool and without the ultrareview feature would have no `# Session-specific guidance` at all.

### The two captures differ, and the proxy explains it

The real VS Code request, which was not proxied, has two bullets: the skill bullet and the ultrareview bullet. The default-mode capture, taken by pointing `ANTHROPIC_BASE_URL` at a local recording server, has only the skill bullet. The 2.1.332 code accounts for the difference. The ultrareview bullet appears only when the ultrareview feature is enabled for the session, and the function that explains why the feature is off lists these reasons: `config_unavailable`, `kill_switch`, `third_party_provider`, `remote_environment`, `non_first_party_base_url` and `entitlement`. A local base URL is a non-first-party base URL, so the proxy most likely removed this bullet, the same way it removed the WebSearch paragraph. This reading fits the code. A full-default capture taken through a forwarding proxy set in `ANTHROPIC_BASE_URL`, which the real API answered, also lacks the bullet, which fits it too, but nobody isolated the cause in a controlled test. The practical point is that measurements taken through a custom base URL undercount this section.

## Text

Quoted verbatim from the real 2.1.332 request (output style active, VS Code extension):

```markdown
# Session-specific guidance
 - When the user types `/<skill-name>`, invoke it via Skill. Only use skills listed in the user-invocable skills section — don't guess.
 - If the user asks about "ultrareview" or how to run it, explain that /code-review ultra launches a multi-agent cloud review of the current branch (or /code-review ultra <PR#> for a GitHub PR); /ultrareview is a deprecated alias for the same command. It is user-triggered and billed; you cannot launch it yourself, so do not attempt to via Bash or otherwise. It needs a git repository (offer to "git init" if not in one); the no-arg form bundles the local branch and does not need a GitHub remote.
```

The proxied default-mode capture has the first bullet only, word for word the same.

### Bullets the section can hold but no capture showed

The function that builds the section in 2.1.332 can emit up to six kinds of bullets, in this order. The texts below are string templates from the binary. `${...}` marks a value filled in at runtime, and the meanings given for those variables are inferred from context, not confirmed: `${bt}` is the Agent tool's name, `${Nn}` is the Skill tool's name, `${ke}` is the Bash tool's name, `${ar}` and `${wo}` are the names of the dedicated file-search tools, `${ptn}` is a query count, and `${FN.agentType}` is the Explore agent's type name.

The **shell-escape bullet** is emitted only outside SDK-hosted sessions, which means a plain terminal `claude`. The VS Code extension runs Claude Code through the Agent SDK, so its chats never get this bullet:

```text
If you need the user to run a shell command themselves (e.g., an interactive login like `gcloud auth login`), suggest they type `! <command>` in the prompt — the `!` prefix runs the command in this session so its output lands directly in the conversation.
```

The **cloud-app bullet** is emitted only for a cloud session that the user follows in the Claude app. Claude Code decides this from the `CLAUDE_CODE_REMOTE` and `CLAUDE_CODE_ENTRYPOINT` environment variables:

```text
The user follows this cloud session in the Claude app, which can open only files inside the primary working directory, plus your scratchpad and memory directories when you have them. Write files meant for the user to read, such as deliverables or a drafted commit message, in one of those directories, and don't present a path anywhere else as a file the user can open.
```

The **Agent-tool bullet** is emitted only when the session has the Agent tool. It comes in a fork variant, used when forked subagents are enabled and itself split into a foreground and a background wording, and in two non-fork variants. This is the "with-nudge" variant:

```text
Use the ${bt} tool with specialized agents when the task at hand matches the agent's description. Subagents are valuable for parallelizing independent queries or for protecting the main context window from excessive results, but they should not be used excessively when not needed. Importantly, avoid duplicating work that subagents are already doing - if you delegate research to a subagent, do not also perform the same searches yourself.
```

The "plain" variant is the same text without the middle sentence about parallelizing. The fork variant begins ``Calling ${bt} with subagent_type: "fork" creates a fork — it inherits your full conversation context`` and goes on to describe how forks behave. The captured sessions had the Agent tool, yet neither carried any of these variants, so some further condition switched them off. That condition was not identified.

The **Explore bullet** is emitted under a combination of conditions that includes having the Agent tool and running in the default delegation mode:

```text
For broad codebase exploration or research that'll take more than ${ptn} queries, spawn ${bt} with subagent_type=${FN.agentType}. Otherwise use ${n} directly.
```

Here `${n}` becomes either `` `find` or `grep` via the ${ke} tool `` or `the ${ar} or ${wo}`, depending on whether the session points the model at shell search or at the dedicated tools.

The **skills bullet** is the one captured. It is emitted when the session has the `Skill` tool and at least one skill to list, or a non-empty session skill allowlist when one is set. A second variant replaces it in script-driven sessions:

```text
When the user types `/<skill-name>`, invoke it with `tools.Skill` from a script. Only use skills listed in the user-invocable skills section — don't guess.
```

The **ultrareview bullet** is the one captured second. Its gate is described above.

## What it does

### The skills bullet

The bullet makes two rules. The first says that a line beginning with `/<skill-name>` is a request to run that skill, so the model calls the `Skill` tool with that name instead of reading the slash as text. Without this rule, a message like `/<desk>-boot` sent in the middle of a conversation could be answered as if the user had asked what the command means, or it could be ignored while the model guesses at the rest of the message.

The second rule says that only skills in the session's skill listing are valid and that the model must not guess. It stops the model from calling `Skill` with a name it made up or half-remembers from training data, such as `/review` when the session only has `code-review`. A failed or wrong call wastes a turn at best. At worst it loads a different skill with a similar name.

Not every typed slash command reaches the model as text. When the client recognizes a command, it expands the skill itself and the model sees a `<command-name>` block. The `Skill` tool description covers that case: "If a `<command-name>` block is already present this turn, the skill is loaded — follow it directly rather than calling again." The bullet matters for the slashes the client did not expand.

There is a naming mismatch here. The bullet points to "the user-invocable skills section", but no section with that title exists. In the injected system message, the listing begins with "The following skills are available for use with the Skill tool:". The model has to work out that the two refer to the same list. In practice it does, but a prompt that replaces this bullet should name the listing by its actual header.

The rules overlap heavily with the `Skill` tool's own description, which travels with the tool in every mode, agent mode included:

```text
Users may also ask for one by name (`/<name>`, or "slash command"); that's a request to invoke it.
[…]
Only names from the listing (or that the user typed explicitly) are valid. Built-in CLI commands (`/help`, `/clear`, …) aren't skills.
```

The tool description says almost everything the bullet says. It also handles one case differently: it allows a name the user typed explicitly even when the listing doesn't contain it, while the bullet says to use listed skills only. It also adds a rule the bullet lacks, which is that built-in CLI commands are not skills.

### The ultrareview bullet

This bullet is product help, not behavior. It tells the model what to say if the user asks about "ultrareview": the current command is `/code-review ultra` (with an optional PR number), `/ultrareview` is a deprecated alias, the review runs in the cloud on multiple agents, and it is billed. It also forbids the model from launching the review itself through Bash or any other route, because the user has to trigger and pay for it. Finally, it covers the git preconditions: offer `git init` outside a repository, and note that the no-argument form doesn't need a GitHub remote.

Without the bullet, a model asked "how do I run ultrareview?" might describe the deprecated alias as current, or try to run `claude ultrareview` through Bash. Claude Code appears to guard that second risk in code as well: the binary has a command-matching pattern that recognizes `ultrareview`, `--cloud`, `--remote` and `--teleport` in `claude` invocations. How that pattern is used was not traced. The `code-review` skill description in the skills listing gives a second layer of the same guidance: "Use the max or ultra level only when the user, or instructions such as CLAUDE.md or a skill, explicitly ask for one, never on your own judgment".

### The bullets that were not captured

The shell-escape bullet teaches the terminal-only `!` prefix, which lets a user run an interactive command such as a login inside the session. The cloud-app bullet tells the model where a user of a cloud session can open files. The Agent-tool and Explore bullets steer delegation: when to spawn subagents, when to send broad searches to the Explore agent, and not to repeat a subagent's searches in the main thread. None of them applied to the captured Duet sessions, and agent mode removes them along with the rest of the section.

## For Duet sessions

### Skills bullet: drop it, as long as the agent keeps the `Skill` tool

Recommendation: duet-core does not need its own copy of the skills bullet. The `Skill` tool description carries the same two rules in every mode, so agent mode loses only a duplicate. The one thing the tool description doesn't say is "don't guess", and it states the opposite for a name the user typed explicitly. For Duet that difference is harmless.

The recommendation has a hard precondition. Duet sessions depend on skills: a desk's boot skill (a skill named like `<desk>-boot`) is described as the place every session starts, and duet-core's section on the manifest has the workspace declare skills that Duet deploys into `<workspace>/.claude/skills/`. If a Duet agent file restricts `tools` and leaves out `Skill`, the investigation's measurements show that the skills listing disappears from the injected system message too. In that case, both the bullet's rules and the boot skill are gone. So the precondition is a design rule for the agent generator rather than prompt text: an agent's `tools` list either omits the field or includes `Skill`.

If Duet later wants slash invocation to be unambiguous in every client, a single sentence in duet-core would do it, for example: "A line that starts with `/<name>` asks you to run the skill of that name; use only names from the skill listing." That sentence would sit naturally under duet-core's "Duet MCP tools" section, or under a future section about skills. Recommendation: add it only if testing shows the model mishandling slashes in agent mode.

### Ultrareview bullet: drop it

Recommendation: drop it. It is help text for a billed Anthropic feature, it is gated off in many sessions anyway, and the `code-review` skill description repeats the essential guard that the model must not start an ultra review on its own judgment. duet-core has nothing that conflicts with it. The only cost of dropping it is that a Duet session asked about ultrareview might describe the deprecated `/ultrareview` alias. That matters little in Duet's work.

### The uncaptured bullets: nothing to carry

The shell-escape bullet never reaches an extension chat, because the extension is SDK-hosted. The cloud-app bullet applies to sessions Duet doesn't run. The delegation bullets did not appear in the captured Duet sessions either, so agent mode changes nothing about them. If Duet ever wants guidance on delegation, the right place for it is a desk's boot skill or mode files, not duet-core. The Agent tool's own description (about 3,200 characters in the captured request) already carries the general rules.

### No conflicts with duet-core

Nothing in this section contradicts duet-core. The one indirect link is to duet-core's rule under "The manifest — `context.json`": skills are declared in the manifest and deployed by Duet, and the model must "never edit client settings yourself". The skills bullet never asks the model to install or change a skill, only to invoke one that already appears in the listing, so the two fit together.

## Re-checking after an update

The section is assembled at runtime, so the reliable check is a real request, not a proxied one. Capture the `system` field of a fresh VS Code chat that sends its request to Claude Code's default API address. A proxy set through `ANTHROPIC_BASE_URL` does not do, even one that forwards to the real API, because the custom base URL itself switches the ultrareview bullet off. Then look for `# Session-specific guidance` between the user-privacy paragraph and `# Memory`. In agent mode, confirm that the heading is absent. Then check that the `Skill` tool description still contains "that's a request to invoke it" and "Only names from the listing", because the drop recommendation above rests on those two phrases.
