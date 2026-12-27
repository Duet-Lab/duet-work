---
description: Prompts an agent bundle can build on, duet-core first
---

# duet-core and its companions

Prompt texts for the author of a project's instruction bundle (`<Project>/instructions/<bundle>/agents/<Name>.md`). Duet installs none of them by itself: a project gets an agent only when its `context.json` declares `"agent": "<Name>"`.

## Files

| File | What it gives a session |
|---|---|
| `duet-core.md` | How to work with Duet: the project tree, orientation, projects, workspaces and tickets, the Duet tools (`project_tree`, `resolve_paths`, ticket tools), alpha paths, memory policy, scripts in synced folders, writing rules, and the ontology that maps the user's words (venture, business, area, desk) onto project folders |
| `pragmatic.md` | General rules of pragmatic engineering work |
| `safe.md` | One rule: stop and ask before an irreversible action |

## Using a file

Include the prompt part in an agent definition `<Project>/instructions/<bundle>/agents/<Name>.md` with a Mustache partial, and select that agent in `context.json`:

```markdown
---
name: ExampleAgent
description: Project assistant
---

{{> @duet-work.git/instructions/duet-core/duet-core.md}}
```

```json
{
  "version": 4,
  "agent": "ExampleAgent"
}
```

This needs `duet-work` among the project's `git_repos` or `reference_repos` (so `@duet-work.git` is cloned under `@DuetData/repos/duet-work.git`).

## Copies

`skills/duet-vizier/system-prompt.md` carries the body of `duet-core.md` whole, from "What Duet Is" to the end, and `system-prompts/duet-workflow.md` carries some of its paragraphs. Update them together with `duet-core.md`.
