---
description: Prompts a workspace can build on, duet-core first
---

# duet-core and its companions

Prompt texts for the author of a workspace's system prompt. Duet installs none of them by itself: a workspace gets one only when its manifest asks for it.

## Files

| File | What it gives a session |
|---|---|
| `duet-core.md` | How to work with Duet: the workspace tree, orientation, workspaces and tickets, the Duet tools, alpha paths, memory policy, scripts in synced folders, writing rules, and the ontology that maps the user's words (business, venture, area, desk) onto the platform |
| `pragmatic.md` | General rules of pragmatic engineering work |
| `safe.md` | One rule: stop and ask before an irreversible action |

## Using a file

As the whole prompt, name the file in the manifest. A file without a `name` in its frontmatter gives the prompt its own file name, here `duet-core`:

```json
"system_prompt": "@duet-work.git/instructions/duet-core/duet-core.md"
```

As a part of a prompt, in a workspace whose manifest declares an `agent`, include it with a Mustache partial:

```
{{> @duet-work.git/instructions/duet-core/duet-core.md}}
```

Both need this repository among the workspace's `git_repos` or `reference_repos`, as `duet-work`.

## Copies

`skills/duet-vizier/system-prompt.md` carries the body of `duet-core.md` whole, from "What Duet Is" to the end, and `system-prompts/duet-workflow.md` carries some of its paragraphs. Update them together with `duet-core.md`.
