# Belay

Belay makes Claude Code or Codex build an idea as a series of small commits you have
actually read. A belayer holds the rope for a climber and never leaves the ground; here
every slice of code gets one, an agent that didn't write it and reruns every check before
you decide whether to commit.

```mermaid
flowchart LR
  subgraph T["1 · Think"]
    direction TB
    I(["You bring an idea"]) --> E["fap-explore thinks it<br/>through with you and<br/>writes proposal.md"]
    E --> CH["3 fresh agents challenge<br/>the proposal, when you ask"]
    CH --> A(["You approve it"])
  end
  subgraph P["2 · Plan"]
    direction TB
    S["fap-slice writes plan.md<br/>and cuts it into slices"] --> O(["You give the OK"])
  end
  subgraph B["3 · Build, once per slice"]
    direction TB
    FB["fap-build implements,<br/>verifies, and reviews<br/>one slice"] --> Y(["You review the slice<br/>and approve it"])
    Y --> C["fap-build commits<br/>the slice"]
    C -- "next slice" --> FB
  end
  T -- "proposal.md" --> P
  P -- "plan.md" --> B
```

Three things are different from letting an assistant run until it says it's done:

- **Nothing is built before the plan is challenged.** Three agents that weren't in the
  conversation read the proposal: one for what the project already has, one for what a
  reader who wasn't there can't follow, one for what the change would affect.
- **The agent that writes a slice never grades it.** A verifier with a fresh context
  reruns every check and writes down its evidence, and a reviewer reads the diff against
  the plan.
- **You approve one slice at a time.** Each slice ends in something you can see, and
  Belay commits it only after you've looked.

## A slice

A plan is a list of slices. Each one is small enough to read in one sitting and ends in
something you can see in the product, and every task carries the check that proves it.
This is what one looks like in `plan.md` (an illustration, not a real plan):

```markdown
### 1. Dark mode on the settings screen
- Tracer: the theme choice reaches every screen from one stored setting
- You will see: a Dark mode switch in Settings that recolors the app at once

- [x] 1.1 Store the theme choice with a light default.
  - Check: on the emulator, the choice survives an app restart.
- [ ] 1.2 Add the Dark mode switch to the settings screen.
  - Check: on the emulator, the switch recolors Settings in both themes.
```

The `Tracer:` line marks a slice that runs an assumption nobody has seen run yet: a new
integration, a library used for the first time, a path through every layer the change
touches. A tracer is the thinnest kept version of that path, built to the project's
quality bar, and it goes as early as its dependencies allow so the assumption is tested
before other slices build on it. It is also where to look hardest when you review. How
slices are cut, and when a plan has no tracer, is in
[slicing.md](skills/fap-slice/references/slicing.md).

## What happens to a slice

Each `fap-build` run builds the next pending slice and stops at your review.

```mermaid
flowchart TD
  P["fap-build takes the next<br/>pending slice from plan.md"] --> I["The implementer builds<br/>the slice in pieces"]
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
  C -- "Last slice" --> PR["A reviewer reads the whole diff and<br/>a verifier checks every Done when item"]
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
  reuse, and for where it departs from the proposal, and a verifier checks each Done
  when item against the product.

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

Pick one install for Claude Code, the plugin or the scripts below, not both. With both,
every skill and agent is listed twice, bare and with `belay:`, and a skill may start
either copy of an agent, so updating one install can leave the other's copy in use.
[Switching to the plugin](docs/install.md#switching-to-the-plugin) removes the script
install from Claude Code in one step.

For Codex, or to install into Claude Code through the scripts, you need bash, git, and
curl:

```bash
curl -fsSL https://raw.githubusercontent.com/felipearpa/belay/main/get.sh | bash
```

This clones the repository into `~/.belay` and opens a one-screen picker where you
tick the CLIs and the skills you want. Before it writes anything it lists
every file it would add, overwrite, or remove. Run the same command again to update.
With the plugin in Claude Code, install Codex alone with the command in
[Codex next to the plugin](docs/install.md#codex-next-to-the-plugin) instead, since the
picker opens with Claude Code ticked.

The skills are linked, not copied, so keep the clone where it is. To manage
the clone yourself, clone it anywhere and run `./install.sh` from it; `./build.sh --check`
then exits 0 and prints "up to date" while the install matches your choice.

Updating the plugin, installing part of it, installing into Codex, what `build.sh`
writes into your home folder, how an update finds the clone and when it stops, and the
`CLAUDE_HOME`, `CODEX_HOME`, and `BELAY_HOME` variables are in
[docs/install.md](docs/install.md). Read
[what build.sh touches](docs/install.md#what-buildsh-touches) before you install.

## Your first idea

In a project, start with an idea:

```text
/fap-explore add a dark mode to the settings screen
```

It ends in `.fap/<slug>/proposal.md`: what is proposed and why, for you to read before
anything is built, challenged by the three fresh agents when you ask. Run `fap-slice`
with the slug to write the plan, then `fap-build` with the same slug once per slice
(`/belay:fap-slice` and `/belay:fap-build` under the plugin). The read-only agents can
also be asked for directly ("use the fap-reviewer agent on the current diff"); the
implementer runs only inside `fap-build`. In Codex, run the skills the way Codex runs
skills.

Everything a plan needs lives next to it, so a later session resumes where the last one
stopped:

```text
.fap/dark-mode/
├── proposal.md        what is proposed and why: problem, outcome, approach, decisions, risks
├── plan.md            goal pointing at the proposal, done when, read first, environment, slices
├── design/            the agreed screens as images, when the plan changes what you see
├── log.md             per slice: state, implementer, verifier, reviewer, your review, commit
├── verification.md    every check with its evidence, written only by the verifier
├── verification/      captures the verifier saved as evidence, when a check needs them
└── snapshots/         working-tree snapshots and each slice's file list, git-ignored
```

fap-build commits only the slice's files, so whether `.fap/` is committed is up to you.

The agents know nothing about your project until you tell them; see
[Make it yours](#make-it-yours).

## The pieces

Everything Belay installs is a skill or an agent.
[docs/structure.md](docs/structure.md) draws how they fit together and suggests a
reading order.

The three skills are the flow in the first diagram. `fap-explore` thinks an idea through
with you and writes the proposal; it builds nothing. `fap-slice` turns a proposal, or a
goal, into `plan.md` and stops at your OK. `fap-build` builds the next pending slice,
waits for your review, then commits it and tracks progress under `.fap/<slug>/`.

The agents are leaf workers: none calls another. `fap-explore` starts the first three
to challenge a proposal; `fap-build` starts the other three for each slice and makes
the commit itself.

| Agent | What it does |
| --- | --- |
| `fap-reuse-finder` | Reads a proposal and the code it touches, and reports what the project already has that solves part of it or resembles it, and whether to extend that instead of building anew. Read-only. |
| `fap-fresh-reader` | Reads the proposal alone, with no code and no conversation, and reports what a reader who wasn't there can't follow, what it takes for granted, and the obvious alternative it doesn't weigh. Read-only. |
| `fap-impact-analyst` | Reads a proposal and the code it touches, and reports what the change would affect that the proposal doesn't say: stored data, existing flows, contracts, and the assumptions nothing has run yet, which become tracers. Read-only. |
| `fap-implementer` | Implements one slice in small pieces, building after each, and runs every check its tasks name. Reports status per task, files changed, checks run, and open questions. |
| `fap-verifier` | With a fresh context, reruns every check of a slice and returns pass or fail with evidence, and defects with a reproduction. Writes only the plan's `verification.md`. |
| `fap-reviewer` | Reads a slice's diff against its plan, or a whole plan's diff for simplification, reuse, and where it departs from the proposal, and groups what the code metrics flag as split, test first, or leave. Read-only. |

Each agent is an `agent-sources/<name>/AGENT.md`; `agent-sources/common.md` holds the
contract they all share, which `build.sh` inserts into each. The plugin, described by
the two manifests in `.claude-plugin/`, loads the skills from `skills/` and the finished
agents from `agents/`, which `./build.sh --render-agents` writes and which are
committed, never edited. Every agent runs on the session's model.

## Tests and metrics

A coverage target rewards tests written for the number. The agents add a test only when
the project's testing policy allows it, and when a project has none, only when the test
pins a domain rule, reproduces a bug that reached a user, guards a contract another
component depends on, or covers a state transition the user can see. Code metrics still
help: they point at functions that are complex and under-tested, and the policy decides
what each one gets. The tool Belay is used with is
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
`AGENTS.md` or `CLAUDE.md`. Put there the build and test commands, the testing policy
(which tests are allowed and which never are), an optional code-metrics command with how
to read its output and what counts as flagged, an optional duplication command, the
project's conventions, and links to its docs.
This repository's own [AGENTS.md](AGENTS.md) is an example.

To add or change a skill or agent, see
[Extending it](docs/structure.md#extending-it).

## Credits

[dreck](https://github.com/felipearpa/dreck) is cut from
[crapper](https://github.com/felipearpa/crapper), a fork of
[unclebob/crapper](https://github.com/unclebob/crapper) by Robert C. Martin.
[doppel](https://github.com/felipearpa/doppel) starts from
[dryer](https://github.com/unclebob/dryer) by Robert C. Martin.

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
