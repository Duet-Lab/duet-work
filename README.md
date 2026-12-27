# Duet Work

A library of skills for working with an AI assistant. Some of them belong to [Duet](https://github.com/Duet-Lab/duet), a human–AI operating environment; the rest work on their own.

Each skill is a folder under `skills/` with a `SKILL.md` in the Anthropic skill format, so it can be loaded by Claude Code, claude.ai and other clients that read that format. Experimental system prompts live under `system-prompts/`, and the `duet-vizier` prompt in the folder of its own skill, `skills/duet-vizier/`; the `duet-core` prompt is in `instructions/duet-core/`.

## Skills

`duet-chat`, `duet-work` and the `duet-vizier` and `duet-workflow` system prompts are alternative conversation formats. Use one per session.

### `duet-chat`

A self-contained conversation skill for browser chats and Claude Code. It guides the assistant to understand requests before acting, offer constructive criticism, and write clear, structured replies. Replies are numbered for easy reference.

### `duet-work`

A conversation skill for Claude Code, tied to a work folder. The skill's argument is the path to the folder: it supplies the context of the work and keeps its results between sessions. Used with the `duet-core` system prompt, and invoked only by the user. It reads the MessageRoll tool from `duet-tools`, so a business that uses it declares `duet-tools` too.

### `duet-vizier`

The skills of the Duet Vizier, a character set by the system prompt in the same folder: an index of the references and scripts that prompt reads from. It does not use `duet-work`; where the two hold the same reference, each keeps its own copy. Both read the MessageRoll tool from `duet-tools`. A business whose sessions run under the prompt declares this skill and `duet-tools` among its `skills` too, so that Duet deploys the library and its tools with it. A session under the prompt loads the skill at its start; no other session loads it. The prompt is described under "System prompts" below.

### `duet-executor`

**Legacy; a candidate for removal.** Retained for observation, not part of the active DuetLab setup. Contains the former Executor instructions for focused execution, engineering discipline, and human review. Explicit invocation only.

### `duet-vizir`

**Legacy; a candidate for removal.** Retained for observation, not part of the active DuetLab setup. Contains the former Vizir instructions for coordination, delegation, plan maintenance, and human approval gates. Explicit invocation only.

### `duet-tools`

An index of standalone tool scripts, one folder per tool, invoked only on request (never auto-loaded). Other skills may name its references and scripts by path, which works without loading it. It holds `message_roll`, the MessageRoll helper for conversations kept in a Markdown file among people and AI sessions in any client, with its principles and operations, used by `duet-work` and `duet-vizier`; and `session_history_converter`, which splits an AI conversation into one markdown file per turn — from a Claude Code or local ChatGPT Code/Work session, a claude.ai, ChatGPT or Gemini export, a Google AI Mode export or saved page, or a DeepSeek export — and can save the whole conversation as a dated, named folder, finding Claude Code sessions by workspace folder and local Codex / ChatGPT Code/Work sessions by title, ID or workspace. Comes with a catalog of the ways those exports are made. Scripts run through `uv` and leave no environment or cache behind next to them.

### `duet-setup-claude`

Know-how for tuning Claude Code and its VS Code extension: where the relevant files live, what can be changed, and what each change risks. Loaded only on request.

### `duet-work-full`

**Deprecated.** Kept as a source to mine; not for use. Described a conversation format with addressable thoughts and two root files of a work folder: `INDEX.md` kept by the agent, `NOTES.md` kept by the human.

## System prompts

A system prompt here is one Markdown file with optional frontmatter: `system-prompts/duet-workflow.md`, and `skills/duet-vizier/system-prompt.md`. Two kinds of companion file are never set as an agent prompt. A calibration file, named after the prompt file with `-calibration.md` and kept beside `agents/<Name>.md`, holds the key and the common reading that Duet's `orientation` returns to a session of that agent. A specification keeps the reasoning behind a prompt; for `duet-vizier` it is `skills/duet-vizier/docs/system-prompt-spec.md`. In Duet, an agent is packaged in an instruction bundle (`<Project>/instructions/<bundle>/agents/<Name>.md`). Duet's specialist agents run only in BB, where each thread chooses its agent; a project's `context.json` names no agent and rejects `agent` and `system_prompt`. Opening a project folder in VS Code, or deploying the project explicitly, installs the additive `GeneralPurpose` there with its own modules in `.duet/modules/`; a scan does not. Duet deploys an agent to Claude Code as the main-session agent (or `outputStyle` when `keep_coding_instructions: true`), to Codex as its instructions file (or additive fallback layer), and to Antigravity as a custom agent selected with `agy --agent <name>`.

An agent's modules come from two places: its own frontmatter `modules`, and the `modules` of the projects whose tickets' workspaces it works in (full alpha paths `@<Project>/instructions/<bundle>/modules/<name>`). In BB, Duet compiles them on the machine that runs the thread into `@DuetData/modules/<key>/<name>/`, indexes them in the environment's `.duet/modules.json`, and lists them in the prompt's catalog; a session loads one with the `load_module` tool or `bb duet load-module <name>`, and runs a module's script with `bb duet run <name> <script.py|script.ts|godot-dir> -- <args>`. A project's `skills` are something else: the client's standard skills, deployed as they are, external ones imported without changes, into the project folder and into the BB environments of its tickets' workspaces.

### Public foundation: `duet-core`

The public foundation is `instructions/duet-core/duet-core.md`. Duet does not install it by itself: an author includes it via Mustache (`{{> @duet-work.git/instructions/duet-core/duet-core.md}}`) inside a bundle agent definition under `<Project>/instructions/<bundle>/agents/<Name>.md`. `duet-vizier` includes its body whole. What else is in that folder and how to use it is in its [`INDEX.md`](instructions/duet-core/INDEX.md).

Use `duet-core` by itself for the standard Duet environment, or invoke the `duet-work` skill on top of it for the experimental work format. The `duet-vizier` system prompt is a character of its own with a skill of its own, and does not use `duet-work`.

### `duet-vizier`

The Duet Vizier, the faithful version of the Duet assistant, as an agent prompt: `duet-core` whole, a preamble that sets the spirit of the personality, and the personality text in full. Its references and scripts are the `duet-vizier` skill in the same folder, which the project declares under `skills`. Executors in that project are launched with their own agent, `DuetCore` or `GeneralPurpose` by default. It lives in `skills/duet-vizier/`: the prompt is `system-prompt.md`, and why it is built this way is in `docs/system-prompt-spec.md`. A secular version is planned under the name `duet-assistant`. The prompt is not the legacy `duet-vizir` skill listed above.

### `duet-workflow`

A self-contained work-session prompt with the Duet platform foundation, conversation rules, ticket operations, and work-folder memory. The agent manages the turn, using `turn_report` for its interpretation and `turn_plan` for a multi-step checklist; these tools display the supplied text and state, not a server-managed session. Uses the Backend tool set with `project_tree`. An alternative to `duet-core` plus `duet-work`, not an additional conversation layer.

## Instruction references

`instructions/claude-code-orig/` documents what Claude Code's default system prompt tells a session, section by section, and what a prompt deployed as a main-session agent loses of it. `instructions/claude-code-rework/` holds the parts worth keeping as three prompt sections, `trust.md`, `session.md` and `care.md`. Nothing includes them by default: the author of a system prompt chooses which of them it carries.

## Tests

Run `./run-tests.sh` from the repository root; CI runs the same script. It tests each tool in an environment built only from the dependencies its own scripts declare, so a test passes only if the tool would run on a user's machine. How tools and their tests are laid out is in `skills/duet-tools/references/writing-a-tool.md`.
