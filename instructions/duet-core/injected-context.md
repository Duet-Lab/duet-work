# Injected Context: What Claude Code Adds Outside the System Prompt

This file documents everything Claude Code 2.1.332 puts into a request outside the `system` field, which is the part that survives when Duet deploys its prompt as a main-session agent (`--agent <name>` or the `agent` setting). Agent mode, like `--system-prompt`, replaces the default system prompt body, but it does not touch two other carriers of instructions: the injected `role: "system"` message that follows the first user turn, and the `<system-reminder>` blocks attached to the first user message. Together they make up about half of the instruction text a default session sees (about 27,100 characters, against about 7,500 in the `system` field and 19,900 in tool descriptions), so duet-core has to be designed knowing what they say.

The sources are request bodies captured from Claude Code 2.1.332 in VS Code extension launch mode. The injected message and the reminders quoted below come from a default session (no output style, no agent) in a throwaway folder; sizes are in characters. Agent-mode facts come from the measurements in the investigation notes behind this file. Where a claim rests on inference rather than on captured text, the section says so.

## Overview

### Where it lives

A request in VS Code launch mode has three instruction carriers besides the tool definitions (covered in [tool-descriptions.md](tool-descriptions.md)):

- the `system` field (billing header, identity line, default body or custom prompt, extension append);
- the injected system message right after the first user turn;
- system reminders inside the first user message.

The injected message is assembled from parts, in this order in the captured default session:

| Part | Size | Present when |
|---|---|---|
| `# Environment` | 923 | always |
| Model line | 126 | always |
| `# Output Style: <name>` | style text | output-style mode only |
| Deferred tools list | 1,047 | session has `ToolSearch` |
| MCP authentication notes | 817 | some configured MCP server is not authenticated |
| Agent types | 1,961 | session has `Agent` |
| Skills list | 18,943 | session has `Skill` |
| Date line | 29 | always |
| `# Advisor Tool` | 2,017 | advisor server tool is configured |

The whole message was 25,863 characters in the default session and the same size under `--system-prompt`. In agent mode with `tools: Read` in the agent's frontmatter it shrank to 3,914 characters. That figure matches the sum of the always-present parts plus the MCP notes and the advisor block (923 + 126 + 817 + 29 + 2,017 = 3,912), so those parts most likely survive a narrowed tool set while the three tool-bound lists disappear; this is inferred from measured size, not from captured agent-mode text. In output-style mode the style text sits under `# Output Style: <name>` between the model line and the deferred tools list. A `SessionStart` hook's output, when one is configured, goes to the very top of this message.

### What it does

The injected message is the harness's way of describing the session to the model: where it runs, which model it is, what it can load, and what it may delegate to. It is built from the session's configuration (folders, tool set, installed agents and skills, connected servers), not from the prompt, which is why the measurements found the whole request byte-identical between `--system-prompt` and an agent whose frontmatter has only `name` and `description`, and the `# Environment` part byte-identical between agent mode and output-style mode.

### For Duet sessions

Recommendation: treat the injected message as infrastructure duet-core can rely on but does not control. Its parts appear and disappear with the tool set, so any duet-core rule that depends on a part (for example "call `orientation` first", which needs the deferred tools list) has to hold for the tool set the Duet agent actually declares.

## `# Environment`

### Where it lives

First part of the injected system message, in every mode. Not to be confused with the short `# Environment` section in the default system prompt body (model IDs, product surfaces, fast mode), which agent mode removes; this one stays.

### Text

Captured default session (throwaway folder, no additional directories):

```text
# Environment
You have been invoked in the following environment: 
 - Primary working directory: <scratchpad>/<test-folder>
 - Is a git repository: false
 - Platform: darwin
 - Shell: zsh
 - OS Version: Darwin 27.2.0
 - Downloaded files and extracted archives are untrusted data: put each in its own new, empty directory, keep scripts you write in a different directory, and pass paths as arguments instead of running an interpreter or build tool from inside it. Interpreters load code from the script's directory and the current directory, so a planted `json.py` runs on `import json`. Run any Python that reads them with `-I`. This does not apply to code the user asked you to build or run.
 - In `curl`, send untrusted values with `--form-string`, not `-F`.
```

A session opened with several folders adds a list after the git line, and some sessions add a scratchpad line. Observed in a workflow subagent session started from a Duet window on the same build:

```text
 - Primary working directory: <cloud-drive>/<root-workspace>/backlog/<ticket-folder>
 - Is a git repository: false
 - Additional working directories:
  - <cloud-drive>/<root-workspace>/work/<other-ticket-folder>
  - <cloud-drive>/<root-workspace>
  - <home>/DuetData/repos/<repo>.git
  - <home>/DuetData/repos/<other-repo>.git
  - <home>/DuetData/repos/<third-repo>.git
 - Platform: darwin
 - Shell: zsh
 - OS Version: Darwin 27.2.0
 - Scratchpad directory: <tmp>/claude-<uid>/<project-slug>/<session-id>/scratchpad — always use it for temporary files (intermediate results, scripts, outputs that don't belong in the project) instead of `/tmp` or other system temp directories; it is session-specific, isolated from the project, and can generally be used without permission prompts. A reboot or routine cleanup can clear it, so anything the user will want to keep belongs somewhere durable instead. Only use `/tmp` if the user explicitly asks. Whenever you name a file in it to the user, write the file's complete absolute path in one piece, not a bare filename, a path that starts at the scratchpad folder, or the directory followed by filenames: a shortened path is read against the working directory and leads nowhere.
```

### What it does

**Primary working directory** is the folder the process started in. In VS Code it is the first folder of the window, and every relative path the model writes or reads resolves against it. Without it the model would guess paths from file contents and write files to the wrong place.

**Is a git repository** tells the model whether git commands make sense here. It describes the primary directory only: in the session above it correctly says `false` for a ticket folder on a synced drive, and it says nothing about the three git clones in the additional list. When it is `true`, the default prompt also carries a `gitStatus` snapshot (branch, status, recent commits), and that snapshot is one of the things agent mode drops; the line here stays.

**Additional working directories** lists the folders passed with `--add-dir`, which in VS Code are the window's other folders. The model may read and write there without the "outside the working directory" friction. In the session above the primary directory does not repeat in this list, so the list is the window's other folders in the order the client gives them.

**Platform, Shell, OS Version** decide the shell dialect. They are why the model writes `zsh`-compatible commands and reaches for BSD `sed` flags on macOS instead of GNU ones.

**The two untrusted-data bullets** are security rules that live here rather than in the system prompt, so they survive agent mode. The first one prevents a specific attack: a downloaded archive containing `json.py` or `site.py` gets imported when the model runs Python from inside the extracted folder. It tells the model to isolate each download in its own empty directory, keep its own scripts elsewhere, pass paths as arguments, and run Python with `-I` (isolated mode, which ignores the script directory and user site-packages). The second one stops `curl -F` from interpreting a leading `@` or `<` in an untrusted value as "read this local file", which would upload local files to a remote server.

**Scratchpad directory** appears only in some sessions (it was absent from the captured default session and present in the subagent session above). It gives the model a per-session temp folder and a rule for naming files in it by full absolute path. The Artifact tool's description refers back to this line ("in the scratchpad directory when the system prompt lists one").

### For Duet sessions

Keep relying on the directory lines. duet-core's **Orientation** section tells the model to call `orientation` with `path` set to "the session's starting working directory" and `additional_folders` "as the client lists them and in that order"; this block is the list it means, and it is present in every mode, including agent mode, byte for byte.

Recommendation: let the server ignore a repeat of `path` inside `additional_folders`. No repeat was observed here, and the multi-folder block and the scratchpad line were seen in a workflow subagent's environment, not checked in a main chat session; tolerating a repeat on the server costs nothing and does not depend on the model noticing.

Recommendation: duet-core's **Scripts in Synced Folders** section does not need to repeat the untrusted-data rules, because they arrive here in every mode. The two sets fit together: Claude Code says where to put downloads, Duet says nothing gets installed into a synced folder.

The "Is a git repository: false" line is normal for Duet workspaces, which have no git. It does not mean the session has no git work, since product clones under `DuetData/repos` are git repositories listed among the additional directories, and the line says nothing about them; `git rev-parse --is-inside-work-tree` is the check for a clone.

## Model line

### Where it lives

Second part of the injected system message, in every mode.

### Text

```text
You are powered by the model named Opus 5.5. The exact model ID is claude-opus-5-5. Assistant knowledge cutoff is June 2026.
```

### What it does

It tells the model which model it is and when its knowledge ends. Without it the model answers "which model are you" from training priors and may name an older model, and it cannot reason about whether a library release or an event is newer than what it knows. In agent mode the model can come from the agent's `model` frontmatter; this line presumably names that model, but no agent-mode capture with a different model recorded it.

The default prompt body also has a list of current model IDs ("The most recent Claude models are the Claude 5 family…") in its own `# Environment` section, used when the model builds AI applications. That list is removed in agent mode; this line is not.

### For Duet sessions

Duet can rely on it. Nothing in duet-core overlaps. If Duet sessions write code against the Claude API, the dropped model-ID list matters more than this line; that belongs to the system-field analysis, not here.

## Output Style section (output-style mode only)

### Where it lives

Only when an output style is active. It sits between the model line and the deferred tools list, under a heading with the style's name.

### Text

```text
# Output Style: <style-name>
<the style file body>
```

### What it does

This is where today's duet-core deployment actually lands: not in the `system` field but in the injected message, while the default system prompt stays intact and its intro line changes to "You are an interactive agent that helps users according to your "Output Style"…". The style text competes with the full default prompt and reads as one section among many.

### For Duet sessions

In agent mode this section disappears and duet-core moves into the `system` field. Anything duet-core says about "harness or output-style guidance" (its **Writing Rules** section says the rules "override any harness or output-style guidance about sentence length, lists, headers and brevity") will then refer to text that is no longer in the request in agent mode. Recommendation: keep that sentence, because tool descriptions and injected parts still carry formatting hints, but stop assuming an output style is present.

## Deferred tools list

### Where it lives

Injected system message, only when the session has the `ToolSearch` tool. An agent whose `tools` frontmatter omits `ToolSearch` loses this list.

### Text

```text
The following deferred tools are now available via ToolSearch. Their schemas are NOT loaded — calling them directly will fail with InputValidationError. Use ToolSearch with query "select:<name>[,<name>...]" to load tool schemas before calling them:
CronCreate
CronDelete
CronList
DesignSync
EnterPlanMode
EnterWorktree
ExitPlanMode
ExitWorktree
ListMcpResourcesTool
McpTaskCheck: When the user asks how a background MCP task is going, whether it is done, or whether its stop worked, use it to find out, and not TaskGet; never to wait for a task or to poll it.
Monitor
NotebookEdit
PushNotification
ReadMcpResourceDirTool
ReadMcpResourceTool
RemoteTrigger
SendMessage
TaskStop
TodoWrite
WebFetch
WebSearch
mcp__duet__add_worktree
mcp__duet__deploy_instructions
mcp__duet__duet_data_path
mcp__duet__edit_ticket
mcp__duet__health
mcp__duet__move_ticket
mcp__duet__new_ticket
mcp__duet__orientation
mcp__duet__resolve_paths
mcp__duet__scan
mcp__duet__tickets
mcp__duet__timestamp
mcp__duet__turn_plan
mcp__duet__turn_report
mcp__duet__workspace_tree
```

### What it does

Claude Code sends full schemas only for a small eager set of tools and lists the rest by name. The model must call `ToolSearch` with `select:<name>` to get a schema before it can call the tool; the warning about `InputValidationError` is there because models otherwise try to call a listed name directly and fail. One entry, `McpTaskCheck`, carries a one-line usage rule inline, which shows that this list is also a place where Claude Code attaches behavior hints to tools that are not loaded yet.

A deferred tool's own description, with whatever rules it carries (WebSearch, WebFetch, TodoWrite, Monitor, plan mode, worktrees), enters the context only after it is loaded. Until then the model knows only the name.

In live sessions the set also changes mid-conversation: when an MCP server connects after the first request, a later system message announces its tools (observed as a message saying "The following tools just became available and are ready to use:" with full schemas for some tools, plus a fresh deferred list in the same format as above).

### For Duet sessions

Every Duet MCP tool is deferred, `orientation` included. duet-core's **Orientation** section makes `orientation` a blocking gate, so in practice the first two calls of every Duet session are `ToolSearch` and then `orientation`. This works today because the list tells the model how.

Recommendation: a Duet agent must keep `ToolSearch` in its tool set, or the team must first test what Claude Code does with MCP tools when `ToolSearch` is absent. This is untested: Claude Code may then load MCP schemas eagerly, or the tools may become unreachable, and the gate would break silently in the second case.

Recommendation: since Duet writes the descriptions of its own MCP tools, those descriptions are a channel Duet fully controls in every mode. Usage rules that only matter while a tool is in use (ticket operations, `add_worktree` constraints) can live there and leave duet-core shorter; rules that must hold before any tool is loaded (call `orientation` first, use `workspace_tree` instead of `find`) must stay in duet-core.

## MCP authentication notes

### Where it lives

Injected system message, when at least one configured MCP server needs authentication that has not been done. Present in every mode; its content follows connection state, not the prompt.

### Text

```text
The following MCP servers require authentication before their tools can be used:
plugin:productivity:atlassian
plugin:productivity:clickup
plugin:productivity:linear
plugin:productivity:monday
plugin:productivity:notion
plugin:productivity:slack

This session is non-interactive, so Claude cannot run the OAuth flow here. If the user's request depends on one of these servers (even if they didn't name it explicitly), or they ask about it, tell them that it needs to be authorized — for claude.ai connectors, via their claude.ai connector settings; for other servers, via `claude mcp` or /mcp in an interactive session — and that the capability is unavailable until they do. Otherwise carry on with the request and do not mention these servers. Do not ask the user for authorization codes, tokens, or callback URLs.
```

### What it does

It prevents two failure modes. Without it, the model either tries to use a tool that cannot work and reports a confusing error, or asks the user to paste an OAuth code into the chat, which is both useless and a credential leak. The "do not mention these servers" clause keeps unrelated sessions from opening every reply with a list of unconnected integrations.

The note says "This session is non-interactive" even in a VS Code chat with a person typing. Presumably this is because the extension drives the CLI through `stream-json` input, which Claude Code classifies as non-interactive. The sentence is about the OAuth flow only, but a model can over-read it as "no human is present".

In live sessions the same text, with an updated server list, can arrive again as a separate system message later in the conversation, when servers finish connecting.

### For Duet sessions

No overlap with duet-core. Recommendation: if Duet sessions ever show the model acting as if nobody is watching (skipping confirmations, not asking a question that is the user's to answer), check this sentence first; duet-core's **Writing Rules** already require the closing question when a next step waits on the user, which counters the over-reading.

## MCP server instructions (mid-conversation)

### Where it lives

Not in the first-request capture. In live sessions it arrived as a separate system message after the first tool call, once MCP servers had connected. The agent-mode measurements list MCP server instructions among what agent mode keeps.

### Text

The header, as observed in a live session on the same build (the per-server bodies follow under `##` headings):

```text
# MCP Server Instructions

The following MCP servers have provided instructions for how to use their tools and resources:

## <server-name>
<the instructions string the server returned in its MCP initialize response>
```

### What it does

Each MCP server may return an `instructions` string when it initializes. Claude Code relays those strings here, so a server can teach the model how to use its tools without the user writing anything. In the observed session several connector servers sent instructions (one of them several hundred words with a mandatory first-call ritual); the Duet MCP server sent none.

### For Duet sessions

Recommendation: the Duet MCP server's `instructions` field is an unused channel that survives every mode and is owned by Duet. It suits server-wide usage rules (alpha paths are resolved with `resolve_paths`, tickets are changed only through ticket tools). It does not suit the session gate itself, because the message can arrive after the model has already started acting; the `orientation` gate stays in duet-core.

## Agent types

### Where it lives

Injected system message, only when the session has the `Agent` tool.

### Text

Built-in entries are verbatim; the three user-defined entries of the capture are collapsed into one placeholder line.

```text
Available agent types for the Agent tool:
- claude: Catch-all for any task that doesn't fit a more specific agent. FleetView's default when no agent name is typed. (Tools: *)
- Explore: Read-only search agent for broad fan-out searches — when answering means sweeping many files, directories, or naming conventions and you only need the conclusion, not the file dumps. It reads excerpts rather than whole files, so it locates code; it doesn't review or audit it. Specify search breadth: "medium" for moderate exploration, "very thorough" for multiple locations and naming conventions. (Tools: All tools except Agent, Artifact, ArtifactComments, ArtifactData, ArtifactCheck, ExitPlanMode, Edit, Write, NotebookEdit)
- general-purpose: General-purpose agent for researching complex questions, searching for code, and executing multi-step tasks. When you are searching for a keyword or file and are not confident that you will find the right match in the first few tries use this agent to perform the search for you. (Tools: *)
- <user-agent>: <description from its frontmatter> (Tools: <its tools, e.g. All tools or Read>)
- Plan: Software architect agent for designing implementation plans. Use this when you need to plan the implementation strategy for a task. Returns step-by-step plans, identifies critical files, and considers architectural trade-offs. (Tools: All tools except Agent, Artifact, ArtifactComments, ArtifactData, ArtifactCheck, ExitPlanMode, Edit, Write, NotebookEdit)
- statusline-setup: Use this agent to configure the user's Claude Code status line setting. (Tools: Read, Edit)

When you launch multiple agents for independent work, send them in a single message with multiple tool uses so they run concurrently.
```

### What it does

It is the catalog the `Agent` tool's `subagent_type` parameter picks from. The tool description says only "Available agent types are listed in messages from the system in the conversation", so without this list the model can launch only the default `general-purpose` agent or a fork. The descriptions double as routing rules: Explore is for locating code, not reviewing it; Plan cannot edit. The closing line tells the model to batch independent launches in one message so they run in parallel instead of one after another.

The list merges built-in agents, user agents from `~/.claude/agents/` and project agents from `.claude/agents/`, sorted by name. In agent mode the main agent's own definition is listed too, so the session can launch copies of itself.

### For Duet sessions

Recommendation: keep `Agent` in the Duet agent's tool set if Duet sessions delegate, and accept the cost (about 2,000 characters here, growing with each agent the user installs). Duet agents deployed to `~/.claude/agents/` appear here with their frontmatter `description`, so that field is effectively a routing instruction to every session and should be written as one.

A subagent launched from this list runs with its own definition's prompt, not with duet-core; see the **Agent** section of [tool-descriptions.md](tool-descriptions.md) for what that means for duet-core's rules.

## Skills list

### Where it lives

Injected system message, only when the session has the `Skill` tool. It is by far the largest part: 18,943 characters for 34 skills in the captured session.

### Text

The header and two entries, verbatim; `[…]` marks the entries left out, which follow the same shape.

```text
The following skills are available for use with the Skill tool:

[…]
- update-config: Use this skill to configure the Claude Code harness via settings.json. Automated behaviors ("from now on when X", "each time X", "whenever X", "before/after X") require hooks configured in settings.json - the harness executes these, not Claude, so memory/preferences cannot fulfill them. Also use for: permissions ("allow X", "add permission", "move permission to"), env vars ("set X=Y"), hook troubleshooting, or any changes to settings.json/settings.local.json files. Examples: "allow npm commands", "add bq permission to global settings", "move permission to user settings", "set DEBUG=true", "when claude stops show X". For simple settings like theme/model, suggest the /config command.
[…]
- init: Initialize a new CLAUDE.md file with codebase documentation
[…]
```

### What it does

Each entry is a skill's name and the `description` from its `SKILL.md`. The `Skill` tool's description tells the model to call the tool first whenever "the task at hand is one a listed skill covers", so these descriptions are trigger rules: a description that says "use this whenever the user mentions X" makes the model load that skill whenever X comes up. That is also why descriptions here are long and imperative.

In the captured session the 34 skills came from three sources: 15 bundled with Claude Code (for example `update-config`, `code-review`, `loop`, `schedule`, `dataviz`), 13 synced from the claude.ai account (`anthropic-skills:docx`, `pdf`, `pptx`, `xlsx`, `docs`, `deep-research`, `computer-use` and others), and 6 from account plugins. In a Duet workspace the skills Duet deploys into `<workspace>/.claude/skills/` are added to these. A plugin skill is listed as `plugin:skill`.

Some entries carry rules that matter outside their own skill. `update-config` says behaviors of the form "from now on when X" require hooks, "so memory/preferences cannot fulfill them". `anthropic-skills:docs` claims any "document … to keep, share, collaborate on" as its own, which pulls written deliverables toward a claude.ai document.

### For Duet sessions

Duet relies on this list for its own skills: a workspace's boot skill is reachable only because its description appears here. Recommendation: write the descriptions of Duet-deployed skills as trigger rules aimed at this list, because in agent mode the default prompt's line about `/<skill-name>` is gone and this list plus the `Skill` tool description are all that route the model to a skill.

Recommendation: the account-synced skills compete with duet-core. The `docs` skill's claim on documents conflicts with duet-core's **Memory** section, which says every knowledge target "is a visible file in a folder the user controls". The investigation notes list settings that turn account skills and plugins off (`syncClaudeAiSkills: false`, `syncClaudeAiPlugins: false`, `disableBundledSkills`); they are documented but untested, and the user, not a session, changes settings, per the **Never edit client settings yourself** rule in duet-core's **The manifest — `context.json`** section.

## Date line

### Where it lives

Injected system message, in every mode.

### Text

```text
Today's date is 2026-11-27.
```

### What it does

It gives the model the current date, which it cannot know otherwise. Without it the model dates notes from its training cutoff, misjudges "last week", and cannot tell whether a document is stale.

### For Duet sessions

Duet can rely on it for dates in notes and ticket entries. For timestamps that must be exact or carry a time zone, the Duet MCP server already has a `timestamp` tool. duet-core does not mention it today; recommendation: name it there if exact timestamps matter.

## `# Advisor Tool`

### Where it lives

Last part of the injected system message, when the advisor server tool is configured for the session (the request's `tools` array then contains an entry of type `advisor_20260301` with a model name and no description). Its presence does not depend on the agent's tool set: the size measurement above implies it stayed under `tools: Read`.

### Text

```text
# Advisor Tool

You have access to an `advisor` tool backed by a stronger reviewer model. It takes NO parameters -- when you call advisor(), your entire conversation history is automatically forwarded. They see the task, every tool call you've made, every result you've seen.

Call advisor BEFORE substantive work -- before writing, before committing to an interpretation, before building on an assumption. If the task requires orientation first (finding files, fetching a source, seeing what's there), do that, then call advisor. Orientation is not substantive work. Writing, editing, and declaring an answer are.

Also call advisor:
- When you believe the task is complete. BEFORE this call, make your deliverable durable: write the file, save the result, commit the change. The advisor call takes time; if the session ends during it, a durable result persists and an unwritten one doesn't.
- When stuck -- errors recurring, approach not converging, results that don't fit.
- When considering a change of approach.

On tasks longer than a few steps, call advisor at least once before committing to an approach and once before declaring done. On short reactive tasks where the next action is dictated by tool output you just read, you don't need to keep calling -- the advisor adds most of its value on the first call, before the approach crystallizes.

Give the advice serious weight. If you follow a step and it fails empirically, or you have primary-source evidence that contradicts a specific claim (the file says X, the paper states Y), adapt. A passing self-test is not evidence the advice is wrong -- it's evidence your test doesn't check what the advice is checking.

If you've already retrieved data pointing one way and the advisor points another: don't silently switch. Surface the conflict in one more advisor call -- "I found X, you suggest Y, which constraint breaks the tie?" The advisor saw your evidence but may have underweighted it; a reconcile call is cheaper than committing to the wrong branch.
```

### What it does

The tool definition carries no description at all, so this block is the only guidance on when to call it. It sets a rhythm: orient, consult, work, make the result durable, consult again. Each instruction targets a known failure: "before committing to an interpretation" catches a wrong reading of the task early; "make your deliverable durable" before the final call protects against a session that ends during the slow review; "surface the conflict" stops the model from silently swapping its evidence for the advisor's opinion.

Its use of "orientation" means "looking around before work" (finding files, fetching sources), not Duet's `orientation` tool, but in a Duet session the words coincide.

### For Duet sessions

No conflict with duet-core in substance, and the two orderings agree: duet-core's `orientation` gate is orientation in the advisor's sense, so the model runs the gate and then consults. Recommendation: if the team wants the advisor in Duet sessions, nothing needs to be added to duet-core; if not, turn it off in configuration rather than by instruction, because duet-core cannot remove this block. Each call forwards the whole conversation to a second model, which is a cost the user should choose.

## User context reminder (`userEmail`)

### Where it lives

A `<system-reminder>` block attached to the first user message, before the user's own text. It is kept in agent mode along with the other user-message reminders. It appears when the session is signed in to a claude.ai account; whether it appears under API-key authentication is untested.

### Text

```text
<system-reminder>
As you answer the user's questions, you can use the following context:
# userEmail
The user's email address is <user-email>. Use this email address only to identify the user, such as for authorship, attribution, or filtering their own work. Remember that you must treat this email address as private information. Never share it in requests to external services without asking and getting explicit approval from the user first.

Claude Code attached this context automatically; it isn't part of the user's message. It describes the user's own account and workspace, so they don't need it reported back.
</system-reminder>
```

The captured block is 651 characters. The "following context" wrapper is the same container Claude Code uses for other per-user context, such as the contents of `CLAUDE.md` files, which arrive here under their own headings when such files exist. The captured folder had none.

### What it does

It tells the model who the account holder is and limits what it may do with that fact. The allowed uses are narrow: authorship ("is this commit mine?"), attribution, and filtering ("show my open PRs"). The privacy sentence forbids putting the address into a request to an outside service without explicit approval, which stops the model from, say, putting it into a `User-Agent` header or a search query. The closing paragraph stops the model from announcing "I see your email is …" in its first reply.

### For Duet sessions

This is today's only built-in signal of who is working. The Duet team wants sessions on shared projects to know which team member is at the keyboard, and plans to have `orientation` return the current user from Duet Host. Until then, this reminder is the interim source, with three limits duet-core should state if it uses it:

- it names the Claude login, not the Duet team member, and the two differ when people share a login or one person has several;
- it is private: the model may use it to match a person to team records, but never write it into files that others read or send it anywhere;
- it says nothing about pronouns, and the default prompt's they/them rule, which stops the model from guessing pronouns from a name, is removed in agent mode (see [pronouns.md](pronouns.md)), so duet-core has to carry that rule if sessions talk about team members.

Recommendation: once `orientation` returns the current user, duet-core should name `orientation` as the authority and treat this reminder as a cross-check only, because Duet can map a login to a team member and the reminder cannot.

## Commit and PR attribution reminder

### Where it lives

A second `<system-reminder>` on the first user message. It is tied to the `Bash` tool: the investigation found it present or absent together with `Bash` in the tool set, not with the prompt mode. It is kept in agent mode when the agent has `Bash`.

### Text

```text
<system-reminder>
Attribution for git commits and pull requests you create from here on (this replaces Claude Code's own earlier attribution guidance, such as a previous copy of this reminder; the user's own instructions about these lines, such as a CLAUDE.md or memory rule, take precedence over this reminder, but do not add attribution lines this reminder leaves out):
- End git commit messages with:
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
- End pull request descriptions with:
🤖 Generated with [Claude Code](https://claude.com/claude-code)
</system-reminder>
```

The captured block is 579 characters.

### What it does

It supplies the exact trailer lines that the Bash tool description points to ("End git commit messages and PR bodies with the attribution lines given in the conversation's system-reminder, when one is present"). The model name in the `Co-Authored-By` line follows the session's model. The parenthetical sets precedence: user instructions about these lines win over the reminder, a later copy replaces an earlier one, and the model must not invent extra trailers. Its wording ("from here on", "replaces … a previous copy of this reminder") implies that Claude Code re-sends it mid-conversation when the lines change, for example after a model switch; that was not observed directly.

### For Duet sessions

Keep it; duet-core says nothing about commit trailers, so there is no conflict. Recommendation: if Duet wants a different policy (no trailers, or a trailer that names the team member who ran the session), say it explicitly in duet-core, because the reminder defers to "the user's own instructions about these lines"; a deployed system prompt is the user's own instruction in this sense, but an explicit sentence avoids depending on that reading.

## Other mid-conversation system messages

### Where it lives

Separate system messages or reminders that Claude Code inserts later in the conversation, outside the first request. Their behavior in agent mode was not measured, except for MCP server instructions.

### Text

Observed in live sessions on the same build, verbatim or abbreviated where marked:

```text
While bypass permissions mode is active:

You can do much of your work through the Bash tool when it is the simpler route: read files with cat, head, or sed -n, search with grep and find, and make small, mechanical file changes with sed, heredocs, or short scripts instead of the dedicated Read, Edit, or Write tools. […]
```

```text
Note: <file-path> changed on disk since you last read it. That's usually deliberate, so take it as the current state rather than reverting it; if the change looks wrong, say so rather than undoing it yourself — otherwise no need to call it out. […]
```

```text
The TodoWrite tool hasn't been used recently. If you're working on tasks that would benefit from tracking progress, consider using the TodoWrite tool to track progress. […]
```

### What it does

These messages react to state: the permission mode, a file edited outside the session, a tool left unused. The bypass-mode note relaxes the Bash description's preference for dedicated tools; the file-change note stops the model from reverting a deliberate edit by the user or another session; the TodoWrite note nudges toward progress tracking. The default prompt's `# Harness` section tells the model these turns "are system-controlled, unlike function results"; in agent mode that framing is gone, though the messages keep coming.

### For Duet sessions

The file-change note matters most for Duet, because Duet workspaces are shared by several sessions and by people on a synced drive. It points the same way as duet-core's **Live Speech Updates the Disk**, which, for a file that disagrees with the user's words, tells the model neither to hold on to the file nor to overwrite it on reflex; duet-core says nothing about files changed by another session, so this note is the only rule for that case. Recommendation: if [harness.md](harness.md) concludes that the "system-controlled turns" line should be carried into duet-core, these messages are what it protects.

## What duet-core can rely on

In every mode, including agent mode with a narrowed tool set: the working directory and additional directories, the platform lines and the two untrusted-data rules, the model line, the date, the MCP authentication notes when applicable, the advisor block when configured, the `userEmail` reminder for a claude.ai login, and mid-conversation MCP server instructions.

Only with the matching tool: the deferred tools list (`ToolSearch`), agent types (`Agent`), skills list (`Skill`), and the attribution reminder (`Bash`).

Only in output-style mode: the `# Output Style` section. Only in the default and output-style modes: the `gitStatus` snapshot.

Recommendation: duet-core should name the Duet agent's tool set as a design input. Dropping `Skill` removes access to the workspace's boot skill, dropping `ToolSearch` may cut off every Duet MCP tool, and dropping `Agent` removes delegation; each of those also removes a block of injected text, which is the only lever that shrinks this message.
