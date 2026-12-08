#!/usr/bin/env bash
# Generates the Claude Code and Codex registrations for every agent under agent-sources/
# (from its AGENT.md and agent-sources/common.md) and links the skills under skills/ into
# each CLI's skills folder, for the selection the flags describe, else the one saved in
# install.conf, else everything, and removes what it installed earlier that the selection
# no longer holds. --dry-run lists what that run would do, file by file, and writes
# nothing. --render-agents writes only agents/, antigravity/agents/ and
# antigravity/skills/, the files committed for the Claude Code and Antigravity plugins.
# --uninstall never reads install.conf and saves the install it keeps as the selection.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
conf="$here/install.conf"
. "$here/lib.sh"
usage_line="Usage: ./build.sh [--check | --dry-run] [--all | [--claude] [--codex] [--skills flow,<skill>,...]]
       ./build.sh --uninstall [--dry-run] [--claude] [--codex]
       ./build.sh --render-agents [--check]"
usage() {
  echo "build.sh: $1" >&2
  echo "$usage_line" >&2
  exit 2
}

targeted() { in_list "$1" "$targets"; }

optional_skills="$(optional_skill_names)"

known_in_order() {
  local kind="$1" known="$2" given="$3" origin="$4" name result=""
  for name in $given; do
    in_list "$name" "$known" || usage "unknown $kind '$name' in $origin (one of: $known)"
  done
  for name in $known; do
    in_list "$name" "$given" && result+=" $name"
  done
  echo "${result# }"
}

set -f # so a name like '*' from the flags or install.conf isn't globbed
check=0; dry_run=0; all=0; ignore_conf=0; flagged=0; render_agents=0; uninstall=0; skills_given=0
targets=""; skills=""
while (( $# )); do
  case "$1" in
    --check) check=1 ;;
    --dry-run) dry_run=1 ;;
    --all) all=1; ignore_conf=1 ;;
    --render-agents) render_agents=1 ;;
    --uninstall) uninstall=1 ;;
    --claude) targets="$targets claude"; flagged=1 ;;
    --codex) targets="$targets codex"; flagged=1 ;;
    --skills)
      (( $# > 1 )) || usage "--skills needs a comma-separated list"
      skills+=" ${2//,/ }"
      flagged=1; skills_given=1; shift ;;
    *) usage "unknown option '$1'" ;;
  esac
  shift
done
(( all && flagged )) && usage "--all can't be combined with a selection"
(( check && flagged )) && usage "--check takes no selection"
(( check && dry_run )) && usage "--check and --dry-run can't be combined"
if (( uninstall )); then
  (( check || all || render_agents || skills_given )) && usage "--uninstall takes no other option than --dry-run, --claude or --codex"
  removed_from="$(known_in_order target "claude codex" "${targets:-claude codex}" "the flags")"
  targets=""; flagged=0; ignore_conf=1
fi
if (( render_agents )); then
  (( dry_run || all || flagged )) && usage "--render-agents takes no other option than --check"
  ignore_conf=1
fi

if (( flagged )); then
  origin="the flags"
elif (( ! ignore_conf )) && [[ -f "$conf" ]]; then
  origin="install.conf"
  read_selection "$conf" || {
    echo "build.sh: $conf couldn't be read${selection_error:+ ($selection_error)}; fix it or delete it, then run build.sh again" >&2
    exit 1
  }
else
  origin=""
  targets="claude codex"; skills="flow $optional_skills"
fi
targets="$(known_in_order target "claude codex" "$targets" "$origin")" || exit 2
skills="$(known_in_order skill "flow $optional_skills" "$skills" "$origin")" || exit 2
[[ -n "$targets" ]] || usage "no target in $origin; add --claude, --codex, or both"

save_selection() { printf 'targets="%s"\nskills="%s"\n' "$1" "$2" > "$conf"; }

if (( flagged && ! dry_run )); then
  save_selection "$targets" "$skills"
elif [[ "$origin" == install.conf ]]; then
  echo "using the selection in $conf"
fi

skill_folders="$(skill_folders_of "$skills")"
set +f

if (( render_agents )); then
  notice="Generated from agent-sources/ $generated_mark"
else
  notice="Generated from $(shown_path "$here") $generated_mark"
fi
stale=0

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

strip_frontmatter() {
  local file="$1"
  awk '
    NR == 1 && $0 == "---" { in_fm = 1; next }
    in_fm { if ($0 == "---") in_fm = 0; next }
    !started && $0 == "" { next }
    { started = 1; print }
  ' "$file"
}

# A double-quoted string with \ and " escaped reads the same in YAML and TOML.
quoted() {
  local s="${1//\\/\\\\}"
  printf '"%s"' "${s//\"/\\\"}"
}

prompt_body() {
  strip_frontmatter "$1" | awk -v cf="$here/agent-sources/common.md" '
    $0 == "{{common}}" { while ((getline line < cf) > 0) print line; close(cf); next }
    { print }
  '
}

render_claude() {
  printf -- '---\n# %s\nname: %s\ndescription: %s\n' "$notice" "$name" "$(quoted "$description")"
  [[ -n "$tools" ]] && printf 'tools: %s\n' "$tools"
  printf -- '---\n\n%s\n' "$body"
}

# Without these keys Antigravity gives an agent read-only tools and offers it as a main
# agent; Claude Code can't load them.
render_antigravity() {
  tools="" render_claude | awk 'NR == 2 { print; print "tools: [read_file, edit_file, write_file, run_command, manage_task, search_web]"; print "subagent: true"; print "mainAgent: false"; next } { print }'
}

render_codex() {
  printf '# %s\nname = "%s"\ndescription = %s\n' "$notice" "$name" "$(quoted "$description")"
  printf "\ndeveloper_instructions = '''\n%s\n'''\n" "$body"
}

nothing_changes="Nothing changes: the install already matches this selection."
planned_rows="$tmp/planned-rows"
planned_notes="$tmp/planned-notes"
: > "$planned_rows"; : > "$planned_notes"
planned() {
  (( dry_run )) || return 0
  printf '%s\t%s\t%s\t%s\n' "$1" "$(shown_path "$2")" "${3:-}" "$2" >> "$planned_rows"
}
note() {
  if (( dry_run )); then echo "note: $1" >> "$planned_notes"; else echo "note: $1"; fi
}
print_planned() {
  awk -F '\t' -v claude="$claude_home/" -v codex="$codex_home/" \
      -v shown_claude="$(shown_path "$claude_home")" -v shown_codex="$(shown_path "$codex_home")" '
    BEGIN { rank["overwrite"] = 1; rank["remove"] = 2; rank["new"] = 3; rank["unchanged"] = 4 }
    {
      row[rank[$1], ++count[rank[$1]]] = $0
      if (length($2) > width) width = length($2)
      if ($1 == "unchanged") next
      changes++
      if (index($4, claude) == 1) claude_changed = 1
      if (index($4, codex) == 1) codex_changed = 1
    }
    END {
      for (r = 1; r <= 4; r++)
        for (i = 1; i <= count[r]; i++) {
          split(row[r, i], field, "\t")
          if (field[3] == "") printf "%-10s %s\n", field[1], field[2]
          else printf "%-10s %-*s  %s\n", field[1], width, field[2], field[3]
        }
    }
    END {
      while ((getline line < notes) > 0) print line
      if (!changes) { print nothing_changes; exit }
      if (!claude_changed) print "Nothing is written to " shown_claude "."
      if (!codex_changed) print "Nothing is written to " shown_codex "."
    }
  ' notes="$planned_notes" nothing_changes="$nothing_changes" "$planned_rows"
}

exists() { [[ -e "$1" || -L "$1" ]]; }

finish_check() {
  (( stale == 0 )) && echo "up to date"
  exit $stale
}

place() {
  local rendered="$1" target="$2" overwrite_remark="${3:-}" status=overwrite
  if cmp -s "$rendered" "$target"; then planned unchanged "$target"; return; fi
  exists "$target" || { status=new; overwrite_remark=""; }
  if (( check )); then echo "stale: $target"; stale=1
  elif (( dry_run )); then planned "$status" "$target" "$overwrite_remark"
  else mkdir -p "$(dirname "$target")"; cp "$rendered" "$target"; echo "wrote $target"; fi
}

removals=0
remove_placed() {
  local path="$1" reason="$2"
  removals=$(( removals + 1 ))
  if (( check )); then echo "stale: $path ($reason)"; stale=1
  elif (( dry_run )); then planned remove "$path" "($reason)"
  else rm "$path"; echo "removed $path ($reason)"; fi
}

home_of() { if [[ "$1" == claude ]]; then echo "$claude_home"; else echo "$codex_home"; fi; }
when_targeted() { if targeted "$1"; then echo "$2"; fi; }

agent_overwrite_remark() {
  [[ -f "$1" ]] && ! is_generated "$1" && echo "(not from build.sh; no backup)"
}

names=""
render_into_tmp() {
  local agent_md dir name description tools body
  [[ -f "$here/agent-sources/common.md" ]] || { echo "Missing agent-sources/common.md" >&2; exit 1; }
  for agent_md in "$here"/agent-sources/*/AGENT.md; do
    dir="$(dirname "$agent_md")"
    name="$(frontmatter_value name "$agent_md")"
    description="$(frontmatter_value description "$agent_md")"
    ! grep -q '^model: ' "$agent_md" || { echo "$agent_md: agents name no model; every agent inherits the session's" >&2; exit 1; }
    tools="$(frontmatter_value tools "$agent_md")"
    [[ -n "$name" && -n "$description" ]] || { echo "$agent_md frontmatter needs name and description" >&2; exit 1; }
    [[ "$name" == "$(basename "$dir")" ]] || { echo "$agent_md: name must match its folder" >&2; exit 1; }
    case "$description" in
      \"* | \'* | \>* | \|*) echo "$agent_md: write the description unquoted on one line; build.sh quotes it" >&2; exit 1 ;;
      *": "* | *" #"*) echo "$agent_md: the description can't hold ': ' or ' #'; YAML reads them as structure" >&2; exit 1 ;;
    esac
    grep -q '^{{common}}$' "$agent_md" || { echo "$agent_md: needs a {{common}} line" >&2; exit 1; }
    body="$(prompt_body "$agent_md")"
    if [[ "$body" == *"'''"* ]]; then
      echo "$name: the prompt contains ''' which a TOML literal string can't hold" >&2; exit 1
    fi
    render_claude > "$tmp/$name.md"
    render_codex > "$tmp/$name.toml"
    render_antigravity > "$tmp/$name.agy.md"
    names="${names:+$names }$name"
  done
}

removal_reason="not selected"
agent_sources=""
for agent_md in "$here"/agent-sources/*/AGENT.md; do
  agent_sources+=" $(basename "$(dirname "$agent_md")")"
done

remove_unselected_agents() {
  local folder="$1" extension="$2" wanted="$3" only_from_clone="${4:-}" generated base
  for generated in "$folder"/*."$extension"; do
    [[ -f "$generated" ]] || continue
    is_generated "$generated" "$only_from_clone" || continue
    base="$(basename "${generated%.*}")"
    in_list "$base" "$wanted" && continue
    if in_list "$base" "$agent_sources"; then remove_placed "$generated" "$removal_reason"
    else remove_placed "$generated" "no agent source"; fi
  done
}

remove_unselected_links() {
  local folder="$1" wanted="$2" link
  for link in "$folder"/*; do
    links_into_clone "$link" || continue
    if [[ ! -e "$link" ]]; then remove_placed "$link" "skill removed"
    elif is_clone_link "$link" && ! in_list "$(basename "$link")" "$wanted"; then
      remove_placed "$link" "$removal_reason"
    fi
  done
}

# Each plugin loads its agents folder as committed in git and takes any file there for an
# agent; git ignores .DS_Store.
write_agents() {
  local dir="$1" suffix="$2" entry
  for name in $names; do
    place "$tmp/$name$suffix" "$dir/$name.md"
  done
  remove_unselected_agents "$dir" md "$names"
  for entry in "$dir"/* "$dir"/.[!.]* "$dir"/..?*; do
    exists "$entry" || continue
    [[ "$(basename "$entry")" != .DS_Store ]] || continue
    if [[ -f "$entry" && "$entry" == *.md ]]; then
      in_list "$(basename "$entry" .md)" "$names" && continue
      is_generated "$entry" && continue
    fi
    if (( check )); then echo "foreign: $entry (not rendered from agent-sources/)"; stale=1
    else note "$entry is not rendered from agent-sources/ and the plugin would load it as an agent; left alone"; fi
  done
}

files_in() { (cd "$1" && find . -type f ! -name .DS_Store | sed 's|^\./||' | sort); }

# Antigravity's install refuses a link out of the plugin's folder, so it gets copies.
copy_skills() {
  local dir="$1" file entry
  if exists "$dir"; then
    while IFS= read -r entry; do
      if [[ -L "$entry" ]]; then remove_placed "$entry" "a link"
      else remove_placed "$entry" "neither a file nor a folder"; fi
    done < <(find "$dir" ! -type f ! -type d)
  fi
  while IFS= read -r file; do
    place "$here/skills/$file" "$dir/$file"
  done < <(files_in "$here/skills")
  [[ -d "$dir" && ! -L "$dir" ]] || return 0
  while IFS= read -r file; do
    [[ -f "$here/skills/$file" ]] || remove_placed "$dir/$file" "no skill source"
  done < <(files_in "$dir")
}

if (( render_agents )); then
  render_into_tmp
  write_agents "$here/agents" .md
  write_agents "$here/antigravity/agents" .agy.md
  copy_skills "$here/antigravity/skills"
  (( check )) && finish_check
  exit 0
fi

extension_of() { if [[ "$1" == claude ]]; then echo md; else echo toml; fi; }
cli_name() { if [[ "$1" == claude ]]; then echo "Claude Code"; else echo Codex; fi; }

installed_selection() {
  local home="$1" extension="$2" skill list=""
  for skill in flow $optional_skills; do
    if has_skill_link "$home" "$(skill_folders_of "$skill")" \
        || { [[ "$skill" == flow ]] && has_generated_agent "$home" "$extension" "$here"; }; then
      list="${list:+$list }$skill"
    fi
  done
  echo "$list"
}

note_what_stays() {
  local home="$1" extension="$2" folder path
  for folder in $(skill_folders_of "flow $optional_skills"); do
    path="$home/skills/$folder"
    if [[ -L "$path" ]]; then
      if ! links_into_clone "$path"; then
        note "$(shown_path "$path") links to $(readlink "$path"), not into this clone; left alone (run --uninstall from that clone to remove it)"
      fi
    elif [[ -e "$path" ]]; then
      note "$(shown_path "$path") is not a link build.sh made; left alone"
    fi
  done
  for path in "$home"/agents/*."$extension"; do
    [[ -f "$path" ]] || continue
    if ! is_generated "$path"; then
      if in_list "$(basename "$path" ".$extension")" "$agent_sources"; then
        note "$(shown_path "$path") wasn't generated by build.sh; left alone"
      fi
    elif ! is_generated "$path" "$here"; then
      note "$(shown_path "$path") was generated from $(notice_clone "$path"), not this clone; left alone (run --uninstall from that clone to remove it)"
    fi
  done
}

# The clones other than this one that get.sh's update would find through the fap-* skill
# links, one per line, each as the first link into it spells it.
other_linked_clones() {
  local link target clone kept others=""
  for link in "$claude_home"/skills/fap-* "$codex_home"/skills/fap-*; do
    [[ -L "$link" ]] || continue
    target="$(readlink "$link")"
    [[ "$target" == /*/skills/"$(basename "$link")" ]] || continue
    clone="${target%/skills/*}"
    same_folder "$clone" "$here" && continue
    while IFS= read -r kept; do
      [[ -n "$kept" ]] && same_folder "$clone" "$kept" && continue 2
    done <<< "$others"
    others+="$clone"$'\n'
  done
  printf '%s' "$others"
}

is_default_clone() { same_folder "$HOME/.belay" "$here"; }

if (( uninstall )); then
  removal_reason="uninstall"
  nothing_changes="Nothing to remove: build.sh installed nothing there."
  kept=""
  for cli in claude codex; do
    if ! in_list "$cli" "$removed_from"; then kept="$cli"; continue; fi
    home="$(home_of "$cli")"
    remove_unselected_agents "$home/agents" "$(extension_of "$cli")" "" "$here"
    remove_unselected_links "$home/skills" ""
    note_what_stays "$home" "$(extension_of "$cli")"
  done

  kept_skills=""
  [[ -z "$kept" ]] || kept_skills="$(installed_selection "$(home_of "$kept")" "$(extension_of "$kept")")"
  conf_line=""
  if [[ -n "$kept_skills" ]]; then
    if (( dry_run )); then
      conf_line="Would save $(cli_name "$kept")'s install as the selection in $conf: --$kept --skills ${kept_skills// /,}"
    else
      save_selection "$kept" "$kept_skills"
      conf_line="Saved $(cli_name "$kept")'s install as the selection in $conf (--$kept --skills ${kept_skills// /,}); a plain ./build.sh reapplies it."
    fi
  elif exists "$conf"; then
    if (( dry_run )); then conf_line="Would delete $conf, unread."
    else rm -f "$conf"; conf_line="Deleted $conf."; fi
  fi

  if (( dry_run )); then print_planned
  elif (( removals == 0 )); then echo "$nothing_changes"; fi
  [[ -z "$conf_line" ]] || echo "$conf_line"
  if [[ -n "$kept_skills" ]]; then
    echo "The clone stays at $(shown_path "$here"); $(cli_name "$kept")'s install still uses it."
  else
    echo "The clone stays at $(shown_path "$here"); delete it yourself if you no longer need it."
  fi
  links_left=0
  if [[ -n "$kept" ]] && has_skill_link "$(home_of "$kept")" "$(skill_folders_of "flow $optional_skills")"; then links_left=1; fi
  others="$(other_linked_clones)"
  if (( ! links_left )) && { [[ -n "$others" ]] || ! is_default_clone; }; then
    echo "warning: with no skill link into this clone left, the one-line command finds it only through BELAY_HOME;"
    if [[ -z "$others" ]]; then
      echo "  without it, it turns to ~/.belay, cloning Belay a second time when nothing is there. Pass"
    elif [[ "$others" == *$'\n'* ]]; then
      echo "  without it, it stops, since the skill links left point into more than one other clone. Pass"
    else
      echo "  without it, it updates $(shown_path "$others"), which the skill links left point into. Pass"
    fi
    echo "  BELAY_HOME=$(shown_path "$here") to bash, or run ./build.sh in this clone."
  fi
  (( dry_run || removals == 0 )) || echo "Restart running sessions to load the changes."
  exit 0
fi

if in_list flow "$skills"; then
  render_into_tmp
  for name in $names; do
    if targeted claude; then place "$tmp/$name.md" "$claude_home/agents/$name.md" "$(agent_overwrite_remark "$claude_home/agents/$name.md")"; fi
    if targeted codex; then place "$tmp/$name.toml" "$codex_home/agents/$name.toml" "$(agent_overwrite_remark "$codex_home/agents/$name.toml")"; fi
    (( dry_run || check )) || echo "$name: $(wc -w < "$tmp/$name.md" | tr -d ' ') words"
  done
fi

remove_unselected_agents "$claude_home/agents" md "$(when_targeted claude "$names")" "$here"
remove_unselected_agents "$codex_home/agents" toml "$(when_targeted codex "$names")" "$here"

link_into_clone() {
  local target="$1" source="$here/skills/$(basename "$1")"
  if [[ -L "$target" ]]; then
    if is_clone_link "$target"; then planned unchanged "$target"; return; fi
    if (( check )); then echo "stale: $target links elsewhere"; stale=1
    elif (( dry_run )); then planned overwrite "$target" "(links elsewhere; repointed into this clone)"
    else ln -sfn "$source" "$target"; echo "linked $target"; fi
  elif [[ -e "$target" ]]; then
    note "$(shown_path "$target") exists and is not a link; left alone"
  elif (( check )); then
    echo "stale: $target missing"; stale=1
  elif (( dry_run )); then
    planned new "$target" "→ link into this clone"
  else
    mkdir -p "$(dirname "$target")"; ln -s "$source" "$target"; echo "linked $target"
  fi
}

for cli in claude codex; do
  cli_skills="$(home_of "$cli")/skills"
  wanted="$(when_targeted "$cli" "$skill_folders")"
  for skill in $wanted; do
    link_into_clone "$cli_skills/$skill"
  done
  remove_unselected_links "$cli_skills" "$wanted"
done

(( check )) && finish_check
if (( dry_run )); then
  print_planned
  exit 0
fi
(( flagged )) && echo "Saved the selection to $conf; a plain ./build.sh reapplies it."
echo "Restart running sessions to load the changes."
