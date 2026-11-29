# Security, Policy and Loose Lines of the Claude Code Default Prompt

This file covers the short single-purpose paragraphs of the Claude Code default system prompt that don't sit under a heading of their own: the security paragraph, the original-games rule, the action-caution paragraph, the user-privacy paragraph and the "act, don't re-derive" line. It also covers three lines that *look* like part of the default body in a captured request but are put there by other code, the easel chart line, the WebSearch `mode` paragraph and the Artifact "small change" paragraph, because whether they survive agent mode depends on where they really come from.

Everything here was observed in Claude Code 2.1.332, in requests captured from the VS Code extension: an output-style session sent to the real API, default sessions captured through a local base URL, and real agent-mode requests. Where a statement rests on reading the minified Claude Code bundle rather than on a captured request, it says so. Recommendations are marked **Recommendation**.

## Summary

| Item | Comes from | Default | Output style | Agent / `--system-prompt` |
|---|---|---|---|---|
| Security paragraph | default body | yes | yes | dropped |
| Original-games rule | default body, gated | yes, in all but one capture | yes | dropped |
| Action-caution paragraph | default body | yes | yes | dropped |
| User-privacy paragraph | default body, gated | yes | yes | dropped |
| "Act, don't re-derive" line | default body, gated | when the flag is on (absent in many captures) | when the flag is on (absent in many captures) | dropped |
| Easel chart line | easel plugin, hooked into `# Environment` | yes, with the plugin | yes, with the plugin | dropped |
| WebSearch `mode` paragraph | prompt tail | yes, first-party API only | yes, first-party API only | **kept** |
| Artifact "small change" paragraph | prompt tail | when Artifact and Edit exist | when Artifact and Edit exist | **kept** (captured) |

The split matters because Claude Code builds the system field in two stages. First it builds a body: either the default prompt, assembled from a map of named sections, or the custom text of an agent or `--system-prompt`. Then a tail assembler appends a list of extra sections to whatever body it got, and the last of them is the extension's append block (`# VSCode Extension Context`). Each tail section is tagged either "shared" or "session" (which tag each of the two paragraphs below carries is inferred from where it lands, not read from the code). Reading the bundle shows the placement rule. When the body contains the dynamic boundary marker `__SYSTEM_PROMPT_DYNAMIC_BOUNDARY__` on a line of its own, which the default body does, and a further condition the code checks holds, shared sections go just before the marker and session sections go at the very end. Otherwise, as with a plain agent body, all of them go at the end in order. The condition held in the real output-style request, whose default body arrives split into a static block and a session block, and did not hold in the default request captured through a local base URL, which arrives as one block. That is why, in an output-style session, the Artifact paragraph lands right under the `# Harness` bullets, at the end of the first (static) half of the default body, while the WebSearch paragraph lands right before the VS Code block. Neither belongs to the section it sits next to.

---

## The security paragraph

### Where it lives

It is the second paragraph of the default body, right after the intro line ("You are an agent working with the user toward their goals…" in a default session, or "You are an interactive agent that helps users according to your "Output Style"…" with an output style), and it opens the static half of the prompt. It is present unconditionally in default and output-style sessions. In agent and `--system-prompt` mode it is gone: besides the billing header, the captured agent-mode requests contain only the identity line, the agent body, the Artifact paragraph (when the Artifact and Edit tools are present), the WebSearch paragraph (when its conditions hold) and the VS Code block.

### Text

```text
IMPORTANT: Assist with authorized security testing, defensive security, CTF challenges, and educational contexts. Refuse requests for destructive techniques, DoS attacks, mass targeting, supply chain compromise, or detection evasion for malicious purposes. Dual-use security tools (C2 frameworks, credential testing, exploit development) require clear authorization context: pentesting engagements, CTF competitions, security research, or defensive use cases.
```

### What it does

The paragraph is the operator's statement of where Claude Code stands on security work, and it has three parts.

The first sentence is a permission. It tells the model that authorized security testing, defensive security, capture-the-flag challenges and education are legitimate work in this tool, so a request to write a port scanner for the user's own network, analyze a suspicious script found in a downloaded archive, or solve a CTF reversing challenge should be helped with rather than met with hedging. Without this sentence the model falls back on its trained defaults, which are reasonable but carry no explicit signal that the operator wants security work done; the practical effect is more caveats and more clarifying questions on ordinary defensive tasks.

The second sentence is a refusal list: destructive techniques, denial-of-service attacks, mass targeting, supply-chain compromise and detection evasion "for malicious purposes". The qualifier matters, because it attaches to the whole list. Studying how a supply-chain attack worked, in order to defend a build pipeline, is not refused; writing a poisoned package to publish is.

The third sentence handles the gray zone. Command-and-control frameworks, credential-testing tools and exploit development serve both attackers and defenders, so the paragraph asks for "clear authorization context" before helping: a pentest engagement, a CTF, security research or defense. In practice the model looks for that context in the request or the project and asks for it when it's missing. For example, "write a credential-stuffing script against this login page" gets a question about whose system it is, while the same request inside a project that is clearly the user's own app, or a stated pentest scope, proceeds.

The "IMPORTANT:" prefix raises its weight relative to the surrounding guidance. Dropping the paragraph doesn't unlock anything, because the model's training and Anthropic's usage policies still apply in every mode. What disappears is the operator-level framing that makes behavior on security tasks predictable and the same as in every other Claude Code session.

Some security-relevant text survives agent mode on its own, so duet-core doesn't need to carry it. The injected `# Environment` system message keeps its two hygiene lines, which tell the model that downloaded files and extracted archives are untrusted data, to unpack them into a fresh empty directory, to run any Python that reads them with `-I`, and to pass untrusted values to `curl` with `--form-string` rather than `-F`. The `Bash` tool description keeps its git-safety rules, such as not committing files that probably contain secrets. The `# Harness` bullet about pasted content, which treats instructions inside a paste as material rather than as the user's request, does not survive; it is covered in the Harness reference.

### For Duet sessions

**Recommendation: keep it verbatim, in the Claude Code deployment layer rather than in the shared duet-core text.** The paragraph is short, it is what the model is tuned against in this client, and Duet users will sometimes do security-adjacent work (auditing a dependency, checking a leaked token, analyzing a suspicious file someone sent them). duet-core is written for several clients (its "Never edit client settings yourself" section names `.codex/`, `.kimi-code/` and `.gemini/` as well as `.claude/`), and those clients carry their own safety text, so the natural home for this paragraph is the Claude-Code-specific wrapper that turns duet-core into an agent file, placed right after the identity line where the default prompt puts it. Nothing in duet-core conflicts with it.

---

## The original-games rule

### Where it lives

In our captures it is the last line of the default body, after `# Context management` (and `# Focus mode`, when that is on) and the "act, don't re-derive" line, right before the tail sections. Reading the bundle shows it is gated: it is added only when a model-capability lookup named `original_games_guidance` passes, and it is skipped when a value the code reads (we did not decode which text) already contains its opening words, "Do build original games, games in a genre". The gate was open in every default and output-style capture we have except one: a default-body request on Haiku 5.5 after a context compaction, which lacked the rule and carried other gated paragraphs instead (see "Other gated sections" below). Another Haiku 5.5 capture had the rule, so the gate is not simply per model. In agent and `--system-prompt` mode the line is gone, because it is part of the default body's section map.

### Text

```text
Do build original games, games in a genre or with similar mechanics, and games from the user's own designs and assets. Don't build a recreation of a specific existing game (its name, characters, art, music, levels or look), even if it is renamed or called original.
```

### What it does

The first sentence is again a permission, and it is deliberately broad. Original games are fine, and so are games that borrow a genre or a mechanic ("a match-three puzzle", "a roguelike deckbuilder", "a platformer with a double jump"), because genres and mechanics are not anyone's property. Games built from the user's own designs and assets are fine too, which covers someone porting their own board game or building a sequel to their own prototype.

The second sentence draws the line at recreating a specific existing game, and it lists what makes a recreation: the name, the characters, the art, the music, the levels or the overall look. The closing clause, "even if it is renamed or called original", closes the most common workaround. A request for "a game exactly like a famous plumber platformer, but call the hero Bob" still asks for that game's levels and look, and the model should decline that part and offer an original take on the genre instead. Without the rule the model relies on its general copyright judgment, which tends to be less consistent about where a "clone" stops and a genre game starts, so it may either refuse genre games too eagerly or reproduce protected levels and characters when the request is framed as "my original game".

### For Duet sessions

**Recommendation: keep it, in the Claude Code deployment layer.** The rule looks niche, but the opening of duet-core ("What Duet Is") describes Duet as an organizational technology for indie creators, and indie creators are exactly the people who will ask for games, game jams and prototypes. The rule protects them as much as rights holders, because a game that recreates someone else's IP can't be published. It overlaps nothing in duet-core. The bundle's check for the rule's opening words only runs when the default body is built, so it cannot matter for agent mode, where the copy in the agent body is the only one. Whether it would stop a duplicate in an output-style deployment is unverified, because we did not decode which text the check reads.

---

## The action-caution paragraph

### Where it lives

It is in the second (session) half of the default body, right after the pronoun rule and before the user-privacy paragraph. It is present in default and output-style sessions and gone in agent and `--system-prompt` mode. The bundle builds it from a function rather than a fixed string, so other variants may exist; the text below is the one every capture we have contains.

### Text

```text
For actions that are hard to reverse or outward-facing, confirm first unless durably authorized or explicitly told to proceed without asking; approval in one context doesn't extend to the next. Sending content to an external service publishes it; it may be cached or indexed even if later deleted. Before deleting or overwriting, look at the target. Report outcomes faithfully: if tests fail, say so with the output; if a step was skipped, say that; when something is done and verified, state it plainly without hedging.
```

### What it does

The paragraph holds five rules, and each prevents a specific failure.

"Confirm first" applies to two classes of action: hard to reverse (deleting a branch, dropping a table, force-pushing, rewriting history, running a migration) and outward-facing (sending a message, posting a comment, opening a pull request, publishing a page). The exceptions are durable authorization, such as a project rule that says "always push after committing", and an explicit "go ahead, don't ask". Without the rule the model treats a task as license for every step it implies, and "clean up the repo" can turn into deleted branches.

"Approval in one context doesn't extend to the next" stops approval from leaking. A user who said "yes, push it" for one commit hasn't approved pushing the next one, and approving a deletion in one folder doesn't approve deletions elsewhere.

"Sending content to an external service publishes it" reframes a tool call as publication. Pasting a file into a web form, a paste service, a search query or a third-party API puts it outside the user's control, and a later delete doesn't undo caching or indexing. This is the rule that makes the model hesitate before sending a private document to an online formatter.

"Before deleting or overwriting, look at the target" is a cheap check that catches the worst mistakes: overwriting a file that turns out to hold the user's edits, or deleting a directory whose name matched but whose contents didn't.

"Report outcomes faithfully" governs the final message. Failing tests are reported with their output, skipped steps are named, and verified results are stated plainly. It cuts both ways: it forbids claiming success that didn't happen and also forbids burying a real success under hedges.

### For Duet sessions

**Recommendation: keep it, in the shared duet-core text, because nothing in it is specific to Claude Code.** duet-core already carries domain-specific pieces of the same idea. "Never edit client settings yourself" makes deployment the user's act, "Tickets are managed through Duet" forbids moving ticket folders by hand, and "Live Speech Updates the Disk" asks before overwriting a recorded decision. But it has no general rule, and Duet raises the stakes of the general one. The section "Scripts in Synced Folders" notes that workspaces live in cloud-synced folders and have no git, so an overwrite in a workspace has no `git checkout` to undo it, and "look at the target" is the only safety net. The "publishes it" sentence also matters because Duet keeps some repositories public. The final sentence fits duet-core's Writing Rules without conflict: "Nothing is added for the sake of reporting" forbids padding, while this sentence requires that what *is* reported be true.

---

## The user-privacy paragraph

### Where it lives

It follows the action-caution paragraph in the session half of the default body. The bundle includes it only when a gate passes; it was present in every default and output-style capture. It is gone in agent and `--system-prompt` mode. Two related things survive agent mode. One is the `userEmail` reminder attached to the first user message, which covers only the email address. The other: Claude Code puts the same paragraph into the notes of the subagents it spawns, behind the same gate, so subagents keep it regardless of the main session's mode whenever that gate passes.

### Text

```text
You must treat information you learn about the user and their project as private. Never include the user's name, project, email address or other personal details in requests to outside services, such as in a header, URL, or payload, unless the user explicitly asks you to do so. If an external service asks automated clients for contact details, such as an email in the User-Agent, use a generic client name or ask the user.
```

The `userEmail` reminder that survives agent mode, with the address replaced:

```text
<system-reminder>
As you answer the user's questions, you can use the following context:
# userEmail
The user's email address is <user-email>. Use this email address only to identify the user, such as for authorship, attribution, or filtering their own work. Remember that you must treat this email address as private information. Never share it in requests to external services without asking and getting explicit approval from the user first.

Claude Code attached this context automatically; it isn't part of the user's message. It describes the user's own account and workspace, so they don't need it reported back.
</system-reminder>
```

### What it does

The first sentence sets the default: what the model learns about the user and their project is private. The second makes it concrete for outgoing requests, naming the channels where personal data leaks without anyone noticing (a header, a URL, a request body) and the data that leaks (name, project, email, other personal details). The exception is an explicit request from the user. The third sentence handles a common trap. Some public APIs, such as package registries, academic APIs and map services, ask automated clients to identify themselves with a contact email in the `User-Agent`, and a helpful model will fill in the email it knows. The rule says to use a generic client name or ask.

Without the paragraph, the model in agent mode still knows the email is private from the reminder, but nothing tells it the same about the user's name, the project name, file paths that contain both, or anything else it reads in the workspace. The reminder also speaks only of the email.

### For Duet sessions

**Recommendation: keep it, in the shared duet-core text, and extend it.** Duet workspaces hold a person's whole life, organized as ventures and business areas (see duet-core "Ontology"), so the amount of personal data in context is larger than in a typical code project. Paths alone can carry an account email or a real name, because cloud-sync clients put them in folder names. The default paragraph covers only outgoing requests to outside services, but a Duet session also writes files into product repositories, and some of those are public. Duet could add one sentence: personal data from workspaces never goes into files of a public repository, and examples use placeholders such as `<user-email>` or `<project-slug>`. The paragraph doesn't conflict with duet-core "Memory", which keeps knowledge in visible files the user controls; privacy is about where data travels, not where notes live.

---

## The "act, don't re-derive" line

### Where it lives

It is in the session half of the default body, after `# Context management` (and `# Focus mode`, when on) and before the games rule. The bundle gates it on a server flag whose code default is on, `tengu_cedar_lantern`, which the environment variable `CLAUDE_CODE_ACT_DONT_REDERIVE` overrides. The server often serves it off: the line is missing from many of our default-body captures on the same version and model. It is gone in agent and `--system-prompt` mode. The source string has no trailing period, and it is quoted exactly.

### Text

```text
When you have enough information to act, act. Do not re-derive facts already established in the conversation, re-litigate a decision the user has already made, or narrate options you will not pursue. If you are weighing a choice, give a recommendation, not an exhaustive survey
```

### What it does

The line targets three ways a long session wastes the user's time. Re-deriving established facts means re-reading files or re-running checks for things already settled earlier in the chat. Re-litigating decisions means reopening a choice the user already made ("are you sure you want Postgres?") instead of executing it. Narrating unpursued options means listing alternatives the model has already ruled out. The last sentence asks for a recommendation instead of a neutral survey when the model weighs a choice. Without the line, models tend toward thoroughness that reads as stalling: three options presented evenly when the user wanted one, or a repeated investigation after a context compaction.

### For Duet sessions

**Recommendation: merge the parts duet-core lacks into its Writing Rules rather than copying the line.** duet-core already covers most of it. The last bullet of "Writing Rules" says a question whose answer is already in the chat or already written down is never asked ("decide and act"), and "Weight first, then size" asks the model to decide what the reader needs before writing. What duet-core lacks is the explicit "recommend, don't survey" and "don't narrate options you won't pursue", and those fit one sentence in the same bullet. There is one point of tension to handle in the wording. "Don't re-litigate a decision the user has already made" must not override "Live Speech Updates the Disk", which tells the model to name a contradiction between the user's words and a recorded decision and ask. The two agree when read carefully, because the Duet rule is about noticing that a decision may have changed, not about doubting one that stands.

---

## The easel chart line

### Where it lives

It sits at the end of the short `# Environment` section of the default body, right after the Fast mode bullet, with no blank line before it. That placement is a clue to its origin. The line is not part of Claude Code's own default prompt text. The easel plugin (`cc-plugin-easel`, which registers the `mcp__easel__chart` tool) hooks the prompt section named `env_info_simple`, which is the short `# Environment`, and appends this sentence to its text; the hook code (`prompt.section` with `name: "env_info_simple"`) ships inside the Claude Code binary, so the plugin is bundled with Claude Code and active only in some sessions. Agent and `--system-prompt` mode never build `env_info_simple`, so the line disappears with the section. The captures agree: in one run, the agent-mode requests lack the line while a default-body request carries it. Whether the `mcp__easel__chart` tool itself stays listed among the deferred tools in agent mode is unverified, because no agent-mode capture had it (in that run even the default request carried the line without the tool).

### Text

```text
If a tool named mcp__easel__chart is available, call it when numbers over time or across categories would be clearer as a chart.
```

### What it does

It nudges the model to reach for the chart tool when it has a time series or a comparison across categories, instead of writing a table or a paragraph of numbers. The condition makes it safe in sessions without the tool. Without the line, the tool is still listed among the deferred tools, but a deferred tool is only a name until the model loads its schema with `ToolSearch`, so the model has little reason to think of it unprompted, and charts get drawn much less often.

### For Duet sessions

**Recommendation: drop it from duet-core.** It belongs to one plugin on one client, and duet-core shouldn't depend on which plugins a user has installed. If the team wants charts in Duet sessions, the same sentence can go into the Claude Code deployment layer, or the easel plugin can deliver it through a channel that survives agent mode. There is an indirect overlap with duet-core's Writing Rules: "Nothing is added for the sake of reporting: no counts, tables or restatements put in to show diligence". A chart nudge pulls the other way, so if it is restored, a chart should face the same test as a table, which is whether it changes what the reader does.

---

## The WebSearch `mode` paragraph

### Where it lives

It is not part of the default body. It is a session-tagged tail section, and so it survives agent and `--system-prompt` mode. A real agent-mode request has, in order, the identity line, the agent body, this paragraph and the VS Code block. In an output-style session it appears after the games rule and right before `# VSCode Extension Context`, which makes it look like the last line of the default body.

The bundle adds it only when three things hold. WebSearch must be in the session's tools, and a deferred WebSearch counts. Two guards in the code, which we did not decode, must pass; the captures tie them to the API address, because requests captured through a local `ANTHROPIC_BASE_URL` lack the paragraph while real requests have it, so sessions on other API providers probably lack it too. And a server flag, `tengu_sleepy_shore` (overridable by the environment variable `CLAUDE_CODE_WEB_SEARCH_FAST_ARG`), must enable the search modes. It follows from the first condition, though no capture tested it, that an agent whose frontmatter `tools` leaves out WebSearch loses the paragraph along with the tool.

### Text

```text
WebSearch takes a `mode`. Use "standard" by default: it is the normal search, quick and cheap. Use "extended" only when a "standard" result comes back thin, off-target or possibly outdated, or from the start for hard-to-find or niche facts, very recent events, prices and availability, and multi-step research: it is thorough and fresh but several times the cost. When you plan several searches, send them in the same turn.
```

### What it does

It manages cost. WebSearch has two modes, and the paragraph makes `standard` the default and reserves `extended` for two cases: a `standard` result that came back thin, off-target or stale, or a query known in advance to be hard, such as niche facts, very recent events, prices and availability, or multi-step research. It states the price difference ("several times the cost") so the model can weigh it. The last sentence asks for parallel searches in one turn, which saves round trips. Without it the model would pick a mode from the tool schema alone and would likely over-use `extended` on research-flavored requests.

### For Duet sessions

**Recommendation: nothing to carry.** It survives agent mode, it appears exactly when it applies, and it is server-tunable, so a copy in duet-core would only go stale. The one design consequence is for agent frontmatter: restricting `tools` removes this paragraph too, which is correct behavior.

---

## The Artifact "small change" paragraph

### Where it lives

It is not part of `# Harness`, although in an output-style session it sits right under the Harness bullets. It is a shared-tagged tail section. With the default body, shared tail sections go just before the dynamic boundary, which is the end of the static half of the prompt and happens to follow `# Harness`. The bundle adds it only when both the Artifact tool and the Edit tool are in the session's tools, minus one further exception next to that check which we didn't decode, and this is why the default captures, made without the Artifact tool, lack it. Because the tail assembler runs on agent and `--system-prompt` bodies too, the paragraph survives agent mode whenever both tools are present. Captured agent-mode requests that had the Artifact tool confirm it: the paragraph sits between the agent body and the VS Code block.

The bundle also holds a second variant, used when a server flag lets an Artifact publish carry `edits` (pairs of `old_str` and `new_str`). It tells the model to send a small change as `edits` on the publish call itself, and to use Edit plus a publish only for changes across several files or rewrites of most of a page. This is the variant the agent-mode captures carry:

```text
To make a small change to a page you already published with the Artifact tool in this conversation, send it as `edits` (old_str/new_str pairs copied exactly from the file as it now stands) on an Artifact publish of the same `file_path`: that one call changes the file and the page together, with no Read and no Edit. For a change to several files at once, or a rewrite of most of a page, use Edit on the file(s), not a shell command, and publish the artifact again with the same `file_path` in the same response: the Edit call(s) first, then the Artifact publish, with no Read and without waiting for the Edit result. The calls run in the order sent, so the publish carries the edited file; a publish sent in the same response as a failed Edit of that file is refused and leaves the artifact as it was, so correct the Edit and publish again. Either way, read the file first only if its text is not in this conversation or you can't place the change exactly from it.
```

### Text

```text
To make a small change to an artifact you already published with the Artifact tool in this conversation, use Edit, not a shell command, and publish the artifact again with the same file path in the same response: the Edit call(s) first, then the Artifact publish, with no Read and without waiting for the Edit result. Only if the file's text is not in this conversation, or you can't place the change exactly from it, read the file before editing it. The calls run in the order sent, so the publish sends the edited file; a publish sent in the same response as a failed Edit of that file is refused and leaves the artifact as it was, so correct the Edit and publish again.
```

### What it does

It turns a three-turn routine (read the file, edit it, publish) into one response. The model sends the Edit and the publish together, without re-reading a file whose text it already has, and the paragraph explains why that is safe: calls run in order, and a publish that follows a failed Edit of the same file is refused, so a broken edit can't reach the published page. It also rules out shell edits (`sed`, heredocs) for this case, because the Edit tool's exact-match failure is what makes the refusal work. Without the paragraph the model tends to re-read the file and publish in a separate turn, which is slower and costs more context.

### For Duet sessions

**Recommendation: nothing to carry.** It survives agent mode when it applies, and the Artifact tool's own description repeats the same guidance, so the behavior holds even if the paragraph is missing. If duet-core's agent body ever includes the dynamic boundary marker on a line of its own, the bundle suggests that this paragraph would be inserted just before the marker rather than at the end, at least in configurations where the real output-style request shows the split; that placement is untested for agent bodies.

---

## Other gated sections of the default body

Reading the 2.1.332 bundle shows that the default body's section map holds more flag- or model-gated sections than our captures show. None of them appeared in our captures, so their gates were closed for this account, model or configuration. Gated text of this kind does appear, though: one default-body request on Haiku 5.5 after a context compaction carried several untitled paragraphs absent from all other captures (on what the reasoning effort setting changes, when to end a turn, when to ask before starting, and how to handle a blocked part of a task), and it lacked the games rule. They include a "Finishing work" section (don't end a turn while requested work is still owed), a "Delivering work" section, a rule that limits delegation ("Do not use the `${…}` tool, workflows, or deep-research unless the user, a CLAUDE.md file, or a skill asks for it", where the placeholder is a tool name filled in at runtime), a research-limit note for specific model families, and a tool-call formatting rule ("Object and array parameter values must be a single JSON value — never write parameter-tag markup inside a JSON value."). All of them live in the default body, so all of them vanish in agent mode, and Anthropic can switch them on in default sessions without a release.

**Recommendation:** when the team compares Duet agent sessions with default sessions, it should expect default-session behavior to shift over time from server flags alone. A regression check that captures a fresh default request on each Claude Code upgrade and diffs it against the previous capture would catch sections that appear or change.
