# Dotfiles — workstation (`main`)

Native Vi muscle memory with optional workstation conveniences. The `minimal`
branch is the portable, dependency-light alternative. Both share Git shortcuts
and operational helpers. Missing optional tools never require an installation
at shell startup.

## Install

Back up existing dotfiles first. Review in an ordinary clone before installing.

```sh
git clone --bare https://github.com/tiendu/dotfiles.git "$HOME/.dotfiles"
git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" checkout main
git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" config --local status.showUntrackedFiles no
```

For existing installations, inspect `config status`, then fetch and fast-forward
`main` only from a clean tree. Do not force checkout. To use the portable branch,
fetch `minimal` and switch to it after reviewing local changes. Bash login
shells must source `.bashrc`. See [Windows setup](docs/windows.md).

## Workstation experience

The optional tools are `eza`, `zoxide`, `fzf` (0.48+ shell integration), `fd`,
`ripgrep`, `bat`, `jq`, Neovim and tmux. Install the tools independently.
`ls` remains native in every shell. Bash/Zsh use eza for `ll`, `la`, `tree`
when present; otherwise `ll` and `la` use `ls -lh` and `ls -lah`, and `tree`
is available only if installed separately. PowerShell retains its
object-producing `ls`; `ll`/`la` use eza when present. zoxide provides `z`;
without it, use `cd`. fzf enables its native file/directory bindings on Bash/Zsh
while Ctrl+R retains native history search in insert mode. On PowerShell fzf
is a standalone CLI.
Zsh optionally sources package-managed `zsh-autosuggestions` and
`zsh-syntax-highlighting` from standard Homebrew/Linux share directories.
Without them, native editing, completion and history still work. No plugin
manager or automatic downloads. Miniforge's bin directory is retained if it
exists; Homebrew GNU replacements are no longer automatically added to PATH.

A blank line separates commands from the next two-line prompt, which shows
time, user/host, path and a failure indicator:

```sh
# 23:39 | user@host | ~/dev/project
git status -sb
```

The input line has no printable prompt prefix, so both lines can be copied.
Bash/Zsh show failed exit codes; PowerShell uses `[!]`. Supported terminals
use a blinking block in Insert mode and a steady block in Normal mode.
Vim/Neovim follow the same convention where supported. Other terminals retain
native cursor behavior. `NO_COLOR=1` disables prompt colors. No resource
sampling, directory enumeration, custom width calculations or background jobs
in the prompt. Run `sysinfo` for native system information on demand.

Set `DOTFILES_PLAIN=1` before launching a fresh Bash, Zsh or PowerShell to skip
optional shell integrations (including mode cursor changes, prompt colors and
predictions).
File/text helpers still choose available backends. For stock application behavior:

```sh
bash --noprofile --norc
zsh -f
pwsh -NoProfile
vim -Nu NONE
nvim --clean
tmux -L plain -f /dev/null new
```

## Editor and terminal

`e file` selects Neovim, then Vim, then system Vi. The real `vi` and `vim`
commands are not aliased. Shared `.vimrc` provides relative numbers, syntax,
whitespace indicators, persistent undo, clipboard integration where supported,
2-space defaults, 4-space Python indentation and hard tabs for Make/Go.
For sensitive files, use `:setlocal noundofile` before editing. Native `:grep`
uses ripgrep if installed. Neovim's small `init.lua` adds native completion
where supported, netrw preferences and yank feedback. No `jk`, leader or custom
editing mappings. If migrating from minimal, remove/back up a leftover
`init.vim` before using `init.lua`; Neovim must not load both startup files.

Ghostty retains its theme, font, transparency and animated shader. tmux retains
its workstation features: Ctrl+A prefix, hjkl pane navigation, HJKL resizing,
Ctrl+G popup, Space session picker, Vi copy mode and OSC 52, pane borders, and
red synchronized-pane warning. Start a fresh server to discard old mappings.
Native tmux commands and scrollback remain available. Requires tmux 3.2+.
Older administration notes remain in [workstation notes](docs/workstation.md).

## Git shortcuts

Bash, Zsh and PowerShell provide only four shortcuts:

| Command | Expansion |
| --- | --- |
| `g` | `git` |
| `gs` | `git status -sb` |
| `gl` | `git log --oneline --decorate --graph --max-count=15` |
| `gb` | `git branch --show-current` |

Use native Git subcommands for everything else: `g add`, `g commit`, `g push`,
`g diff`, `g switch`, `g worktree`, etc. There are no hidden flags on `g`.
`gb` prints nothing in detached HEAD state. No Git alias include is required.
In PowerShell, `gl` replaces the built-in Get-Location alias; use `pwd` instead.

If upgrading from the old configuration, inspect and remove its include once
(the following removes only that exact value; a missing value is harmless):

```sh
git config --global --get-all include.path
git config --global --fixed-value --unset-all include.path '~/.config/git/aliases.gitconfig'
```

If the include is listed under a different spelling, remove that exact value
instead. Other global configuration and personal aliases are untouched. Start
fresh shells so the removed shell aliases and functions are no longer loaded.
Use `rm -i`, `cp -i` or `mv -i` explicitly when confirmation is needed; the
shell configuration no longer aliases these commands.
`c source destination` copies files or directories: Bash/Zsh use `cp -Ri`
(recursive, prompt before overwriting); PowerShell uses `Copy-Item -Recurse
-Confirm` and may prompt even for new files. Native copy commands are unchanged.

Optionally enable the separate defaults file, once, after reviewing it:

```sh
git config --global --add include.path '~/.config/git/defaults.gitconfig'
```

It enables fast-forward-only pulls and zdiff3 conflict markers only. Git 2.37+
is recommended. No automatic upstream setup, fetch pruning, or reuse of recorded
conflict resolutions is configured here. Use `g pull --rebase`, `g push -u`,
`g fetch --prune`, etc. explicitly when appropriate.
For stock Git behavior, leave this include disabled or remove it:

```sh
git config --global --fixed-value --unset-all include.path '~/.config/git/defaults.gitconfig'
```


## Smoke test

From an ordinary repository clone (not the bare Git directory), run:

```sh
sh tests/smoke.sh
```

This uses a temporary home, test Git repository and private tmux socket. It
checks native startup and mocked eza/zoxide/fzf integrations, and reports missing runtimes as skips. Bash,
Zsh, Vim, Neovim and tmux are exercised when available; PowerShell is parsed
without loading the profile. On Windows, run the shell test from Git Bash or
check the PowerShell profile separately. Interactive keyboard and terminal
behavior still needs a manual check on each platform.

## Helper reference

- `h [pattern]`: show the latest 15 unique commands (or matching commands),
  oldest first so the newest is closest to the prompt. Native history IDs
  are retained. Use `h docker` or `h "git commit"` for case-insensitive literal
  substring matching; refine the pattern if needed. Recall an ID with `!123`
  in Bash/Zsh or `r 123` in
  PowerShell. PowerShell IDs refer to the current session only; use Ctrl+R
  for persistent PSReadLine history. The helper does not rewrite history;
  `h` lookups themselves are omitted from the view. Native
  `history`/`Get-History` remain available; IDs can change or expire.
- `f file [pattern] [root]` and `f dir [pattern] [root]`: list matching file and
  directory paths, one per line. Search the current directory by default;
  use `f file nginx /etc`, `f dir config`, or `f file "" /etc` to list all files there.
  Matching is a case-insensitive literal substring of the entry name. Hidden
  and ignored entries are included except `.git`; symlinks are not followed.
  Prefer `fd` or Debian/Ubuntu's `fdfind`, then native `find` on Unix or
  PowerShell filesystem traversal. No editor, directory change or fzf needed.
  Output is intended for ordinary filenames (embedded newlines are ambiguous).
- `f txt pattern [root]`: recursively search file contents for a nonempty,
  case-insensitive literal string, with filenames and line numbers. Defaults to
  the current directory; use `f txt "connection refused" /var/log` or `f txt TODO`.
  Hidden and ignored files are included; `.git` entries below the root are
  excluded. Prefer `rg`, then `grep` on Unix or native `Select-String` in
  PowerShell. Binary detection and output colors depend on the backend; the
  PowerShell fallback skips files with NUL bytes in the first 8 KiB.
  PowerShell's native `ft` (Format-Table) alias is left intact.
  Use `grep` or `rg` directly for regular expressions, pipes and advanced flags.
- `l [root]`: list visible immediate entries; `l all [root]` includes hidden
  entries. `l dir [root]` and `l file [root]` list visible immediate directories
  and regular files respectively, excluding symlinks/reparse points. No recursion
  in these listing modes. `l size [root]` measures each immediate entry (including
  hidden ones), sorted largest first. Directory sizes include descendants. Unix
  reports allocated disk space (KiB-based units); PowerShell reports logical
  file bytes (and does not count reparse-point targets). Size measurement can be
  slow in large trees. All modes default to the current directory; use `l ./dir`
  for a directory literally named `dir`. PowerShell retains native filesystem
  objects for listing, and size/name objects for sizes. Text output on Unix
  assumes ordinary filenames without embedded newlines.
  On Unix terminals, `l size` aligns its size and name columns; redirected or
  piped output remains tab-separated without a header. `l dir` and `l file`
  use native `column` for terminal display when installed, otherwise one entry
  per line; piped and redirected output always remains one entry per line.
  PowerShell uses its native object display. `ports`, `sysinfo` and `h` retain
  their existing native tables or ID/command alignment. No formatting dependency
  is required. `f` replaces the old standalone search helpers; start a fresh
  shell after updating.
- `gr pattern [file ...]`: case-insensitive regex filter for pipelines and files.
  For example, `ps aux | gr python` or `gr -v error log.txt`.
  Prefer `rg -i`, falling back to `grep -Ei --color=auto` (extended regex).
  `gr` never tabulates matches; Unix filtering preserves native exit status
  and whitespace (native terminal coloring may apply).
  Native flags are forwarded; rg and grep flags/regex syntax are not identical.
  On PowerShell without either executable, `gr pattern` filters piped text via
  `Select-String`, or `gr pattern file ...` searches files; Unix flags are not
  supported in this fallback. For formatted objects, use `Out-String -Stream`
  before `gr` if needed. Use native `grep` or `rg` for exact backend behavior.
- `bak file`: copy one regular file alongside the original using the suffix
  `.YYYYMMDD-HHMMSS.bak`. Preserve file metadata where supported. Reject
  directories and symlinks; refuse to overwrite a backup with the same timestamp.
- `..`, `...`, `....`, `.....`: move up one, two, three or four directory levels.
- `paths`: show PATH entries, one per line (e.g. `paths | gr python`).
- `mkcd`, `extract`, `watch`, `config`, `ports`, `clipcopy`,
  and `clippaste` are available across shells. Bash/Zsh also keep `copy` and
  `paste`; PowerShell retains its built-in `copy` alias. PowerShell uses native
  parameter syntax (e.g. `watch { Get-Process } -Interval 2`).
- Bash/Zsh: `extract archive [new-directory]` uses no-overwrite extraction.
  With no directory, it extracts into the current directory as before. A
  supplied destination must not already exist. Use trusted archives only;
  no-overwrite flags and a fresh directory are not a sandbox.
- Unix `watch` fallback buffer text output before repainting;
  use them for finite, non-interactive commands rather than TUIs or streams.
