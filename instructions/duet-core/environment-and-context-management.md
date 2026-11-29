# Environment, Context Management and Focus Mode

Near the end of Claude Code's default prompt body there are three short sections and one loose line: `# Environment`, a one-line hint about the chart tool, `# Context management`, and, only when the user has focus view turned on, `# Focus mode`. Together they come to about 1,500 characters. They tell the model which Claude models are current, where Claude Code runs, that a long conversation will be summarized rather than cut off, and whether the user sees the text the model writes between tool calls. This file quotes each one, explains what it does, and works out what duet-core should carry if Duet deploys its prompt as a main-session agent, which removes all four.

Everything here was measured on Claude Code 2.1.332 in the VS Code extension's launch mode. Statements marked as read from the binary come from strings in the 2.1.332 executable and were not seen in a captured request.

## Where they live

All four belong to the default prompt body in the request's `system` field. They come after `# Memory`, in this order:

1. `# Environment`, about 620 characters
2. the chart-tool line, 128 characters
3. `# Context management`, about 280 characters
4. `# Focus mode`, about 450 characters, present only with focus view on

Which modes carry them:

- **Default mode:** present.
- **Output style mode:** present, unchanged. Both captures carry the first three byte for byte the same. The output style capture also has `# Focus mode`, because focus view was on in that session.
- **Agent mode (`--agent`, or the `agent` settings key) and `--system-prompt` mode:** absent. The custom prompt body replaces the default body, and these sections go with it. An agent-mode request captured through a forwarding proxy has none of them. That proxy was set through `ANTHROPIC_BASE_URL`, so the real API answered, but Claude Code still saw a custom base URL. The `system` field of that request held the billing header, the identity line, the agent's prompt, a tool-conditional paragraph about the Artifact tool, and the extension's append. It lacked the WebSearch `mode` paragraph, which the investigation found after the agent's prompt in agent-mode requests sent without a custom base URL. The agent-mode captures were taken with focus view off, so the absence of `# Focus mode` in agent mode follows from the section belonging to the default body, not from a capture with focus view on.

### What comes right after, and belongs elsewhere

After `# Context management` (or `# Focus mode`), the default body continues with loose paragraphs that are not part of these sections and are covered in other files. They are the "When you have enough information to act, act…" paragraph, which is a separate prompt entry gated by the `tengu_cedar_lantern` flag or the `CLAUDE_CODE_ACT_DONT_REDERIVE` environment variable (read from the binary), and the games rule. In the real output style request, the WebSearch `mode` paragraph comes next. It is added in real (non-proxied) requests in every mode, agent mode included. Last comes the extension's `# VSCode Extension Context` block, described in [vscode-extension-context.md](vscode-extension-context.md). A paragraph about the Artifact tool is also tool-conditional, but its position and wording vary by build. In the real output style request it sits right after `# Harness`. In the agent-mode request and in a full-default request, both taken through the forwarding proxy, a differently worded version comes at the tail, just before the extension block.

This part of the default body also varies with server-side flags. One request with the full default prompt, taken through the same forwarding proxy, carried five more paragraphs after the act-don't-rederive one: on reasoning effort, on when to end a turn, on when to ask before starting, on file edits not counting as hard-to-reverse actions, and on blocked work. The two main captures don't have them. So a single capture is not a complete inventory of the default body.

## `# Environment` (the short one in the system field)

### Two sections with the same name

Claude Code sends two different sections titled `# Environment`, and they behave differently in agent mode, so it is worth keeping them apart.

The **short `# Environment` in the `system` field** is the one this file covers. Its internal id is `env_info_simple`, or `env_info_static` in an SDK-preset variant. It holds general facts about Claude models and Claude Code, and agent mode removes it.

The **long `# Environment` in the injected system message** follows the first user turn. It describes this session's machine and folders, and it is kept in every mode, agent mode included. The investigation found that in agent mode it matches output style mode byte for byte. Its opening, from the default-mode capture with paths sanitized:

```text
# Environment
You have been invoked in the following environment: 
 - Primary working directory: <workspace-path>
 - Is a git repository: false
 - Platform: darwin
 - Shell: zsh
 - OS Version: Darwin <version>
```

In the default-mode capture the list goes on with two bullets of rules for downloaded files and for `curl`, and the section is followed by the line "You are powered by the model named <model>. The exact model ID is <model-id>. Assistant knowledge cutoff is <date>." When the session has more folders, the long section also adds an `Additional working directories:` list, and some sessions get a scratchpad directory as well. duet-core's "Orientation" section depends on this long section. Its gate passes "the first folder of the window" and "the other folders the session has, as the client lists them and in that order" to the `orientation` tool, and the client lists them here. Because this section survives agent mode, Orientation keeps working there.

### Text

Quoted verbatim from the real 2.1.332 request:

```markdown
# Environment
 - The most recent Claude models are the Claude 5 family. Model IDs — Fable 5.2: 'claude-fable-5-2', Opus 5.5: 'claude-opus-5-5', Sonnet 5.5: 'claude-sonnet-5-5', Haiku 5.5: 'claude-haiku-5-5'. When building AI applications, default to the latest and most capable Claude models.
 - Claude Code is available as a CLI in the terminal, desktop app (Mac/Windows), web app (claude.ai/code), and IDE extensions (VS Code, JetBrains).
 - Fast mode for Claude Code gives faster output on this session's model if it supports fast mode, and otherwise switches the session to Claude Opus. It can be toggled with /fast.
```

### What it does

**The model list** gives the model the current Claude model IDs and tells it to default to the latest and most capable ones when it builds something on Claude. The list is not fixed text. The binary builds it at runtime from Claude Code's table of the latest model per family, so it updates with Claude Code. Without the list, a model that writes code against the Anthropic API falls back on the model names from its training data, which are older by definition. The typical failure is a freshly written script or config that hard-codes a model ID one or two generations behind, or a retired one that the API rejects.

**The surfaces line** tells the model where Claude Code is available: terminal, desktop app, web, and the VS Code and JetBrains extensions. It lets the model answer "can I use this from my IDE?" or "is there a web version?" correctly, instead of assuming that Claude Code is a terminal tool only.

**The fast-mode line** explains what `/fast` does, so the model can tell the user how to switch it on and what it will do to the session's model. It is conditional. The binary omits the line under a condition that was not identified, and it changes "Claude Opus" to "a model that does" when the session runs on Vertex.

### For Duet sessions

Recommendation: drop the whole section from duet-core, and don't replace it with fixed text. A model list written into duet-core by hand would go stale with every release, while the list in the default body is regenerated by Claude Code. Agent mode loses less than it seems, because the injected system message still names the model the session runs on, with its exact ID.

For other model IDs, the skills listing includes the bundled `claude-api` skill. Its description says to read it first whenever "the prompt names Claude/Anthropic in any form" and to "never answer from memory", so a model that has to choose a model ID for code is sent to current reference material. This holds only while the agent keeps the `Skill` tool, the same precondition described in [session-guidance.md](session-guidance.md).

The surfaces line and the fast-mode line are product help. They answer questions about Claude Code itself, which rarely come up in Duet work, so losing them costs nothing duet-core is responsible for.

The one place where the model list matters is a desk that writes code for AI clients, which is Duet's own engineering work. If that desk finds models choosing outdated IDs in agent mode, the fix belongs in the desk's boot skill or mode files, for example an instruction to load `claude-api` before writing code that calls Claude. It does not belong in duet-core, which is shared by every session.

## The chart-tool line

### Where it lives

This single line sits in the default body right after the `# Environment` bullets, with no heading and no bullet. It is not part of `# Environment`. The binary defines it as a constant of the bundled chart plugin, `cc-plugin-easel@builtin`, next to that plugin's other strings. It is in both captures, and it is absent from the real agent-mode request, so agent mode removes it with the default body.

### Text

```text
If a tool named mcp__easel__chart is available, call it when numbers over time or across categories would be clearer as a chart.
```

### What it does

It tells the model when to use the chart tool: numbers over time, or numbers across categories, whenever a chart would read better than a table or prose. The conditional wording ("if a tool named … is available") makes the line safe in sessions where the tool is missing. Without the line, the model still has the tool in a session where the chart plugin is loaded, because there `mcp__easel__chart` appears in the deferred-tools list of the injected system message. (The default-mode capture had no chart server; this was observed in a live VS Code session.) However, the plugin's server instructions in that message say only "Tools registered by the cc-plugin-easel plugin through $.tool.register." and don't say when to chart. So in agent mode, the model reaches for the chart tool only when the user asks for a chart or when the tool's own description, which loads with its schema, persuades it.

### For Duet sessions

Recommendation: drop it unless Duet wants charts in ordinary replies. duet-core's Writing Rules govern the structure of replies ("Structure follows the content") and don't mention charts. If charts are wanted, one sentence with the same conditional shape could join the Writing Rules, so that it stays harmless in clients that have no chart tool: "If a chart tool is available, use it when numbers over time or across categories would read better as a chart." The conditional matters because duet-core is installed into several clients.

## `# Context management`

### Where it lives

The section sits in the default body after `# Environment` and the chart line. Its internal id is `context_management`. The binary adds it unconditionally whenever the default body is built, so it is present in every default and output style session and absent in every agent and `--system-prompt` session.

### Text

```markdown
# Context management
When the conversation grows long, some or all of the current context is summarized; the summary, along with any remaining unsummarized context, is provided in the next context window so work can continue — you don't need to wrap up early or hand off mid-task.
```

### What it does

The section tells the model two things. The first is a fact: when the conversation grows long, Claude Code compacts it, so older turns are replaced by a summary and the most recent turns may be kept as they are. The second is a behavior that follows from the fact: a long session is not a reason to stop. The model doesn't need to finish early, cut its work short, or hand the task off.

The behavior is the point. Without this reassurance, a model that senses a long context tends to economize at the wrong moment. Typical failures:

- It shortens its answers and skips verification steps as the conversation grows.
- It proposes "let's continue in a new chat" in the middle of a task.
- It writes a handoff summary and stops while work it could do is still left.
- It declines to read another large file "to save context".

Each of these costs the user a turn and often loses work in progress.

The section does not say what the summary keeps. That is a fact that matters to Duet, because a summary is lossy. Instructions the model received in the conversation, such as the answer of the `orientation` tool or a skill's text loaded mid-session, survive only as far as the summary preserves them. The system prompt is the exception. The investigation measured that after compaction Claude Code rebuilds the system prompt and does not summarize it. In agent mode it rebuilds the prompt from the current agent file, so an edit to the agent file reaches every chat of that agent at its next compaction. If the agent file is missing, the chat silently falls back to the full default Claude Code prompt. The output style case was not measured the same way. There, duet-core travels in the injected system message rather than in the system prompt, and nobody checked whether that message is sent again in full after compaction.

### For Duet sessions

Recommendation: adapt it and keep it in duet-core, because agent mode removes it and Duet sessions are exactly the long, multi-step sessions it was written for. The section is short enough to carry almost whole, and the Duet version can add what the default one leaves out: where the durable state of the work lives. A possible wording:

> When the conversation grows long, the client summarizes older parts of it so the work can continue; do not wrap up early or hand off mid-task because the conversation is long. A summary loses detail, so keep the state of the work in files as you go: decisions and the current state in the ticket's `INDEX.md` and the files it links to. After a summary, read the entry files again when you need what they say rather than relying on the summary's account of them.

This fits two existing duet-core sections. "Workspaces and tickets" says that a ticket's `INDEX.md` "holds its purpose and current state". "Live Speech Updates the Disk" says that files "keep decisions, evidence, working hypotheses and the state of the work". The proposed text turns those statements into the rule that makes compaction safe. It also contradicts nothing in duet-core's Writing Rules.

Whether to call `orientation` again after a summary is an open design question, not a recommendation. The Orientation gate is defined for "session start". Calling it again would restore the entry-point instructions exactly, but its cost and side effects after compaction have not been tested.

## `# Focus mode`

### Where it lives

The section belongs to the default body and comes right after `# Context management`. It appears only when the user has focus view turned on. The binary decides this in one of two ways. For a session hosted through the SDK, which includes the VS Code extension, it checks whether the host's flag settings carry `viewMode: "focus"`. For a terminal session, it checks whether focus view is on in the terminal UI. The section appeared in the captured VS Code session, which had focus view on, and is absent from the default-mode capture, which didn't. Agent mode removes it with the rest of the default body.

The binary holds two wordings of the section and picks one by a further condition that was not identified. Both are quoted below.

### Text

The wording in the real 2.1.332 request:

```markdown
# Focus mode
The user has focus mode enabled. They only see your final text message in each response — not tool calls, tool results, or any text you write between tool calls. Anything you say mid-turn is not seen, so don't narrate progress between tool calls. Put everything the user needs into your final message: what you investigated, what you found, what you changed, decisions you made, and what's next. Do not assume they saw earlier output.
```

The other wording, read from the binary:

```markdown
# Focus mode
The user has focus mode enabled. In focus mode, the user only sees your final text message in each response. They do not see tool calls, tool results, or any text you emit between tool calls. This overrides earlier guidance about giving short updates between tool calls — skip those updates and put everything the user needs to know in your final message. Do not assume they saw earlier progress updates.
```

### What it does

The section describes the terminal's focus view. In that view, the user sees only the model's last text message of each turn, so text written between tool calls is never seen. Its instructions follow from that. The model shouldn't narrate progress, because nobody reads it. It should make the final message complete on its own, covering what it investigated, what it found, what it changed, which decisions it made and what comes next. It shouldn't refer back to earlier output as if the user had seen it. Without the section, a model in terminal focus view writes "Found it — the bug is in the parser" between two tool calls and ends the turn with "Fixed." The user sees only "Fixed."

In the VS Code extension the section does not apply as written, and the extension says so. Its appended block has a subsection, "Focus view in this editor", that begins "This section applies only while a section titled "Focus mode" appears earlier in this prompt; if there is none, ignore this section." It then explains that the editor's focus view keeps every text message visible and collapses only tool calls, tool results and thinking. So brief updates between tool calls are fine, and the final message should not repeat them. In a VS Code chat with focus view on, the two texts combine into one instruction: write short updates as you go, and don't repeat them at the end. [vscode-extension-context.md](vscode-extension-context.md) covers that subsection.

### For Duet sessions

Recommendation: drop it, and let agent mode remove it. In VS Code, which is where Duet opens Claude chats, agent mode removes `# Focus mode`, and the extension's "Focus view in this editor" subsection then turns itself off because the section it keys on is missing. Every text message stays visible in the editor anyway, so the model's default behavior under duet-core's Writing Rules is correct without either text.

Two cautions follow from the way the extension keys its subsection. First, no duet-core section should be titled "Focus mode". The extension's subsection activates when "a section titled "Focus mode" appears earlier in this prompt", so a duet-core heading with that title would switch the subsection on for every user, whether or not focus view is on.

Second, duet-core should not add a generic "make the final message self-contained" rule to compensate. In the editor's focus view, the extension asks for the opposite: "Do not repeat what you already said in your final message". duet-core's Writing Rules already cover the final message well enough in "Nothing is added for the sake of reporting", which ends with the rule that a waiting question comes last.

The residual cost is limited to terminal use. A Duet user who runs `claude` in a terminal with focus view on, in agent mode, gets no warning that mid-turn text is hidden. Duet's launch path is the VS Code extension, so this case is rare. If it becomes common, the fix should be conditional and belong to the launch side, for example a wrapper that knows the view mode, not a static line in duet-core.

## Re-checking after an update

These sections are assembled at runtime and depend on flags, so check them with a request that Claude Code sends to its default API address. A proxy set through `ANTHROPIC_BASE_URL` is not enough, even one that forwards to the real API, because a custom base URL changes other conditional parts of the prompt. In output style mode, confirm the order `# Memory`, `# Environment`, the chart line, `# Context management`, and then `# Focus mode` when focus view is on, and diff each text against the quotes above. In agent mode, confirm that none of the four appears in the `system` field and that the long `# Environment` in the injected system message still lists the working directory and every additional folder, because duet-core's Orientation gate depends on that list.
