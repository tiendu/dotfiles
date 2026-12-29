# ~/.bashrc
case $- in *i*) ;; *) return ;; esac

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

HISTSIZE=10000
HISTFILESIZE=20000
HISTCONTROL=ignoreboth:erasedups
shopt -s histappend checkwinsize promptvars

# Show up to 15 recent unique matches, oldest first, retaining native event IDs.
unalias h 2>/dev/null || :
h() {
  if (( $# > 1 )); then
    printf 'usage: h [pattern]\n' >&2
    return 2
  fi
  # A timestamp marker distinguishes entries from ordinary continuation lines.
  # Bash uses "??" for older entries without a stored timestamp.
  HISTTIMEFORMAT='__DOTFILES_HIST__' builtin history |
    DOTFILES_HISTORY_PATTERN=${1-} command awk '
      BEGIN { pattern = tolower(ENVIRON["DOTFILES_HISTORY_PATTERN"]) }
      match($0, /^ *[0-9]+[ *] (__DOTFILES_HIST__|[?][?])/) {
        header = substr($0, 1, RLENGTH)
        sub(/^ */, "", header)
        sub(/[^0-9].*$/, "", header)
        ids[++n] = header
        commands[n] = substr($0, RLENGTH + 1)
        next
      }
      n { commands[n] = commands[n] "\n" $0 }
      END {
        for (i = n; i >= 1; i--) {
          cmd = commands[i]
          if (cmd ~ /^[[:space:]]*h([[:space:]]|$)/) continue
          if (!("x" cmd in seen) && index(tolower(cmd), pattern)) {
            seen["x" cmd] = 1
            matches[++count] = i
            if (count == 15) break
          }
        }
        for (j = count; j >= 1; j--) {
          i = matches[j]
          printf "%s\t%s\n", ids[i], commands[i]
        }
      }'
}


set -o vi
shopt -s interactive_comments
bind 'set completion-ignore-case on'
# Native completion on Linux when already installed.
if [[ -r /usr/share/bash-completion/bash_completion ]]; then
  . /usr/share/bash-completion/bash_completion
fi

config() { command git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" "$@"; }
alias g='git'
alias gs='git status -sb'
alias gl='git log --oneline --decorate --graph --max-count=15'
alias gb='git branch --show-current'
alias ta='tmux attach || tmux new'
alias ..='cd ..' ...='cd ../..' ....='cd ../../..' .....='cd ../../../..'
mkcd() {
  [[ $# == 1 && -n $1 ]] || { printf 'usage: mkcd directory\n' >&2; return 2; }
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
copy() {
  if (( $# )); then (set -o pipefail; cat -- "$@" | _copy); else _copy; fi
}
_copy() {
  if [[ $OSTYPE == darwin* ]] && command -v pbcopy >/dev/null; then command pbcopy
  elif [[ -n ${WAYLAND_DISPLAY:-} ]] && command -v wl-copy >/dev/null; then wl-copy
  elif [[ -n ${DISPLAY:-} ]] && command -v xclip >/dev/null; then xclip -selection clipboard
  elif [[ -n ${DISPLAY:-} ]] && command -v xsel >/dev/null; then xsel --clipboard --input
  else printf 'copy: no clipboard backend (use tmux copy mode over SSH)\n' >&2; return 127; fi
}
paste() {
  if [[ $OSTYPE == darwin* ]] && command -v pbpaste >/dev/null; then command pbpaste
  elif [[ -n ${WAYLAND_DISPLAY:-} ]] && command -v wl-paste >/dev/null; then wl-paste
  elif [[ -n ${DISPLAY:-} ]] && command -v xclip >/dev/null; then xclip -selection clipboard -o
  elif [[ -n ${DISPLAY:-} ]] && command -v xsel >/dev/null; then xsel --clipboard --output
  else printf 'paste: no clipboard backend\n' >&2; return 127; fi
}
clipcopy() { copy "$@"; }
clippaste() { paste "$@"; }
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

paths() { printf '%s\n' "$PATH" | tr ':' '\n'; }
ports() {
  if command -v ss >/dev/null 2>&1; then ss -lntup
  elif command -v lsof >/dev/null 2>&1; then lsof -nP -iTCP -sTCP:LISTEN
  else printf 'ports: ss or lsof required\n' >&2; return 127; fi
}

# Native, on-demand system information. No counters or caches in the prompt.
sysinfo() {
  uptime
  df -h .
  if command -v free >/dev/null 2>&1; then free -h
  elif command -v vm_stat >/dev/null 2>&1; then vm_stat
  fi
}

# Native completion/history remain available if optional tools are missing.
if [[ ${DOTFILES_PLAIN:-0} != 1 ]]; then
  if command -v zoxide >/dev/null 2>&1; then
    _zoxide_init=$(zoxide init bash 2>/dev/null) && eval "$_zoxide_init"
    unset _zoxide_init
  fi
  if command -v fzf >/dev/null 2>&1; then
    _fzf_init=$(fzf --bash 2>/dev/null) && eval "$_fzf_init"
    unset _fzf_init
    # Preserve native Ctrl+R rather than changing its muscle memory.
    bind -m vi-insert '"\C-r": reverse-search-history'
    bind -m vi-command '"\C-r": reverse-search-history'
  fi
fi
# No printable mode marker; let Readline change cursor shape where supported.
if [[ ${TERM:-dumb} != dumb && ${DOTFILES_PLAIN:-0} != 1 ]]; then
  bind 'set vi-ins-mode-string "\1\e[1 q\2"' 2>/dev/null || :
  bind 'set vi-cmd-mode-string "\1\e[2 q\2"' 2>/dev/null || :
  bind 'set show-mode-in-prompt on' 2>/dev/null || :
fi

# Two copy-friendly lines. No subprocesses in the prompt.
shopt -u promptvars
_prompt() {
  local rc=$? exit_info=''
  history -a; history -n
  if [[ ${DOTFILES_PLAIN:-0} == 1 || ${TERM:-dumb} == dumb || -n ${NO_COLOR:-} ]]; then
    (( rc )) && exit_info=" [$rc]"
    PS1="\n# \A | \u@\h | \w$exit_info\n"
  else
    (( rc )) && exit_info=" \[\e[31m\][$rc]\[\e[0m\]"
    PS1="\n# \[\e[90m\]\A | \[\e[0m\]\u@\h \[\e[90m\]| \[\e[36m\]\w\[\e[0m\]$exit_info\n"
  fi
  return "$rc"
}
PROMPT_COMMAND=_prompt
