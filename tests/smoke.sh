#!/bin/sh
# Run from any directory using a normal checkout. Optional runtimes are skipped.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/dotfiles-smoke.XXXXXX")
# Keep the tmux socket path short and private (including on macOS).
socket="$work/tmux.sock"
cleanup() {
    if command -v tmux >/dev/null 2>&1; then
        tmux -S "$socket" kill-server >/dev/null 2>&1 || :
    fi
    rm -rf -- "$work"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
pass() { printf 'PASS %s\n' "$1"; }
skip() { printf 'SKIP %s (not installed)\n' "$1"; }
run() {
    name=$1; shift
    if "$@" >"$work/log" 2>&1; then pass "$name"; else
        cat "$work/log" >&2
        printf 'FAIL %s\n' "$name" >&2
        exit 1
    fi
}
export HOME="$work/home" ZDOTDIR="$work/home"
export XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state" XDG_CACHE_HOME="$HOME/.cache"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export TERM=xterm-256color DOTFILES_PLAIN=1
unset NO_COLOR
unset TMUX TMUX_PANE ENV BASH_ENV INPUTRC CDPATH GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE HISTFILE VIMINIT EXINIT MYVIMRC GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS
# Bash startup should not inherit any personal Readline settings.
export INPUTRC=/dev/null
mkdir -p "$HOME/.config/nvim" "$work/repo"
cp "$root/.vimrc" "$HOME/.vimrc"
cp "$root/.config/nvim/init.lua" "$HOME/.config/nvim/init.lua"
cd "$work/repo"
git init -q
git -c user.name=Smoke -c user.email=smoke@example.invalid -c commit.gpgsign=false commit --allow-empty -qm initial
mkdir -p sample/empty "sample/dir space" sample/.hidden-dir
printf 'needle\n' > sample/example.txt
printf 'needle\n' > 'sample/file space.txt'
printf 'hidden\n' > sample/.hidden
printf 'nested\n' > sample/empty/nested.txt
if ln -s example.txt sample/link.txt 2>/dev/null && [ ! -L sample/link.txt ]; then rm -f sample/link.txt; fi
export SMOKE_WORK="$work"
# The same tests run in Bash and Zsh after the actual rc file has been loaded.
cat > "$work/check-shell" <<'CHECK'
set -e
for name in g gs gb gl e f l c gr bak h watch paths ports sysinfo config clipcopy clippaste; do
    type "$name" >/dev/null
done
for name in ga gc gp gf gd gds gxi ff ft ffile fdir ftext path_entries; do
    if type "$name" >/dev/null 2>&1; then
        # An unrelated executable with the same name is not a shell alias.
        if alias "$name" >/dev/null 2>&1 || typeset -f "$name" >/dev/null 2>&1; then
            printf 'Unexpected legacy shortcut: %s\n' "$name" >&2
            exit 1
        fi
    fi
done
for name in rm cp mv ls; do
    if alias "$name" >/dev/null 2>&1; then exit 1; fi
done
for candidate in nvim vim vi; do
    if command -v "$candidate" >/dev/null 2>&1; then break; fi
done
[ "$EDITOR" = "$candidate" ] && [ "$VISUAL" = "$EDITOR" ]
g --version >/dev/null
[ "$(gb)" = "$(git branch --show-current)" ]
gs | grep -q '^## '
gl | grep -q 'initial'
( PATH=/usr/bin:/bin; [ "$(paths)" = "$(printf '/usr/bin\n/bin\n')" ] )
f file example | grep -q 'example.txt'
f dir sample | grep -q 'sample'
f txt needle sample | grep -q 'needle'
f file 'file space' sample | grep -q 'file space.txt'
f file '' sample | grep -q '/.hidden$'
f txt NEEDLE sample | grep -qi 'needle'
[ "$(l dir sample)" = "$(printf 'dir space\nempty')" ]
[ "$(l file sample)" = "$(printf 'example.txt\nfile space.txt')" ]
[ -z "$(l dir sample/empty)" ]
l sample | grep -q 'example.txt'
if l sample | grep -q '\.hidden'; then exit 1; fi
l all sample | grep -q '^\.hidden$'
l size sample | grep -q '\.hidden$'
[ "$(l size sample | wc -l | tr -d ' ')" = "$(command ls -A sample | wc -l | tr -d ' ')" ]
# Invalid invocations fail instead of silently searching or listing everything.
if f unknown >/dev/null 2>&1 || f txt >/dev/null 2>&1 || l dir sample extra >/dev/null 2>&1; then exit 1; fi
bak sample/example.txt | grep -q '\.bak$'
rm -f sample/*.bak
# Copy both types with one shortcut; refuse an overwrite interactively.
copy_test=$(mktemp -d "$SMOKE_WORK/copy.XXXXXX")
c sample/example.txt "$copy_test/file"
c sample "$copy_test/dir"
cmp sample/example.txt "$copy_test/file"
cmp sample/example.txt "$copy_test/dir/example.txt"
printf 'keep me\n' > "$copy_test/file"
printf 'n\n' | c sample/example.txt "$copy_test/file" || :
[ "$(cat "$copy_test/file")" = 'keep me' ]
[ "$(printf 'Alpha\nBETA\n' | gr alpha)" = Alpha ]
[ "$(printf 'Alpha\nBETA\n' | gr -v alpha)" = BETA ]
[ "$(printf 'Alpha\nBETA\nGamma\n' | gr 'alpha|beta')" = "$(printf 'Alpha\nBETA')" ]
[ "$(printf '  Alpha   beta\n' | gr alpha)" = '  Alpha   beta' ]
[ "$(l size sample | awk -F '\t' '$2 == "file space.txt" { print $2 }')" = 'file space.txt' ]
[ "$(gr NEEDLE sample/example.txt)" = needle ]
if printf 'Alpha\n' | gr absent >/dev/null; then exit 1; fi
CHECK
if command -v bash >/dev/null 2>&1; then
    run 'Bash syntax' bash -n "$root/.bashrc"
    run 'Bash startup, Vi, Git, helpers and prompt' bash --noprofile --rcfile "$root/.bashrc" -ic '
        set -o | grep -Eq "^vi[[:space:]]+on$" || exit 1
        false; _prompt; rc=$?
        [[ $rc == 1 && $PS1 == "\n# "*"[1]"*"\n" ]] || exit 1
        [[ $PS1 != *"\e["* ]] || exit 1
        . "$SMOKE_WORK/check-shell"
    '
else skip Bash; fi
if command -v zsh >/dev/null 2>&1; then
    run 'Zsh syntax' zsh -f -n "$root/.zshrc"
    run 'Zsh startup, Vi, Git, helpers and prompt' zsh -f -ic '
        source "$1" || exit 1
        bindkey -lL main | grep -q viins || exit 1
        false; print -P -- "$PROMPT" > "$SMOKE_WORK/prompt"
        [[ -z $(head -n 1 "$SMOKE_WORK/prompt") ]] || exit 1
        grep -Eq "^# .*\[1\]$" "$SMOKE_WORK/prompt" || exit 1
        [[ $PROMPT != *%F* ]] || exit 1
        source "$SMOKE_WORK/check-shell"
    ' smoke "$root/.zshrc"
else skip Zsh; fi
# Mock installed optional tools; their initialization must remain conditional.
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/eza" <<'MOCK'
#!/bin/sh
printf 'mock-eza\n'
MOCK
cat > "$HOME/.local/bin/zoxide" <<'MOCK'
#!/bin/sh
[ "$1" = init ] || exit 1
printf '%s\n' 'z() { printf "mock-zoxide\\n"; }'
MOCK
cat > "$HOME/.local/bin/fzf" <<'MOCK'
#!/bin/sh
case $1 in --bash|--zsh) printf '%s\n' 'DOTFILES_MOCK_FZF=loaded' ;; *) exit 1 ;; esac
MOCK
chmod +x "$HOME/.local/bin/eza" "$HOME/.local/bin/zoxide" "$HOME/.local/bin/fzf"
cat > "$work/check-enhanced" <<'CHECK'
set -e
[ "$(ll)" = mock-eza ]
[ "$(la)" = mock-eza ]
if alias ls >/dev/null 2>&1; then exit 1; fi
l file sample | grep -q "example.txt"
[ "$(z)" = mock-zoxide ]
[ "$DOTFILES_MOCK_FZF" = loaded ]
CHECK
if command -v bash >/dev/null 2>&1; then
    run 'Bash optional integrations (mocked)' env DOTFILES_PLAIN=0 TERM=dumb bash --noprofile --rcfile "$root/.bashrc" -ic '. "$SMOKE_WORK/check-enhanced"'
fi
if command -v zsh >/dev/null 2>&1; then
    run 'Zsh optional integrations (mocked)' env DOTFILES_PLAIN=0 TERM=dumb zsh -f -ic 'source "$1"; source "$SMOKE_WORK/check-enhanced"' smoke "$root/.zshrc"
fi

if command -v vim >/dev/null 2>&1; then
    run 'Vim config' vim -N -u "$HOME/.vimrc" -i NONE -n -es \
        -c 'if !&number || !&relativenumber || &shiftwidth != 2 | cquit | endif' -c 'qa!'
else skip Vim; fi
if command -v nvim >/dev/null 2>&1; then
    run 'Neovim shared config' nvim --headless -u "$HOME/.config/nvim/init.lua" -i NONE -n \
        -c 'if !&number || !&relativenumber || &shiftwidth != 2 | cquit | endif' -c 'qa!'
else skip Neovim; fi
if command -v tmux >/dev/null 2>&1; then
    run 'tmux startup' tmux -S "$socket" -f "$root/.tmux.conf" new-session -d -s smoke 'sleep 60'
    [ "$(tmux -S "$socket" show-options -gqv prefix)" = C-a ]
    [ "$(tmux -S "$socket" show-window-options -gqv mode-keys)" = vi ]
    [ "$(tmux -S "$socket" show-options -gqv status-keys)" = vi ]
    pass 'tmux native Vi and prefix'
else skip tmux; fi
if command -v pwsh >/dev/null 2>&1; then
    export SMOKE_PS_PROFILE="$root/.config/powershell/Microsoft.PowerShell_profile.ps1"
    run 'PowerShell profile syntax' pwsh -NoLogo -NoProfile -NonInteractive -Command '
        $tokens = $null; $errors = $null
        [void][System.Management.Automation.Language.Parser]::ParseFile($env:SMOKE_PS_PROFILE, [ref]$tokens, [ref]$errors)
        if ($errors.Count) { $errors | Out-String | Write-Error; exit 1 }
    '
    # Load only these functions from the parsed profile; no terminal initialization.
    run 'PowerShell find/list helpers' pwsh -NoLogo -NoProfile -NonInteractive -Command '
        $ErrorActionPreference = "Stop"
        $tokens = $null; $errors = $null
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($env:SMOKE_PS_PROFILE, [ref]$tokens, [ref]$errors)
        $names = @("f", "l", "gr", "paths", "Find-DotfilePaths", "Find-DotfileText")
        foreach ($node in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -in $names }, $false)) {
            . ([scriptblock]::Create($node.Extent.Text))
        }
        if (((paths) -join "`n") -cne (($env:PATH -split [IO.Path]::PathSeparator) -join "`n")) { throw "paths" }
        if (-not (f file example sample | Where-Object { $_ -match "example\.txt$" })) { throw "f file" }
        if (-not (f dir "dir space" sample)) { throw "f dir" }
        if (-not (f txt NEEDLE sample | Where-Object { $_ -match "needle" })) { throw "f txt" }
        if ($IsWindows) {
            foreach ($name in @(".hidden", ".hidden-dir")) {
                $item = Get-Item -LiteralPath (Join-Path sample $name) -Force
                $item.Attributes = $item.Attributes -bor [IO.FileAttributes]::Hidden
            }
        }
        if (@(l dir sample).Count -ne 2) { throw "l dir" }
        if (@(l file sample).Count -ne 2) { throw "l file" }
        if (@(l all sample | Where-Object Name -eq ".hidden").Count -ne 1) { throw "l all" }
        if (@(l size sample | Where-Object Name -eq ".hidden").Count -ne 1) { throw "l size" }
        if ((Get-Alias ft).Definition -ne "Format-Table") { throw "native ft" }
        if ((@("Alpha", "BETA") | gr alpha | Out-String).Trim() -ne "Alpha") { throw "gr filter" }
    '
else skip PowerShell; fi
run 'Git defaults syntax' git config --file "$root/.config/git/defaults.gitconfig" --list
printf 'Smoke checks completed. Test interactive keys and prompt on your own terminal too.\n'
