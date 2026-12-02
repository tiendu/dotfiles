#!/usr/bin/env bash
# No package installs; use an isolated home and a private tmux server.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-check.XXXXXXXX")
socket="dotfiles-check-$$"
cleanup() {
  if command -v tmux >/dev/null 2>&1; then
    tmux -L "$socket" kill-server >/dev/null 2>&1 || :
  fi
  rm -rf -- "$tmp"
}
trap cleanup EXIT
export HOME="$tmp/home with spaces"
export XDG_CONFIG_HOME="$HOME/.config" XDG_CACHE_HOME="$HOME/.cache"
export XDG_DATA_HOME="$HOME/.local/share" XDG_STATE_HOME="$HOME/.local/state"
export HISTFILE="$HOME/.history" INPUTRC=/dev/null ZDOTDIR="$HOME"
export TERM=xterm-256color
mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME"
# Force a predictable locale without assuming a particular UTF-8 locale exists.
export LC_ALL=C
if locale -a 2>/dev/null | grep -Eiq '^C\.utf-?8$'; then export LC_ALL=C.UTF-8
elif locale -a 2>/dev/null | grep -Eiq '^en_US\.utf-?8$'; then export LC_ALL=en_US.UTF-8; fi
unset BASH_ENV ENV TMUX TMUX_PANE VIMINIT EXINIT NVIM_APPNAME

bash "$root/tests/git.sh"

bash -n "$root/.bashrc"
bash -n "$root/tests/benchmark.sh"
bash --noprofile --norc -ic '
  source "$1/.bashrc" || exit 1
  type clipcopy clippaste config >/dev/null || exit 1
  alias g gc gb >/dev/null || exit 1
  bind -v | grep -q "set blink-matching-paren on" || exit 1
  bind -m vi-insert -p | grep -Fq '\''"jk": vi-movement-mode'\'' || exit 1
  mkcd "$HOME/test dir" && [[ $PWD == "$HOME/test dir" ]] || exit 1
  mkcd a b >/dev/null 2>&1 && exit 1
  extract missing >/dev/null 2>&1 && exit 1
  git init --bare -q "$HOME/.dotfiles" || exit 1
  config rev-parse --git-dir >/dev/null || exit 1
  printf abc > file && printf de > .hidden && mkdir child && ln -s file link || exit 1
  _directory_info || exit 1
  [[ $_dir_info == *"≡ 2 · □ 1 · 5 B"* ]] || { printf "%s\n" "$_dir_info" >&2; exit 1; }
  COLUMNS=12; _render_prompt || exit 1
  [[ $PS1 == "\\\$ " ]] || exit 1
  COLUMNS=100; _render_prompt || exit 1
  [[ $PS1 == *"❯"* ]] || exit 1
  tar -czf archive.tgz file && rm -f file && extract archive.tgz && [[ $(cat file) == abc ]] || exit 1
  source "$1/tests/files.sh" || exit 1
  exit 0
' bash "$root"
printf 'PASS: Bash syntax/startup/helpers\n'

if command -v zsh >/dev/null 2>&1; then
  zsh -n "$root/.zshrc"
  zsh -f "$root/tests/brackets.zsh" "$root"
  zsh -fic '
    source "$1/.zshrc" || exit 1
    source "$1/tests/zsh-review.zsh" || exit 1
    [[ $(bindkey -M vicmd p) == *"vi-put-after" ]] || exit 1
    [[ $(bindkey -M vicmd P) == *"vi-put-before" ]] || exit 1
    [[ $(bindkey -M viins "^V") == *"vi-quoted-insert" ]] || exit 1
    [[ $(bindkey -M viins jk) == *"vi-cmd-mode" ]] || exit 1
    (( $+functions[clipcopy] && $+functions[clippaste] && $+functions[config] )) || exit 1
    mkcd "$HOME/test zsh" && [[ $PWD == "$HOME/test zsh" ]] || exit 1
    mkcd a b >/dev/null 2>&1 && exit 1
    extract missing >/dev/null 2>&1 && exit 1
    config rev-parse --git-dir >/dev/null || exit 1
    printf abc > file && printf de > .hidden && mkdir child && ln -s file link || exit 1
    _directory_info || exit 1
    [[ $_dir_info == *"≡ 2 · □ 1 · 5 B"* ]] || { printf "%s\n" "$_dir_info" >&2; exit 1; }
    COLUMNS=12; _update_prompt || exit 1
    [[ $PROMPT == "%# " ]] || exit 1
    COLUMNS=100; _update_prompt || exit 1
    [[ $PROMPT == *"❯"* ]] || exit 1
    tar -czf archive.tgz file && rm -f file && extract archive.tgz && [[ $(cat file) == abc ]] || exit 1
    source "$1/tests/files.sh" || exit 1
    exit 0
  ' zsh "$root"
  printf 'PASS: Zsh syntax/startup/helpers/native bindings\n'
else printf 'SKIP: Zsh unavailable\n'; fi

export DOTFILES_TEST_ROOT="$root"
if command -v vim >/dev/null 2>&1; then
  vim -Nu "$root/.vimrc" -i NONE -n -es -S "$root/tests/editors.vim"
  printf 'PASS: Vim startup/options/mappings\n'
else printf 'SKIP: Vim unavailable\n'; fi
if command -v nvim >/dev/null 2>&1; then
  nvim --headless -u "$root/.config/nvim/init.lua" -i NONE -n -S "$root/tests/editors.vim"
  printf 'PASS: Neovim startup/options/mappings\n'
else printf 'SKIP: Neovim unavailable\n'; fi

if command -v tmux >/dev/null 2>&1; then
  tmux -L "$socket" -f /dev/null new-session -d -s check 'sleep 60'
  tmux -L "$socket" source-file "$root/.tmux.conf"
  fmt=$(tmux -L "$socket" show-options -gv status-left)
  tmux -L "$socket" set-window-option -t check synchronize-panes off
  [[ $(tmux -L "$socket" display-message -p -t check "$fmt") != *'SYNC ON'* ]]
  tmux -L "$socket" set-window-option -t check synchronize-panes on
  [[ $(tmux -L "$socket" display-message -p -t check "$fmt") == *'SYNC ON'* ]]
  tmux -L "$socket" set-window-option -t check synchronize-panes off
  printf 'PASS: tmux config and persistent sync warning\n'
else printf 'SKIP: tmux unavailable\n'; fi
