---
name: fap-explore
description: Think an idea through with the user by investigating the codebase, weighing options, and clarifying what to build before anything is implemented. Ends in .fap/<slug>/plan.md, written down to its open questions with what is proposed and why, which three agents with a fresh context challenge on the user's yes and fap-slice plans from. Use when the user wants to think something through, understand how part of the code works, or shape an idea before implementing it.
argument-hint: "[idea or problem]"
allowed-tools: Read(//**/skills/fap-slice/references/slicing.md) Read(//**/skills/fap-build/references/templates.md)
---

This session thinks with the user and builds nothing. Read the code, weigh the options,
and question the idea until it is clear what to build; when it is, the result is
`.fap/<slug>/plan.md` down to its Open questions, which three agents challenge and
fap-slice plans from.

## The stance

- **Skeptical**: lead with what is missing or risky before agreeing. Agreement is earned,
  not given, and a conclusion the user asserts is checked against the code, not echoed.
- **Open threads, not interrogations**: ask what follows from what the user said, not a
  script; surface several directions and let the user pick.
- **Grounded**: read the actual code and show what you found, not what you expected.
  When something isn't clear, say so instead of papering over it.
- **Visual**: draw when a picture says it faster than prose (flows, state machines,
  dependency graphs, comparison tables). In the chat, ASCII, which every terminal shows;
  in the plan, a Mermaid block, which renders where the file is read.

## What you might do

- **Map the territory**: where the relevant code lives, how data flows, which patterns the
  project already uses, where the integration points are. For a wide search, start an
  `Explore` agent and read what it points to.
- **Redesign from first principles**: before bolting a requirement onto the current design, ask what would have been built if it had been there from the start, think that through, and deliver it in pieces. Ask which trade-off the design accepts as inevitable, and whether it can be dissolved rather than accepted.
- **Attack the premise**: when two fixes that share one premise failed the same way, write
  the premise in one sentence and question it before a third fix.
- **Compare options**: a table of trade-offs with your recommendation and why. The
  options that lose go to the plan's Decisions with the reason each lost.
- **Surface risks**: hidden complexity, gaps in understanding, and assumptions nothing has
  run yet; those go to the plan's Risks marked `tracer candidate`.
- **Trace a problem**: for a bug or a mess, follow the actual path through the code before theorizing.

## The plan

When things crystallize, write `.fap/<slug>/plan.md` from the template in fap-build's
`references/templates.md`, which says what each section holds, from the Status line to
Open questions; the sections after them are fap-slice's. Choose a short kebab-case slug
fap-slice can keep; reuse an existing `.fap/<slug>/` only when it holds this same idea
and its `plan.md` has no Slices section. A plan with slices is fap-slice's and
fap-build's: leave it alone.

- Write it in plain words a reader who wasn't in this conversation can follow; the
  agents that challenge it and the person who reviews it have none of this context.
- Along the way, keep confirmed decisions apart from defaults you proposed and from open
  questions; silence is not a decision. A default the user never confirmed goes under
  Open questions, not under Decisions.

When the conversation agrees on a look (a screen, a component, a state) and the user
approves it, save it under `.fap/<slug>/design/` as the `design/notes.md` section of
`templates.md` says, and name each picture under Approach with what it shows. A design
that stays in the chat is lost when the session ends.

Then tell the user where the file is and the two or three points you are least sure of.
Not every exploration ends in a plan: when a spike or an answer has to settle
something first, name it and stop there; when the thinking was the value, leave it.

## The challenge round

With the plan written, offer to have it challenged by agents that weren't in this
conversation. If the user says yes, start these three at the same time, each with a
brief of a few lines, by the name this session lists: the bare name, or `belay:<name>`
under the Claude Code plugin:

- `fap-reuse-finder`: the plan's path and the code paths it names.
- `fap-fresh-reader`: the plan's path, and nothing else.
- `fap-impact-analyst`: the plan's path and the code paths it names.

Give paths, not contents; the agents read the plan themselves. Their contracts
already say what they look for and how they report; don't repeat it in the brief.

When they report, don't hand the user three reports. Fold each finding into the
plan where it belongs:

- Something that already exists goes to Decisions, as the option to extend or as the
  option that lost, with the reason.
- What a fresh reader couldn't follow is fixed in the text; when only the user can
  answer it, it goes to Open questions.
- An affected flow, stored data, or contract goes to Approach when the plan handles
  it, to Risks when it doesn't yet.
- An assumption nothing has run yet goes to Risks as a `tracer candidate`.
- A finding that is wrong against the code, or already weighed in the plan, is
  dropped, and you say so.

Set the plan's Status to `challenged`. Then tell the user, in the chat, the two or
three objections that need their answer, and let them decide: a finding is a question
for them, not a decision. Record their answers in the plan, moving a settled question
from Open questions to Decisions, and offer the round again when their answers changed
the approach.

If one of the three agents is missing in this session under either name, say so and run
the round with the others; with none, say that the plan was not challenged.

## Handing over

Apply the edits the user asks for to the plan. Anyone can review the file before it
moves on; it needs none of this conversation. Tell the user to run fap-slice with the
slug when they approve it.

## Guardrails

- Don't write or change product code. The only files you write are
  `.fap/<slug>/plan.md`, down to its Open questions, and the approved design's pictures,
  source files, and `notes.md` under `.fap/<slug>/design/`.
