# Tern loads its zsh integration (command marks, lenses, native prompt) through
# these variables and unsets them before .zshrc runs, so a bare `exec zsh` comes
# back without it. Keep them, unexported, for `ez` in ~/.functions to hand over.
if [[ -o interactive && $TERM_PROGRAM == tern && -n ${KITTY_SHELL_INTEGRATION-} &&
      -r ${TERMINFO:h}/shell-integration/zsh/.zshenv ]]; then
  typeset -ga __tern_handoff=(
    ZDOTDIR=${TERMINFO:h}/shell-integration/zsh
    ${ZDOTDIR+KITTY_ORIG_ZDOTDIR=$ZDOTDIR}
    KITTY_SHELL_INTEGRATION=$KITTY_SHELL_INTEGRATION
    ${TERN_PROMPT_FILE+TERN_PROMPT_FILE=$TERN_PROMPT_FILE}
    ${TERN_PROMPT_ENV+TERN_PROMPT_ENV=$TERN_PROMPT_ENV}
    ${TERN_PROMPT_COLUMNS+TERN_PROMPT_COLUMNS=$TERN_PROMPT_COLUMNS}
    ${TERN_PATH_PREPEND+TERN_PATH_PREPEND=$TERN_PATH_PREPEND}
  )
fi
