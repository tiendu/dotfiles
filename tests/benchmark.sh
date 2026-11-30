#!/usr/bin/env bash
# Informational only: compare startup on the same machine, not across runners.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-bench.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_CACHE_HOME="$tmp/home/.cache"
export XDG_DATA_HOME="$tmp/home/.local/share" XDG_STATE_HOME="$tmp/home/.local/state"
export ZDOTDIR="$HOME" HISTFILE="$HOME/.history" INPUTRC=/dev/null TERM=xterm-256color
mkdir -p "$HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME"
unset BASH_ENV ENV TMUX TMUX_PANE VIMINIT EXINIT NVIM_APPNAME
for shell in bash zsh; do
  if ! command -v "$shell" >/dev/null 2>&1; then continue; fi
  for run in 1 2 3; do
    printf '%s startup %s (first run may build caches):\n' "$shell" "$run"
    if [[ $shell == bash ]]; then
      time bash --noprofile --norc -ic 'source "$1/.bashrc"' bash "$root" >/dev/null
    else
      time zsh -fic 'source "$1/.zshrc"' zsh "$root" >/dev/null
    fi
  done
done
