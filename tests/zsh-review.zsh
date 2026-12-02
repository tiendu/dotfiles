# Source from tests/check.sh after interactive startup in the isolated home.
(
  [[ ! -o warncreateglobal ]] || exit 1
  [[ $(bindkey -M viins '^R') == *history-incremental-search-backward* ]] || exit 1
  check_color() {
    local BUFFER=$1 expected=$2
    local -a region_highlight=()
    _custom_highlight
    if (( ! ${region_highlight[(Ie)$expected]} )); then
      print -ru2 -- "FAIL: $BUFFER (missing $expected): ${region_highlight[*]}"
      return 1
    fi
  }
  check_color 'command true' '8 12 fg=green,bold' || exit 1
  check_color 'builtin print' '8 13 fg=green,bold' || exit 1
  check_color 'env FOO=bar true' '4 11 fg=blue' || exit 1
  check_color 'env FOO=bar true' '12 16 fg=green,bold' || exit 1
  check_color 'command dotfiles_missing_xyz' '8 28 fg=red,bold' || exit 1
  check_color 'command -v dotfiles_missing_xyz' '0 7 fg=green,bold' || exit 1
  setopt autocd
  mkdir -p -- "$HOME/auto-cd-test" || exit 1
  check_color '~/auto-cd-test' '0 14 fg=green,bold' || exit 1
  unsetopt autocd
  check_color '~/auto-cd-test' '0 14 fg=red,bold' || exit 1
  alias -g DOTPIPE='| cat'
  check_color 'print DOTPIPE' '6 13 fg=green,bold' || exit 1
  alias -s dottest=cat
  check_color 'sample.dottest' '0 14 fg=green,bold' || exit 1
  # Stop after one frame; verify stderr, stdout and shell function support.
  sleep() { return 7; }
  watch_probe() { print -r -- stdout; print -ru2 -- stderr; return 4; }
  local_output=$(watch -t watch_probe)
  [[ $? == 7 && $local_output == $'\e[H\e[2Jstdout\nstderr' ]] || exit 1
  print -r -- 'PASS: Zsh review regressions'
)
