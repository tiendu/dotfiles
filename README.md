# Dotfiles — minimal

Native Vi editing in the shells, Vim/Neovim, tmux and everyday command-line tools.
No custom editing mappings, external plugins, automatic monitoring or prompt framework.
Optional tools can be used directly; none is required for startup.

## Install

Back up existing dotfiles first. Use a separate clone to review changes.

```sh
git clone --bare https://github.com/tiendu/dotfiles.git "$HOME/.dotfiles"
git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" checkout minimal
git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" config --local status.showUntrackedFiles no
```

For an existing installation, check `config status` and ensure a clean tree.
Fetch the branch with `config fetch origin refs/heads/minimal:refs/remotes/origin/minimal`,
then `config switch -c minimal --track origin/minimal` (or `config switch minimal`
if a local branch already exists, followed by `config merge --ff-only origin/minimal`).
Do not force checkout. Start a fresh shell, reload Ghostty, and close old tmux
sessions before starting a new server. `config switch main` restores the old
tracked configuration from a clean tree. Bash login shells must source `.bashrc`.
Windows: see [PowerShell setup](docs/windows.md).

## Editor

`e file` selects Neovim, then Vim, then the system vi through `EDITOR` and
`VISUAL`. On Windows, install one of these editors and ensure it is on PATH.
The shared `~/.vimrc` adds basic display, indentation and search options, with
no key remapping or external plugins. Neovim's `~/.config/nvim/init.vim` sources
that file. Traditional vi uses its native defaults; it need not understand Vim
options. See the Windows guide for the Neovim configuration location there.

The portable muscle memory is the native Vi/Vim vocabulary: `Esc`, `i`, `a`,
`h j k l`, `w b e`, `0 ^ $`, `d c y`, `p`, `u`, `/`, `:w` and `:q`.
Vim and Neovim support additional features that traditional vi does not.
On a bare remote host, use `vi file` and `set -o vi` in Bash or `bindkey -v`
in Zsh. Shell Vi editing supports a subset of the editor commands.

## Shells and terminal

Bash/Zsh use native Vi bindings, native completion and history. PowerShell
uses PSReadLine Vi mode with predictions disabled. Its built-in token coloring
is unchanged. No custom escape chords or editing mappings.

The two-line prompt shows username, host, directory and a failure indicator
on a comment line, followed by an empty input line:

```sh
# user@host ~/dev/project
git status -sb
```

Copying these two lines into a shell preserves executable input. The `#` is a
comment marker, not a root indicator. Bash/Zsh show the failed exit code and
PowerShell shows `[!]`.

`f`, `l`, `bak`, `h`, `config`, `mkcd`, `extract`, `watch`, `ports`,
`path_entries`, `clipcopy`, `clippaste` and `sysinfo` remain available. `sysinfo`
uses native utilities instead of custom gauges. `watch` on Unix accepts a
command and arguments, or `-n seconds`; use `watch sh -c 'pipeline'` for pipelines.
No automatic fzf, zoxide, or eza integration; they remain usable if installed.
The shell no longer adds Miniforge or Homebrew GNU-tool directories automatically;
configure those separately if your work needs them.

Ghostty keeps its theme, font, padding and left Option as Meta, with a static cursor.
tmux 3.2+ uses native Vi copy mode and the Ctrl+A prefix.
Prefix `o` cycles panes; prefix `q` then a displayed pane number selects it.
Prefix `[` enters copy mode; `h j k l` moves; Space selects; Enter copies;
prefix `]` pastes. Start a fresh tmux server to discard the old key tables.
Prefix S toggles synchronized panes; a red SYNC warning remains visible.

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
- `bak file`: copy one regular file alongside the original using the suffix
  `.YYYYMMDD-HHMMSS.bak`. Preserve file metadata where supported. Reject
  directories and symlinks; refuse to overwrite a backup with the same timestamp.
- `..`, `...`, `....`, `.....`: move up one, two, three or four directory levels.
- `mkcd`, `extract`, `watch`, `config`, `path_entries`, `ports`, `clipcopy`,
  and `clippaste` are available across shells. Bash/Zsh also keep `copy` and
  `paste`; PowerShell retains its built-in `copy` alias. PowerShell uses native
  parameter syntax (e.g. `watch { Get-Process } -Interval 2`).
- Bash/Zsh: `extract archive [new-directory]` uses no-overwrite extraction.
  With no directory, it extracts into the current directory as before. A
  supplied destination must not already exist. Use trusted archives only;
  no-overwrite flags and a fresh directory are not a sandbox.
- Unix `watch` fallback buffer text output before repainting;
  use them for finite, non-interactive commands rather than TUIs or streams.
