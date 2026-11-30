#!/usr/bin/env zsh
# Run from a regular checkout:
#   zsh -f tests/brackets.zsh /path/to/dotfiles
emulate -L zsh
setopt no_aliases

root=${1:-.}
if [[ ! -r $root/.zshrc ]]; then
  print -u2 -- "Cannot read $root/.zshrc"
  exit 2
fi
# Load only the scanner, not the interactive startup config. The function's
# closing brace is unindented, so this extracts the exact patched function.
source <(sed -n '/^_highlight_brackets() {$/,/^}$/p' "$root/.zshrc")
if (( ! $+functions[_highlight_brackets] )); then
  print -u2 -- 'Bracket scanner not found.'
  exit 2
fi

typeset -gi ZSH_HL_MAX_LEN=1000 passed=0 failed=0
check() {
  local name=$1 BUFFER=$2 KEYMAP=$4 original=$2
  local -i CURSOR=$3 original_cursor=$3
  shift 4
  local -a region_highlight=('0 1 fg=blue') expected=('0 1 fg=blue' "$@")
  _highlight_brackets
  if [[ ${(j:|:)region_highlight} == "${(j:|:)expected}" &&
        $BUFFER == "$original" ]] && (( CURSOR == original_cursor )); then
    (( ++passed ))
    print -r -- "PASS: $name"
  else
    (( ++failed ))
    print -ru2 -- "FAIL: $name"
    print -ru2 -- "  expected: ${(j:|:)expected}"
    print -ru2 -- "  actual:   ${(j:|:)region_highlight}"
    print -ru2 -- "  buffer/cursor: $BUFFER / $CURSOR"
  fi
}

g='fg=green,bold,underline'
r='fg=red,bold,underline'
check 'nested square pair' 'f(a[0],{b})' 3 vicmd "3 4 $g" "5 6 $g"
check 'outer parentheses' 'f(a[0],{b})' 10 vicmd "10 11 $g" "1 2 $g"
check 'curly pair' 'f(a[0],{b})' 7 vicmd "7 8 $g" "9 10 $g"
check 'insert mode after close' 'f(a[0],{b})' 6 viins "5 6 $g" "3 4 $g"
check 'insert mode at start' '[]' 0 viins "0 1 $g" "1 2 $g"
check 'insert mode adjacent brackets' '()[]' 2 viins "1 2 $g" "0 1 $g"
check 'unmatched opening' 'f(' 2 viins "1 2 $r"
check 'unmatched closing' 'f)' 2 viins "1 2 $r"
check 'crossed brackets' '([)]' 0 vicmd "0 1 $r"
check 'escaped opener' 'echo \(' 7 viins
check 'even backslashes' '\\(' 3 viins "2 3 $r"
check 'single quoted brackets' "'[x]'" 1 vicmd
check 'double quoted brackets' '"[x]"' 1 vicmd
check 'ANSI C quoted escaped apostrophe' $'$\'a\\\'[x]\'' 5 vicmd
check 'quoted closer ignored' 'f(")")' 1 vicmd "1 2 $g" "5 6 $g"
check 'no bracket at cursor' 'f(x)' 2 vicmd
check 'empty buffer' '' 0 viins
# Check character offsets on a UTF-8 locale where one is available.
local_check='é'
if [[ ${#local_check} == 1 ]]; then
  check 'multibyte character before bracket' 'é[0]' 1 vicmd "1 2 $g" "3 4 $g"
else
  print -r -- 'SKIP: multibyte test (no UTF-8 locale)'
fi
ZSH_HL_MAX_LEN=2
check 'length guard' 'f(x)' 1 vicmd

print -r -- "Passed: $passed; failed: $failed"
(( failed == 0 ))
