---
description: Prompts an agent bundle can build on, duet-core first
---

# duet-core and its companions

Prompt texts for the author of an instruction bundle (`<Project>/instructions/<bundle>/agents/<Name>.md`). Duet installs none of them by itself: a session gets one only through an agent definition that includes it. Such a specialist agent runs only in BB, where each thread chooses its agent; a project folder opened in VS Code always gets Duet's additive `GeneralPurpose`, and its `context.json` names no agent.

## Files

| File | What it gives a session |
|---|---|
| `duet-core.md` | How to work with Duet: the project tree, orientation, projects, workspaces and tickets, the Duet tools (`project_tree`, `resolve_paths`, ticket tools), alpha paths, memory policy, scripts in synced folders, writing rules, and the ontology that maps the user's words (venture, business, area, desk) onto project folders |
| `pragmatic.md` | General rules of pragmatic engineering work |
| `safe.md` | One rule: stop and ask before an irreversible action |

## Using a file

Include the prompt part in an agent definition `<Project>/instructions/<bundle>/agents/<Name>.md` with a Mustache partial. The agent's own modules are listed in its frontmatter:

```markdown
---
name: ExampleAgent
description: Project assistant
modules:
  - "@ExampleBusiness/instructions/example/modules/drafting"
---

{{> @duet-work.git/instructions/duet-core/duet-core.md}}
```

A project can give modules to every agent working in its tickets' workspaces, beside each agent's own, with `modules` in its `context.json`. Its `skills` stay the client's standard skills, deployed unchanged into the project folder and the BB environments of its tickets' workspaces:

```json
{
  "version": 4,
  "modules": ["@ExampleBusiness/instructions/example/modules/review"],
  "skills": ["@duet-work.git/skills/duet-tools"]
}
```

Where BB installs modules and how a session loads them and runs their scripts is in the repository's [`README.md`](../../README.md), under "System prompts".

The include needs `duet-work` among the project's `git_repos` or `reference_repos` (so `@duet-work.git` is cloned under `@DuetData/repos/duet-work.git`).

## Copies

`skills/duet-vizier/system-prompt.md` carries the body of `duet-core.md` whole, from "What Duet Is" to the end, and `system-prompts/duet-workflow.md` carries some of its paragraphs. Update them together with `duet-core.md`.
