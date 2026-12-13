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

`ff`, `fdir`, `ft`, `bak`, `h`, `config`, `mkcd`, `extract`, `watch`, `ports`,
`path_entries`, `clipcopy`, `clippaste` and `sysinfo` remain available. `sysinfo`
uses native utilities instead of custom gauges. `watch` on Unix accepts a
command and arguments, or `-n seconds`; use `watch sh -c 'pipeline'` for pipelines.
No automatic fzf, zoxide, or eza integration; they remain usable if installed.
The shell no longer adds Miniforge or Homebrew GNU-tool directories automatically;
configure those separately if your work needs them.

Ghostty keeps its theme, font, padding and left Option as Meta, with a static cursor.
tmux 3.2+ uses native Vi copy mode and the default Ctrl+B prefix.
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


## Smoke test

From an ordinary repository clone (not the bare Git directory), run:

```sh
sh tests/smoke.sh
```

This uses a temporary home, test Git repository and private tmux socket. It
checks installed runtimes and reports missing optional tools as skips. Bash,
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
- `ff [pattern] [root]` and `fdir [pattern] [root]`: list matching file and
  directory paths, one per line. Search the current directory by default;
  use `ff nginx /etc`, `fdir config`, or `ff "" /etc` to list all files there.
  Matching is a case-insensitive literal substring of the entry name. Hidden
  and ignored entries are included except `.git`; symlinks are not followed.
  Prefer `fd` or Debian/Ubuntu's `fdfind`, then native `find` on Unix or
  PowerShell filesystem traversal. No editor, directory change or fzf needed.
  Output is intended for ordinary filenames (embedded newlines are ambiguous).
- `ft pattern [root]`: recursively search file contents for a nonempty,
  case-insensitive literal string, with filenames and line numbers. Defaults to
  the current directory; use `ft "connection refused" /var/log` or `ft TODO`.
  Hidden and ignored files are included; `.git` entries below the root are
  excluded. Prefer `rg`, then `grep` on Unix or native `Select-String` in
  PowerShell. Binary detection and output colors depend on the backend; the
  PowerShell fallback skips files with NUL bytes in the first 8 KiB.
  PowerShell's `ft` alias is repurposed; use `Format-Table` by name instead.
  Use `grep` or `rg` directly for regular expressions, pipes and advanced flags.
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
