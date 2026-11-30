#!/usr/bin/env bash
# Exercise native Git aliases without touching the real home or any network.
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-git.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_COMMON_DIR GIT_CONFIG_COUNT
export HOME="$tmp/home with spaces" XDG_CONFIG_HOME="$tmp/home with spaces/.config"
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig" GIT_CONFIG_NOSYSTEM=1
export GIT_TERMINAL_PROMPT=0
mkdir -p "$HOME/.config/git"
cd "$tmp"
cp "$root/.config/git/"*.gitconfig "$HOME/.config/git/"
# Use the documented installation path, including Git's tilde expansion.
git config --global --add include.path '~/.config/git/aliases.gitconfig'
git config --global user.name 'Dotfiles Test'
git config --global user.email 'test@example.invalid'
[[ $(git config --global --get user.name) == 'Dotfiles Test' ]]
[[ $(git config --get alias.new) == 'switch -c' ]]
# Defaults are independent and opt-in.
if git config --get pull.ff >/dev/null; then exit 1; fi
git config --global --add include.path '~/.config/git/defaults.gitconfig'
[[ $(git config --get pull.ff) == only ]]
[[ $(git config --get push.autoSetupRemote) == true ]]
[[ $(git config --get rerere.enabled) == true ]]

git init -q -b main "$tmp/repo"
cd "$tmp/repo"
printf 'base\n' > 'file name.txt'
git add -- 'file name.txt'
git commit -qm base
git new dev
[[ $(git branch --show-current) == dev ]]
printf 'dev\n' > 'file name.txt'
git add -- 'file name.txt'
git unstage 'file name.txt'
git diff --cached --quiet
git discard 'file name.txt'
[[ $(cat 'file name.txt') == base ]]
printf 'dev\n' > 'file name.txt'
git add -- 'file name.txt'
git commit -qm dev
printf 'amended\n' > 'file name.txt'
git add -- 'file name.txt'
git amend --quiet
[[ $(git log -1 --format=%s) == dev ]]
git uncommit
[[ $(git log -1 --format=%s) == base ]]
[[ $(git show ':file name.txt') == amended ]]
[[ $(cat 'file name.txt') == amended ]]
git commit -qm dev

# Untrack preserves the file locally.
printf 'local\n' > 'local file'
git add -- 'local file'
git commit -qm local
git untrack 'local file'
[[ -f 'local file' ]]
if git ls-files --error-unmatch -- 'local file' >/dev/null 2>&1; then exit 1; fi
git commit -qm untrack
rm -- 'local file'

# Native worktrees refuse to remove a dirty checkout without --force.
git wtnew experiment "$tmp/work tree"
[[ $(git -C "$tmp/work tree" branch --show-current) == experiment ]]
git wtlist | grep -q '\[experiment\]'
printf 'dirty\n' > "$tmp/work tree/file name.txt"
if git wtrm "$tmp/work tree" >/dev/null 2>&1; then exit 1; fi
git -C "$tmp/work tree" discard 'file name.txt'
git wtrm "$tmp/work tree"
git show-ref --verify --quiet refs/heads/experiment
git wt list >/dev/null

# Create a real content conflict and check the conflict listing.
git switch -q main
printf 'main\n' > 'file name.txt'
git commit -qam main
if git merge dev >/dev/null 2>&1; then exit 1; fi
[[ $(git conflicts) == 'file name.txt' ]]
git merge --abort
git graph >/dev/null
git branches >/dev/null

# Use a local bare repository instead of a hosting service.
git init -q --bare -b main "$tmp/remote.git"
git remote add origin "$tmp/remote.git"
git publish
[[ $(git rev-parse --abbrev-ref '@{upstream}') == origin/main ]]
[[ -z $(git incoming) && -z $(git outgoing) ]]
printf 'ahead\n' > ahead
git add ahead
git commit -qm ahead
[[ $(git outgoing) == *ahead* ]]
git push
git clone -q "$tmp/remote.git" "$tmp/peer"
printf 'remote\n' > "$tmp/peer/remote"
git -C "$tmp/peer" add remote
git -C "$tmp/peer" commit -qm remote
git -C "$tmp/peer" push -q
git fetch -q
[[ $(git incoming) == *remote* ]]
git update
[[ -f remote && -z $(git incoming) ]]
# A divergent update must fail rather than silently merge or rebase.
printf 'local\n' > local
git add local
git commit -qm local
printf 'other\n' > "$tmp/peer/other"
git -C "$tmp/peer" add other
git -C "$tmp/peer" commit -qm other
git -C "$tmp/peer" push -q
before=$(git rev-parse HEAD)
if git update >/dev/null 2>&1; then exit 1; fi
[[ $(git rev-parse HEAD) == "$before" ]]
printf 'PASS: Native Git aliases, defaults, worktrees, conflicts and local sync\n'
