# Dotfiles — minimal

Native shells, nano, tmux, Ghostty and everyday command-line tools.
No modal editing, plugins, syntax parser, automatic monitoring, or prompt framework.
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

Use GNU nano 6.4+ for the full tracked `.nanorc`. On macOS, `brew install nano`
is optional but recommended; Apple's bundled Pico does not support GNU options.
`e file` uses only the tracked nanorc when GNU nano is present, avoiding inherited
syntax rules and custom bindings. Otherwise it launches the available `nano`
without flags. No editor fallback to vi. Older unconfigured remote nano works
with its own default bindings. `EDITOR` and `VISUAL` are `nano`; direct invocation
may read system configuration. No automatic syntax include or tab conversion.

| Keys | Action in configured GNU nano |
| --- | --- |
| Ctrl+A / Ctrl+E | Start / end of line |
| Ctrl+B / Ctrl+F | Left / right |
| Ctrl+P / Ctrl+N | Up / down |
| Alt+B / Alt+F | Previous / next word |
| Ctrl+O / Ctrl+X | Write file / exit |
| Ctrl+K / Ctrl+U | Cut / paste |
| Ctrl+W | Search |
| Alt+U / Alt+E | Undo / redo |

These few rebindings are deliberate for arrowless keyboards. They are not a new
editing mode. Nano 8+ changed some native navigation keys; stock remote versions
may differ. Help remains visible; Alt+X toggles it. The position log records file
names and locations locally; use `nano -I` when needed for sensitive editing.

## Shells and terminal

Bash/Zsh use native Emacs bindings, native completion and history. PowerShell
uses PSReadLine Emacs mode with predictions disabled. Its built-in token coloring
is unchanged. The prompt shows host, directory and failure status without polling;
PowerShell uses `[!]` rather than a possibly stale native exit code.

`ff`, `fdir`, `ft`, `bak`, `h`, `config`, `mkcd`, `extract`, `watch`, `ports`,
`path_entries`, `clipcopy`, `clippaste` and `sysinfo` remain available. `sysinfo`
uses native utilities instead of custom gauges. `watch` on Unix accepts a
command and arguments, or `-n seconds`; use `watch sh -c 'pipeline'` for pipelines.
No automatic fzf, zoxide, or eza integration; they remain usable if installed.
The shell no longer adds Miniforge or Homebrew GNU-tool directories automatically;
configure those separately if your work needs them.

Ghostty keeps its theme, font, padding and left Option as Meta, with a static cursor.
tmux 3.2+ uses native Emacs copy mode and Ctrl+Z prefix. Prefix twice sends Ctrl+Z.
Prefix Ctrl+B/F/P/N selects panes without arrow keys; prefix `o` cycles panes.
Prefix `[` enters copy mode; Ctrl+Space selects; Alt+W copies; prefix `]` pastes.
Prefix S toggles synchronized panes; a red SYNC warning remains visible.

Older administration notes remain in [workstation notes](docs/workstation.md).

## Git shortcuts

The existing Bash/Zsh aliases (`gs`, `gd`, `ga`, etc.) remain unchanged.
The native Git aliases below work in Bash, Zsh and PowerShell with no shell
startup changes or additional dependencies. Git 2.37+ is recommended.

After installing the dotfiles, inspect existing includes and add the alias
file once (the same commands work in all three shells):

```sh
git config --global --get-all include.path
git config --global --add include.path '~/.config/git/aliases.gitconfig'
```

Do not repeat the `--add` command if the path is already listed. The include
preserves your existing name, email, credentials and signing settings. Review
any existing aliases of the same name; later or higher-priority settings win.
To inspect the active aliases, run `git config --get-regexp '^alias[.]'`.

| Command | Action |
| --- | --- |
| `git new dev` | Create and switch to a new branch |
| `git update` | Pull from upstream, fast-forward only |
| `git publish` | Push the current branch to `origin` and set upstream |
| `git amend` | Amend the last commit with staged changes, keep its message |
| `git uncommit` | Undo the last commit, keep its changes staged |
| `git unstage file` | Remove changes from the index, keep the working file |
| `git discard file` | Discard unstaged changes, restore from the index |
| `git untrack file` | Remove from the index, leave the working file |
| `git conflicts` | List unresolved merge conflicts |
| `git incoming` / `git outgoing` | Compare commits with the fetched upstream |
| `git graph` / `git branches` | Inspect history or branches |
| `git wt` | Native worktree command with arbitrary subcommands |
| `git wtnew dev ../project-dev` | Create a branch and linked worktree |
| `git wtlist` / `git wtrm ../project-dev` | List or remove worktrees |

Use `amend` and `uncommit` only for unpublished history; `uncommit` needs a
parent commit. `discard` destroys unstaged changes, so inspect `git diff`
first. `untrack` stages removal; add the path to `.gitignore` if appropriate.
`publish` explicitly targets `origin`: check it before publishing a fork or
private branch. `incoming` and `outgoing` require a configured upstream and
compare local remote-tracking information; run `git fetch` to refresh it.
`wtrm` does not force removal or delete the branch. Resolve conflicts, stage
the fixed files and use the appropriate native Git continue command
(`git merge --continue`, `git rebase --continue`, etc.).

Optionally enable the separate defaults file, once, after reviewing it:

```sh
git config --global --add include.path '~/.config/git/defaults.gitconfig'
```

It enables fast-forward-only pulls, automatic upstream setup on normal pushes,
fetch pruning, zdiff3 conflict markers, reuse of recorded conflict resolutions,
columns and recent-first branch sorting. These are opt-in behavior changes,
not required for aliases. Review reused conflict resolutions before staging.

To disable either include, without deleting other global configuration:

```sh
git config --global --fixed-value --unset-all include.path '~/.config/git/aliases.gitconfig'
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
