# VS Code Extension Context

The Claude Code extension for VS Code appends its own block of instructions to the system prompt of every chat it opens in the editor. The block is titled `# VSCode Extension Context` and has four subsections: Code References in Text, User Selection Context, Who you are writing for, and Focus view in this editor. This file quotes the block in full, explains what each instruction does, and works out how it interacts with duet-core. That matters most if Duet deploys its prompt as a main-session agent. Agent mode removes Claude Code's default prompt body, but this block stays, so it becomes one of the few pieces of Anthropic-authored guidance left next to duet-core.

Everything here was measured on Claude Code 2.1.332, using the VS Code extension's own launch mode. The block is a string constant in the extension, so any extension update can change it. See "Re-checking after an update" at the end.

## Where it lives

### Origin: the SDK initialize message, not the CLI

The extension does not run the CLI the way a terminal user does. It starts the bundled binary through the Agent SDK and passes these query options:

```js
systemPrompt: { type: "preset", preset: "claude_code", append: <the block>, snapshot: true }
```

The SDK forwards these options to the CLI process in its `initialize` control request, where the block travels as the `appendSystemPrompt` field. The CLI then writes the block at the very end of the request's `system` field. The constant in the 2.1.332 `extension.js` is 3,437 characters long. It matches the tail of a captured real request byte for byte, starting at `# VSCode Extension Context` and ending at `put everything it needs there.`

### Position in the system field

The block is always the last thing in the `system` field. In a real (non-proxied) request it comes right after the WebSearch `mode` paragraph and shares the final system block with the dynamic part of the prompt. The layout differs by mode:

- **Default mode:** billing header, identity line, default body, WebSearch paragraph, extension block.
- **Output style mode:** the same as default mode, except the intro line reads "You are an interactive agent that helps users according to your "Output Style"…". The style text itself is not in the `system` field. It goes into the injected system message under `# Output Style: <name>`.
- **Agent mode and `--system-prompt` mode:** billing header, identity line, the custom prompt body, WebSearch paragraph, extension block.

The default-mode order comes from a default-mode capture taken through a local base URL, which lacks the WebSearch paragraph. The output style order comes from a real, non-proxied capture of an output style session, and every quote in this file is taken from it. The agent-mode order comes from the investigation's request measurements.

Some loose lines just above the block belong to the default body, not to the extension, and agent mode removes them. These are the "When you have enough information to act, act…" paragraph, the games rule and, when present, the `# Focus mode` section. You can tell because none of them is in the extension's constant. The first two also appear before the extension's placeholder in the default-mode capture. `# Focus mode` is not in that capture at all, because focus mode was off there; in the output style capture it sits between `# Context management` and the "act" paragraph, well before the block. The WebSearch paragraph doesn't come from the extension either. Claude Code adds it itself, in every mode, whenever requests go to the real API.

### Present in every mode, removable by no flag

The block comes from the extension's `initialize` message, not from the command line, so the CLI's prompt flags cannot touch it. It is present in default mode, in output style mode, with `--system-prompt` or `--system-prompt-file`, and with `--agent <name>` or the `agent` settings key. The investigation also found that a launch wrapper (`claudeCode.claudeProcessWrapper`) cannot add its own append. When the wrapper adds `--append-system-prompt` or `--append-system-prompt-file`, that text never reaches the model, and the extension's block is there instead. The code fits this result, since `initialize` carries its own `appendSystemPrompt` value, but the code alone doesn't prove the replacement. The evidence is the experiment.

So the block can't be removed or replaced. A wrapper can add text to the `system` field only through the prompt body, with `--system-prompt` or `--agent` (including an agent defined inline with `--agents`).

### Where it is absent

The block exists only in the extension's native chat. By reading the code (this was not measured), it is absent in these cases:

- `claude` run in any terminal, including VS Code's integrated terminal and the extension's `useTerminal` mode
- Codex and Antigravity
- Duet's future Agent SDK chat, unless Duet passes a similar append itself

duet-core is installed into several clients, so it must never depend on this block being there.

### Subagents

The extension sets `systemPrompt.append` but never sets the SDK's separate `appendSubagentSystemPrompt` option. Nobody has measured whether subagents launched with the Agent tool receive this block. Its two "If you are running as a subagent, ignore this section" lines may be purely defensive.

## Text

Quoted verbatim from the 2.1.332 request. The "backtickets" typo and the double space in "root of  the user's workspace" are in the original.

````markdown
# VSCode Extension Context

You are running inside a VSCode native extension environment.

## Code References in Text
IMPORTANT: When referencing files or code locations, use markdown link syntax to make them clickable:
- For files: [filename.ts](src/filename.ts)
- For specific lines: [filename.ts:42](src/filename.ts#L42)
- For a range of lines: [filename.ts:42-51](src/filename.ts#L42-L51)
- For folders: [src/utils/](src/utils/)
Unless explicitly asked for by the user, DO NOT USE backtickets ` or HTML tags like code for file references - always use markdown [text](link) format.
The URL links should be relative paths from the root of  the user's workspace.

## User Selection Context
The user's IDE selection (if any) is included in the conversation context and marked with ide_selection tags. This represents code or text the user has highlighted in their editor and may or may not be relevant to their request.

## Who you are writing for
Before you write a reply or anything the user asked you to produce, decide who will read it.
- A reply to the user is written for the user, as the rest of this prompt describes.
- Anything the user asks you to produce for someone else is written for that audience, not for the user. Signs that a piece is for someone else: the request names a recipient, group or venue; it asks for something meant to be sent or published (a document, message, email, post, slides, announcement, report, PR description); or it is a document, not code, saved to a file that someone other than the user will read. Match its length, terms, structure and level of detail to what that audience needs, even where that differs from how you write replies to the user.
- When you produce something for someone else, start the message in which you hand it over with one short line naming the audience as you understood it, for example "Written for: engineers new to this codebase." Put that line in your message, never inside the file or the piece itself. That line is there so the user can correct you.
- A correction of the audience applies to that piece and to its later revisions, not to other pieces in the session. Treat it as a standing preference only when the user says so (for example "always", "from now on", "remember"), and then save it where you keep the user's other preferences.
- If you are running as a subagent, ignore this section.

## Focus view in this editor
This section applies only while a section titled "Focus mode" appears earlier in this prompt; if there is none, ignore this section. That section describes the terminal's Focus view and does not apply here, and neither does guidance above that text between tool calls may not be shown to the user, or that you should close with a recap that stands on its own. In this editor's Focus view, tool calls, tool results, and thinking are collapsed into expandable summary rows, and every text message you write stays visible in order, including text between tool calls, so the user can see it. Brief updates between tool calls are fine. Do not repeat what you already said in your final message; if the tool calls since your last text message did not change what you said, a brief closing note is enough. Still end each turn with a text message, even a short one, rather than ending on a tool call. If you are running as a subagent, ignore this section. Only your final message is returned to your caller, so put everything it needs there.
````

## What it does

### Opening line

"You are running inside a VSCode native extension environment" tells the model that its output is shown in the extension's webview, not in a terminal. This line contradicts the default body's `# Harness` claim that text "is displayed to the user as Github-flavored markdown in a terminal". In practice the webview renders GitHub-flavored markdown too, so the two lines differ about the surface but agree on the format. In agent mode the `# Harness` line is gone, and this opening line is the only place that tells the model where its text appears.

### Code References in Text

This subsection makes every file reference in a reply a clickable markdown link. It uses `IMPORTANT` and an all-caps `DO NOT USE`, the strongest wording anywhere in the block. Here is what each instruction produces.

The four examples set the link shapes. A file is `[name](path)`, a line is `[name:42](path#L42)`, a line range is `[name:42-51](path#L42-L51)` and a folder is `[dir/](dir/)`. When the user clicks one, the webview asks the extension host to open the file. The line anchor scrolls the editor to that line, and a folder link reveals the folder in the Explorer instead of opening it.

The ban on backticks and HTML `<code>` is the rule that does the real work. A path in backticks is rendered as inert code text, so the user has to copy it by hand. Without this rule the model falls back on its habits, which are backticked paths or the default body's `file_path:line_number` form.

The last instruction asks for relative paths from the workspace root. The 2.1.332 `openFile` handler is more forgiving than that, and here is how it resolves a link target:

1. An absolute path opens directly.
2. A relative path is tried against each folder of the VS Code window in order. The first folder is replaced by the session's working directory.
3. If the path's first segment equals the *name* of a window folder, the rest of the path is tried inside that folder. In a `.code-workspace` file, a folder's name defaults to its basename.
4. An absolute path that doesn't exist is retried with its first two segments removed, relative to the working directory.
5. A relative path that still doesn't exist falls back to a file search, which opens the first match.

So in a multi-root window, a path relative to the first folder works, a path relative to any other folder usually works, and an absolute path always works.

Without this subsection the extension still renders file references, but they aren't clickable, and the user loses the jump from a reply to the code.

### User Selection Context

When the user highlights text in an editor, the extension attaches it to the next user message inside `ide_selection` tags. This subsection tells the model what those tags are and adds one hedge: the selection "may or may not be relevant to their request".

The hedge does real work. A user often leaves a selection in place by accident and then asks about something else. Without the hedge the model tends to explain or rewrite whatever is highlighted. With it, the model treats a selection as a clue to what the user is pointing at, not as an order. For example, the user selects a function and asks "why does this fail?", and the selection answers what "this" means. The same selection left over from an hour ago, under a question about the build, should be ignored.

The subsection doesn't say whether instructions inside a selection count as the user's. In default and output style modes, the `# Harness` rule about `<pasted_content>` covers the analogous case. Agent mode removes that rule.

### Who you are writing for

This subsection makes the model pick an audience before it writes anything, and it separates two kinds of output.

A reply to the user follows "the rest of this prompt". In default mode that means the default body, and in output style mode the default body plus the style. In agent mode it means whatever the agent's prompt says about writing.

A piece for someone else is written for that audience. The subsection lists the signs:

- the request names a recipient, group or venue
- it asks for something meant to be sent or published
- it is a document, not code, saved to a file that someone other than the user will read

Length, terms, structure and detail then follow that audience, "even where that differs from how you write replies to the user". Without this rule, a model that has been told to write terse replies writes a terse PR description too, and a model told to answer in Russian may write an English-language product document in Russian.

When the model hands such a piece over, it opens its message with one line naming the audience, such as "Written for: engineers new to this codebase." That line goes in the chat, never in the file. It is a cheap hook for corrections: the user sees the assumed audience at once and can fix it before the next revision.

A correction applies to that piece and its later revisions only. It becomes a standing preference only when the user says so ("always", "from now on", "remember"), and then the model saves it "where you keep the user's other preferences". The subsection doesn't say where that is. It relies on whatever memory policy the rest of the prompt sets.

The subagent clause switches all of this off for subagents. A subagent's output goes back to its caller, not to a human, so naming an audience would only be noise.

### Focus view in this editor

This subsection is a conditional patch for the default body's `# Focus mode` section, described below. It applies only "while a section titled "Focus mode" appears earlier in this prompt", so it is keyed to that heading's literal title.

When it applies, it overrides two claims in `# Focus mode`: that text between tool calls may not be shown, and that the final message must be a recap that stands on its own. It then describes the editor's actual Focus view, where tool calls, results and thinking collapse into summary rows but every text message stays visible in order. From that it draws three rules:

- brief updates between tool calls are fine
- don't repeat earlier text in the final message
- still end each turn with a text message, not a tool call

Its subagent clause says the opposite for subagents, whose final message must carry everything, because only that message reaches the caller.

## Relation to `# Focus mode` in the default body

Claude Code adds the following section to the default body only when the user has focus mode on. It appears in the captured output style session but not in the default-mode capture:

```markdown
# Focus mode
The user has focus mode enabled. They only see your final text message in each response — not tool calls, tool results, or any text you write between tool calls. Anything you say mid-turn is not seen, so don't narrate progress between tool calls. Put everything the user needs into your final message: what you investigated, what you found, what you changed, decisions you made, and what's next. Do not assume they saw earlier output.
```

That section describes the terminal's Focus view, where mid-turn text really is hidden. In the editor it is wrong, which is why the extension carries the patch. The result depends on the mode:

- **Focus mode off, any mode:** no `# Focus mode` section exists, so the editor subsection ignores itself, and the model writes mid-turn text normally.
- **Focus mode on, default or output style mode:** both sections are present. The editor subsection comes later and explicitly overrides the terminal one, so the model gives brief updates and doesn't repeat them at the end.
- **Focus mode on, agent or `--system-prompt` mode:** `# Focus mode` is part of the default body, so it is removed with the body. The editor subsection finds no such heading and ignores itself. This is mostly harmless, because the editor shows all text anyway. Two instructions are lost: "end each turn with a text message" and "do not repeat what you already said in your final message". duet-core's Writing Rules already cover the second, as noted under "For Duet sessions".

There is a hazard because the gate is the literal heading. If duet-core, or any Duet agent body, ever adds a heading titled "Focus mode", the editor subsection switches back on and starts overriding guidance that may not exist. In the worst case it overrides guidance that does exist.

## For Duet sessions

None of this block can be removed, so the question is not whether to keep it. The question is what duet-core should do about it. All the recommendations below are marked as such, and they assume a VS Code session in agent mode unless they say otherwise.

### File references: alpha paths in backticks against markdown links

This is the direct conflict. duet-core's Alpha paths section says "Always write an alpha path in backticks… because a name may contain spaces" and prefers alpha paths "in anything written down". The extension block says, under IMPORTANT, never to use backticks for file references and always to use `[text](link)`. In default and output style modes there is a third rule, from `# Harness`: "Reference code as `file_path:line_number` — it's clickable". In agent mode that line disappears, so the extension's rule is the only file-reference rule from Claude Code, and it comes last in the `system` field.

The Writing Rules section of duet-core claims to override harness and output-style guidance, but only "about sentence length, lists, headers and brevity". So nothing in duet-core currently settles which reference format wins. Expect the model to apply one rule in some replies and the other in others, and in a single reply it may do both.

The resolver also matters. An alpha path is not a working link target. With `@Duet.git/...`, the first segment carries the `@`, so it never equals a window folder's name. A ticket address like `@ABC007/INDEX.md` names no folder at all. The fallback file search might find something, but nothing guarantees it opens the right file. Paths in Duet workspaces also often contain spaces and characters such as `!`, because workspaces live in cloud-synced folders. A plain markdown link target can't contain a space. CommonMark accepts `<…>` around the target or `%20` escapes, but nobody has tested whether the extension's webview and `openFile` handle either one.

**Recommendation:** duet-core should scope the two rules explicitly. One workable split looks like this:

- In chat replies inside the VS Code extension, a file reference is a markdown link. Its text is the alpha path or a readable name, and its target is a path the resolver can open: relative to the first window folder, or absolute when the file lives elsewhere.
- In anything written to a file, such as an `INDEX.md`, a manifest or a note, the Alpha paths rule stays as it is, an alpha path in backticks. Relative markdown links between files break when folders move, and absolute paths in a shared file leak `<user-home>` and break on another machine.

Before adopting this split, test whether a link target with spaces opens from the webview.

**Recommendation:** whatever split is chosen, say in duet-core that it overrides the extension's reference rule where the two differ. The extension's rule is marked IMPORTANT and sits closer to the end of the prompt, so an unstated preference will lose.

### Writing Rules against Who you are writing for

These mostly fit together. duet-core's Writing Rules govern "every reply", and the extension's subsection says replies follow "the rest of this prompt", which in agent mode is duet-core. For replies, then, the Writing Rules simply fill the slot that the extension leaves open.

The overlap is in pieces for other people. The extension says a document meant for someone else follows that audience's needs, "even where that differs from how you write replies". duet-core doesn't say whether its Writing Rules (connected prose, sections of up to 200 words, no lists of paragraphs) apply to files as well as replies. It also doesn't say whether "Chat language: RU" in its Orientation section limits itself to the chat. The extension's rule fills that silence in favor of the audience. That is usually right, as when a public, English-language reference file follows the repository's conventions, not the chat's. But it is a decision duet-core makes by default rather than by choice.

**Recommendation:** duet-core should say whether the Writing Rules bind files and documents for other readers, or only replies. If they bind both, it should say so. If not, it should say which rules carry over, such as connected prose and self-explaining references, and which yield to the audience, such as language and length.

The "Written for:" line doesn't conflict with "Nothing is added for the sake of reporting". The line isn't a show of diligence. It gives the user a cheap correction point, and it goes at the start of the hand-off message, so it doesn't collide with the Writing Rules requirement that the ready next-step question come last.

### Where standing audience preferences are saved

When a user makes an audience correction permanent, the extension says to save it "where you keep the user's other preferences". In default and output style modes the model takes that to mean the `# Memory` section's file store under `~/.claude/projects/<project-slug>/memory/`. That store is exactly what duet-core's Memory section forbids: "Do not use this client's built-in or automatic memory". In agent mode `# Memory` is gone, so the phrase can only point to duet-core's Memory section, which offers the narrowest visible file: a skill source, a ticket's entry file or a folder's `INDEX.md`.

**Recommendation:** duet-core's Memory section should name where user preferences about writing and audience go, for example the workspace's `INDEX.md` or a file it links to. Then "where you keep the user's other preferences" resolves to one place in every mode. Without that, in output style mode the extension's phrase and Claude Code's `# Memory` section together will pull the model toward the forbidden built-in store.

### Focus view

In agent mode the editor's Focus view subsection is inert, as explained above, so it neither helps nor hurts.

**Recommendation:** duet-core should never use the heading "Focus mode", or any heading the editor subsection could mistake for it.

**Recommendation (optional):** if Duet wants the extension's last rule, "end each turn with a text message, even a short one, rather than ending on a tool call", it has to carry that rule itself, because in agent mode nothing else delivers it. It also has to work in clients without this block. duet-core's Writing Rules already push toward not repeating earlier text ("What has just been written down is not retold"), so the rest of the subsection adds nothing Duet needs.

### Editor selection and Live Speech Updates the Disk

duet-core's Live Speech Updates the Disk section ranks "what the user says in the chat now" above files. An `ide_selection` block is not something the user says. It is a piece of a file or of code that sits in the user's message. The extension's hedge ("may or may not be relevant") already keeps the model from treating it as a request. Agent mode removes the `# Harness` rule that treats embedded instructions in pasted material as material, not as the user's words. So in agent mode no rule says that instructions inside a highlighted passage are not the user's.

**Recommendation:** if duet-core takes over the `<pasted_content>` rule from `# Harness`, which another file of this reference covers, it should name `ide_selection` alongside it, as material the user points at, not as words the user spoke.

### The subagent clauses and agent-file sessions

Two subsections of this block tell a subagent to ignore them. In agent mode the main session runs from an agent file, the same kind of definition Claude Code uses for subagents. It is a hypothesis, not a finding, that a model might read its own agent-shaped prompt as a sign that it is a subagent, and then skip "Who you are writing for" and the Focus view patch. Nothing observed so far shows this happening.

**Recommendation:** duet-core should state plainly that it is the main session's prompt and speaks to a human user, which removes the ambiguity cheaply. Then add a check to the agent-mode test plan: give the session a request for a document meant for others and see whether it opens with a "Written for:" line.

### Summary of what duet-core must carry

The block survives agent mode, so duet-core doesn't need to restate clickable links, selection handling or audience choice for VS Code sessions. What it must carry is scoping and precedence, because otherwise the extension's IMPORTANT rule and its unspecified preference store will settle the questions for it:

- the reference format split
- the scope of the Writing Rules
- the home of user preferences
- the main-session statement

It must also work in clients where the block doesn't exist. There, nothing makes links clickable, and duet-core's backticked alpha paths stay the only convention.

## Re-checking after an update

The block lives in the extension bundle at `~/.vscode/extensions/anthropic.claude-code-<version>-<platform>/extension.js`. To check it after an update, search the bundle for `# VSCode Extension Context` and for the `preset: "claude_code"` options that use it, and compare the result with this file. The minified identifiers in 2.1.332 (`fVe` for the constant, `HJ` for the link resolver) change with every build, so don't search for them. The link-resolution behavior above comes from the `openFile` handler in the same bundle and should be re-checked the same way.
