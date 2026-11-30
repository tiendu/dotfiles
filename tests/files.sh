# Source after loading .bashrc or .zshrc; exercise the public commands.
(
  fixture=$(mktemp -d "$HOME/file-helpers.XXXXXXXX") || exit 1
  trap 'command rm -rf -- "$fixture"' EXIT
  fixture=$(cd -- "$fixture" && pwd -P) || exit 1
  mkdir -p "$fixture/.git" "$fixture/Config Dir" "$fixture/.hidden" || exit 1
  printf original > "$fixture/Config Dir/Config[1].txt" || exit 1
  printf hidden > "$fixture/.hidden/CONFIG[1].TXT" || exit 1
  printf ignored > "$fixture/.git/config[1].txt" || exit 1
  printf unrelated > "$fixture/Config Dir/config1.txt" || exit 1
  ln -s "$fixture/Config Dir" "$fixture/linked" || exit 1
  before=$PWD
  actual=$(ff 'config[1]' "$fixture" | LC_ALL=C sort) || exit 1
  expected=$(printf '%s\n' "$fixture/.hidden/CONFIG[1].TXT" "$fixture/Config Dir/Config[1].txt" | LC_ALL=C sort) || exit 1
  [[ $actual == "$expected" ]] || exit 1
  [[ $(fdir 'CONFIG' "$fixture") == "$fixture/Config Dir" ]] || exit 1
  [[ -z $(ff 'missing' "$fixture") ]] || exit 1
  [[ $PWD == "$before" ]] || exit 1
  # Fixed timestamp makes the collision check deterministic.
  date() { printf '%s\n' '20261130-120000'; }
  src="$fixture/Config Dir/Config[1].txt"
  backup=$(bak "$src") || exit 1
  [[ $backup == "$src.20261130-120000.bak" && $(cat "$backup") == original ]] || exit 1
  printf changed > "$src" || exit 1
  if bak "$src" >/dev/null 2>&1; then exit 1; fi
  [[ $(cat "$backup") == original ]] || exit 1
  if bak "$fixture" >/dev/null 2>&1; then exit 1; fi
  if bak "$fixture/missing" >/dev/null 2>&1; then exit 1; fi
  if ff a b c >/dev/null 2>&1; then exit 1; fi
  printf 'PASS: file helpers\n'
)
