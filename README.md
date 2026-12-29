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
`ls` remains native in every shell. `ll` and `la` are shortcuts for
`l -l` and `l -la`. Bash/Zsh use eza for long listings when present
(unless `DOTFILES_PLAIN=1`), otherwise `ls -lh`. The `tree` shortcut uses
eza when present. PowerShell uses a native metadata table for long listings
and retains its object-producing `ls`. zoxide provides `z`;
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
- `f [-fdt] pattern [root]`: search file names, directory names and file
  contents recursively, case-insensitively, using a literal substring.
  Without flags, search all three and show separate `[Paths]` and
  `[Contents]` sections. Use `-f` for file names, `-d` for directory
  names and `-t` for file contents; combine flags (e.g. `-fd` or `-ft`).
  Examples: `f readme`, `f -fd nginx /etc`, `f -t "connection refused" /var/log`.
  Use `f -f "" /etc` to list all file paths. Content searches require a
  nonempty single-line pattern. The root defaults to the current directory;
  `-t` alone also accepts a file. Single-section searches have no headings.
  Hidden and ignored entries are included except `.git`; directory symlinks
  are not followed during traversal. Prefer `fd`/`fdfind` for names and
  `rg` for contents, with native `find`/`grep` or PowerShell fallbacks.
  Content results show path, line number and matching text. Binary detection
  depends on the backend; the PowerShell fallback skips NUL bytes in the
  first 8 KiB. Use native `grep` or `rg` for regex and advanced matching.
  PowerShell's native `ft` (Format-Table) alias is left intact.
  Use `-h` for help and `--` before a pattern starting with a dash.
- `l [-al] [-d|-f|-s] [root]`: list immediate entries, defaulting to the
  current directory. `-a` includes hidden entries, `-d` lists directories,
  `-f` lists regular files; combine `-a` with `-d` or `-f` (e.g. `l -ad`).
  `-l` shows permissions/mode, timestamps, size and name in long format.
  Combine it with `-a`, `-d` or `-f` (e.g. `l -lad`, `l -lf`).
  `ll` and `la` are shortcuts for `l -l` and `l -la` respectively.
  Directory and file modes exclude symlinks/reparse points.
  `-s` cannot be combined with `-l` and measures each immediate entry
  (including hidden entries), sorted
  largest first. Directory sizes include descendants. Unix reports allocated
  disk space, PowerShell reports logical file bytes without reparse-point
  targets. Size measurement can be slow in large trees. On Unix terminals,
  size output is aligned and file/directory lists use `column` if available;
  piped output is tab-separated for size or one entry per line for names.
  PowerShell preserves native objects for ordinary listing and size/name
  objects for sizes; long format is a display-only native table. Use `-h` for help. Text output assumes ordinary filenames
  without embedded newlines.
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
