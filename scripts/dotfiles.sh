#!/usr/bin/env bash
# Installs or updates the dotfiles of the current user on ronron, with chezmoi:
# `just dotfiles`. The dotfiles are in their own repository, tom/dotfiles
# (private), not in this one.
#
# The script clones the dotfiles in ~/dotfiles, or updates the clone. It
# installs chezmoi in ~/.local/bin when it is missing (no sudo), and
# initializes chezmoi with the clone as its source directory. Then it shows the
# changes and applies them. On ronron, chezmoi uses the server profile: fish,
# starship, Zellij and git, without the files of the workstation.
#
# DOTFILES_DIR and DOTFILES_REPO change the path of the clone and the URL of
# the repository.
set -euo pipefail

dir=${DOTFILES_DIR:-$HOME/dotfiles}
repo=${DOTFILES_REPO:-https://git.tomplanche.com/tom/dotfiles.git}
bin=$HOME/.local/bin
chezmoi=$bin/chezmoi

# The config of Zellij gets default_shell only when fish exists at apply time.
if ! command -v fish > /dev/null; then
    echo "warning: fish is not installed. Install it (sudo apt install fish), then run just dotfiles again." >&2
fi

if [ -d "$dir/.git" ]; then
    git -C "$dir" pull --ff-only
else
    git clone "$repo" "$dir"
fi

if [ ! -x "$chezmoi" ]; then
    mkdir -p "$bin"
    sh -c "$(curl -fsLS get.chezmoi.io)" -- -b "$bin"
fi

# Same as bootstrap.sh of the dotfiles: DOTFILES_SOURCE puts the path of the
# clone into the config of chezmoi (sourceDir).
if [ ! -f "$HOME/.config/chezmoi/chezmoi.toml" ]; then
    DOTFILES_SOURCE=$dir "$chezmoi" init --source "$dir"
fi

changes=$("$chezmoi" --source "$dir" status)
if [ -z "$changes" ]; then
    echo "dotfiles: no change"
    exit 0
fi
echo "dotfiles: changes (A added, M modified, R script to run):"
echo "$changes"

# chezmoi asks before it overwrites a file changed by hand: the recipe uses
# `ssh -t` for this question.
"$chezmoi" --source "$dir" apply
"$chezmoi" --source "$dir" verify
echo "dotfiles: applied"
