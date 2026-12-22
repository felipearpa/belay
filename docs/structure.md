# Structure of Belay

A development system built on agents, shared by Claude Code, Codex and Antigravity. This repository is the source of everything. As a Claude Code plugin, it is copied from git by Claude Code, which loads its `skills/` and its committed `agents/`; as an Antigravity plugin, `agy plugin install` copies its committed `antigravity/` folder from a clone; through the scripts, it stays where you cloned it (`~/.belay` when `get.sh` made it), and `build.sh` generates what Claude Code and Codex read.

```mermaid
flowchart LR
  subgraph SRC["belay clone (source)"]
    README["README.md<br/>what it is, how to install, how it works, how a project sets it up"]
    DOCI["docs/install.md<br/>the install in full"]
    ASSETS["assets/<br/>the felipearpa mark, copied from the logo kit"]
    GET["get.sh<br/>piped from curl: clones or updates, then hands off"]
    INSTALL["install.sh<br/>one-screen picker"]
    BUILD["build.sh<br/>generates, links; --check, --dry-run, --uninstall, --render-agents"]
    LIB["lib.sh<br/>what both scripts share"]
    CONF["install.conf<br/>saved selection, git-ignored"]
    COMMITTED["agents/*.md<br/>6 rendered agents, committed; never edited"]
    CI[".github/workflows/agents.yml<br/>freshness check on GitHub"]
    PLUG[".claude-plugin/<br/>marketplace.json · plugin.json"]
    AGY["antigravity/<br/>plugin.json · agents/*.md · skills/<br/>Antigravity's plugin, rendered, committed; never edited"]
    subgraph AG["agent-sources/"]
      COMMON["common.md<br/>contract every agent shares"]
      IMPL["fap-implementer/AGENT.md<br/>writes one slice"]
      VER["fap-verifier/AGENT.md<br/>reruns the checks, writes verification.md"]
      REV["fap-reviewer/AGENT.md<br/>reviews the diff, read-only"]
      RF["fap-reuse-finder/AGENT.md<br/>what already exists to reuse"]
      FR["fap-fresh-reader/AGENT.md<br/>reads the idea in plan.md alone"]
      IA["fap-impact-analyst/AGENT.md<br/>what the change would affect"]
    end
    subgraph SK["skills/"]
      EXPL["fap-explore/SKILL.md<br/>think before building, start plan.md"]
      PLAN["fap-slice/SKILL.md<br/>specs and slices in plan.md, ready to build"]
      FB["fap-build/SKILL.md<br/>run the loop on the next slice, with your review"]
      SLI["fap-slice/references/slicing.md<br/>how slices are cut, the tracer"]
      TPL["fap-build/references/templates.md<br/>plan.md, design/notes.md, log.md, verification.md"]
    end
  end

  subgraph OUT["Outputs (never edited)"]
    PC["~/.claude/plugins/<br/>Claude Code's copy of the repository, the plugin"]
    CA["~/.claude/agents/*.md<br/>6 generated agents"]
    CS["~/.claude/skills/*<br/>links to skills/"]
    CX["~/.codex/agents/*.toml · ~/.codex/skills/*<br/>generated"]
    GC["~/.gemini/config/plugins/belay/<br/>Antigravity's copy of antigravity/"]
  end

  subgraph REPO["Each repository"]
    AGENTS["AGENTS.md<br/>build, test, code metrics, duplication, conventions"]
    FAP[".fap/slug/<br/>plan.md · design/ · log.md · verification.md · verification/ · snapshots/"]
  end

  COMMON --> IMPL & VER & REV & RF & FR & IA
  IMPL & VER & REV & RF & FR & IA --> BUILD --> CA
  BUILD -- "--render-agents" --> COMMITTED & AGY
  CI -. "--render-agents --check" .-> COMMITTED & AGY
  AGY -- "agy plugin install, from a clone" --> GC
  PLUG -- "/plugin install, from git" --> PC
  COMMITTED & SK -- "loaded by the plugin" --> PC
  SK --> BUILD --> CS
  BUILD --> CX
  GET -- "no saved selection, on a terminal" --> INSTALL
  GET -- "--all without a terminal" --> BUILD
  GET -- "update: --dry-run, then the saved selection" --> BUILD
  INSTALL -- "--dry-run, then the flags" --> BUILD
  CONF -. "selection" .-> BUILD
  LIB -. "sourced by" .-> INSTALL & BUILD
  SLI & TPL --> PLAN
  TPL --> FB & EXPL
  PLAN -. "plan" .-> FB
  EXPL -. "plan with no slices" .-> PLAN
  EXPL -- "writes" --> FAP
  EXPL -- "challenges the idea with" --> CA
  PLAN -- "writes" --> FAP
  FB -- "writes and reads" --> FAP
  FB -- "orchestrates" --> CA
  AGENTS -. "read by" .-> CA
```

## What each file does

| File | What it does |
| --- | --- |
| `README.md` | What the system is, why it is called Belay, and how it differs, then the plugin and the one-line install and picking one for Claude Code, the Antigravity plugin, finishing open plans before an update, your first idea, how it works (what a slice and a tracer are, one slice end to end), the pieces, tests and metrics, how to make it yours, credits, the license with its exception for the felipearpa mark, and the signature that shows the mark. |
| `docs/install.md` | The install in full: finishing open plans before an update; the plugin (why to pick it or the scripts for Claude Code, not both, updating it, switching to it from the scripts, Codex next to it), then for the scripts where the clone goes, how an update finds it and when it stops, installing part of it, what `build.sh` writes into your home folders, uninstalling, the optional code-metrics and duplication tools, and Codex; then Antigravity's plugin: installing it from a clone's `antigravity/`, updating and removing it, not mixing it with the Claude Code plugin's conversion, and what works differently or hasn't been tried there; and which model an agent runs on. |
| `assets/` | The felipearpa mark the README's signature shows, ink and white: `felipearpa-horizontal.svg` and `felipearpa-horizontal-white.svg`, unedited copies of the files in the author's logo kit, recopied by hand when the kit changes. Its `README.md` says the mark is not under the license and stays the author's. |
| `.claude-plugin/marketplace.json` | Makes the repository a marketplace named `belay` that offers one plugin, `belay`, whose source is the repository root (`./`). Written by hand; lists no skills or agents. |
| `.claude-plugin/plugin.json` | The plugin's name and description, with no `version`, so every commit is an update. Claude Code finds the skills and agents in the default `skills/` and `agents/` folders. |
| `antigravity/plugin.json` | Antigravity's manifest for the same plugin: name, description and author, with no `version`; installing again replaces the installed copy whatever changed. Antigravity loads the `skills/` and `agents/` beside it. Written by hand. |
| `antigravity/agents/*.md` | The six agents as `build.sh --render-agents` renders them for Antigravity: the Claude Code agent with `tools`, `subagent: true` and `mainAgent: false` added after the notice line, so each may edit files and run commands and none is offered as a main agent. Committed, never edited. |
| `antigravity/skills/` | A copy of every file under `skills/`, written by `build.sh --render-agents`, because `agy plugin install` refuses a link out of the plugin's folder. Committed, never edited. |
| `get.sh` | The one-line install and update, fetched with curl and piped to bash. It takes the clone from `BELAY_HOME`, else from the `fap-*` skill links in `~/.claude/skills` and `~/.codex/skills`, else `~/.belay`, and says which. When that folder doesn't exist, it clones the repository (`BELAY_REPO`, else the GitHub URL) there, then runs the clone's `install.sh` with keys read from `/dev/tty` when there is a terminal, and `build.sh --all` when there isn't. When it exists, it fetches, fast-forwards the current branch from its upstream, then shows `build.sh --dry-run` for the selection in `install.conf`, waits for enter, and runs `build.sh`; without a terminal it runs `build.sh` without waiting. With no `install.conf` it opens `install.sh` on a terminal, and without one runs `build.sh --all` only when skill links already point into the clone. It stops before installing anything, with the clone's files, its HEAD and the homes unchanged (a fetch may have moved its remote-tracking refs), on uncommitted changes to tracked files, commits the upstream lacks, a diverged branch, a detached HEAD or a branch with no upstream, skill links into more than one clone, a folder that isn't a git clone, or a broken link where the clone should be. Not installed. |
| `install.sh` | The picker: one terminal screen listing the targets and the flow and each other skill, installed into each ticked CLI, with labels read from the sources. It opens on the selection in `install.conf` when there is one, else on what `build.sh` already installed in the homes (its agent files and skill links), else on the defaults. Enter shows the confirmation: the files `build.sh --dry-run` lists for the ticks, those marked overwrite, remove or new first, the unchanged ones as one count, cut to the terminal's width and scrolled with ↑↓ when they don't fit its height; a second enter runs `build.sh` with those flags, `b` goes back with the ticks, and `q` leaves without installing. Without a terminal it stops and points at `./build.sh --all` or the flags. |
| `build.sh` | Takes each `AGENT.md`, inserts `common.md` at the `{{common}}` line, and writes the generated files for Claude and Codex. Also links the skills into each CLI's skills folder. `--claude`, `--codex` and `--skills` choose a part and save it to `install.conf`; a later plain run reads that file, and `--all` installs everything without touching it. Each run removes what it installed earlier that is no longer chosen: skill links into the clone and the agent files it generated, leaving another clone's; a real file or folder in the way is left and reported. With `--check` it only reports what is stale against the saved selection, or against everything with `--all`, and creates nothing. With `--dry-run` it lists each file the same run would touch as overwrite, remove, new or unchanged, in that order, then the notes the run would print and each home it leaves untouched, and writes nothing, `install.conf` included. An `install.conf` that doesn't read cleanly stops it before it writes anything. `--uninstall` removes the agent files this clone generated and its skill links into this clone from both homes and deletes `install.conf` unread; with `--claude` or `--codex` it removes only that CLI's and saves the other's install, as found in its home, as the selection. Anything else under those names is reported and left, and it ends saying where the clone is, with a warning when the clone is outside `~/.belay` and no skill link into it is left. `--dry-run` lists the removals and writes nothing. `--render-agents`, a maintainer's run, writes the finished agents instead, one per source, for Claude Code into `agents/` and for Antigravity into `antigravity/agents/`, copies `skills/` into `antigravity/skills/`, removes a generated agent or a copy whose source is gone, and writes nothing into the home folders or `install.conf`; a file in an agents folder it didn't render is reported and left. With `--check` it writes nothing and exits 1 naming each file in those three folders that is stale, missing, left from a removed source, or not rendered there. |
| `lib.sh` | What `install.sh` and `build.sh` both need, sourced by each: the flow's skills and the skill folders a selection installs, the list of optional skills, frontmatter parsing, how a path is shown, reading `install.conf`, each CLI's home, and how `build.sh`'s agent files and skill links are recognized, one by one or in a whole home. Not installed. |
| `install.conf` | The saved selection, two shell-sourceable lines: `targets` and `skills` (`flow` and optional skill names). Written by `build.sh` from its flags, git-ignored. Without it, `build.sh` installs everything. |
| `agents/*.md` | The six agents as `build.sh --render-agents` renders them for Claude Code, with `common.md` inserted, committed because the plugin loads them from git as they are. The second line of each names `agent-sources/` as the place to edit. Never edited: after a source changes, rerun `--render-agents` and commit both. |
| `.github/workflows/agents.yml` | On every pull request and every push to `main`, runs `./build.sh --render-agents --check` on Linux with read-only permissions, so a commit whose `agents/` or `antigravity/` doesn't match its sources fails. It never commits. |
| `agent-sources/common.md` | What every agent follows: priorities (a brief never overrides the project's instruction files or your own rules), how it learns the project, how it returns questions, what it must not touch. |
| `agent-sources/fap-implementer/AGENT.md` | Builds one slice and verifies what the brief names. |
| `agent-sources/fap-verifier/AGENT.md` | With a fresh context, reruns every check and device flow. The only agent that writes `verification.md`. |
| `agent-sources/fap-reviewer/AGENT.md` | Reviews a slice against its plan and whether its tests can fail, or the whole diff at the end for simplification and for where it departs from the plan. When the project has a code-metrics command, groups its flagged functions as split, test first (with the rule named), or leave. Never edits. |
| `agent-sources/fap-reuse-finder/AGENT.md` | Reads the idea in `plan.md` and the code it names and reports what already exists that solves part of it or resembles it, and whether to extend it. Read-only. |
| `agent-sources/fap-fresh-reader/AGENT.md` | Reads the idea in `plan.md` and nothing else, as the reader who wasn't in the conversation: paraphrases it, then reports what it can't follow, what is assumed, and the obvious alternative it doesn't weigh. Read-only. |
| `agent-sources/fap-impact-analyst/AGENT.md` | Reads the idea in `plan.md` and the code it names and reports what the change would affect that the plan doesn't say (stored data, flows, contracts) and the assumptions nothing has run yet, for the tracers. Read-only. |
| `skills/fap-explore/SKILL.md` | The stance of thinking before building. Ends in `plan.md`, written down to its open questions, which the three challenge agents read with a fresh context, the user reviews, and fap-slice plans from. Reads Belay's two reference files without asking (`allowed-tools`). |
| `skills/fap-slice/SKILL.md` | The slicer. Adds specs and slices, with their tracer, to the `plan.md` fap-explore left, or writes the whole file from a goal, checks the cut against the slicing rules, and stops at your OK. Builds nothing. Reads Belay's two reference files without asking (`allowed-tools`). |
| `skills/fap-build/SKILL.md` | The orchestrator. Runs implementer, verifier, and reviewer on the next pending slice, stops for your review, then commits and closes it. At that close it suggests the instruction file for decisions that would hold outside the plan. Reads Belay's two reference files without asking (`allowed-tools`). |
| `skills/fap-slice/references/slicing.md` | What a slice is and isn't, and when one is a tracer. |
| `skills/fap-build/references/templates.md` | The templates for `plan.md`, `design/notes.md`, `log.md`, and `verification.md`. |

The three skills' `allowed-tools` header lets them read `slicing.md` and `templates.md` without asking. It matches each file by the ending of its path (`skills/fap-slice/references/slicing.md`, `skills/fap-build/references/templates.md`) wherever that path is, so it holds under the plugin and under the scripts; any other file outside the project still asks. Antigravity reads the two files from its copy without asking, and the header does no harm there.

## In your home folder

| Path | Origin |
| --- | --- |
| `~/.claude/plugins/` | Under the plugin, Claude Code's copy of the whole repository, written and updated by `/plugin`; only its `skills/` and `agents/` are loaded, as `/belay:fap-*` skills and `belay:fap-*` agents. Don't run the scripts from it. The rows below are the script install; use one or the other for Claude Code. |
| `~/.claude/agents/*.md` | Generated by `build.sh` from `agent-sources/` when the flow is chosen, and removed when it isn't, unless another clone generated it. Never edited. |
| `~/.claude/skills/*` | Symlinks to the chosen `skills/*`: the flow's three with `flow`, each other by name. A link named after a skill and pointing at it in the clone is removed when that skill isn't chosen, and any link into the clone's `skills/` is removed once its skill no longer exists. |
| `~/.codex/agents/*.toml`, `~/.codex/skills/*` | The same for Codex. Continuing an agent that already did the work (fix rounds, adjustments) hasn't been tried in Codex; there the skills start a new agent of that role. |
| `~/.gemini/config/plugins/belay/` | Antigravity's copy of a clone's `antigravity/`, written by `agy plugin install`, replaced whole by installing again, and removed by `agy plugin uninstall belay`; its skills and agents load under their bare names. The scripts never write under `~/.gemini`. Removing it leaves an empty `~/.gemini/antigravity-cli/plugin_data/belay/`, which `agy` creates while Belay is installed. |

## In each repository

| Path | Contents |
| --- | --- |
| `AGENTS.md` | Build and test commands, an optional code-metrics command (how to read its output, what counts as flagged, how complex a function may be before it is split, and, optionally, what a flagged function gets) such as dreck or any tool whose output names each function with what it measured, an optional duplication command (doppel), conventions, links to project docs. The agents receive it in their context; naming the tool only here is what keeps the agents project-neutral. |
| `.fap/<slug>/plan.md` | The whole plan, in one file written in two sittings. fap-explore writes, for a person to read before anything is built: a Status line (draft, challenged, approved), problem (what exists today and for whom), outcome, approach, decisions with the options that lost, out of scope, risks (an assumption nothing has run yet marked `tracer candidate`), and open questions. The challenge agents read it at that point. fap-slice then adds, or writes with the rest when it starts from a goal: specs (the behaviors the work must end with, numbered from `S1`), paths to read first, environment (devices, accounts, backend, and the models bullet: the model the implementer, the verifier, and the reviewer each run on, asked by fap-build on the plan's first slice; a role the bullet doesn't name runs on the CLI's default), and slices: one section each, in build order, with the header bullets a person reads (tracer, you will see) and one-line tasks that name the specs they serve, each with a `Check` sub-bullet. A file with no slices is an idea waiting to be planned. Decisions taken during the build are appended here, so briefs never depend on a conversation, and the plan review contrasts the code with it. |
| `.fap/<slug>/design/` | The agreed look for a plan that changes what the person sees: a picture per screen or state, its source file beside it when it came from a tool or a page, and `notes.md`, which says where the design lives, when it was approved, the values the screens share, and per picture what it shows, how it behaves, and what in it is sample data. Saved by fap-explore when the look is approved there, or by fap-slice; replaced by fap-build when the user redesigns a screen in the tool at a review and approves the new export. The plan lists `notes.md` and the pictures under Read first, and the checks of the screen tasks name the pictures; the agents only read it. |
| `.fap/<slug>/log.md` | Per slice: a `State` line a later session resumes from, a `Run:` line naming the CLI, the session's model, and per agent started the model it was started on (`default` or the bullet's name, as asked for) with its tool calls, tokens, and duration, implementer summary, verifier verdict, reviewer findings, commit, follow-ups. |
| `.fap/<slug>/verification.md` | Record of every check, and the final check of each spec, written by the verifier. |
| `.fap/<slug>/verification/` | Captures the verifier saves as evidence, when a check needs them; `verification.md` points to them. |
| `.fap/<slug>/snapshots/` | The orchestrator's snapshots, self-ignored by git: `.before` and `.after*` of the working tree, and `.files`, the slice's exact file list that every brief and the commit read; and the export of a look the user redesigned in the tool, shown before it replaces `design/`. Deleted with the plan. |

## The loop per slice

```mermaid
flowchart LR
  P["plan"] --> S["snapshot the tree"]
  S --> I["implementer"]
  I --> R["reconcile the file list<br/>into .files + log.md"]
  R --> V["verifier and reviewer<br/>in parallel"]
  V -- "defects or blocking findings:<br/>fix, re-verify, re-review (max 2 rounds)" --> I
  V -- "still failing after 2 rounds" --> UR
  V -- "ok" --> UR["user review<br/>metrics groups, duplicate pairs left,<br/>adjustments, no limit"]
  UR -- "approved" --> C["commit by the orchestrator"]
  C --> T["tick tasks, close the log"]
  T -- "next slice: run again" --> S
  T -- "last slice" --> PR["reviewer's plan review<br/>over the whole diff and its metrics;<br/>verifier checks every spec"]
```

## Extending it

1. Give each piece of guidance one home. What every agent follows is `common.md`; a
   role's contract and report format is its `AGENT.md`; workflow is a skill; what is
   true of one project only goes in that project's `AGENTS.md`.
2. Keep only guidance that changes a decision, add sources for technical claims, and
   distinguish preferences from platform requirements. Nothing here names a project.
3. Keep the prompts small. Every agent run pays for its whole prompt plus the project's
   instruction files.
4. Walk through one matching request and one unrelated request; confirm the guidance
   would not broaden the task.
5. Run the checks in [AGENTS.md](../AGENTS.md). They install with `--all` into temporary
   homes, so your saved choice doesn't change what they cover.

`install.sh` and `build.sh` read the sources and `install.conf` through `lib.sh`, which
both source; change what they share there, so the picker and the install stay in step.

## Suggested reading order

1. `README.md`
2. `skills/fap-slice/references/slicing.md` and `skills/fap-build/references/templates.md`
3. `skills/fap-explore/SKILL.md`, `skills/fap-slice/SKILL.md`, then `skills/fap-build/SKILL.md`
4. `agent-sources/common.md`
5. The six `AGENT.md` files
