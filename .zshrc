# ~/.zshrc
[[ -o interactive ]] || return
typeset -U path
# Prefer GNU nano from Homebrew if installed; no mandatory dependencies.
for d in "$HOME/.local/bin" /usr/local/bin /opt/homebrew/bin; do
  [[ -d $d && :$PATH: != *":$d:"* ]] && PATH="$d:$PATH"
done
export PATH
export EDITOR=nano VISUAL=nano
export LESS='-iMQRFX'
# Apple ships Pico as nano on some macOS versions. Do not pass GNU-only flags to it.
e() {
  if [[ $(command nano --version 2>/dev/null) == *'GNU nano'* && -r $HOME/.nanorc ]]; then
    command nano --rcfile="$HOME/.nanorc" "$@"
  else
    command nano "$@"
  fi
}

##### Aliases for interactive shell
alias rm='rm -i'
alias cp='cp -i'
alias mv='mv -i'
alias l='ls'
unalias h 2>/dev/null || :
alias ta='tmux attach || tmux new'
unalias config 2>/dev/null || :
config() { command git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" "$@"; }

##### Minimal safe git aliases
alias g='git'
alias gs='git status -sb'
alias gd='git diff'
alias gds='git diff --staged'
alias ga='git add -p'
alias gc='git commit'
alias gp='git push'
alias gf='git fetch --prune'
alias gb='git branch --show-current'
alias gl='git log --oneline --decorate --graph --max-count=15'
gxi() (
  set -o pipefail
  cd "$(git rev-parse --show-toplevel)" || return
  git ls-files -ci --exclude-standard -z |
    xargs -0 sh -c '
      [ "$#" -eq 0 ] || git --literal-pathspecs rm --cached -- "$@"
    ' sh
)

##### Cross-platform clipboard
typeset -ga _clip_copy_cmd=()
typeset -ga _clip_paste_cmd=()
typeset -g _clip_backend=""

if [[ $OSTYPE == darwin* ]] \
  && (( $+commands[pbcopy] && $+commands[pbpaste] ))
then
  _clip_copy_cmd=(pbcopy)
  _clip_paste_cmd=(pbpaste)
  _clip_backend="macOS"

elif [[ -n ${WAYLAND_DISPLAY:-} ]] \
  && (( $+commands[wl-copy] && $+commands[wl-paste] ))
then
  _clip_copy_cmd=(wl-copy)
  _clip_paste_cmd=(wl-paste)
  _clip_backend="Wayland"

elif [[ -n ${DISPLAY:-} ]] && (( $+commands[xclip] )); then
  _clip_copy_cmd=(xclip -selection clipboard)
  _clip_paste_cmd=(xclip -selection clipboard -o)
  _clip_backend="X11/xclip"

elif [[ -n ${DISPLAY:-} ]] && (( $+commands[xsel] )); then
  _clip_copy_cmd=(xsel --clipboard --input)
  _clip_paste_cmd=(xsel --clipboard --output)
  _clip_backend="X11/xsel"
fi

_clip_available() {
  (( ${#_clip_copy_cmd} && ${#_clip_paste_cmd} ))
}

# Public clipboard command:
#
#   print -n "hello" | copy
#   copy README.md
#
clipcopy() {
  if ! _clip_available; then
    print -u2 -- "copy: no supported clipboard backend available"
    return 127
  fi

  if (( $# )); then
    command cat -- "$@" | command "${_clip_copy_cmd[@]}"
  else
    command "${_clip_copy_cmd[@]}"
  fi
}

alias copy='clipcopy'

##### Tiny helpers
mkcd() {
  [[ $# == 1 && -n $1 ]] || { print -u2 -- 'usage: mkcd directory'; return 2; }
  mkdir -p -- "$1" && cd -- "$1"
}

# For trusted archives only; a fresh directory is not a security sandbox.
extract() (
  if (( $# < 1 || $# > 2 )) || [[ ! -f $1 ]]; then
    printf 'usage: extract archive [new-directory]\n' >&2
    return 2
  fi
  local archive=$1
  [[ $archive == /* ]] || archive=$PWD/$archive
  case $archive in
    *.tar.gz|*.tgz|*.tar.bz2|*.tar.xz|*.tar|*.zip|*.rar) ;;
    *) printf 'Unsupported archive: %s\n' "$1" >&2; return 2 ;;
  esac
  if (( $# == 2 )); then
    # Refuse an existing destination, including a symlink. Avoid CDPATH.
    local dest=$2
    [[ $dest == /* ]] || dest=$PWD/$dest
    command mkdir -- "$dest" && builtin cd -- "$dest" || return 1
  fi
  case $archive in
    *.tar.gz|*.tgz|*.tar.bz2|*.tar.xz|*.tar) command tar -xkf "$archive" ;;
    *.zip) command unzip -n "$archive" ;;
    *.rar) command unrar x -idq -o- "$archive" ;;
  esac
)

if ! command -v watch >/dev/null 2>&1; then
  watch() (
    local interval=2 out
    if [[ ${1:-} == -n ]]; then interval=${2:-}; shift 2 || return 2; fi
    [[ $interval =~ ^[0-9]+([.][0-9]+)?$ && $interval =~ [1-9] && $# -gt 0 ]] || return 2
    while :; do
      out=$("$@" 2>&1) || :
      clear
      date
      [[ -z $out ]] || printf '%s\n' "$out"
      sleep "$interval" || return
    done
  )
fi

##### History & Shell options
HISTSIZE=10000
SAVEHIST=10000
HISTFILE=${HISTFILE:-$HOME/.zsh_history}
setopt SHARE_HISTORY HIST_FCNTL_LOCK
setopt HIST_IGNORE_ALL_DUPS HIST_FIND_NO_DUPS HIST_SAVE_NO_DUPS
setopt HIST_IGNORE_SPACE HIST_REDUCE_BLANKS HIST_NO_STORE
setopt HIST_VERIFY

# Show up to 15 recent unique matches, oldest first, retaining native event IDs.
h() {
  emulate -L zsh
  if (( $# > 1 )); then
    printf 'usage: h [pattern]\n' >&2
    return 2
  fi
  zmodload zsh/parameter || return
  local event entry pattern=${1-}
  local -A seen
  local -a results
  local -i i
  for event in ${(Onk)history}; do
    entry=${history[$event]}
    [[ -n $entry ]] || continue
    [[ $entry == h || $entry == h[[:space:]]* ]] && continue
    [[ -z ${seen[$entry]-} ]] || continue
    seen[$entry]=1
    [[ ${(L)entry} == *"${(L)pattern}"* ]] || continue
    results+=("$event"$'\t'"$entry")
    (( ${#results} >= 15 )) && break
  done
  for (( i = ${#results}; i >= 1; i-- )); do
    printf '%s\n' "${results[i]}"
  done
}


setopt AUTO_CD INTERACTIVE_COMMENTS NO_FLOW_CONTROL
bindkey -e
autoload -Uz compinit
compinit -i
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
alias ll='ls -l' la='ls -la'
alias ..='cd ..' ...='cd ../..' ....='cd ../../..' .....='cd ../../../..'
clippaste() {
  if ! _clip_available; then
    print -u2 -- 'paste: no clipboard backend (use tmux copy mode over SSH)'
    return 127
  fi
  command "${_clip_paste_cmd[@]}"
}
paste() { clippaste "$@"; }
path_entries() { print -rl -- "${path[@]}"; }
ports() {
  if (( $+commands[ss] )); then ss -lntup
  elif (( $+commands[lsof] )); then lsof -nP -iTCP -sTCP:LISTEN
  else print -u2 'ports: ss or lsof required'; return 127; fi
}
# List matching paths; optional fd/fdfind only accelerates discovery.
_find_paths() (
  set -o pipefail
  local kind=$1 pattern root finder=''
  shift
  if (( $# > 2 )); then
    printf 'usage: %s [pattern] [root]\n' "$([[ $kind == f ]] && printf ff || printf fdir)" >&2
    return 2
  fi
  pattern=${1:-}
  root=${2:-.}
  root=$(builtin cd -- "$root" >/dev/null && pwd -P) || return 1
  if command -v fd >/dev/null 2>&1; then finder=fd
  elif command -v fdfind >/dev/null 2>&1; then finder=fdfind; fi
  if [[ -n $finder ]]; then
    command "$finder" --hidden --no-ignore --exclude .git --ignore-case --fixed-strings --color never --type "$kind" -- "$pattern" "$root" | sed 's:/$::'
  else
    # Escape find's glob metacharacters; the user supplies a literal substring.
    pattern=$(printf '%s' "$pattern" | sed 's/[][\*?\\]/\\&/g') || return 1
    command find "$root" -mindepth 1 -name .git -prune -o -type "$kind" -iname "*$pattern*" -print
  fi
)
ff() { _find_paths f "$@"; }
fdir() { _find_paths d "$@"; }

# Search literal text; prefer ripgrep, otherwise use native grep.
ft() {
  if (( $# < 1 || $# > 2 )) || [[ -z $1 || $1 == *$'\n'* ]]; then
    printf 'usage: ft pattern [root] (nonempty, single-line pattern)\n' >&2
    return 2
  fi
  local pattern=$1 root=${2:-.}
  if command -v rg >/dev/null 2>&1; then
    command rg --no-config --no-heading -inHF --hidden --no-ignore \
      --glob '!.git' --color=auto -- "$pattern" "$root"
  else
    command grep -rinHIF --exclude-dir=.git --exclude=.git \
      --color=auto -- "$pattern" "$root"
  fi
}

bak() (
  if (( $# != 1 )) || [[ ! -f $1 || -L $1 ]]; then
    printf 'usage: bak file (regular file, not a symlink)\n' >&2
    return 2
  fi
  local src=$1 stamp dest
  stamp=$(date '+%Y%m%d-%H%M%S') || return 1
  dest=$src.$stamp.bak
  # Reserve the name without clobbering an existing file or symlink.
  if [[ -e $dest || -L $dest ]] || ! (umask 077; set -C; : > "$dest") 2>/dev/null; then
    printf 'bak: cannot create %s (already exists or not writable)\n' "$dest" >&2
    return 1
  fi
  if ! command cp -p -- "$src" "$dest"; then
    command rm -f -- "$dest"
    return 1
  fi
  printf '%s\n' "$dest"
)
# Native, on-demand system information. No counters or caches in the prompt.
sysinfo() {
  uptime
  df -h .
  if command -v free >/dev/null 2>&1; then free -h
  elif command -v vm_stat >/dev/null 2>&1; then vm_stat
  fi
}

# Native prompt expansion, including failure status; no precmd renderer.
unsetopt PROMPT_SUBST
PROMPT='%n@%m %~%(?.. [%?])'$'\n''%(!.#.$) '
