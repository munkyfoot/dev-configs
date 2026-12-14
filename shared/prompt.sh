# Shared prompt helpers for zsh and bash.
# Output is plain text with control characters removed; callers must still keep
# it out of prompt source (see .bash-prompt / .zsh-prompt) because branch and
# venv names may contain prompt or expansion syntax.

# Prints (venvname) when a Python virtualenv is active.
prompt_venv() {
  local name="${VIRTUAL_ENV:-}"
  name="${name%/}"
  name="${name##*/}"
  name="${name//[[:cntrl:]]/}"
  [[ -n "$name" ]] || return 1
  printf '(%s)' "$name"
}

# Use the commit ID from status when available. A label-only refresh has no
# status output, so look up HEAD only if there is no exact tag.
_dc_prompt_detached_label() {
  local tag oid="${1:-}"
  if tag="$(git --no-optional-locks describe --tags --exact-match 2>/dev/null)" &&
      [[ -n "$tag" && "$tag" != "(detached)" ]]; then
    printf '%s' "$tag"
    return
  fi
  if [[ -z "$oid" ]]; then
    oid="$(git --no-optional-locks rev-parse --verify HEAD 2>/dev/null)" || return
  fi
  [[ "$oid" != "(initial)" ]] || return 1
  printf '%s' "${oid:0:7}"
}

# Prints the current git branch or tag; appends "+" for staged and "*" for unstaged/untracked changes.
# Set DC_PROMPT_GIT=0 to skip git entirely (e.g. for very large repositories).
prompt_git() {
  [[ "${DC_PROMPT_GIT:-1}" != 0 ]] || return 1
  command -v git >/dev/null 2>&1 || return
  local status_out branch oid staged="" dirty="" line
  # --no-optional-locks avoids taking index.lock behind the user's back; ahead/behind
  # counts and rename detection are not displayed, so skip that work. Untracked mode is
  # explicit so a status.showUntrackedFiles=no config cannot hide the "*" marker.
  status_out="$(git --no-optional-locks status --porcelain=2 --branch --no-ahead-behind \
    --no-renames --untracked-files=normal --ignore-submodules=dirty 2>/dev/null)" || return

  # Read only the headers. Avoid a shell loop over every changed file.
  while IFS= read -r line; do
    case "$line" in
      '# branch.head '*) branch="${line#\# branch.head }" ;;
      '# branch.oid '*) oid="${line#\# branch.oid }" ;;
      '# '*) ;;
      *) break ;;
    esac
  done <<< "$status_out"

  # Git quotes newlines in paths, so each newline starts a new record.
  # Porcelain v2 uses "type XY" for tracked changes. A dot means unchanged
  # in the index (X) or working tree (Y). A "? " record means untracked.
  local staged_pattern=$'\n[12u] [^.]'
  local dirty_pattern=$'\n([12u] .[^.]|[?] )'
  [[ "$status_out" =~ $staged_pattern ]] && staged="+"
  [[ "$status_out" =~ $dirty_pattern ]] && dirty="*"

  if [[ -z "$branch" || "$branch" == "(detached)" ]]; then
    branch="$(_dc_prompt_detached_label "$oid")" || return
  fi

  # Zsh requests a tab between label and markers. A branch may itself end in "+".
  printf '%s%s%s%s' "${branch//[[:cntrl:]]/}" "${1:-}" "$staged" "$dirty"
}
