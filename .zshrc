# ~/.zshrc
[[ -o interactive ]] || return
# This is a development diagnostic, not a global runtime policy for plugins.
unsetopt WARN_CREATE_GLOBAL
##### Modules
zmodload zsh/zle

##### General environment
if (( $+commands[nvim] )); then
  export EDITOR=nvim
  alias vi=nvim vim=nvim
elif (( $+commands[vim] )); then export EDITOR=vim
else export EDITOR=vi
fi
export VISUAL="$EDITOR"
export LESS='-iMQRFX'

##### Tunables
typeset -gi ZSH_HL_MAX_LEN=${ZSH_HL_MAX_LEN:-1000}

##### Path
typeset -Ug path fpath manpath
[[ -d "/opt/homebrew/bin" ]] && path=(/opt/homebrew/bin $path)
for d in /opt/homebrew/opt/*/libexec/gnubin(N/); do
  path=("$d" $path)
done
for d in /opt/homebrew/opt/*/libexec/gnuman(N/); do
  manpath=("$d" $manpath)
done
[[ -d "$HOME/miniforge/bin" ]] && path=($HOME/miniforge/bin $path)

##### Tool initializers
if command -v eza >/dev/null; then
  alias ls="eza"
  alias ll="eza -l"
  alias la="eza -la"
  alias tree="eza --tree --level=3"
else
  if [[ "$OSTYPE" == darwin* ]]; then
    alias ls="ls -G"
  else
    alias ls="ls --color=auto"
  fi
  alias ll="ls -l"
  alias la="ls -la"
fi

if command -v zoxide >/dev/null; then
  eval "$(zoxide init zsh)"
fi

##### Aliases for interactive shell
alias rm='rm -i'
alias cp='cp -i'
alias mv='mv -i'
alias l='ls'
alias e='$EDITOR'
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

watch() {
  emulate -L zsh
  setopt pipefail

  local interval=2
  local show_title=1

  while (( $# )); do
    case "$1" in
      -n|--interval)
        [[ -n ${2:-} ]] || {
          print -u2 "watch: missing interval"
          return 2
        }
        interval="$2"
        if [[ $interval != <-> && $interval != <->.<-> ]] ||
          (( interval <= 0 )); then
          print -u2 -- "watch: interval must be a positive number"
          return 2
        fi
        shift 2
        ;;
      -t|--no-title)
        show_title=0
        shift
        ;;
      --)
        shift
        break
        ;;
      -*)
        print -u2 "watch: unknown option: $1"
        return 2
        ;;
      *)
        break
        ;;
    esac
  done

  (( $# )) || {
    print -u2 "usage: watch [-n seconds] [-t] command"
    return 2
  }

  local cmd out
  if (( $# == 1 )); then
    cmd=$1
  else
    cmd="${(j: :)${(q)@}}"
  fi
  local rc=0

  while true; do
    # Keep the previous frame visible until the next command completes.
    # Command substitution preserves shell functions/aliases in a subshell.
    out=$(eval -- "$cmd" 2>&1)
    rc=$?
    printf '\033[H\033[2J'

    if (( show_title )); then
      print -P \
        "%Bwatch%b  %F{cyan}${interval}s%f  %F{yellow}%D{%Y-%m-%d %H:%M:%S}%f  %F{magenta}${HOST}%f"
      print -P "%F{blue}${(l:$COLUMNS::-:)}%f"
    fi

    [[ -z $out ]] || print -r -- "$out"

    if (( show_title )); then
      print

      if (( rc == 0 )); then
        print -P "%F{green}exit: ${rc}%f"
      else
        print -P "%F{red}exit: ${rc}%f"
      fi
    fi

    sleep "$interval" || return
  done
}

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

##### Completion
setopt MENU_COMPLETE LIST_PACKED ALWAYS_TO_END

##### Navigation
setopt AUTO_CD AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_MINUS
alias ..='cd ..' ...='cd ../..' ....='cd ../../..' .....='cd ../../../..'

##### Shell behavior
setopt INTERACTIVE_COMMENTS NO_FLOW_CONTROL
setopt PIPE_FAIL

##### Job control
setopt LONG_LIST_JOBS NOTIFY

##### Safety
setopt NO_CLOBBER RM_STAR_WAIT NO_BEEP

##### Vim mode & Keybinds
bindkey -v
KEYTIMEOUT=25
# Preserve native Vi registers, including when reloading an older config.
bindkey -M vicmd 'p' vi-put-after
bindkey -M vicmd 'P' vi-put-before
bindkey -M viins '^V' vi-quoted-insert

autoload -Uz up-line-or-search down-line-or-search
bindkey -M viins '^P' up-line-or-search
bindkey -M viins '^N' down-line-or-search
bindkey -M viins '^[[A' history-beginning-search-backward
bindkey -M viins '^[[B' history-beginning-search-forward
bindkey -M viins '^[OA' history-beginning-search-backward
bindkey -M viins '^[OB' history-beginning-search-forward
bindkey -M vicmd '/' history-incremental-search-forward
bindkey -M vicmd '?' history-incremental-search-backward
bindkey -M viins 'jk' vi-cmd-mode
bindkey -M viins $'\x7f' backward-delete-char
bindkey -M viins $'\x08' backward-delete-char

autoload -Uz history-beginning-search-menu
zle -N history-beginning-search-menu
bindkey -M vicmd 'R' history-beginning-search-menu

_first_tab() {
  if [[ -z $BUFFER ]]; then
    BUFFER="cd "
    CURSOR=${#BUFFER}
    zle list-choices
  else
    zle expand-or-complete
  fi
}
zle -N _first_tab
bindkey -M viins '^I' _first_tab

##### Prompt: bounded directory statistics, no Git lookup.
typeset -gi LAST_STATUS=0 _dir_time=0
typeset -g VIM_MODE=INS _exit_status='' _dir_path='' _dir_info='FILE ? │ DIR ? │ ?'
zmodload -F zsh/stat b:zstat 2>/dev/null || :

_directory_info() {
  emulate -L zsh
  [[ $_dir_path == "$PWD" ]] && (( SECONDS - _dir_time >= 0 && SECONDS - _dir_time < 30 )) && return 0
  local -a entries
  local -A file_info
  local entry size='?' suffix='' label=B
  local -i files=0 dirs=0 bytes=0 unit=1 valid=1 seen=0
  _dir_path=$PWD
  _dir_info='FILE ? │ DIR ? │ ?'
  if [[ -r . && -x . ]]; then
    # Y513 short-circuits glob traversal, including hidden entries; the extra
    # entry distinguishes complete results from a truncated sample.
    entries=(./*(NDY513))
    if (( ${#entries} > 512 )); then
      suffix='+'
    fi
    for entry in "${entries[@]}"; do
      (( seen >= 512 )) && break
      (( seen += 1 ))
      if [[ -L $entry ]]; then continue
      elif [[ -d $entry ]]; then (( dirs += 1 ))
      elif [[ -f $entry ]]; then
        (( files += 1 ))
        if (( $+builtins[zstat] )) && zstat -H file_info -- "$entry" 2>/dev/null; then
          (( bytes += file_info[size] ))
          (( bytes >= 0 )) || valid=0
        else valid=0; fi
      fi
    done
    if (( valid )); then
      for label in B KiB MiB GiB TiB; do
        (( bytes / unit < 1024 )) && break
        [[ $label == TiB ]] && break
        (( unit *= 1024 ))
      done
      if (( unit == 1 )); then size="$bytes B"
      else printf -v size '%d.%d %s' "$((bytes / unit))" "$(((bytes % unit) * 10 / unit))" "$label"; fi
    fi
    # Partial counts and measured bytes are lower bounds, not estimates.
    if [[ -n $suffix && $size != '?' ]]; then
      size="${size% *}+ ${size##* }"
    fi
    _dir_info="FILE $files$suffix │ DIR $dirs$suffix │ $size"
  fi
  _dir_time=$SECONDS
}

# Sampling occurs only in precmd, never in Vi-mode or resize redraws.
typeset -gi _reserve_time=-10
typeset -g _reserve_snapshot='' _reserve_cpu='?' _reserve_mem='?' _reserve_dsk='?'
typeset -gi _reserve_disk_time=-30
typeset -g _reserve_disk_path=''
# Native OS counters; no helper script or sampling delay.
_reserve_collect() {
  emulate -L zsh
  setopt NULL_GLOB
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
  emulate -L zsh
  setopt NULL_GLOB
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
  emulate -L zsh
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
  emulate -L zsh
  local v=$1 color=red bar=''
  local -i n=5 filled=0 i
  if [[ $v == <0-100> ]]; then
    filled=$(((v*n+50)/100))
    if (( filled >= 4 )); then color=green; elif (( filled >= 2 )); then color=yellow; fi
    for ((i=0;i<filled;i++)); do bar+=▓; done
    bar="%B%F{$color}$bar%f%b%F{8}"
    for ((i=filled;i<n;i++)); do bar+=░; done
  else
    bar='%F{8}  ?  '
  fi
  REPLY="$bar%f"
}

_reserve_render() {
  emulate -L zsh
  local cpu mem dsk REPLY
  _reserve_bar "$_reserve_cpu"; cpu=$REPLY
  _reserve_bar "$_reserve_mem"; mem=$REPLY
  _reserve_bar "$_reserve_dsk"; dsk=$REPLY
  _reserve_line="CPU $cpu %F{8}│%f MEM $mem %F{8}│%f DSK $dsk"
}

# Detailed statistics on demand; do not enumerate directories in the prompt.
sysinfo() {
  emulate -L zsh
  local _reserve_line
  _reserve_sample
  _reserve_disk_sample
  _directory_info
  _reserve_render
  print -Pr -- "$_reserve_line"
  print -r -- "$_dir_info"
}

# The (m) length flag counts terminal cells rather than code points.
_fit_text() {
  emulate -L zsh
  local value=$1 style=${3:-middle} piece
  local -i budget=$2 n left right
  REPLY=$value
  (( ${(m)#value} > budget )) || return 0
  REPLY=''
  (( budget > 0 )) || return 0
  REPLY='…'
  n=$((budget-1)); (( n < ${#value} )) || n=$(( ${#value}-1 ))
  while (( n > 0 )); do
    if [[ $style == end ]]; then piece="${value[1,n]}…"
    else
      left=$(((n+1)/2))
      if [[ $style == path && $n -gt 2 ]]; then left=$((n*2/5)); fi
      right=$((n-left))
      piece="${value[1,left]}…"
      (( right )) && piece+=${value[-right,-1]}
    fi
    if (( ${(m)#piece} <= budget )); then REPLY=$piece; return 0; fi
    (( n-- ))
  done
  return 0
}

typeset -gi _prompt_width=0
_update_prompt() {
  emulate -L zsh
  local mode_color=green mode_symbol=● host=${(%):-%m} value=${(%):-%~}
  local display meta mode_label major=" %B%F{blue}┃%f%b " minor="%F{8}│%f"
  local -i width=${COLUMNS:-80} budget meta_cells first_cells
  local REPLY
  case $VIM_MODE in
    NOR) mode_color=yellow; mode_symbol=■ ;;
    VIS) mode_color=magenta; mode_symbol=▶ ;;
  esac
  host=${host//[[:cntrl:]]/?}
  value=${value//[[:cntrl:]]/?}
  _prompt_width=$width
  PS2='%B%F{blue}┃%f%b   '
  if [[ ${TERM:-dumb} == dumb ]] || (( width < 20 || width < 17 + ${(m)#_exit_status} )); then
    PROMPT="%# "
    return 0
  fi
  _fit_text "$host" "$((width-20-${(m)#_exit_status}))"; host=$REPLY
  # Scope the English month format to this expansion only.
  () {
    local LC_ALL=C stamp_format='%D{%d %b %H:%M}'
    meta=${(%)stamp_format}
    meta=${(U)meta}
  }
  meta_cells=12
  if [[ -n $host ]]; then
    meta="$meta${major}${host//\%/%%}"
    (( meta_cells += ${(m)#host} + 3 ))
  fi
  mode_label="%F{${mode_color}}$mode_symbol $VIM_MODE%f"
  PROMPT="%B%F{blue}┏━━┫ %f%b${mode_label}%B%F{blue} ┣━━%f%b"
  first_cells=$((15 + meta_cells + ${(m)#_exit_status}))
  if (( first_cells < width )); then
    PROMPT+=" $meta"
  else
    PROMPT+=$'\n'"%B%F{blue}┣━━ %f%b$meta"
    first_cells=$width  # keep warnings on their own row when metadata wrapped
  fi
  # Resource warnings only; measure the actual display cells.
  local spec metric reserve warn critical mark color plain separator=$major
  local major_plain=' ┃ ' minor_plain=' │ '
  local -i separator_cells=${(m)#major_plain} warning_cells
  for spec in "CPU:$_reserve_cpu:20:5" "MEM:$_reserve_mem:20:10" "DSK:$_reserve_dsk:15:5"; do
    IFS=: read -r metric reserve warn critical <<< "$spec"
    [[ $reserve == <0-100> ]] && (( reserve < warn )) || continue
    if (( reserve < critical )); then mark=▲; color=red
    else mark=△; color=yellow; fi
    plain="$mark $metric"; warning_cells=${(m)#plain}
    if (( first_cells + separator_cells + warning_cells < width )); then
      PROMPT+="$separator"; (( first_cells += separator_cells + warning_cells ))
    else
      PROMPT+=$'\n'"%B%F{blue}┣━━ %f%b"
      first_cells=$((4+warning_cells+${(m)#_exit_status}))
    fi
    PROMPT+="%B%F{$color}$plain%f%b"
    separator=" $minor "; separator_cells=${(m)#minor_plain}
  done
  PROMPT+="%F{red}${_exit_status}%f"$'\n'
  budget=$((width-5)); (( budget > 40 )) && budget=40
  _fit_text "$value" "$budget" path
  display=${REPLY//\%/%%}
  PROMPT+="%B%F{blue}┣━━ %f%b%F{cyan}$display%f"$'\n'
  PROMPT+="%B%F{blue}┗━━%f%b%F{${mode_color}}❯%f "
}

_sync_vi_mode() {
  local mode=INS
  if (( REGION_ACTIVE )); then mode=VIS
  elif [[ $KEYMAP == vicmd || $KEYMAP == viopp ]]; then mode=NOR; fi
  [[ $mode == $VIM_MODE && ${COLUMNS:-80} == $_prompt_width ]] && return 0
  VIM_MODE=$mode
  _update_prompt
  zle reset-prompt
}
zle-keymap-select() { _sync_vi_mode; }
zle-line-init() { _sync_vi_mode; }
zle -N zle-keymap-select
zle -N zle-line-init
_prompt_precmd() {
  LAST_STATUS=$?
  _exit_status=''
  (( LAST_STATUS )) && _exit_status=" ✗ $LAST_STATUS"
  _reserve_sample
  _reserve_disk_sample
  _update_prompt
}
setopt PROMPT_PERCENT PROMPT_CR
unsetopt PROMPT_SUBST
autoload -Uz add-zsh-hook
add-zsh-hook precmd _prompt_precmd

##### Syntax highlighting
typeset -ga region_highlight

_custom_highlight() {
  # emulate resets AUTO_CD; remember the caller's setting first.
  local -i auto_cd=0
  [[ -o autocd ]] && auto_cd=1
  emulate -L zsh
  setopt localoptions noksharrays extendedglob

  region_highlight=()

  local buffer="$BUFFER"
  (( ${#buffer} > ZSH_HL_MAX_LEN )) && return

  local pos=0 idx_start idx_end word check_word tail prefix=''
  local found_command=0
  local -a words
  local -a delimiters=(";" "|" "||" "&&" "|&" "&" ";;" ";&" ";|")
  local -a redirects=("<" ">" ">>" "<<" "<<<" "<>" ">|" "2>" "2>>" "&>" "&>>" "1>" "1>>" "1>&2" "2>&1")
  local -a reserved=(
    if then else elif fi do done case esac while until for repeat select
    time function coproc foreach nocorrect declare export integer local
    readonly typeset '!' in
  )
  local -a starts_cmd_after=(then do elif else time '!' fi done esac)

  local expect_for_var=0
  local in_for_list=0
  local expect_func_name=0
  local in_test=0
  local in_arith=0
  local expect_redir_target=0

  # Quote the ${(z)...} result so literal globs such as "*" stay literal
  # instead of being eligible for another round of shell expansion.
  words=("${(z)buffer}")

  for word in "${words[@]}"; do
    [[ -z $word ]] && continue

    # ${(z)} preserves the shell token text. Walk forward through BUFFER
    # and skip only the whitespace before the next token. This avoids the
    # old pattern-search bug with *, ?, $(...), brackets, and friends.
    tail="${buffer[$((pos + 1)),-1]}"
    (( pos += ${#tail} - ${#${tail##[[:space:]]#}} ))

    idx_start=$pos
    idx_end=$((idx_start + ${#word}))
    pos=$idx_end

    if [[ $word == '[[' ]]; then
      region_highlight+=("$idx_start $idx_end fg=yellow,bold")
      in_test=1
      found_command=0
      continue
    fi

    if (( in_test )) && [[ $word == ']]' ]]; then
      region_highlight+=("$idx_start $idx_end fg=yellow,bold")
      in_test=0
      found_command=0
      continue
    fi

    if [[ $word == \(\(* && $word == *\)\) && ${#word} -ge 4 ]]; then
      region_highlight+=("$idx_start $((idx_start + 2)) fg=yellow,bold")
      region_highlight+=("$((idx_end - 2)) $idx_end fg=yellow,bold")
      if (( idx_end - idx_start > 4 )); then
        region_highlight+=("$((idx_start + 2)) $((idx_end - 2)) fg=white")
      fi
      found_command=0
      continue
    fi

    if [[ $word == \(\(* ]]; then
      region_highlight+=("$idx_start $((idx_start + 2)) fg=yellow,bold")
      in_arith=1
      found_command=0
      if (( idx_end - idx_start > 2 )); then
        region_highlight+=("$((idx_start + 2)) $idx_end fg=white")
      fi
      continue
    fi

    if (( in_arith )) && [[ $word == *\)\) ]]; then
      if (( idx_end - idx_start > 2 )); then
        region_highlight+=("$idx_start $((idx_end - 2)) fg=white")
      fi
      region_highlight+=("$((idx_end - 2)) $idx_end fg=yellow,bold")
      in_arith=0
      found_command=0
      continue
    fi

    if [[ $word == '((' || $word == '(((' ]]; then
      region_highlight+=("$idx_start $idx_end fg=yellow,bold")
      in_arith=1
      found_command=0
      continue
    fi

    if (( in_arith )) && [[ $word == '))' ]]; then
      region_highlight+=("$idx_start $idx_end fg=yellow,bold")
      in_arith=0
      found_command=0
      continue
    fi

    if (( in_test || in_arith )); then
      region_highlight+=("$idx_start $idx_end fg=white")
      continue
    fi

    if [[ " ${delimiters[*]} " == *" $word "* ]]; then
      found_command=0
      prefix=''
      in_for_list=0
      expect_for_var=0
      expect_func_name=0
      expect_redir_target=0
      continue
    fi

    if [[ " ${redirects[*]} " == *" $word "* ]]; then
      region_highlight+=("$idx_start $idx_end fg=yellow,bold")
      expect_redir_target=1
      continue
    fi

    if (( expect_redir_target )); then
      region_highlight+=("$idx_start $idx_end fg=magenta")
      expect_redir_target=0
      continue
    fi

    if [[ " ${reserved[*]} " == *" $word "* ]]; then
      region_highlight+=("$idx_start $idx_end fg=yellow,bold")

      case $word in
        for)      expect_for_var=1; found_command=0 ;;
        in)       in_for_list=1; found_command=0 ;;
        do)       in_for_list=0; found_command=0 ;;
        function) expect_func_name=1; found_command=0 ;;
      esac

      if [[ " ${starts_cmd_after[*]} " == *" $word "* ]]; then
        found_command=0
      fi
      continue
    fi

    if (( expect_for_var )); then
      region_highlight+=("$idx_start $idx_end fg=blue,bold")
      expect_for_var=0
      continue
    fi

    if (( expect_func_name )); then
      region_highlight+=("$idx_start $idx_end fg=blue,bold")
      expect_func_name=0
      continue
    fi

    if (( in_for_list )); then
      # Keep loop values readable. Highlight command substitution as a
      # distinct shell expression rather than letting it confuse positions.
      if [[ $word == '$('*')' ]]; then
        region_highlight+=("$idx_start $idx_end fg=cyan")
      elif [[ $word == *[\*\?\[]* ]]; then
        region_highlight+=("$idx_start $idx_end fg=magenta")
      else
        region_highlight+=("$idx_start $idx_end fg=white")
      fi
      continue
    fi

    if (( found_command == 0 )) &&
       [[ $word == [A-Za-z_][A-Za-z0-9_]#=* ]]; then
      region_highlight+=("$idx_start $idx_end fg=blue")
      continue
    fi

    if [[ $word == '$'* || $word == '${'* ]]; then
      region_highlight+=("$idx_start $idx_end fg=blue")
      # A dynamically supplied command cannot be resolved without evaluation.
      found_command=1
      prefix=''
      continue
    fi

    if [[ $word == '(' || $word == ')' || $word == '{' || $word == '}' || $word == '[' || $word == ']' ]]; then
      region_highlight+=("$idx_start $idx_end fg=white")
      found_command=0
      prefix=''
      continue
    fi

    # Use the unquoted shell word for command lookup, never eval user input.
    check_word="${(Q)word}"
    if [[ $word == '~' || $word == '~/'* ]]; then
      check_word="$HOME${check_word#\~}"
    fi

    # Global aliases are valid outside command position as well.
    if [[ -n $check_word && $word == "$check_word" ]] && (( ${+galiases[$check_word]} )); then
      region_highlight+=("$idx_start $idx_end fg=green,bold")
      if (( ! found_command )); then found_command=1; fi
      prefix=''
      continue
    fi

    if (( found_command == 0 )); then
      # Support simple wrapper chains. Options may consume arguments, so
      # fall back to neutral highlighting rather than guess their grammar.
      if [[ -n $prefix && $word == -* ]]; then
        if [[ $word != -- ]]; then found_command=1; prefix=''; fi
        continue
      fi
      if whence -w -- "$check_word" &>/dev/null; then
        region_highlight+=("$idx_start $idx_end fg=green,bold")
        case $word in
          command|builtin|exec|env|sudo|noglob) prefix=$word; continue ;;
        esac
      elif [[ -z $prefix ]] && (( auto_cd )) && [[ -d $check_word ]]; then
        region_highlight+=("$idx_start $idx_end fg=green,bold")
      elif [[ -z $prefix && $word == "$check_word" && $check_word == *.* && -n ${check_word:e} ]] &&
           (( ${+saliases[${check_word:e}]} )); then
        region_highlight+=("$idx_start $idx_end fg=green,bold")
      else
        region_highlight+=("$idx_start $idx_end fg=red,bold")
      fi
      found_command=1
      prefix=''
    fi
  done
}

# Cursor-aware bracket matching; deliberately not a shell parser.
_highlight_brackets() {
  emulate -L zsh
  local -i n=${#BUFFER} target=$((CURSOR + 1)) i depth=0 partner=0 seen=0
  local ch quote='' expected
  local -a positions closers
  (( n > 0 && n <= ZSH_HL_MAX_LEN )) || return 0

  # In Insert mode, prefer the bracket just typed. In Normal mode, use
  # the bracket under the cursor (ZLE's CURSOR is zero-based).
  if [[ $KEYMAP == viins || $KEYMAP == main ]] && (( CURSOR > 0 )); then
    case ${BUFFER[CURSOR]} in
      '('|')'|'['|']'|'{'|'}') target=$CURSOR ;;
    esac
  fi
  (( target >= 1 && target <= n )) || return 0
  case ${BUFFER[target]} in
    '('|')'|'['|']'|'{'|'}') ;;
    *) return 0 ;;
  esac

  # Scan only when the cursor touches a bracket. Ignore quoted and escaped
  # characters rather than trying to interpret arbitrary shell syntax.
  for (( i=1; i<=n; ++i )); do
    ch=${BUFFER[i]}
    if [[ -n $quote ]]; then
      if [[ $ch == '\' && $quote != "'" ]]; then
        (( ++i ))
      elif [[ $ch == "$quote" || ( $quote == ansi && $ch == "'" ) ]]; then
        quote=''
      fi
      continue
    fi

    case $ch in
      '\') (( ++i )); continue ;;
      '$')
        if [[ ${BUFFER[i+1]} == "'" ]]; then
          quote=ansi
          (( ++i ))
        fi
        continue ;;
      "'"|'"'|'`') quote=$ch; continue ;;
      '(') expected=')' ;;
      '[') expected=']' ;;
      '{') expected='}' ;;
      ')'|']'|'}')
        if (( i == target )); then seen=1; fi
        if (( depth > 0 )) && [[ $ch == "${closers[depth]}" ]]; then
          if (( i == target )); then partner=${positions[depth]}; break; fi
          if (( positions[depth] == target )); then partner=$i; break; fi
          (( --depth ))
        else
          # Do not match across crossed or mismatched brackets.
          depth=0
        fi
        continue ;;
      *) continue ;;
    esac
    if (( i == target )); then seen=1; fi
    (( ++depth ))
    positions[depth]=$i
    closers[depth]=$expected
  done

  (( seen )) || return 0
  if (( partner )); then
    region_highlight+=("$((target - 1)) $target fg=green,bold,underline")
    region_highlight+=("$((partner - 1)) $partner fg=green,bold,underline")
  else
    region_highlight+=("$((target - 1)) $target fg=red,bold,underline")
  fi
  return 0
}

autoload -Uz add-zle-hook-widget

##### Completion setup (interactive guard is at the top of this file)
autoload -Uz compinit compaudit
zmodload zsh/complist

typeset -gi _completion_insecure=0
[[ -n $(compaudit 2>/dev/null) ]] && _completion_insecure=1

typeset -g _compdump="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/compdump"
typeset -g _compcache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/compcache"
mkdir -p -- "$_compcache" "${_compdump:h}"

# Reuse the dump, but never skip the completion security check with -C.
compinit -i -d "$_compdump"

zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path "$_compcache"
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list \
  '' 'm:{a-zA-Z}={A-Za-z}' \
  'r:|[._-]=* r:|=*'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' list-colors ''
zstyle ':completion:*:history-words' menu yes select
zstyle ':completion:*:history-words' list-colors ''
zstyle ':completion:*' rehash true

export PROMPT_EOL_MARK=""

if (( _completion_insecure )); then
  print -P "%F{yellow}warning:%f insecure completion dirs detected"
fi

# Native history suggestion: show a matching command without inserting it.
zmodload zsh/parameter
_suggest() {
  POSTDISPLAY=''
  [[ ( $KEYMAP == viins || $KEYMAP == main ) && -n $BUFFER && $CURSOR == ${#BUFFER} && $BUFFER != *$'\n'* ]] || return 0
  local item
  local -i event floor seen=0
  # Shared/imported history may have gaps. Search up to 200 real entries,
  # bounded to 1000 IDs so sparse history cannot stall the ZLE redraw.
  floor=$(( HISTCMD > 1000 ? HISTCMD - 1000 : 1 ))
  for (( event=HISTCMD-1; event>=floor && seen<200; --event )); do
    item=${history[$event]-}
    [[ -n $item ]] || continue
    (( ++seen ))
    if [[ $item == "$BUFFER"* && $item != "$BUFFER" && $item != *$'\n'* ]]; then
      POSTDISPLAY=${item[${#BUFFER}+1,-1]}
      break
    fi
  done
  if [[ -n $POSTDISPLAY ]]; then
    region_highlight+=("${#BUFFER} $((${#BUFFER}+${#POSTDISPLAY})) fg=8")
  fi
}
_accept() {
  if [[ -n $POSTDISPLAY && $CURSOR == ${#BUFFER} ]]; then
    BUFFER+=$POSTDISPLAY; CURSOR=${#BUFFER}; POSTDISPLAY=''
  else zle forward-char; fi
}
zle -N _accept
bindkey -M viins '^[[C' _accept
bindkey -M viins '^[OC' _accept
# Recompute highlighting before adding the hint to avoid accumulating regions.
typeset -ga _base_highlight=()
typeset -g _last_buffer=''
typeset -gi _highlight_valid=0
_redraw() {
  _sync_vi_mode
  if (( _highlight_valid )) && [[ $BUFFER == "$_last_buffer" ]]; then
    region_highlight=("${_base_highlight[@]}")
  else
    _custom_highlight
    _base_highlight=("${region_highlight[@]}")
    _last_buffer=$BUFFER
    _highlight_valid=1
  fi
  _highlight_brackets
  _suggest
}
_finish() { POSTDISPLAY=''; region_highlight=(); _highlight_valid=0; }
add-zle-hook-widget line-pre-redraw _redraw
add-zle-hook-widget line-finish _finish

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
if (( $+commands[fzf] )); then
  _fzf_init=$(fzf --zsh 2>/dev/null) && eval "$_fzf_init"
  unset _fzf_init
fi

# Arrowless Insert-mode editing (and separate completion-menu navigation).
# Native Ctrl+R intentionally wins over optional fzf (see README).
bindkey -M viins '^F' _accept
bindkey -M viins '^B' backward-char
bindkey -M viins '^A' beginning-of-line
bindkey -M viins '^E' end-of-line
bindkey -M viins '^P' up-line-or-search
bindkey -M viins '^N' down-line-or-search
bindkey -M viins '^R' history-incremental-search-backward
bindkey -M viins '^@' expand-or-complete
bindkey -M viins '^[[Z' reverse-menu-complete
# zsh/complist supplies the menuselect keymap.
if bindkey -M menuselect >/dev/null 2>&1; then
  bindkey -M menuselect '^P' reverse-menu-complete
  bindkey -M menuselect '^N' menu-complete
  bindkey -M menuselect '^B' backward-char
  bindkey -M menuselect '^F' forward-char
  bindkey -M menuselect '^I' menu-complete
  bindkey -M menuselect '^[[Z' reverse-menu-complete
fi
