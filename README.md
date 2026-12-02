# dotfiles
My dotfiles

## Install (Ubuntu 24.04+)

```sh
git clone https://github.com/contrafy/dotfiles ~/dotfiles
~/dotfiles/install.sh
```

Run it as your own user; it uses sudo where it needs root and is safe to re-run.
It installs zsh (as the login shell) with its plugins, starship, omp, bun, fzf,
zoxide, eza, bat, ripgrep, fd, tmux, neovim, lazygit, gh, kubectl, helm, git-cow
and Docker. `wsnew` also needs [Tern](https://build.stencil.so/tern), which is
behind a waitlist and installed by hand.

Hand-edited files are symlinked into `$HOME`. `.zshrc`, `.gitconfig` and the
gh, helm and omp configs are copied once instead, and never overwritten: put
machine-local lines in `~/.zshrc`, not in this repo. Anything the script
replaces is moved to `~/.dotfiles-backup/<timestamp>/`.
