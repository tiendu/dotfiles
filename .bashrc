# ~/.bashrc
case $- in *i*) ;; *) return ;; esac

export LESS='-iMQRFX'
for d in /opt/homebrew/bin "$HOME/.local/bin" /opt/homebrew/opt/*/libexec/gnubin "$HOME/miniforge/bin"; do
  [[ -d $d && :$PATH: != *":$d:"* ]] && PATH="$d:$PATH"
done
export PATH
if command -v nvim >/dev/null 2>&1; then
  export EDITOR=nvim
  alias vi=nvim vim=nvim
elif command -v vim >/dev/null 2>&1; then export EDITOR=vim
else export EDITOR=vi
fi
export VISUAL="$EDITOR"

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

shopt -s globstar 2>/dev/null || :
set -o vi
# Native Readline matching feedback for closing parentheses.
bind 'set blink-matching-paren on' 2>/dev/null || :
bind 'set show-mode-in-prompt on' 2>/dev/null || :
bind 'set vi-ins-mode-string "\1\e[1;34m\2┗━━┫ \1\e[0;32m\2● INS\1\e[1;34m\2 ┣━━\1\e[0m\2"' 2>/dev/null || :
bind 'set vi-cmd-mode-string "\1\e[1;34m\2┗━━┫ \1\e[0;33m\2■ NOR\1\e[1;34m\2 ┣━━\1\e[0m\2"' 2>/dev/null || :
bind 'set keyseq-timeout 250' 2>/dev/null || :
bind -m vi-insert '"jk": vi-movement-mode'
bind 'set completion-ignore-case on'
bind -m vi-insert '"\e[A": history-search-backward'
bind -m vi-insert '"\e[B": history-search-forward'
bind -m vi-insert '"\eOA": history-search-backward'
bind -m vi-insert '"\eOB": history-search-forward'
# Native completion on Linux when already installed.
if [[ -r /usr/share/bash-completion/bash_completion ]]; then
  . /usr/share/bash-completion/bash_completion
fi

config() { command git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" "$@"; }
alias gs='git status -sb' gd='git diff' gds='git diff --staged' gl='git log --oneline --decorate --graph --max-count=15'
alias g='git' gc='git commit' gb='git branch --show-current'
alias gf='git fetch --prune' ga='git add -p' gp='git push' ta='tmux attach || tmux new'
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

if command -v eza >/dev/null 2>&1; then
  alias ll='eza -l' la='eza -la' tree='eza --tree --level=3'
else
  alias ll='ls -l' la='ls -la'
fi
if command -v zoxide >/dev/null 2>&1; then eval "$(zoxide init bash)"; fi
if command -v fzf >/dev/null 2>&1; then
  # fzf >= 0.48; older builds remain usable as a command.
  _fzf_init=$(fzf --bash 2>/dev/null) && eval "$_fzf_init"
  unset _fzf_init
fi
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

path_entries() { printf '%s\n' "$PATH" | tr ':' '\n'; }
ports() {
  if command -v ss >/dev/null 2>&1; then ss -lntup
  elif command -v lsof >/dev/null 2>&1; then lsof -nP -iTCP -sTCP:LISTEN
  else printf 'ports: ss or lsof required\n' >&2; return 127; fi
}

# Directory statistics: immediate entries only; reuse the current result for 30s.
_dir_path=''
_dir_time=0
_dir_info='FILE ? │ DIR ? │ ?'

_directory_info() {
  [[ $_dir_path == "$PWD" ]] && (( SECONDS - _dir_time >= 0 && SECONDS - _dir_time < 30 )) && return 0
  local entry sizes n bytes=0 files=0 dirs=0 seen=0 complete=0 size='?' suffix='+'
  local unit=1 label=B
  local -a paths=()
  _dir_path=$PWD
  _dir_info='FILE ? │ DIR ? │ ?'
  if [[ -r . && -x . ]]; then
    # NUL-separated entries, no recursion. A final empty record marks success.
    while IFS= read -r -d '' entry; do
      if [[ -z $entry ]]; then complete=1; break; fi
      (( seen >= 512 )) && break
      (( seen += 1 ))
      if [[ -L $entry ]]; then continue
      elif [[ -d $entry ]]; then (( dirs += 1 ))
      elif [[ -f $entry ]]; then paths+=("$entry"); (( files += 1 ))
      fi
    done < <(command find . ! -name . -prune -print0 2>/dev/null && printf '\0')
    if (( ! complete && seen == 0 )); then _dir_time=$SECONDS; return 0; fi
    (( complete )) && suffix=''
    if (( files == 0 )); then size='0 B'
    else
      # One batch stat, not one process per file. macOS ships BSD stat.
      if [[ $OSTYPE == darwin* ]]; then
        sizes=$(/usr/bin/stat -f '%z' "${paths[@]}" 2>/dev/null) || sizes=''
      else
        sizes=$(command stat -c '%s' -- "${paths[@]}" 2>/dev/null) || sizes=''
      fi
      if [[ -n $sizes ]]; then
        local measured=0 valid=1
        while IFS= read -r n; do
          if [[ $n =~ ^[0-9]+$ ]]; then
            (( bytes += n, measured += 1 ))
            (( bytes >= 0 )) || valid=0
          else valid=0; fi
        done <<< "$sizes"
        if (( valid && measured == files )); then
          for label in B KiB MiB GiB TiB; do
            (( bytes / unit < 1024 )) && break
            [[ $label == TiB ]] && break
            (( unit *= 1024 ))
          done
          if (( unit == 1 )); then size="$bytes B"
          else printf -v size '%d.%d %s' "$((bytes / unit))" "$(((bytes % unit) * 10 / unit))" "$label"; fi
        fi
      fi
    fi
    # Partial counts and measured bytes are lower bounds, not estimates.
    if [[ -n $suffix && $size != '?' ]]; then
      size="${size% *}+ ${size##* }"
    fi
    _dir_info="FILE $files$suffix │ DIR $dirs$suffix │ $size"
  fi
  _dir_time=$SECONDS
}

# Resource samples are cached independently of directory statistics.
_reserve_time=-10
_reserve_snapshot=''
_reserve_cpu='?' _reserve_mem='?' _reserve_dsk='?'
_reserve_disk_time=-30
_reserve_disk_path=''
# Native OS counters; no helper script or sampling delay.
_reserve_collect() {
  local ncpu bytes
  case $OSTYPE in
    linux*)
      # Separate getline calls: a missing counter must not hide the others.
      LC_ALL=C command awk '
        BEGIN {
          if ((getline < "/proc/stat") > 0 && $1=="cpu" && NF>=9) {
            total=0; for(i=2;i<=9;i++) total+=$i
            printf "C %.0f %.0f\n", total, $5
          }
          close("/proc/stat")
          while ((getline < "/proc/meminfo") > 0) {
            if ($1=="MemTotal:") totalmem=$2
            if ($1=="MemAvailable:") { available=$2; have=1 }
            if ($1=="MemFree:") { free=$2; havefree=1 }
            if ($1=="Buffers:") buffers=$2
            if ($1=="Cached:") cached=$2
            if ($1=="SReclaimable:") reclaim=$2
            if ($1=="Shmem:") shmem=$2
          }
          close("/proc/meminfo")
          if(!have && havefree) { available=free+buffers+cached+reclaim-shmem; have=1 }
          if(totalmem>0 && have) print "M", 100*available/totalmem
        }' 2>/dev/null
      ;;
    freebsd*)
      LC_ALL=C /sbin/sysctl -n kern.cp_time 2>/dev/null | LC_ALL=C command awk '
        NF==5 { for(i=1;i<=5;i++) total+=$i; printf "C %.0f %.0f\n",total,$5 }'
      LC_ALL=C /sbin/sysctl vm.stats.vm.v_page_count vm.stats.vm.v_free_count vm.stats.vm.v_inactive_count vm.stats.vm.v_cache_count 2>/dev/null | LC_ALL=C command awk '
        $1=="vm.stats.vm.v_page_count:" { total=$2 }
        $1=="vm.stats.vm.v_free_count:" { free=$2; f=1 }
        $1=="vm.stats.vm.v_inactive_count:" { inactive=$2; a=1 }
        $1=="vm.stats.vm.v_cache_count:" { cache=$2 }
        END { if(total>0 && f && a) print "M",100*(free+inactive+cache)/total }'
      ;;
    darwin*)
      ncpu=$(/usr/sbin/sysctl -n hw.logicalcpu 2>/dev/null)
      LC_ALL=C /bin/ps -A -o %cpu= 2>/dev/null | LC_ALL=C command awk -v n="$ncpu" '
        NF==1 && $1 ~ /^[0-9]+([.][0-9]+)?$/ { sum+=$1; seen++ }
        END { if(n>0 && seen) print "P", 100-sum/n }'
      bytes=$(/usr/sbin/sysctl -n hw.memsize 2>/dev/null)
      LC_ALL=C /usr/bin/vm_stat 2>/dev/null | LC_ALL=C command awk -v bytes="$bytes" '
        NR==1 { for(i=1;i<=NF;i++) if($i=="of") page=$(i+1) }
        /^Pages free:/ { free=$NF+0; f=1 }
        /^Pages inactive:/ { inactive=$NF+0; a=1 }
        /^Pages speculative:/ { speculative=$NF+0 }
        END { if(bytes>0 && page>0 && f && a) print "M", 100*page*(free+inactive+speculative)/bytes }'
      ;;
  esac
  return 0
}

_reserve_sample() {
  (( SECONDS - _reserve_time >= 0 && SECONDS - _reserve_time < 5 )) && return 0
  _reserve_time=$SECONDS
  local sample
  # State is passed as data, not evaluated or written to disk.
  sample=$(_reserve_collect | LC_ALL=C command awk -v prev="$_reserve_snapshot" '
    function percent(v) { if(v<0) v=0; if(v>100) v=100; return int(v+0.5) }
    BEGIN {
      cpu=mem="?"; split(prev,p," "); oldtotal=p[1]+0; oldidle=p[2]+0
    }
    $1=="C" {
      total=$2; idle=$3
      if(oldtotal>0 && total>oldtotal && idle>=oldidle && idle-oldidle<=total-oldtotal)
        cpu=percent(100*(idle-oldidle)/(total-oldtotal))
    }
    $1=="P" { cpu=percent($2) }
    $1=="M" { mem=percent($2) }
    END { printf "%s|%s|%.0f %.0f\n", cpu,mem,total,idle }
  ' 2>/dev/null) || sample=''
  if [[ $sample == *'|'*'|'* ]]; then
    IFS='|' read -r _reserve_cpu _reserve_mem _reserve_snapshot <<< "$sample"
  else
    _reserve_cpu='?' _reserve_mem='?' _reserve_snapshot=''
  fi
  return 0
}

# Cache the current filesystem independently; refresh immediately after cd.
_reserve_disk_sample() {
  [[ $_reserve_disk_path == "$PWD" ]] && (( SECONDS - _reserve_disk_time >= 0 && SECONDS - _reserve_disk_time < 30 )) && return 0
  _reserve_disk_path=$PWD
  _reserve_disk_time=$SECONDS
  _reserve_dsk='?'
  local report value
  # POSIX df: available blocks / total blocks (excludes reserved blocks from available).
  # Use the current directory, not the root disk. Handle spaces in mount/device names.
  report=$(LC_ALL=C command df -Pk . 2>/dev/null) || return 0
  value=$(printf '%s\n' "$report" | LC_ALL=C command awk '
    NR>1 { for(i=2;i+4<=NF;i++) {
      if($i ~ /^[0-9]+$/ && $(i+1) ~ /^[0-9]+$/ && $(i+2) ~ /^-?[0-9]+$/ && $(i+3) ~ /^[0-9]+%$/ && $i>0) {
        v=100*$(i+2)/$i; if(v<0)v=0; if(v>100)v=100; print int(v+0.5); exit
      }
    }}') || return 0
  case $value in ''|*[!0-9]*) ;; *) _reserve_dsk=$value ;; esac
  return 0
}

_reserve_bar() {
  local v=$1 n=5 filled=0 i color=90 bar=''
  if [[ $v =~ ^[0-9]+$ ]] && (( v <= 100 )); then
    filled=$(((v*n+50)/100))
    if (( filled >= 4 )); then color=32; elif (( filled >= 2 )); then color=33; else color=31; fi
    for ((i=0;i<filled;i++)); do bar+=▓; done
    bar="\\[\\e[1;${color}m\\]$bar\\[\\e[0;90m\\]"
    for ((i=filled;i<n;i++)); do bar+=░; done
  else
    bar='\[\e[90m\]  ?  '
  fi
  REPLY="$bar\[\e[0m\]"
}

_reserve_render() {
  local cpu mem dsk REPLY
  _reserve_bar "$_reserve_cpu"; cpu=$REPLY
  _reserve_bar "$_reserve_mem"; mem=$REPLY
  _reserve_bar "$_reserve_dsk"; dsk=$REPLY
  _reserve_line="CPU $cpu \[\e[90m\]│\[\e[0m\] MEM $mem \[\e[90m\]│\[\e[0m\] DSK $dsk"
}

# Detailed statistics on demand; do not enumerate directories in the prompt.
sysinfo() {
  local _reserve_line
  _reserve_sample
  _reserve_disk_sample
  _directory_info
  _reserve_render
  # Convert Bash prompt escapes into ordinary ANSI output.
  _reserve_line=${_reserve_line//\\[/}
  _reserve_line=${_reserve_line//\\]/}
  printf '%b\n%s\n' "$_reserve_line" "$_dir_info"
}

# Bash has no wcwidth builtin. Count UTF-8 bytes conservatively, except for
# our fixed single-cell prompt glyphs. Return the estimate in REPLY.
_cells() {
  local value=$1
  value=${value//…/.}; value=${value//≡/=}; value=${value//□/+}; value=${value//·/.}; value=${value//│/|}; value=${value//┃/|}; value=${value//✗/x}
  local LC_ALL=C
  REPLY=${#value}
}

_fit_text() {
  local value=$1 budget=$2 style=${3:-middle} n left right piece REPLY
  _cells "$value"
  if (( REPLY <= budget )); then _fitted=$value; return 0; fi
  _fitted=''
  (( budget > 0 )) || return 0
  _fitted='…'
  n=$((budget-1)); (( n < ${#value} )) || n=$((${#value}-1))
  while (( n > 0 )); do
    if [[ $style == end ]]; then piece="${value:0:n}…"
    else
      left=$(((n+1)/2))
      if [[ $style == path && $n -gt 2 ]]; then left=$((n*2/5)); fi
      right=$((n-left))
      piece="${value:0:left}…"
      (( right )) && piece+=${value: -right}
    fi
    _cells "$piece"
    if (( REPLY <= budget )); then _fitted=$piece; return 0; fi
    (( n-- ))
  done
  return 0
}

_render_prompt() {
  local width=${COLUMNS:-80} host=${HOSTNAME%%.*} value=$PWD budget REPLY _fitted
  local fail_cells compact=0 first_cells
  [[ $width =~ ^[0-9]+$ ]] || width=80
  host=${host:-localhost}
  host=${host//[[:cntrl:]]/?}
  if [[ $value == "$HOME" ]]; then value='~'
  elif [[ $value == "$HOME/"* ]]; then value="~/${value#"$HOME/"}"; fi
  value=${value//[[:cntrl:]]/?}
  _cells "$_exit_status"; fail_cells=$REPLY
  if [[ ${TERM:-dumb} == dumb ]] || (( width < 20 || width < 17 + fail_cells )); then compact=1; fi
  # Readline owns the live mode string on the final line. Hide it in tiny panes.
  if [[ ${_prompt_compact:-0} != "$compact" ]]; then
    if (( compact )); then bind 'set show-mode-in-prompt off' 2>/dev/null || :
    else bind 'set show-mode-in-prompt on' 2>/dev/null || :; fi
    _prompt_compact=$compact
  fi
  if (( compact )); then PS1='\$ '; return 0; fi
  # English month abbreviations without changing the interactive locale.
  # Bash 3.2 (macOS) falls back to the standard date utility.
  if (( BASH_VERSINFO[0] >= 4 )) && LC_ALL=C printf -v _prompt_time '%(%d %b %H:%M)T' -1 2>/dev/null; then
    _prompt_time=${_prompt_time^^}
  else
    _prompt_time=$(LC_ALL=C date '+%d %b %H:%M' | LC_ALL=C tr '[:lower:]' '[:upper:]')
  fi
  # Keep the clock and failure visible even when the hostname does not fit.
  _fit_text "$host" "$((width-20-fail_cells))"; _prompt_host=$_fitted
  PS1='\[\e[1;34m\]┏━━ \[\e[0m\]'
  PS1+='${_prompt_time}'
  first_cells=$((16+fail_cells))
  if [[ -n $_prompt_host ]]; then
    PS1+=' \[\e[1;34m\]┃\[\e[0m\] ${_prompt_host}'
    _cells "$_prompt_host"; (( first_cells += REPLY+3 ))
  fi
  # Resource warnings only. Reserve space for the failure marker on each row.
  local spec metric reserve warn critical mark color separator=' \[\e[1;34m\]┃\[\e[0m\] '
  for spec in "CPU:$_reserve_cpu:20:5" "MEM:$_reserve_mem:20:10" "DSK:$_reserve_dsk:15:5"; do
    IFS=: read -r metric reserve warn critical <<< "$spec"
    [[ $reserve =~ ^[0-9]+$ ]] && (( reserve < warn )) || continue
    if (( reserve < critical )); then mark=▲; color=31
    else mark=△; color=33; fi
    if (( first_cells + 3 + 5 < width )); then
      PS1+="$separator"; (( first_cells += 8 ))
    else
      PS1+='\n\[\e[1;34m\]┣━━ \[\e[0m\]'
      first_cells=$((4+5+fail_cells))
    fi
    PS1+="\[\e[1;${color}m\]$mark $metric\[\e[0m\]"
    separator=' \[\e[90m\]│\[\e[0m\] '
  done
  PS1+='\[\e[31m\]${_exit_status}\[\e[0m\]\n'
  budget=$((width-5)); (( budget > 40 )) && budget=40
  _fit_text "$value" "$budget" path; _prompt_path=$_fitted
  PS1+='\[\e[1;34m\]┣━━ \[\e[0;36m\]${_prompt_path}\[\e[0m\]\n'
  # The final line begins with Readline's Vi-mode rail, not a right prompt.
  PS1+='❯ '
}

_prompt() {
  local rc=$? status=''
  history -a; history -n
  _reserve_sample
  _reserve_disk_sample
  (( rc )) && status=" ✗ $rc"
  _exit_status=$status
  _render_prompt
  return "$rc"
}
PROMPT_COMMAND=_prompt

# Keep arrowless editing available after optional fzf setup.
bind -m vi-insert '"\C-f": forward-char'
bind -m vi-insert '"\C-b": backward-char'
bind -m vi-insert '"\C-p": history-search-backward'
bind -m vi-insert '"\C-n": history-search-forward'
bind -m vi-insert '"\C-r": reverse-search-history'
bind -m vi-insert '"\C-a": beginning-of-line'
bind -m vi-insert '"\C-e": end-of-line'
bind -m vi-insert '"\C-@": menu-complete'
bind -m vi-insert '"\e[Z": menu-complete-backward'
