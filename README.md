# Belay

An assistant that runs until it says "done" leaves you a diff too big to read. Belay
makes Claude Code, Codex or Antigravity build the idea as small slices instead, one
commit at a time.

**Why "Belay"?** In climbing, the belayer holds the rope from the ground: they don't
climb, they watch each move and catch a fall. Every slice here gets one, an agent
that didn't write the code and reruns every check before you decide.

```mermaid
flowchart LR
  subgraph T["1 · Think"]
    direction TB
    I(["You bring an idea"]) --> E["fap-explore thinks it<br/>through with you and<br/>starts plan.md"]
    E --> CH["3 fresh agents challenge<br/>the idea, when you ask"]
    CH --> A(["You approve it"])
  end
  subgraph P["2 · Plan"]
    direction TB
    S["fap-slice adds specs<br/>and slices to plan.md"] --> O(["You give the OK"])
  end
  subgraph B["3 · Build, once per slice"]
    direction TB
    FB["fap-build implements,<br/>verifies, and reviews<br/>one slice"] --> Y(["You review the slice<br/>and approve it"])
    Y --> C["fap-build commits<br/>the slice"]
    C -- "next slice" --> FB
  end
  T -- "plan.md, the idea" --> P
  P -- "plan.md, with slices" --> B
```

What Belay does differently comes down to three things:

- **Nothing is built before the plan is challenged.** Three agents that weren't in the
  conversation read the idea in `plan.md`: one for what the project already has, one for
  what a reader who wasn't there can't follow, one for what the change would affect.
- **The agent that writes a slice never grades it.** A verifier with a fresh context
  reruns every check and writes down its evidence, and a reviewer reads the diff against
  the plan.
- **You approve one slice at a time.** Each slice ends in something you can see, and
  Belay commits it only after you've looked.

## Install

In Claude Code, install Belay as a plugin:

```text
/plugin marketplace add felipearpa/belay
/plugin install belay@belay
```

The plugin brings the three skills and the six agents, with no clone and nothing
written by Belay's scripts into your home folder. Its commands carry the plugin's name:
the skills are `/belay:fap-explore`, `/belay:fap-slice`, and `/belay:fap-build`, and the
agents are `belay:fap-implementer` and so on. A bare `/fap-explore` also runs the
plugin's skill when no other command has that name.

Or use the one-line install, into Claude Code, Codex, or both. It needs bash, git, and
curl:

```bash
curl -fsSL https://raw.githubusercontent.com/felipearpa/belay/main/get.sh | bash
```

Pick one install for Claude Code, the plugin or the one-line install, not both;
[the install guide](docs/install.md#the-plugin) says why, and covers updating,
installing part of it, and everything else about the install. With the plugin, add Codex
with the command in [Codex next to the plugin](docs/install.md#codex-next-to-the-plugin)
instead of the one-line install. Read
[what build.sh touches](docs/install.md#what-buildsh-touches) before you install.

In Antigravity's App or CLI, install the plugin in the clone's `antigravity/` folder:

```bash
git clone https://github.com/felipearpa/belay.git ~/.belay   # or the clone you have
agy plugin install ~/.belay/antigravity
```

[Antigravity](docs/install.md#antigravity) in the install guide covers updating and
removing it, and what works differently or hasn't been tried there.

**Before you update Belay**, however you installed it, finish every plan started with
the version you have, including one written and not yet built. An older plan has two
files, `proposal.md` and `plan.md`, or `plan.md` alone when it was written from a goal,
and the new skills look for numbered specs that it doesn't have. An idea explored but
not yet planned has only `proposal.md`: after the update, plan it as a goal, pointing
`fap-slice` at that file to read.

## Your first idea

In a project, start with an idea:

```text
/fap-explore add a dark mode to the settings screen
```

It ends in `.fap/<slug>/plan.md`: what is proposed and why, for you to read before
anything is built, challenged by the three fresh agents when you ask. Run `fap-slice`
with the slug to add the specs and slices to that file, then `fap-build` with the same
slug once per slice (`/belay:fap-slice` and `/belay:fap-build` under the Claude Code
plugin). The read-only agents can also be asked for directly ("use the fap-reviewer
agent on the current diff"); the implementer runs only inside `fap-build`. In Codex, run
the skills the way Codex runs skills; in Antigravity, the names carry no `belay:`
prefix.

Everything a plan needs lives next to it, so a later session resumes where the last one
stopped:

```text
.fap/dark-mode/
├── plan.md            what is proposed and why, then its specs, environment and slices
├── design/            the agreed look: pictures, any source files, and notes.md
├── log.md             per slice: state, implementer, verifier, reviewer, your review, commit
├── verification.md    every check with its evidence, written only by the verifier
├── verification/      captures the verifier saved as evidence, when a check needs them
└── snapshots/         tree snapshots, slice file lists, a redesign's export, git-ignored
```

fap-build commits only the slice's files, so whether `.fap/` is committed is up to you.

The agents know nothing about your project until you tell them; see
[Make it yours](#make-it-yours).

## How it works

### A slice

A plan is a list of slices. Each one is small enough to read in one sitting and ends in
something you can see in the product. Every task names the specs it serves, which are
the numbered behaviors the finished work must show, and carries the check that proves
it. This is what one looks like in `plan.md` (an illustration, not a real plan):

```markdown
### 1. Dark mode on the settings screen
- Tracer: the theme choice reaches every screen from one stored setting
- You will see: a Dark mode switch in Settings that recolors the app at once

- [x] 1.1 (S1) Store the theme choice with a light default.
  - Check: on the emulator, the choice survives an app restart.
- [ ] 1.2 (S1, S2) Add the Dark mode switch to the settings screen.
  - Check: on the emulator, the switch recolors Settings in both themes.
```

The `Tracer:` line marks a slice that runs an assumption nobody has seen run yet: a new
integration, a library used for the first time, a path through every layer the change
touches. A tracer is the thinnest kept version of that path, built to the project's
quality bar, and it goes as early as its dependencies allow so the assumption is tested
before other slices build on it. It is also where to look hardest when you review. How
slices are cut, and when a plan has no tracer, is in
[slicing.md](skills/fap-slice/references/slicing.md).

### What happens to a slice

Each `fap-build` run builds the next pending slice and stops at your review.

```mermaid
flowchart TD
  P["fap-build takes the next<br/>pending slice from plan.md"] --> I["The implementer<br/>builds the slice"]
  I --> L["fap-build lists<br/>the files that changed"]
  L --> V["The verifier, with a fresh context,<br/>reruns every check"]
  L --> R["The reviewer, with a fresh context,<br/>reads the diff against the plan"]
  V --> OK{"Does every check pass,<br/>with no blocking finding?"}
  R --> OK
  OK -- "No: fix round,<br/>at most 2" --> I
  OK -- "Still no<br/>after round 2" --> U
  OK -- "Yes" --> U(["You review the slice"])
  U --> AP{"Do you approve it?"}
  AP -- "Not yet: you ask for<br/>adjustments, no limit" --> ADJ["The implementer adjusts it and<br/>the verifier reruns what it affects"]
  ADJ --> U
  AP -- "Yes" --> C["fap-build commits the slice,<br/>ticks its tasks, closes the log"]
  C -- "Last slice" --> PR["A reviewer reads the whole diff and<br/>a verifier checks every spec"]
```

- The implementer reports what it changed, but `fap-build` takes the file list from
  snapshots of the working tree, so every brief and the commit read the same list.
- Your review opens with the result, then shows what changed, how to see it yourself,
  the reviewer's advisory findings, the duplicate pairs the slice left, and the
  implementer's assumptions, and asks you to approve or say what to adjust. The
  implementer makes each adjustment and the verifier reruns what it affects, with the
  reviewer too when you ask for it.
- As a slice closes, `fap-build` suggests adding to your instruction file any rule you
  stated that would hold outside the plan.
- After the last slice, a reviewer reads the whole plan's diff for simplification and
  reuse, and for where it departs from the plan, and a verifier checks each spec against
  the product.

## The pieces

Everything Belay installs is a skill or an agent.
[docs/structure.md](docs/structure.md) draws how they fit together and suggests a
reading order.

The three skills are the flow in the first diagram. `fap-explore` thinks an idea through
with you and writes it in `plan.md`; it builds nothing. `fap-slice` adds the specs and
slices to that file, or writes it whole from a goal, and stops at your OK. `fap-build`
builds the next pending slice, waits for your review, then commits it and tracks
progress under `.fap/<slug>/`.

The agents are leaf workers: none calls another. `fap-explore` starts the first three
to challenge an idea; `fap-build` starts the other three for each slice and makes
the commit itself.

| Agent | What it does |
| --- | --- |
| `fap-reuse-finder` | Reads the idea in `plan.md` and the code it touches, and reports what the project already has that solves part of it or resembles it, and whether to extend that instead of building anew. Read-only. |
| `fap-fresh-reader` | Reads the idea in `plan.md` alone, with no code and no conversation, and reports what a reader who wasn't there can't follow, what it takes for granted, and the obvious alternative it doesn't weigh. Read-only. |
| `fap-impact-analyst` | Reads the idea in `plan.md` and the code it touches, and reports what the change would affect that the plan doesn't say: stored data, existing flows, contracts, and the assumptions nothing has run yet, which become tracers. Read-only. |
| `fap-implementer` | Implements one slice and runs every check its tasks name. Reports status per task, files changed, checks run, and open questions. |
| `fap-verifier` | With a fresh context, reruns every check of a slice and returns pass or fail with evidence, and defects with a reproduction. Writes only the plan's `verification.md`. |
| `fap-reviewer` | Reads a slice's diff against its plan and whether its tests can fail, or a whole plan's diff for simplification, reuse, and where it departs from the plan, and groups what the code metrics flag as split, test first, or leave. Read-only. |

No agent or skill names a model. An agent runs on the CLI's default, normally the
session's model, unless the plan's Environment gives its role another: on a plan's first
slice `fap-build` asks once which model the implementer, the verifier, and the reviewer
run on, offering the models the CLI offers, and writes the answer there. You can build
on Opus and have the reviewer run on Fable. Each slice's log names the model every agent
was started on.

## Tests and metrics

A coverage target rewards tests written for the number. Code metrics still help: they
point at functions that are complex and under-tested. The tool Belay is used with is
[dreck](https://github.com/felipearpa/dreck), which scores every function by complexity
and coverage, worst first, and flags none itself; a project names its metrics command in
its `AGENTS.md` with what counts as flagged, the implementer runs it after its checks,
and the reviewer sorts each flagged function:

```mermaid
flowchart TD
  F["The code metrics<br/>flag a function"] --> T{"Did the change<br/>touch the function?"}
  T -- "No" --> FU["It becomes a follow-up;<br/>nobody works on it now"]
  T -- "Yes" --> CAP{"Is it more complex than<br/>the project allows?"}
  CAP -- "Yes" --> SP["It gets split into<br/>smaller functions"]
  CAP -- "No" --> R{"Does it hold a domain rule,<br/>a contract another component depends on,<br/>a bug that reached a user, or<br/>a state transition the user can see?"}
  R -- "Yes" --> TF["It gets that test first,<br/>named for the rule"]
  R -- "No" --> LV["It is left as it is,<br/>with a one-line reason"]
```

No test is ever added to lower a score.

A project may also name a duplication command, such as
[doppel](https://github.com/felipearpa/doppel), which finds pairs of functions with a
similar structure; the implementer runs it after its checks and removes each copy the
slice made, or says why it left one.

## Make it yours

The agents are project-neutral and tool-neutral, so they learn a project from its
`AGENTS.md` or `CLAUDE.md`. Put there the build and test commands, an optional
code-metrics command (how to read its output, what counts as flagged, how complex a
function may be before it is split, and, optionally, what a flagged function gets), an
optional duplication command, the project's conventions, and links to its docs.
This repository's own [AGENTS.md](AGENTS.md) is an example.

To add or change a skill or agent, see
[Extending it](docs/structure.md#extending-it).

## Credits

The two tools Belay names for its optional checks build on Robert C. Martin's work:

- [dreck](https://github.com/felipearpa/dreck), for code metrics, starts from his
  [crapper](https://github.com/unclebob/crapper).
- [doppel](https://github.com/felipearpa/doppel), for duplication, starts from his
  [dryer](https://github.com/unclebob/dryer).

## License

[0BSD](LICENSE). Use, copy, modify, and distribute any of it, for any purpose, with or
without credit, except the felipearpa mark in [`assets/`](assets/), which is not covered
and stays the author's.

<p align="center">
  <a href="https://github.com/felipearpa">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="assets/felipearpa-horizontal-white.svg">
      <img src="assets/felipearpa-horizontal.svg" alt="felipearpa" width="160">
    </picture>
  </a>
</p>
