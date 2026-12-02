#!/usr/bin/env bash
# Sets up a fresh Ubuntu (24.04+) machine from this repo: packages, CLI tools,
# zsh plugins, and dotfiles in $HOME. Safe to re-run.
#
#   git clone https://github.com/contrafy/dotfiles ~/dotfiles && ~/dotfiles/install.sh
set -euo pipefail

DOTFILES=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
BIN=$HOME/.local/bin
BACKUP=$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)

# Hand-edited files: symlinked, so an edit on any machine lands in the repo.
LINKS=(
  .zshenv .zprofile .aliases .functions .tmux.conf
  .zsh/starship-async.zsh
  .config/starship.toml .config/nvim .config/ghostty
  .agents/AGENTS.md
)
# Copied once and never overwritten. .zshrc takes machine-local lines that must
# not reach this public repo; the rest are rewritten by their own tools (git,
# gh, helm, omp), which through a link could write credentials into the repo.
SEEDS=(
  .zshrc .gitconfig
  .config/gh/config.yml .config/helm/repositories.yaml
  .omp/agent/config.yml
)
ZSH_PLUGINS=(
  zsh-users/zsh-autosuggestions
  zsh-users/zsh-syntax-highlighting
  Aloxaf/fzf-tab
)
APT_PACKAGES=(
  zsh git curl ca-certificates gnupg unzip tar
  tmux ripgrep fd-find bat eza zoxide jq bpytop python3
  build-essential # compiles nvim-treesitter parsers
)

log() { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die() {
  printf '\033[1;31mxx\033[0m %s\n' "$*" >&2
  exit 1
}

# Tag of a GitHub repo's latest release, read from the redirect (no API rate limit).
latest_tag() {
  local url
  url=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest")
  echo "${url##*/}"
}

# Downloads a tarball and installs one member of it to $BIN.
install_from_tarball() {
  local url=$1 member=$2 name=$3 tmp
  tmp=$(mktemp -d)
  curl -fsSL "$url" | tar -xz -C "$tmp"
  install -m 755 "$tmp/$member" "$BIN/$name"
  rm -rf "$tmp"
}

backup() {
  mkdir -p "$BACKUP/$(dirname "$1")"
  mv "$HOME/$1" "$BACKUP/$1"
  warn "moved the existing ~/$1 to $BACKUP/$1"
}

link() {
  local src=$DOTFILES/$1 dst=$HOME/$1
  [[ -L $dst && $(readlink "$dst") == "$src" ]] && return
  if [[ -e $dst || -L $dst ]]; then backup "$1"; fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
}

seed() {
  local src=$DOTFILES/$1 dst=$HOME/$1
  if [[ -L $dst ]]; then
    backup "$1"
  elif [[ -e $dst ]]; then
    cmp -s "$src" "$dst" || warn "kept ~/$1, which differs from the repo copy: diff $src $dst"
    return
  fi
  mkdir -p "$(dirname "$dst")"
  cp "$src" "$dst"
}

preflight() {
  if [[ $(uname -s) != Linux ]] || ! command -v apt-get >/dev/null; then
    die "this script supports Ubuntu (apt) only"
  fi
  [[ $EUID -ne 0 ]] || die "run as your own user; the script calls sudo where it needs root"
  case $(uname -m) in
    x86_64) ARCH=x86_64 GOARCH=amd64 ;;
    aarch64 | arm64) ARCH=arm64 GOARCH=arm64 ;;
    *) die "unsupported architecture $(uname -m)" ;;
  esac
  sudo -v
  USER=${USER:-$(id -un)}
  mkdir -p "$BIN"
  export PATH="$BIN:$HOME/.bun/bin:$PATH"
}

install_apt_packages() {
  log "apt packages"
  sudo apt-get update -qq
  sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${APT_PACKAGES[@]}"
  # Debian ships these two under other names.
  ln -sf "$(command -v batcat)" "$BIN/bat"
  ln -sf "$(command -v fdfind)" "$BIN/fd"
}

install_dotfiles() {
  log "dotfiles"
  local f
  for f in "${LINKS[@]}"; do link "$f"; done
  for f in "${SEEDS[@]}"; do seed "$f"; done
}

install_zsh_plugins() {
  log "zsh plugins"
  local repo dir
  for repo in "${ZSH_PLUGINS[@]}"; do
    dir=$HOME/.zsh/${repo#*/}
    if [[ -d $dir/.git ]]; then
      git -C "$dir" pull -q --ff-only
    else
      if [[ -e $dir ]]; then backup ".zsh/${repo#*/}"; fi
      git clone -q --depth 1 "https://github.com/$repo" "$dir"
    fi
  done
}

# Release builds: Ubuntu's fzf (no `fzf --zsh` before 0.48) and nvim (below
# LazyVim's minimum) are too old, and lazygit/helm/kubectl are not packaged.
install_release_tools() {
  local tag
  if [[ ! -x $BIN/fzf ]]; then
    log "fzf"
    tag=$(latest_tag junegunn/fzf)
    install_from_tarball "https://github.com/junegunn/fzf/releases/download/$tag/fzf-${tag#v}-linux_$GOARCH.tar.gz" fzf fzf
  fi
  if [[ ! -x $BIN/nvim ]]; then
    log "neovim"
    rm -rf "$HOME/.local/opt/nvim"
    mkdir -p "$HOME/.local/opt/nvim"
    curl -fsSL "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$ARCH.tar.gz" |
      tar -xz -C "$HOME/.local/opt/nvim" --strip-components=1
    ln -sf "$HOME/.local/opt/nvim/bin/nvim" "$BIN/nvim"
  fi
  if [[ ! -x $BIN/lazygit ]]; then
    log "lazygit"
    tag=$(latest_tag jesseduffield/lazygit)
    install_from_tarball "https://github.com/jesseduffield/lazygit/releases/download/$tag/lazygit_${tag#v}_linux_$ARCH.tar.gz" lazygit lazygit
  fi
  if [[ ! -x $BIN/helm ]]; then
    log "helm"
    tag=$(latest_tag helm/helm)
    install_from_tarball "https://get.helm.sh/helm-$tag-linux-$GOARCH.tar.gz" "linux-$GOARCH/helm" helm
  fi
  if [[ ! -x $BIN/kubectl ]]; then
    log "kubectl"
    tag=$(curl -fsSL https://dl.k8s.io/release/stable.txt)
    curl -fsSLo "$BIN/kubectl" "https://dl.k8s.io/release/$tag/bin/linux/$GOARCH/kubectl"
    chmod 755 "$BIN/kubectl"
  fi
}

install_vendor_scripts() {
  if [[ ! -x $BIN/starship ]]; then
    log "starship"
    curl -fsSL https://starship.rs/install.sh | sh -s -- -y -b "$BIN"
  fi
  if [[ ! -x $BIN/omp ]]; then
    log "omp"
    curl -fsSL https://omp.sh/install | sh
  fi
  if [[ ! -x $HOME/.bun/bin/bun ]]; then
    log "bun"
    # A neutral SHELL stops the installer from appending PATH lines to ~/.zshrc,
    # which already sets them.
    curl -fsSL https://bun.sh/install | SHELL=/bin/sh bash
    IS_BUN_AUTO_UPDATE=true SHELL=zsh "$HOME/.bun/bin/bun" completions >/dev/null 2>&1 || warn "bun completions failed"
  fi
}

# git-cow (used by wsnew) ships no release binaries and needs Rust 1.89+,
# newer than Ubuntu's cargo, so it builds with a rustup toolchain.
install_git_cow() {
  [[ -x $BIN/git-cow ]] && return
  log "git-cow"
  if [[ ! -x $HOME/.cargo/bin/cargo ]]; then
    curl -fsSL https://sh.rustup.rs | sh -s -- -y --profile minimal --no-modify-path
  fi
  "$HOME/.cargo/bin/cargo" install --locked --root "$HOME/.local" git-cow
}

# https://github.com/cli/cli/blob/trunk/docs/install_linux.md
install_gh() {
  dpkg -s gh >/dev/null 2>&1 && return
  log "gh"
  local keyring=/etc/apt/keyrings/githubcli-archive-keyring.gpg
  sudo mkdir -p -m 755 /etc/apt/keyrings
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee "$keyring" >/dev/null
  sudo chmod go+r "$keyring"
  echo "deb [arch=$(dpkg --print-architecture) signed-by=$keyring] https://cli.github.com/packages stable main" |
    sudo tee /etc/apt/sources.list.d/github-cli.list >/dev/null
  sudo apt-get update -qq
  sudo apt-get install -y -qq gh
}

# https://docs.docker.com/engine/install/ubuntu/
install_docker() {
  if ! dpkg -s docker-ce >/dev/null 2>&1; then
    log "docker"
    local conflicts
    conflicts=$(dpkg --get-selections docker.io docker-compose docker-compose-v2 docker-doc docker-buildx podman-docker containerd runc 2>/dev/null | cut -f1)
    if [[ -n $conflicts ]]; then
      # shellcheck disable=SC2086 # one package name per word
      sudo apt-get remove -y -qq $conflicts
    fi
    sudo install -m 0755 -d /etc/apt/keyrings
    sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    sudo chmod a+r /etc/apt/keyrings/docker.asc
    # shellcheck disable=SC1091 # /etc/os-release exists on every target
    sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
    sudo apt-get update -qq
    sudo apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
  fi
  id -nG "$USER" | grep -qw docker || sudo usermod -aG docker "$USER"
}

# Installs the plugin versions pinned in lazy-lock.json; `sync` would rewrite the
# lockfile, which is a link into this repo.
install_nvim_plugins() {
  log "neovim plugins"
  nvim --headless "+Lazy! restore" +qa || warn "neovim plugin install failed; open nvim to retry"
}

set_login_shell() {
  local zsh_path
  zsh_path=$(command -v zsh)
  [[ $(getent passwd "$USER" | cut -d: -f7) == "$zsh_path" ]] && return
  log "login shell -> $zsh_path"
  sudo chsh -s "$zsh_path" "$USER"
}

main() {
  preflight
  install_apt_packages
  install_dotfiles
  install_zsh_plugins
  install_release_tools
  install_vendor_scripts
  install_git_cow
  install_gh
  install_docker
  install_nvim_plugins
  set_login_shell
  log "done. Log out and back in for zsh and the docker group, then run omp and gh auth login."
}

main "$@"
