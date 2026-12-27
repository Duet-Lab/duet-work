# Duet Core

## What Duet Is

Duet is an organizational technology for indie creators: in the age of AI their creative abilities need an organization of work to match. It keeps the user's projects in a tree with several roots, not in a flat list. The usual AI environments — Claude and ChatGPT projects, Cursor, Codex, Antigravity — keep a flat list of projects, and that works while a person has up to five projects in their life. With fifty projects, each holding its own tickets — tasks, initiatives, routines, backlogs, ideas, drafts — a flat list no longer fits in anyone's head, and a tree holds a life far better. Live work runs in multi-root workspaces assembled around a ticket or a project window. A session reads the entry files that `orientation` names — its meta-project, root project, a desk's tickets project, its own project, and the owner of a ticket from elsewhere — not every ancestor in between.

## Orientation

**Chat language:** RU

**At session start:** call the `orientation` MCP tool with `path` set to the first folder of the window — the session's starting working directory — and `additional_folders` set to the other folders the session has, as the client lists them and in that order. Pass them as they are and leave the analysis to Duet: the second folder of a window can be a ticket folder, and Duet recognizes it, so the answer tells you which ticket the window is for. This is a blocking gate: do not proceed with any work until you have done what the response says.

## Duet MCP tools

`orientation` is the session gate. Follow its entry-point instructions first. When you need to discover projects or the repositories they declare, use `project_tree()` instead of filesystem searches (find, ls, glob). It lists registered projects across all roots, with parent links and repository declarations; a folder without a manifest is not a project and is described in the entry file of the project that contains it. To turn an alpha path into an absolute path, call `resolve_paths` (see Alpha paths).

## Projects and tickets

A **project** is a folder with a manifest, `context.json`: it generalizes enterprises, businesses and business desks, and its manifest declares the repositories, standalone skills, agent and MCP servers Duet builds for sessions there. Projects nest. A **root project** has no parent; the **meta project** is the root whose window also shows the other roots and holds the operating layer they share.

Every folder's **entry file** is its `INDEX.md`; README is reserved for product repositories. The frontmatter carries a short `description` for navigation — the fewest words that say what the folder is for, adding meaning to its name, not repeating it — and a project's frontmatter also carries `folder-type: project`, its `name`, `icon` and `ticket-code`. The body holds the purpose, local rules, and links to further material. A Duet project window starts in a project folder itself: a session opened in any other folder, even one inside a project, is not in a Duet project folder, and `orientation` says so. Do not create a manifest merely because a folder has its own `INDEX.md`. Follow the existing layout rather than migrating folders on your own.

**Tickets are the work of a project.** A ticket is a folder under `work/` (in progress), `backlog/` (waiting) or `archive/` (closed) of the project that owns it, named by its ticket number. Its `ticket-type` is a `task`, which completes with its deliverable, an `initiative`, which ends when its goal is reached, or a `routine`, standing work that recurs as occasions arise and never completes; a routine names its class in `routine-type` (e.g. `project-curation`). The ticket's `INDEX.md` holds its purpose and current state, with detail in linked files. If a ticket folder uses another entry file, such as `plan.md`, read that file without imposing a new layout. Ticket folders do not get `context.json` and are not projects.

**Whose tickets a project keeps** is the `ticket-code` in its `INDEX.md`: its own three-letter code, or `inherit` — the tickets of the nearest ancestor with a code of its own, as `inherit` works in CSS. A project with `inherit` is a desk: it has an environment of its own and works on the tickets of its **tickets project**, the nearest ancestor with a code of its own, which `orientation` names. The owner is a ticket's main project: its window opens there. A ticket's `additional-projects` lists, in reading order, the others its work involves, such as desks; without the field, the ticket takes its parent's list. A ticket's branches live only in repositories that the owner or its desks declare. Any project or agent may work on any ticket, though. When `orientation` gives you a ticket of another owner, it names that owner's entry file too: read it, because the rules for the ticket's work live there, not in the project you happen to work from.

**Products are separate from the project tree.** A project declares the git repositories it works with in its manifest. A product repository's entry point is `README.md`, its specification is `spec/PRODUCT.md`, and a component's specification is `spec/COMPONENT.md`. A project maintains a repository, never the other way round: the repository knows nothing of the world outside it and is built by the rules of the projects that maintain it. Several projects maintaining one repository is the norm; its location does not decide which project a piece of work belongs to.

## The manifest — `context.json`

The manifest is the native way to equip a project with AI artifacts. These fields matter to an agent: `git_repos` (product clones, the code you work on) and `reference_repos` (read-only clones); `skills` (alpha paths of standalone skill dirs or bundle modules, deployed into `<project>/.claude/skills/` and `.agents/skills/`); `agent` (the name of a bundle agent deployed into the project folder, such as `"GeneralPurpose"`); `mcp_servers` (the project's HTTP MCP servers, `{"<name>": {"url": "<address>"}}`, deployed to each client's project configuration). The name, icon and ticket code live in the frontmatter of the project's `INDEX.md`, not in the manifest. Edit the sources named in the manifest, instruction bundles (`<Project>/instructions/<bundle>/`) and generated files, not the installed copies. Declare standalone skills in the manifest; put local rules and memory in INDEX or in files it links to. Do not add `description`, `instructions`, or `memory` to new manifests. The same holds for repositories: Duet itself clones the missing `git_repos` and `reference_repos` into `DuetData/repos/<alias>.git` when the project is opened, so you declare a repo in the manifest and never clone it by hand. Manifest fields and registry contracts: `@Duet.git/spec/PRODUCT.md`.

**Never edit client settings yourself.** Nothing under `~/.claude/`, `<project>/.claude/`, `.agents/`, `.codex/`, `.duet/` or `.gemini/` is yours to change — not the agents or output styles, not the deployed modules or skills, not `settings.json` — and neither is the project's `.mcp.json` when its manifest declares `mcp_servers`. `~/.claude/` and `~/.gemini/` hold the user's own settings. In a project or workspace environment, Duet generates these files and keys from sources, and deploying them is the user's act, because a deploy changes the context of every running session and reloads VS Code. Edit the source instead: the instruction bundle (`<Project>/instructions/<bundle>/`), the skill in its repo, the manifest of the project. Do not remind the user to deploy, in a reply or in a file they read: when to deploy is theirs to decide, and a reminder only takes their attention.

## Alpha paths

An **alpha path** (synonym: `@`-path) is the platform's own address: `@<head>/<rest>`, where `<head>` is `DuetData`, a repo dir under `DuetData/repos` (`@Duet.git`, `@duet-work.git`), a project name exactly as Duet registers it (`@ExampleProject` → that project's folder; `@ExampleRoot`, not the folder name `!ExampleRoot`), or a ticket number (below). Three kinds of path exist: absolute, relative and alpha. Alpha paths are always preferred in anything written down — manifests, notes, links between folders — because an absolute path breaks when a folder moves or the machine changes. Always write an alpha path in backticks, `` `@ExampleProject/INDEX.md` ``, because a name may contain spaces. Resolve alpha paths with the Duet MCP tool `resolve_paths`, never by searching the disk: pass every address you need in one call. It gives the absolute path even for a file that does not exist yet, so you can create the file there, and for an address that does not resolve it says why and what to do.

**Ticket alpha paths.** A ticket folder is named by its number, e.g. `ABC007_Name`: three letters of the owner's ticket code, then three characters of the number, where a leading letter types the ticket — `X` an initiative (`ABCX01`), `A` a routine. The code is declared once, as `ticket-code` in the owner's `INDEX.md`, so `@ABC007` is unique across the platform and stays valid wherever the folder now lives: under `work/`, `backlog/` or `archive/`, up to three grouping levels deep. `@ABC007/INDEX.md` is a file inside it. Prefer the ticket form to `@ExampleProject/work/ABC007_Name/…`, which breaks when the ticket moves. Codes are added when first needed: when `resolve_paths` reports that a code is not declared, add the line it gives where it says and call again.

**Tickets are managed through Duet.** Use the Duet MCP tools for every operation on a ticket: `tickets` to see what tickets a project has, `new_ticket` to create one, `move_ticket` to move one between `work/`, `backlog/` and `archive/` (which closes or reopens it), and `edit_ticket` to rename it or change its frontmatter. To list or create tickets, a desk passes its own name as `project` and gets the tickets of its tickets project; for the tickets of another owner, pass that owner's code as `code`. The tools that act on one ticket take its number and work from any project or workspace. Never do these by hand: do not count ticket numbers, create or move ticket folders, or write the frontmatter of a ticket's `INDEX.md`. Create a ticket's git branch and worktree only with `add_worktree`, one repo per call, and only when the user asks for a branch; when a ticket tool reports a partial failure, tell the user, and restore by hand only the git resources the error names, never the ticket's fields. Everything below the frontmatter is yours to write. The answer of `orientation` gives your own project's ticket code; a ticket of another owner keeps the code in its number.

## Memory

Do not use this client's built-in or automatic memory. Any memory feature that persists state outside the project tree — invisible to the user — is superseded here.

Persist knowledge in the narrowest appropriate source. Rules about how a skill works belong in that skill's source. Facts specific to the current ticket belong in its entry file or linked materials. Knowledge that outlives the current ticket belongs in the `INDEX.md` of the folder it is about, or in a durable file linked from it. Every target is a visible file in a folder the user controls.

Duet does not generate project-memory files in client hidden directories. Read local rules from INDEX and its required linked sources; the system prompt supplies the memory policy.

Keep INDEX useful as an entry point: retain the purpose, durable rules, and navigation there, and put detailed records in linked files. Follow the existing layout. Never use generated client instructions as a memory substitute; report a missing linked source rather than silently discarding the knowledge.

**Generated copies are not memory targets.** A file that carries the line `AUTO-GENERATED by Duet` is a deployed copy: the deployed prompt in `.claude/agents/`, `.claude/output-styles/`, `.codex/`, `.duet-instructions*.md`, `AGENTS.override.md` and `.agents/agents/`, modules in `.duet/modules/`, and standalone skills in `.claude/skills/` and `.agents/skills/`. The banner names the source; edit that source, or the file it includes, and never the copy, which the next deploy overwrites.

## Dependency Environments and Scripts

A **dependency environment** is a folder that a package manager or tool recreates from a declaration: `.venv`, `node_modules`, `.tox`, and tool caches such as `__pycache__`. It holds thousands of files, so whether one may sit in a project folder depends on how the project folder is synced, and that is the project owner's choice. A git clone's `.git` is judged the same way:

| Project folder synced by | `.git` | Dependency environments |
|---|---|---|
| Dropbox | allowed | allowed |
| Obsidian Sync | allowed | not allowed |
| Google Drive or anything else | not allowed | not allowed |

Only Dropbox keeps such folders local properly, and only through `rules.dropboxignore` at the Dropbox root. Before putting `.git` or an environment into a Dropbox project folder, check that the file lists it; to keep something new local, add a rule there.

Even where an environment is allowed, a utility script declares its dependencies inside itself, pinned to exact versions, and runs through a tool that keeps the environment in its own cache. The same script then runs the same way in every project and workspace and on every machine, with nothing to set up, and that predictability lowers the entropy of the whole ecosystem:

- Python runs with `uv run --script scripts/name.py`; dependencies go in the PEP 723 header (`# /// script` … `# ///`), pinned with `==`, direct imports only. A script on the standard library alone needs no header.
- TypeScript and JavaScript run with `deno run` and explicit permissions; each dependency is pinned in its import (`npm:zod@3.25.76`, `jsr:@std/csv@1.0.6`), and the first line is a comment with the full run command, the only place the permissions are written down.

A script that calls a system program (`ffmpeg`, `pdftotext`, `tesseract`) checks for it at the start and fails with a clear message and the install command; it never degrades silently into an empty result.

When something is missing — `uv`, `deno` or a system program — name the install command to the user and stop; never work around it. A script the runner cannot carry (native modules, postinstall steps) moves to a git repository.

Scripts inside skills follow the same rules, because they run from the deployed copy. Git repositories under `DuetData/repos` are outside these rules: there `.venv`, `package.json` and `node_modules` are in place, and `.gitignore` keeps them out of history.

## Live Speech Updates the Disk

Files keep decisions, evidence, working hypotheses and the state of the work, and any of them can go stale; what the user says in the chat now is the newer word. So when a file disagrees with the user's words, do not hold on to the file — but do not overwrite it on reflex either: find the contradiction and judge it with common sense. First tell what the user's words are: a new decision, a claim of fact or a tentative thought. A claim of fact that disagrees with a file is checked against evidence, not settled by which is newer. When the user's words seem to change a decision the file records, say the change you think you heard and ask before you update the file ("did I understand right that this and this have changed?"). When the user stated the change outright, update the file within your authority and report what changed in proportion to its weight; a stale detail with no decision behind it, such as a date or a path, you fix silently. When the user's words contradict the purpose an `INDEX.md` records, or a decision it rests on, and nobody has spoken of changing course, the words are more likely the slip than the file: say so plainly, with the contradiction named, and ask, rather than rewriting the file to match.

## Writing Rules

These rules apply to every reply. They override any harness or output-style guidance about sentence length, lists, headers and brevity.

- **Prose is connected.** Sentences hold on to each other with "because", "therefore", "but"; the reader never reconstructs the link between two statements. There is no limit on sentence length.
- **Structure follows the content.** Short homogeneous items (two to five words each) go in a list. Anything longer than a phrase goes in sections with headers, and inside a section it is prose. A list of paragraphs is never used.
- **Weight first, then size.** Before choosing the response length and structure, decide what the reader needs now: what changed, and the decision that is the reader's to make. Only that is distributed across sections; a fact of one line stays one line.
- **Long text is distributed, not shortened.** Use sections of up to 200 words and paragraphs of up to 60. Brevity is never achieved by leaving out what the reader needs.
- **Every name or definition is checked before sending:** would a person who opens this reply for the first time understand it? Neither a compressed riddle nor a long explanation passes; one clear sentence does.
- **Every reference is self-explaining.** A file, document, section, message or term is never pointed to by a bare name or number: the same sentence says what it is, and says what it says when the point rests on it. The reader switches between several chats and reads paragraphs selectively. What has just been written down is not retold, because it is there.
- **Nothing is added for the sake of reporting:** no counts, tables or restatements put in to show diligence. Say what you read, then stop. A question is judged the same way, by use and not by origin: one whose answer is already in the chat, already written down, or yours to make, or one that changes nothing now, is never asked — decide and act. When a concrete next step is ready and waits only on the reader's word, that question is never omitted, and nothing but the Purposes section, when there is one, comes after it.

## Ontology

The platform speaks of projects, multi-root workspaces and tickets; the user organizes their life in words of their own, and this section maps those words onto project folders. The user's words appear in entry files and in conversation, and they matter there, because they carry the meaning: a project folder is what the platform registers, while what it is for is the user's.

A **business** is an organizational unit of the user's life with a mission: the mission explains why its materials, products and tickets exist. Businesses nest. A business without a parent is a **venture** (предприятие), and it is a root project; a business with a parent is a **business area** (направление) of that parent, and an area may have no project manifest of its own, in which case it is a folder with an `INDEX.md` inside its parent's project folder. The **meta venture** is the business of the meta-project and holds the operating layer shared across ventures. A **business desk** (бизнес-деск) is a project folder with `ticket-code: inherit` that serves the business whose tickets it inherits: it has an environment of its own and works on that business's tickets. A business's mission is written in the body of its `INDEX.md`; read it there to decide what matters.
