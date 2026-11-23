HISTFILE="$HOME/.zsh_history"
HISTSIZE=100000        # in-memory history size
SAVEHIST=100000        # how many lines to keep in the file
export EDITOR=nvim VISUAL=nvim

setopt EXTENDED_HISTORY       # timestamps etc
setopt APPEND_HISTORY         # append instead of overwrite
setopt INC_APPEND_HISTORY     # write each command immediately
setopt SHARE_HISTORY          # share history across sessions

# Nice history hygiene
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_IGNORE_DUPS       # ignore immediate duplicate
setopt HIST_IGNORE_ALL_DUPS   # drop older dupes
setopt HIST_IGNORE_SPACE      # commands starting with space not saved
setopt HIST_REDUCE_BLANKS
setopt HIST_VERIFY            # don’t auto-run expanded history lines

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
export GPG_TTY=$TTY

export CMUX_LOAD_GHOSTTY_ZSH_INTEGRATION=0

[[ -d ~/.lmstudio/bin ]] && path+=(~/.lmstudio/bin)

# --- Completion system ---
# Full compinit (with the compaudit security scan) only when .zshrc changed or
# the dump is a day old; otherwise trust the cached dump. compinit doesn't
# rewrite an unchanged dump, hence the touch.
autoload -Uz compinit
() {
  local dump=$HOME/.zcompdump
  local -a stale=( $dump(N.mh+24) )
  if [[ ! -f $dump || ~/.zshrc -nt $dump || -n $stale ]]; then
    compinit -d $dump && touch $dump
  else
    compinit -C -d $dump
  fi
}

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' 'r:|[._-]=* r:|=*'
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:*' menu no    # fzf-tab replaces the menu
zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':fzf-tab:*' switch-group '<' '>'
zstyle ':fzf-tab:complete:(cd|zd|z):*' fzf-preview 'eza -1 --color=always --icons=auto $realpath'

[[ -s ~/.bun/_bun ]] && source ~/.bun/_bun

source ~/.aliases
source ~/.functions
compdef _cd zd

export FZF_DEFAULT_COMMAND='rg --files --hidden --glob "!.git"'
export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
# --color=16 keeps fzf on the terminal palette, so it follows the omarchy theme.
export FZF_DEFAULT_OPTS='--color=16 --layout=reverse --height=40% --border'
export FZF_CTRL_T_OPTS="--preview 'bat --style=numbers --color=always {}'"

eval "$(zoxide init zsh)"
set +e

# Agents and editors spawn shells with TERM=dumb: skip prompt and line-editor plugins there.
if [[ $TERM != dumb ]]; then
  eval "$(starship init zsh)"
  source ~/.zsh/starship-async.zsh
  source ~/.zsh/fzf-tab/fzf-tab.plugin.zsh
  source <(fzf --zsh)
  source ~/.zsh/zsh-autosuggestions/zsh-autosuggestions.zsh
  source ~/.zsh/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh   # must stay last
fi
