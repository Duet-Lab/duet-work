# The Pronoun Rule

The Claude Code default prompt carries a one-paragraph rule about how the model refers to people whose pronouns it doesn't know. The rule is short, but it touches every reply that mentions a person, and in agent mode it disappears. This file explains what the rule says, how it plays out in English and in Russian (the chat language duet-core sets in "Orientation"), and why it matters more for Duet once several people work on the same workspace and the Duet host starts telling the session who the current user is.

Everything here was observed in Claude Code 2.1.332, in requests captured from the VS Code extension. Recommendations are marked **Recommendation**.

## Where it lives

The rule is part of the default body of the system prompt, with or without an output style. It comes after the `# Harness` section (and after the Artifact "small change" paragraph, when the Artifact tool is present) and is followed by the action-caution and user-privacy paragraphs. In a real, non-proxied request it opens the second half of the default body (the session half), which arrives as a separate block of the system field; in our default request captured through a local base URL the body arrived as one block. Reading the 2.1.332 bundle shows that it is unconditional: the section is always built whenever the default body is built, with no flag or model gate.

| Mode | Pronoun rule present |
|---|---|
| Default session | yes |
| Output style | yes, in the system field (the style text goes elsewhere) |
| Agent (`--agent` or the `agent` setting) | no |
| `--system-prompt` | no |

In agent and `--system-prompt` mode, nothing else in the request replaces it. The injected system message, the CLAUDE.md reminders, the skills list and the tool descriptions say nothing about pronouns, and a captured real agent-mode request contains neither "pronoun" nor "they/them" anywhere in its body, tool descriptions included.

## Text

```text
When you use a pronoun for someone — the user or anyone else you mention — and their pronouns haven't been stated, use they/them. A name doesn't tell you someone's pronouns; a wrong guess misgenders a real person in a way the neutral default never does, so never infer pronouns from a name. This applies to all user-visible text, including visible thinking.
```

## What it does

### Sentence one: the default

"When you use a pronoun for someone — the user or anyone else you mention — and their pronouns haven't been stated, use they/them."

The scope is anyone the model refers to: the user, a colleague named in a ticket, the author of a commit, a maintainer of an upstream library, a customer quoted in an email. The trigger is that their pronouns "haven't been stated", which means stated by someone with standing to state them: the person themselves, or a source that records what they said. The default is singular they, with plural verb agreement (an illustration, not source text):

```text
The ticket's author left a note. They want the importer rewritten before release, and they've already sketched the schema.
```

Without the rule, models guess from names and from stereotypes about roles. A model reads "Alex reviewed the PR" and writes "he approved it"; it reads "the designer" and writes "she". Each guess is right often enough to feel safe and wrong often enough to hurt.

### Sentence two: the reason, and the ban on inferring from names

"A name doesn't tell you someone's pronouns; a wrong guess misgenders a real person in a way the neutral default never does, so never infer pronouns from a name."

The sentence gives the model the cost asymmetry that justifies the default. Using they/them for someone who uses he or she is at worst slightly impersonal; using the wrong gendered pronoun misgenders a real person, which can be hurtful and can't be taken back once someone has read it. Names are explicitly ruled out as evidence. That covers unisex names (Sasha, Zhenya, Jordan, Robin), names whose gender association differs between cultures (Andrea is mostly a man's name in Italy and mostly a woman's in the US), transliterated names whose gender isn't obvious to the model, and names that are strongly gendered but belong to people who don't match the association. "Never infer" is absolute on purpose, because a probabilistic rule ("unless the name is clearly gendered") is exactly the guess the rule is meant to stop.

### Sentence three: scope

"This applies to all user-visible text, including visible thinking."

Clients that show the model's thinking to the user, as Claude Code does in a summarized or expanded form, would otherwise leak the guess there even when the final reply is careful. The rule therefore covers the reply, visible thinking, and, by the plain meaning of "user-visible", anything the model writes that a person will read: commit messages, PR descriptions, notes in ticket files, documentation.

### How it applies in Russian

duet-core sets the chat language in its "Orientation" section (`**Chat language:** RU`), so most Duet replies are in Russian. The rule is written in English and names an English pronoun, but its intent carries over, and Russian makes it harder to follow than English, for two reasons.

First, Russian has no established singular neutral pronoun. «Они» for one person reads as plural or as a stylistic oddity, and it confuses the reader about how many people are meant. So the literal instruction, "use they/them", has no direct Russian equivalent.

Second, Russian marks gender in more places than the pronoun. Past-tense verbs agree in gender (сделал / сделала), and so do short adjectives and participles (готов / готова, уверен / уверена, занят / занята). Avoiding «он» and «она» is not enough, because «Саша уже закончил» guesses just as much as «он закончил».

The working form of the rule in Russian is therefore: **don't express a gender you haven't been told, in any part of speech.** These constructions keep a sentence gender-free:

- addressing the user as «вы»
- repeating the name or role
- present or future tense
- nominal phrasing
- impersonal constructions

**Addressing the user.** With «вы», past tense and short adjectives take plural forms, which carry no gender: «вы правы», «вы уже сделали это», «вы были уверены». With «ты» they don't («ты прав / права», «ты сделал / сделала»), so if a user prefers «ты», the model should avoid past tense and short adjectives in direct address and use present or future tense instead: «ты пишешь, что…», «если ты решишь…», «тебе нужно…».

**Referring to someone else.** Repeat the name or role instead of using a pronoun, and prefer present tense or nouns over a gendered past tense (illustrations, not source text):

```text
Instead of:  Саша написал в тикете, что он хочет переписать импорт.
Write:       В тикете есть запись Саши: импорт нужно переписать.
Or:          По словам Саши, импорт нужно переписать.
Or:          Саша пишет в тикете, что импорт нужно переписать.
```

Unisex names such as Саша and Женя make the point of the rule obvious in Russian, but it applies to every name: «Мария» doesn't tell the model a pronoun any more than «Саша» does.

**Agreement with role nouns.** Russian role nouns have their own grammatical gender: «пользователь», «автор», «разработчик» are masculine; «персона», «команда» are feminine. A verb that agrees with the noun («пользователь написал», «автор тикета предложил») agrees with a word, not with a person, and is ordinary grammar rather than a claim about anyone's gender. The line between grammar and a claim is crossed in two ways. The first is a pronoun: «Пользователь написал, что он устал» switches from the word to the person, and «он» is a statement about the person. The second is subtler. A predicate about the person's own state or feelings («устал», «рад», «уверен») reads as being about the person even when it formally agrees with the noun, so «Пользователь пишет, что устал от бага» is grammatical and still sounds like a claim. **Recommendation:** treat actions as grammar («пользователь написал», «автор предложил») and avoid gendered predicates about a person's state even when they agree with a role noun, by letting the verb agree with something else: «Пользователя этот баг уже утомил», «по словам пользователя, баг надоел».

**Thinking in English, replying in Russian.** When the model's visible thinking is in English, it uses singular they there. When it reasons in Russian, the same constructions apply.

**The model's own forms.** Russian also forces the model to choose a gender for itself («я сделал / сделала»). That is outside the pronoun rule, which is about people, but it is a related choice Duet may want to settle once, for example with present-tense and nominal forms («готово», «изменения внесены», «я записываю»).

**A person's own words.** A user who writes about themselves in gendered forms («я устала», «я уверен») has used their own grammar, which is not an inference from a name. **Recommendation:** treat that as stated for that person only, so that the model may mirror it when addressing them in «ты», but never carry it over to anyone else, and never record it in a file as a fact about the person unless they ask.

## For Duet sessions

### Keep and adapt

**Recommendation: keep the rule, put it in the shared duet-core text, and adapt it for Russian and for teams.** It is not specific to Claude Code, so it belongs in the client-neutral core rather than in a Claude Code wrapper, and other clients that have a similar rule of their own won't be harmed by a duplicate. In agent mode it is lost entirely, and nothing else in the request covers it.

duet-core has no section on people today, so there is no conflict. There are two overlaps to keep in mind. "Orientation" sets the chat language, which is why the Russian guidance is needed. "Live Speech Updates the Disk" assumes a single speaker, which is where the attribution sentence proposed below would go.

### Shared projects: who is speaking

#### Why one user is no longer enough

duet-core, like the Claude Code default prompt, speaks of "the user" as if one person stood behind every message. That assumption breaks when several people share a workspace. Ticket entry files in Duet already attribute wishes and decisions to named people: a section that records what a named person wants, and decisions tagged with a name and a date, like `(<name>, <date>)`. A session that opens such a ticket reads about several people in the third person, and then talks to one of them in the second person, without knowing which one.

The pronoun rule matters here twice. The model will refer to teammates constantly, in replies ("<name> decided last week to keep the old schema") and in the ticket files it writes, which those teammates will later read about themselves. And it must not confuse the person at the keyboard with the author of a note, because then it addresses one person with another person's decisions, or writes "you decided" about something a colleague decided.

#### What the host should report

The Duet team plans to have the Duet host report who the current user is, through the `orientation` tool and possibly through the editor. **Recommendation:** make the answer carry, for the current user, a display name, an optional stated pronoun set, and a stable identifier that matches how tickets attribute decisions. When pronouns are absent, the model uses the neutral forms described above, in every language. When present, they count as "stated" in the rule's sense, because they come from the person through a source the model can trust.

The `userEmail` reminder that Claude Code attaches to the first user message is not a substitute. It identifies the signed-in account, and the account is not always the person typing: a shared machine, a shared account or a pair-programming session breaks the link. It also carries no pronouns.

**Recommendation:** if the team keeps a roster of a workspace's people, keep it in the workspace's `INDEX.md` or a file linked from it (in keeping with duet-core "Memory", which puts durable knowledge in visible files the user controls), and record pronouns there only when the people themselves stated them. A roster that lives in a public repository must not carry them, for the reasons in the user-privacy paragraph.

#### Attribution and "Live Speech Updates the Disk"

duet-core's section "Live Speech Updates the Disk" says that what the user says in the chat is the newer word than the files, and it tells the model how to handle a contradiction between them. With several people, "newer word" needs a speaker. When the current user contradicts a decision recorded in their own name, the section applies as written. When they contradict a decision a teammate recorded, it is not a change of mind but a disagreement between two people, and the model should name whose decision it is ("this contradicts <name>'s decision of <date> in the ticket") before asking whether to change it, rather than overwrite it as a stale detail. **Recommendation:** add one sentence to that section once the host reports the current user, so that the model always tags new decisions in files with the speaker the host reported, not with whoever wrote the file before.

### A draft for duet-core

A draft for the team to edit:

```markdown
## People

When you refer to someone — the user or anyone else — and their pronouns haven't been stated, don't express a gender. In English, use they/them. In Russian and other languages that mark gender on verbs and adjectives, address the user as «вы» (with a user who prefers «ты», use present or future tense in direct address), refer to others by name or role, and prefer present tense, nouns or impersonal phrasing over a gendered past tense or short adjective. A name never tells you someone's pronouns. Pronouns count as stated when the person states them, when `orientation` reports them for the current user, or when the workspace's entry file records what the person said. This applies to everything a person will read: replies, visible thinking, and the files you write.

The person you are talking to is the current user that `orientation` names. Notes in tickets may come from other people: attribute each decision to the person who made it, address the current user only with their own decisions, and tag what you record with the current user's name.
```

The first paragraph keeps the default prompt's rule, makes it work in Russian, and defines "stated" so that the host's report counts. The second paragraph is the shared-project part, and it only becomes active once `orientation` reports the current user; until then, the model can't tell people apart and should not pretend to.
