# ~/.zshrc
[[ -o interactive ]] || return
typeset -U path
# Prefer Neovim, then Vim, then the system vi.
for d in /opt/homebrew/bin /usr/local/bin "$HOME/miniforge/bin" "$HOME/.local/bin"; do
  [[ -d $d && :$PATH: != *":$d:"* ]] && PATH="$d:$PATH"
done
export PATH
EDITOR=vi
for _editor in nvim vim vi; do
  if command -v "$_editor" >/dev/null 2>&1; then
    EDITOR=$_editor
    break
  fi
done
unset _editor
export EDITOR VISUAL="$EDITOR"
export LESS='-iMQRFX'
unalias e 2>/dev/null || :
e() { command "$EDITOR" "$@"; }
# Copy files or directories; ask before overwriting.
alias c='command cp -Ri'
# Filter text case-insensitively with available native tooling.
if command -v rg >/dev/null 2>&1; then
  alias gr='command rg -i'
else
  alias gr='command grep -Ei --color=auto'
fi

##### Aliases for interactive shell
unalias h 2>/dev/null || :
alias ta='tmux attach || tmux new'
unalias config 2>/dev/null || :
config() { command git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" "$@"; }

##### Git shortcuts
alias g='git'
alias gs='git status -sb'
alias gl='git log --oneline --decorate --graph --max-count=15'
alias gb='git branch --show-current'

##### Cross-platform clipboard
typeset -ga _clip_copy_cmd=()
typeset -ga _clip_paste_cmd=()

if [[ $OSTYPE == darwin* ]] \
  && (( $+commands[pbcopy] && $+commands[pbpaste] ))
then
  _clip_copy_cmd=(pbcopy)
  _clip_paste_cmd=(pbpaste)

elif [[ -n ${WAYLAND_DISPLAY:-} ]] \
  && (( $+commands[wl-copy] && $+commands[wl-paste] ))
then
  _clip_copy_cmd=(wl-copy)
  _clip_paste_cmd=(wl-paste)

elif [[ -n ${DISPLAY:-} ]] && (( $+commands[xclip] )); then
  _clip_copy_cmd=(xclip -selection clipboard)
  _clip_paste_cmd=(xclip -selection clipboard -o)

elif [[ -n ${DISPLAY:-} ]] && (( $+commands[xsel] )); then
  _clip_copy_cmd=(xsel --clipboard --input)
  _clip_paste_cmd=(xsel --clipboard --output)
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
  emulate -L zsh
  setopt PIPE_FAIL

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
bindkey -v
KEYTIMEOUT=10
autoload -Uz compinit
compinit -i
zmodload zsh/complist
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list '' 'm:{a-zA-Z}={A-Za-z}'
# Keep ls native; only convenience aliases opt into eza.
unalias ls f l 2>/dev/null || :
alias ll='l -l' la='l -la'
if [[ ${DOTFILES_PLAIN:-0} != 1 ]] && command -v eza >/dev/null 2>&1; then
  alias tree='eza --tree --level=3'
fi

# List immediate entries; size includes hidden entries and allocated space.
_l_usage() {
  printf '%s\n' 'usage: l [-al] [-d|-f|-s] [root]' \
    '  -a  Include hidden entries' '  -d  Directories only' \
    '  -f  Regular files only' '  -l  Long listing (metadata)' \
    '  -s  Sort by allocated size (including hidden; not with -l)' \
    '  -h  Show help'
}
l() (
  set -o pipefail
  local mode=list root pretty=0 all=0 long=0 flags flag
  local -a hidden=() detail=()
  [[ -t 1 ]] && pretty=1
  while (( $# )); do
    case $1 in
      -h|--help) _l_usage; return 0 ;;
      --) shift; break ;;
      -?*)
        flags=${1#-}
        [[ $flags != *[!adfls]* ]] || { _l_usage >&2; return 2; }
        while [[ -n $flags ]]; do
          flag=${flags:0:1}; flags=${flags:1}
          case $flag in
            a) all=1 ;;
            l) long=1 ;;
            d|f|s)
              [[ $mode == list || $mode == "$flag" ]] || { _l_usage >&2; return 2; }
              mode=$flag ;;
          esac
        done ;;
      *) break ;;
    esac
    shift
  done
  (( $# <= 1 )) && [[ $mode != s || $long == 0 ]] || { _l_usage >&2; return 2; }
  root=${1:-.}
  [[ $root == /* ]] || root=./$root
  builtin cd -- "$root" >/dev/null || return 1
  if (( long )); then
    detail=(ls -lh)
    if [[ ${DOTFILES_PLAIN:-0} != 1 ]] && command -v eza >/dev/null 2>&1; then
      detail=(eza -lh)
    fi
    if (( all )); then detail+=(-A); fi
  fi
  case $mode in
    list)
      if (( long )); then command "${detail[@]}"
      elif (( all )); then command ls -A
      else command ls; fi ;;
    d|f)
      (( all )) || hidden=('!' -name '.*')
      if (( long )); then
        # List the matching entries themselves, not their contents.
        command find . -mindepth 1 -maxdepth 1 "${hidden[@]}" -type "$mode" \
          -exec "${detail[@]}" -d -- {} +
        return
      fi
      command find . -mindepth 1 -maxdepth 1 "${hidden[@]}" -type "$mode" -print |
        sed 's|^\./||' | LC_ALL=C sort | {
          if [[ $pretty == 1 ]] && command -v column >/dev/null 2>&1; then
            command column
          else
            command cat
          fi
        } ;;
    s)
      command find . -mindepth 1 -maxdepth 1 -exec du -sk -l {} + |
        sort -nr | LC_ALL=C awk -v pretty="$pretty" '
          BEGIN { split("K M G T P", units, " ") }
          {
            n = $1; i = 1
            while (n >= 1024 && i < 5) { n /= 1024; i++ }
            sub(/^[0-9]+[[:space:]]+\.\//, "")
            size = (n == int(n) ? sprintf("%.0f", n) : sprintf("%.1f", n)) units[i]
            if (pretty) {
              if (NR == 1) printf "%8s  %s\n", "SIZE", "NAME"
              printf "%8s  %s\n", size, $0
            } else printf "%s\t%s\n", size, $0
          }' ;;
  esac
)
alias ..='cd ..' ...='cd ../..' ....='cd ../../..' .....='cd ../../../..'
clippaste() {
  if ! _clip_available; then
    print -u2 -- 'paste: no clipboard backend (use tmux copy mode over SSH)'
    return 127
  fi
  command "${_clip_paste_cmd[@]}"
}
paste() { clippaste "$@"; }
paths() { print -rl -- "${path[@]}"; }
ports() {
  if (( $+commands[ss] )); then ss -lntup
  elif (( $+commands[lsof] )); then lsof -nP -iTCP -sTCP:LISTEN
  else print -u2 'ports: ss or lsof required'; return 127; fi
}
# Search entry names and literal file contents, with optional native accelerators.
_find_paths() (
  set -o pipefail
  local kind=$1 pattern=$2 root=$3 finder=''
  local -a types
  root=$(builtin cd -- "$root" >/dev/null && pwd -P) || return 1
  if command -v fd >/dev/null 2>&1; then finder=fd
  elif command -v fdfind >/dev/null 2>&1; then finder=fdfind; fi
  if [[ -n $finder ]]; then
    if [[ $kind == both ]]; then types=(--type f --type d)
    else types=(--type "$kind"); fi
    command "$finder" --hidden --no-ignore --exclude .git --ignore-case --fixed-strings --color never "${types[@]}" -- "$pattern" "$root" | sed 's:/$::'
  else
    # Escape find's glob metacharacters; the user supplies a literal substring.
    pattern=$(printf '%s' "$pattern" | sed 's/[][\*?\\]/\\&/g') || return 1
    if [[ $kind == both ]]; then types=(\( -type f -o -type d \))
    else types=(-type "$kind"); fi
    command find "$root" -mindepth 1 -name .git -prune -o "${types[@]}" -iname "*$pattern*" -print
  fi
)

_find_text() {
  local pattern=$1 root=$2
  if command -v rg >/dev/null 2>&1; then
    command rg --no-config --no-heading -inHF --hidden --no-ignore \
      --glob '!.git' --color=auto -- "$pattern" "$root"
  else
    command grep -rinHIF --exclude-dir=.git --exclude=.git \
      --color=auto -- "$pattern" "$root"
  fi
}

_f_usage() {
  printf '%s\n' 'usage: f [-fdt] pattern [root]' \
    '  -f  Search file names' '  -d  Search directory names' \
    '  -t  Search file contents' '  -h  Show help' \
    'Without flags, search all three. Combine flags as needed.'
}
f() {
  local files=0 dirs=0 contents=0 flags pattern root kind rc=0
  while (( $# )); do
    case $1 in
      -h|--help) _f_usage; return 0 ;;
      --) shift; break ;;
      -?*)
        flags=${1#-}
        [[ $flags != *[!fdt]* ]] || { _f_usage >&2; return 2; }
        [[ $flags == *f* ]] && files=1
        [[ $flags == *d* ]] && dirs=1
        [[ $flags == *t* ]] && contents=1 ;;
      *) break ;;
    esac
    shift
  done
  (( $# >= 1 && $# <= 2 )) || { _f_usage >&2; return 2; }
  if (( ! files && ! dirs && ! contents )); then files=1; dirs=1; contents=1; fi
  pattern=$1
  root=${2:-.}
  if [[ $pattern == *$'\n'* ]] || { (( contents )) && [[ -z $pattern ]]; }; then
    printf 'f: expected a single-line pattern (nonempty for content search)\n' >&2
    return 2
  fi
  [[ $root == /* ]] || root=./$root
  if (( files || dirs )); then
    [[ -d $root ]] || { printf 'f: not a directory: %s\n' "$root" >&2; return 2; }
    kind=f
    if (( files && dirs )); then kind=both
    elif (( dirs )); then kind=d; fi
    if (( contents )); then printf '[Paths]\n'; fi
    _find_paths "$kind" "$pattern" "$root" || rc=$?
  elif [[ ! -f $root && ! -d $root ]]; then
    printf 'f: not a file or directory: %s\n' "$root" >&2
    return 2
  fi
  if (( contents )); then
    if (( files || dirs )); then printf '\n[Contents]\n'; fi
    if _find_text "$pattern" "$root"; then :
    else
      local result=$?
      # No content matches is an ordinary completed search.
      (( result == 1 )) || rc=$result
    fi
  fi
  return "$rc"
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

# Native prompt expansion. No polling, width calculations or prompt repaint.
unsetopt PROMPT_SUBST
if [[ ${DOTFILES_PLAIN:-0} == 1 || ${TERM:-dumb} == dumb || -n ${NO_COLOR:-} ]]; then
  PROMPT=$'\n''# %D{%H:%M} | %n@%m | %~%(?.. [%?])'$'\n'
else
  PROMPT=$'\n''# %F{8}%D{%H:%M} | %f%n@%m %F{8}| %F{cyan}%~%f%(?.. %F{red}[%?]%f)'$'\n'
fi

if [[ ${DOTFILES_PLAIN:-0} != 1 ]]; then
  if (( $+commands[zoxide] )); then
    _zoxide_init=$(zoxide init zsh 2>/dev/null) && eval "$_zoxide_init"
    unset _zoxide_init
  fi
  if (( $+commands[fzf] )); then
    _fzf_init=$(fzf --zsh 2>/dev/null) && eval "$_fzf_init"
    unset _fzf_init
    bindkey -M vicmd '^R' redo
  fi
  # Keep the main branch's Ctrl+R history key even without fzf.
  bindkey -M viins '^R' history-incremental-search-backward
  if [[ ${TERM:-dumb} != dumb ]]; then
    autoload -Uz add-zle-hook-widget
    _dotfiles_cursor() {
      case $KEYMAP in
        vicmd|visual|viopp) printf '\e[2 q' ;;
        *) printf '\e[1 q' ;;
      esac
    }
    _dotfiles_cursor_reset() { printf '\e[2 q'; }
    add-zle-hook-widget keymap-select _dotfiles_cursor
    add-zle-hook-widget line-init _dotfiles_cursor
    add-zle-hook-widget line-finish _dotfiles_cursor_reset
  fi
  # Package-managed plugins, loaded only if readable; no plugin manager/downloads.
  # Syntax highlighting is deliberately last, after all ZLE bindings.
  for _plugin in zsh-autosuggestions zsh-syntax-highlighting; do
    for _dir in /opt/homebrew/share /usr/local/share /usr/share /usr/share/zsh/plugins; do
      _file="$_dir/$_plugin/$_plugin.zsh"
      if [[ -r $_file ]]; then
        source "$_file"
        break
      fi
    done
  done
  unset _plugin _dir _file
fi
