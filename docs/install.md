# Installing Belay

The [README](../README.md#install) has the plugin and the one-line install. This page
has the rest: what to finish before an update, why to pick one of them for Claude Code,
updating the plugin, switching to it from the scripts, and adding Codex next to it;
then, for the scripts, where the clone goes, how an update finds it and when it stops,
installing part of it, what `build.sh` writes into your home folders, uninstalling, and
Codex; then Antigravity's plugin; and last, which model each agent runs on.

## Before you update

Before an update, finish every plan started with the version you have, including one
written and not yet built, whichever way you installed Belay. An older plan has two
files in `.fap/<slug>/`, `proposal.md` and `plan.md`, or `plan.md` alone when it was
written from a goal. The new skills and agents read `plan.md` alone and look in it for
numbered specs, which an older plan doesn't have. An idea explored but not yet planned
has only `proposal.md`: after the update, plan it as a goal, pointing `fap-slice` at
that file to read.

## The plugin

The [README](../README.md#install) gives the two commands that install the plugin and
the names its commands carry.

Pick one install for Claude Code, the plugin or the script install (the one-line install
or a clone you manage yourself), not both. With both, every skill and agent is listed
twice, bare and with `belay:`, and a skill may start either copy of an agent, so
updating one install can leave the other's copy in use.
[Switching to the plugin](#switching-to-the-plugin) removes the script install from
Claude Code in one step.

To update the plugin, first [finish your open plans](#before-you-update). Then run
`/plugin` in a session and update Belay there, or, in a shell, refresh the marketplace,
then the plugin; either way, restart running sessions afterwards. `/plugin` also removes
it.

```bash
claude plugin marketplace update belay
claude plugin update belay@belay
```

The plugin has no version number, so every commit to the repository is an update.
Claude Code keeps its own copy of the whole repository under `~/.claude/plugins/`,
scripts included, and loads only its `skills/` and `agents/`. Don't run the scripts from
that copy: `get.sh` ignores where it runs from and would add a script install next to the
plugin, and `install.sh` and `build.sh` would link the skills into a folder the next
plugin update replaces.

### Switching to the plugin

To move Claude Code from the scripts to the plugin, first
[finish your open plans](#before-you-update). Then remove the script install from Claude
Code in the clone, install the plugin and restart running sessions:

```bash
cd ~/.belay                        # or wherever your clone is
./build.sh --uninstall --claude    # removes Belay from Claude Code, keeps Codex
```

This removes the agent files and skill links `build.sh` put in `~/.claude` (see
[Uninstalling](#uninstalling)) and saves Codex's install as the selection, so the
one-line command keeps updating Codex alone. Keep the clone while Codex uses it. Without
Codex, run `./build.sh --uninstall` instead, then delete the clone.

### Codex next to the plugin

With the plugin in Claude Code, install Codex alone from a clone. Don't use the one-line
command for this: its picker opens with Claude Code ticked, and without a terminal it
installs into both.

```bash
git clone https://github.com/felipearpa/belay.git ~/.belay
~/.belay/build.sh --codex --skills flow   # writes nothing into ~/.claude
```

The choice is saved in `install.conf`, so from then on the one-line command updates
Codex alone.

## The one-line install

```bash
curl -fsSL https://raw.githubusercontent.com/felipearpa/belay/main/get.sh | bash
```

`get.sh` clones the repository into `~/.belay` and opens the picker, `install.sh`, from
that clone. To clone somewhere else, set `BELAY_HOME` for bash:

```bash
curl -fsSL https://raw.githubusercontent.com/felipearpa/belay/main/get.sh | BELAY_HOME=~/code/belay bash
```

With no terminal to show the picker on, in CI or with its output sent to a file, it
installs everything with `build.sh --all` instead. Afterwards, `~/.belay/build.sh --check`
exits 0 and prints "up to date" when the install matches your choice.

### Updating

First [finish your open plans](#before-you-update), then run the same command again to
update. It finds your clone through `BELAY_HOME`, else the skill links in your home
folders, else `~/.belay`, says which, and fast-forwards it from its origin. It then
lists every file the update would change for the choice saved in `install.conf` and
writes them when you press enter; with no terminal it writes them without asking. With
no saved choice it opens the picker instead, or, with no terminal, reinstalls everything
only when something is already installed from that clone.

The update stops before it installs anything when the clone has changes you haven't
committed (files git doesn't track don't count), commits its origin lacks, a branch that
has diverged from its origin (history rewritten upstream), no branch checked out, or a
branch with no upstream, and when the skill links point at more than one clone or at a
folder that is no longer a git clone; the message says which and what to do. The fetch
may have refreshed what git knows about the origin, but the clone's files, its HEAD, and
your home folders are unchanged. In a clone you manage yourself, `git pull` and
`./build.sh` inside it still update by hand.

## Managing the clone yourself

Clone it wherever you like and run the picker from it:

```bash
git clone https://github.com/felipearpa/belay.git
cd belay
./install.sh         # pick the CLIs and skills on one screen, then install them
./build.sh --check   # exits 0 and prints "up to date" when the install matches your choice
```

`install.sh` lists Claude Code and Codex, the flow, and any other skill, each with a tick
you change with the arrow keys and space (`a` ticks all, `n` none). It opens on the
choice saved in `install.conf` when there is one; without it, on what `build.sh` already
installed in your home folders, and on the defaults when nothing is. Enter shows every
file the install would add, overwrite, or remove; a second enter runs `build.sh` with
the matching flags (see [Installing part of it](#installing-part-of-it)), which saves the
choice, `b` goes back with your ticks, and `q` leaves without installing. Run on its own
without a terminal, it stops and points at `./build.sh --all` or the flags. Read
[What build.sh touches](#what-buildsh-touches) before you install.

The skills are linked, not copied, so keep the clone where it is: moving or deleting it
breaks them. Run `./build.sh` again after you edit or pull, then restart running
sessions. To install somewhere other than `~/.claude` and `~/.codex`, set `CLAUDE_HOME`
and `CODEX_HOME`.

## Installing part of it

With no flags and no saved choice, `build.sh` installs everything into both CLIs. Flags
choose a part instead, the same ones `install.sh` passes:

```bash
./build.sh --claude --skills flow
```

- `--claude`, `--codex`: where to install; name at least one.
- `--skills`: `flow` (fap-explore, fap-slice, fap-build and the six agents, which
  are installed only with it). Any other folder added under `skills/` is accepted by
  name.

A list you leave out is empty. `build.sh` saves the choice to `install.conf` in the
clone (git ignores it), and a later plain `./build.sh` installs the same choice again, as
the one-line command does after it pulls an update. `./build.sh --all` installs
everything and leaves `install.conf` as it is; delete the file to go back to everything
by default. Add `--dry-run` to any of these to list what the run would do, file by file,
without writing anything, `install.conf` included. An unknown flag or a name with no
source stops the run with a usage line, and an `install.conf` that doesn't read cleanly
stops it before anything is written; fix or delete the file.

Each run keeps your home folders in step with the choice: a skill you drop loses its
links, the agent files go when the flow is dropped, and a CLI you drop loses its skill
links and its agent files. `./build.sh --check` compares against the saved choice, and
`./build.sh --check --all` against everything.

## Optional tools

The tools a project's `AGENTS.md` names are installed apart from this repository, and
`build.sh` installs none.

- **Code metrics.** Today that is `dreck` (https://github.com/felipearpa/dreck), for
  F#, Kotlin and Swift. Install it as a uv tool, which puts `dreck` in `~/.local/bin` and
  fetches the Python it needs; `dreck --help` then lists the languages it reads.

  ```bash
  uv tool install git+https://github.com/felipearpa/dreck
  ```

  It starts no test run: it reads the coverage reports the project's own test command
  left, passed with `--coverage-report`, and without one prints each function's
  complexity alone. It lists every function worst first and flags none, so the
  project's `AGENTS.md` says what counts as flagged. A project names its per-change
  form:

  ```bash
  dreck --changed-functions --coverage-report <reports>   # functions the uncommitted change touched
  ```

  The project's `AGENTS.md` also names the folder dreck runs from: dreck prints file
  paths relative to it, reads `--coverage-report` paths relative to it, and with
  `--changed-functions` scores only the changes inside it. The first run in each
  language downloads that language's parser, so it needs network; later runs use the
  cached parser and work offline.

- **Duplication.** Today that is `doppel` (https://github.com/felipearpa/doppel), for
  Kotlin and Swift. Install it as a uv tool, which puts `doppel` in `~/.local/bin` and
  fetches the Python it needs; `doppel --help` then lists the languages it reads.

  ```bash
  uv tool install git+https://github.com/felipearpa/doppel
  ```

  The first run in each language downloads that language's parser, so it needs
  network; later runs use the cached parser and work offline.

  Run doppel from the repository root, naming the source folders below it, such as
  `doppel Android iOS`: it prints paths relative to where it runs. A project names its
  per-change form:

  ```bash
  doppel --changed-functions Android iOS   # pairs with a function the uncommitted change touched
  ```

  It scans the whole folder it runs from, folders git ignores included, so keep a
  second checkout out of that folder.

Both tools read and print, and neither writes a file, so they add nothing to the
project's `.gitignore`. A `.metrics/` or `.doppel/` folder left by a tool used before
them, and its `.gitignore` line, can be deleted.

## What build.sh touches

`build.sh` writes into your home folder, into the CLIs and items you chose (see
[Installing part of it](#installing-part-of-it); everything by default). Before anything
is written, `install.sh` shows a confirmation screen: one line per file it changes,
marked `overwrite`, `remove` or `new` in that order, and a count of the `unchanged` ones,
from `./build.sh --dry-run` with the same flags, so the second enter writes exactly that
list. A list longer than the terminal scrolls with the arrow keys. An `overwrite` of an
agent file `build.sh` didn't generate says "no backup": the file is replaced and its old
content is gone, so copy it first or untick it. Before you run `build.sh`, know that it:

- **Writes agent files.** With the flow, one `~/.claude/agents/<name>.md` per agent in
  the README's [Agents](../README.md#the-pieces) table, and the same six as
  `~/.codex/agents/*.toml`, each starting with a line that names the clone it was
  generated from, such as "Generated from ~/.belay by build.sh". A file there with the
  same name is overwritten. A file in those folders that this clone's `build.sh` generated
  earlier is deleted when its agent no longer exists here, the flow isn't chosen, or its
  CLI isn't; one whose line names another clone is left alone.
- **Links skills.** One symlink per chosen skill in `~/.claude/skills/` and
  `~/.codex/skills/`. An existing symlink with the same name is repointed at this clone;
  a real folder with the same name is left alone and reported. A symlink `build.sh`
  made, named after a skill and pointing at that skill in this clone, is deleted when
  the skill or its CLI isn't chosen, and any symlink into this clone's `skills/` is
  deleted once its skill no longer exists.

Nothing else in your home folders is read or written.

`./build.sh --check` changes and creates nothing; it lists what differs from the saved
choice (from everything with `--all`) and exits 1 if anything does. `./build.sh --dry-run`
writes nothing either; it lists every file the run would touch, as `install.sh` shows it.
To try the install without touching your real setup, point it at a temporary folder:
`CLAUDE_HOME="$(mktemp -d)" CODEX_HOME="$(mktemp -d)" ./build.sh`.

## Uninstalling

The one-line command doesn't uninstall; `build.sh` does, run in the clone. Preview it,
then run one of the last two:

```bash
cd ~/.belay                        # or wherever your clone is
./build.sh --uninstall --dry-run   # lists what would be removed, and removes nothing
./build.sh --uninstall             # removes Belay from Claude Code and Codex
./build.sh --uninstall --claude    # removes it from Claude Code only, and keeps Codex
```

It removes only what this clone installed: the agent files whose "Generated from" line
names this clone, and the skill links that point into it. A real file or folder with a
skill's name, an agent's file `build.sh` didn't generate, and another clone's agent files
and links stay, each named in a note; run `--uninstall` from that other clone to remove
them. `install.conf` is never read: removing from both CLIs deletes it, and
removing from one (`--claude` or `--codex`) saves what is installed in the other as the
selection, so the next update reinstalls only that one, or deletes it when nothing is.

The clone stays, and the last lines say where; delete it yourself when nothing uses it.
After uninstalling from both, the one-line command finds nothing installed: on a
terminal it opens the picker, and without one it stops and says so. With the skill links
gone it finds a clone outside `~/.belay` only through `BELAY_HOME`, so run without it,
it would clone Belay again into `~/.belay`, or update another clone when skill links into
that one remain; the uninstall warns when either applies.

## Codex

Codex is supported through the scripts. `build.sh` writes each agent as
`~/.codex/agents/<name>.toml` and links each chosen skill into `~/.codex/skills/`. The
agents name no model, so each runs on Codex's default and inherits the session's
reasoning effort. To install into Codex alone, run `./build.sh --codex --skills flow`
(see [Installing part of it](#installing-part-of-it), and
[Codex next to the plugin](#codex-next-to-the-plugin) when Claude Code has the plugin).
Run the skills the way Codex runs skills.

Two steps haven't been tried in Codex yet. One is choosing a model per agent (see
[Which model an agent runs on](#which-model-an-agent-runs-on)). The other is sending a
fix round or an adjustment to the agent that already did the work, so it keeps its
context. fap-build does this with the implementer, the verifier, and the reviewer;
Claude Code does it with SendMessage. Where the CLI can't address an agent that is
already running, the skills start a new agent of that role instead and give it the
slice's log entry and its list of changed files.

## Antigravity

Antigravity's App and CLI install Belay as a plugin from the `antigravity/` folder of a
clone, with `agy`, Antigravity's CLI. That folder holds the three skills and the six
agents made for Antigravity: each agent may read, edit and write files and run
commands, and none is offered as a main agent.

```bash
git clone https://github.com/felipearpa/belay.git ~/.belay   # or the clone you have
agy plugin install ~/.belay/antigravity
agy plugin list   # "belay (enabled)", source antigravity, "3 skills, 6 agents"
```

Antigravity copies the folder into `~/.gemini/config/plugins/belay/` and loads it from
there. The names carry no `belay:` prefix: the skills are `/fap-explore`, `/fap-slice`
and `/fap-build`, and a session starts an agent by its bare name. The agents name no
model, so each runs on Antigravity's default; choosing one per agent hasn't been tried
(see [Which model an agent runs on](#which-model-an-agent-runs-on)). As in Claude Code, a
fix round or an adjustment reaches the agent that already did the work, with its
context.

There is no update command and the plugin has no version number. First [finish your open
plans](#before-you-update). Then update the clone, with the one-line command when the
scripts installed from it and with `git pull` otherwise, then install again: the new
copy replaces the old one whole, so new files come in and removed ones go.

```bash
git -C ~/.belay pull
agy plugin install ~/.belay/antigravity
```

To remove it:

```bash
agy plugin uninstall belay   # removes ~/.gemini/config/plugins/belay/
agy plugin list              # no belay
```

`agy plugin uninstall` says "Uninstalled plugin" even for a name that isn't installed,
so `agy plugin list` is what confirms it. It leaves `~/.gemini/config/import_manifest.json`
with no imports and an empty `~/.gemini/config/plugins/`. Running `agy` with Belay
installed creates an empty `~/.gemini/antigravity-cli/plugin_data/belay/`, and a
session may create an empty `~/.gemini/sandbox/profiles/`; the removal leaves both, and
you can delete them.

Install Belay in Antigravity only from `antigravity/`, not from the repository root and
not by importing the Claude Code plugin with `agy plugin import`. What a mix leaves
depends on which came last:

- **The root last.** It replaces Belay with the converted Claude Code plugin, under the
  same name, `belay`, whose agents can't edit files or run commands and are offered as
  main agents.
- **The import last.** It only stages the Claude Code plugin, and `agy plugin list`
  names the source `claude-code`; whether a session then loads it hasn't been tried.
- **`antigravity/` last.** `agy plugin list` still names the source `claude-code`,
  while the installed files are the ones from `antigravity/`.

In each case, remove Belay and install it again:

```bash
agy plugin uninstall belay
agy plugin install ~/.belay/antigravity   # agy plugin list: source antigravity
```

The scripts don't install into Antigravity, and its copy holds no script: the one-line
command and `build.sh` never touch `~/.gemini`, so after an update, install again.

What works differently, or hasn't been tried:

- **The App and the CLI only.** Antigravity's IDE and its extensions haven't been tried.
- **The default mode.** Run sessions with no `--mode`. In print mode (`agy -p`) with
  `--mode accept-edits`, the agents may edit but not run commands, so the implementer
  stops at its first command without a report.
- **Installing from the GitHub URL** installs the repository's root, the Claude Code
  plugin converted, whose agents can't edit, even with `/tree/<branch>/antigravity` in
  the URL; install from a clone.
- **Device flows through MCP servers** haven't been tried: the agents made for
  Antigravity carry no MCP servers of their own.

## Which model an agent runs on

No agent or skill names a model. An agent runs on the CLI's default, normally the
session's model, unless the plan's Environment has a models bullet that gives its role
another. On a plan's first slice, when that bullet is missing, `fap-build` asks once
whether every agent stays on the default and, if not, which model the implementer, the
verifier, and the reviewer each run on, naming the values the CLI's agent call accepts
as the CLI lists them. It writes the answer in the bullet, the default included, and
later slices ask nothing. Ask during a plan to change a role's model and it rewrites the
bullet; when a recorded model can't be used, it stops and asks which to use. Each
slice's `Run:` line in the log names the model every agent was started on, as asked for,
not the version it resolved to.

Claude Code has two environment variables for subagents' models:

- `CLAUDE_CODE_SUBAGENT_MODEL` alone sets the default an agent runs on when nothing
  else names one, so it is what "the CLI's default" means. Claude Code's documentation
  says a model passed in the agent call, as a models bullet makes fap-build do, wins
  over it; that hasn't been tried.
- With `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` as well, every agent runs on that model
  whatever the plan says. Tried with Claude Code 2.1.346, with both set to force `opus`:
  a session on `sonnet` started an agent with `haiku` in its call, and the agent ran on
  Opus. Nothing told the session, which reported it had asked for `haiku`, so the log's
  `Run:` line names a model that didn't run. Leave force off for a plan with a models
  bullet.

Choosing a model per agent hasn't been tried in Codex or Antigravity. `fap-build` asks
only where its call to start an agent takes a model. Where the call takes none, it asks
nothing and every agent runs on the default; when the plan has a models bullet, it says
the bullet can't be applied there.
