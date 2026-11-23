# Two-phase starship prompt.
#
# Starship renders synchronously and has no async mode (starship#301). Under
# Defender, `git status` regularly spikes to hundreds of ms, which blocked every
# Enter and tripped command_timeout. Here the prompt is painted immediately from
# the `fast` profile (no git_status); the full prompt renders in the background
# and is swapped in with `zle reset-prompt` when it finishes.
#
# Source right after `eval "$(starship init zsh)"`: this reuses that script's
# precmd/preexec hooks for exit status, duration and job count, and replaces its
# PROMPT/RPROMPT, which would otherwise re-run starship on every redraw.

typeset -g __sa_bin=${commands[starship]}
typeset -g __sa_fd=0 __sa_prompt='' __sa_rprompt='' __sa_kube_session=0

__sa_cancel() {
  (( __sa_fd )) || return 0
  zle -F $__sa_fd 2>/dev/null
  exec {__sa_fd}<&-
  __sa_fd=0
}

# Mirrors starship's own detect_files/detect_folders (current dir only), which
# can't be combined with detect_env_vars in starship.toml.
__sa_kube_update() {
  local -a hits=( (Chart.yaml|helmfile.yaml|kustomization.yaml|skaffold.yaml|Tiltfile|k8s|kubernetes|helm|charts)(N) )
  if (( __sa_kube_session || $#hits )); then
    export STARSHIP_KUBE=1
  else
    unset STARSHIP_KUBE
  fi
}

__sa_precmd() {
  __sa_cancel
  __sa_kube_update
  local -a args=(
    --terminal-width="$COLUMNS"
    --keymap="${KEYMAP:-}"
    --status="${STARSHIP_CMD_STATUS:-}"
    --pipestatus="${STARSHIP_PIPE_STATUS[*]:-}"
    --cmd-duration="${STARSHIP_DURATION:-}"
    --jobs="$STARSHIP_JOBS_COUNT"
  )
  __sa_prompt=$($__sa_bin prompt --profile fast "${args[@]}")
  __sa_rprompt=$($__sa_bin prompt --right "${args[@]}")
  exec {__sa_fd}< <($__sa_bin prompt "${args[@]}")
  zle -F $__sa_fd __sa_done
}

__sa_done() {
  local out
  IFS= read -rd '' -u $1 out
  __sa_cancel
  [[ -n $out && $out != $__sa_prompt ]] || return 0
  __sa_prompt=$out
  zle reset-prompt
}

# $3 is the command line with aliases expanded, so `k`/`ki` count as kubectl.
__sa_preexec() {
  __sa_cancel
  case ${${(z)3}[1]} in
    (kubectl|helm|helmfile|k9s|kubectx|kubens|kustomize) __sa_kube_session=1 ;;
  esac
}

autoload -Uz add-zsh-hook
add-zsh-hook precmd __sa_precmd
add-zsh-hook preexec __sa_preexec

# Single-quoted on purpose: expanding the variable at draw time means `$` or
# backticks in a directory name are never re-evaluated by prompt_subst.
PROMPT='${__sa_prompt}'
RPROMPT='${__sa_rprompt}'
