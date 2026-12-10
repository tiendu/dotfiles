# Dotfiles

Powerful, portable interactive environments for Bash, Zsh, PowerShell 7, Vim,
Neovim, tmux and Ghostty. No plugin manager or mandatory third-party framework.
Optional executables enhance the environment when already installed.

## Install

Back up existing dotfiles before checking out into your home directory.

```sh
git clone --bare https://github.com/tiendu/dotfiles.git "$HOME/.dotfiles"
git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" checkout main
git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" config --local status.showUntrackedFiles no
```

`config status`, `config diff` and `config add` manage the bare repository.
Bash login shells must source `~/.bashrc` if they do not already do so.
PowerShell 7 on Linux/macOS normally reads `~/.config/powershell/Microsoft.PowerShell_profile.ps1`;
check `$PROFILE` if using a custom configuration location.

**Windows:** Follow the [PowerShell 7 setup guide](docs/windows.md) for WinGet,
installation, profile loading, optional tools and recovery.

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

## Shells

- Vi editing, fast `jk` escape (250 ms), mode indicator, history search by
  prefix (Up/Down), case-insensitive completion and directory-aware prompts.
- Bash: native Readline, history sync, optional system bash-completion.
  Native matching-parenthesis blink. Older Readline versions may not display
  mode labels. No custom syntax parser.
- Zsh: native completion, shared history, command highlighting,
  cursor-aware bracket highlighting and recent history suggestions (Right Arrow
  accepts at end of line). Bracket matching ignores quoted/escaped text and is
  not a shell syntax validator. No plugins.
- PowerShell: PSReadLine incremental history, syntax colors, history predictions,
  Tab menu completion, Ctrl+R, F1 and Alt+E when available. No external modules
  required beyond PSReadLine, normally bundled with PowerShell 7. Use 7.2+.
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
- Zsh `watch` and the Bash fallback buffer text output before repainting;
  use them for finite, non-interactive commands rather than TUIs or streams.
- Zsh keeps native Vi `p`/`P` registers and Ctrl+V literal insertion. Clipboard
  commands require a working local OS clipboard backend. For SSH, use tmux's
  OSC 52 copy mode with a compatible terminal.
- Optional: fzf (shell integration requires 0.48+), fd/fdfind, zoxide, eza, ripgrep,
  bat, jq. Install independently if desired; no automatic installs.
- The prompt never calls Git or enumerates directory entries. Run `sysinfo`
  for detailed gauges and directory statistics. `FILE` counts immediate files,
  `DIR` counts immediate directories, and the size is the combined apparent
  size of those files.
  Hidden entries are included; symlinks/reparse points are excluded. Bash and
  Zsh count regular files only; PowerShell counts non-link .NET FileInfo entries.
- Directory results refresh on `sysinfo` after a directory change or 30 seconds.
  At most 512 entries are inspected per refresh. A `+` after a count or before
  a size unit marks a partial result (a lower bound), e.g. `FILE 480+ │ DIR 32+
  │ 2.4+ GiB`. `?` marks unavailable information. Enumeration is non-recursive.
  Bash uses
  standard find/stat only on refresh; Zsh and PowerShell use native facilities.
  A slow filesystem can still delay `sysinfo`; no background cache is used.
- The prompt uses a compact VHS-style heavy rail, geometric Vi-mode markers,
  a chevron and a red cross on failure (with the exit code in Bash/Zsh).
  Failures appear at the end of the system information, after any warnings.
  Date/time precedes the hostname and any resource warnings. Bold blue `┃`
  separates information groups; dim `│` separates warnings within a group.
  The path has its own line, without directory statistics.
  The input always has its own line. Metadata splits across rows in narrow
  panes; paths retain a 40-cell middle-ellipsis cap. No background colors
  or right prompt. Bash keeps its live mode on the input line. Panes
  below 20 columns use a minimal input prompt. Zsh reflows on ZLE redraws after
  resize; Bash and PowerShell re-evaluate width on the next prompt (PowerShell
  also on Vi-mode repaint). Zsh and PowerShell use terminal cell widths where
  available; Bash estimates Unicode widths conservatively using UTF-8 bytes.
- Resource warnings appear only when available reserve is low: amber `△`
  (CPU <20%, MEM <20%, DSK <15%) or red `▲` (CPU <5%, MEM <10%, DSK <5%).
  Healthy and unavailable readings are omitted. Warnings wrap onto additional
  rows when needed; the exit marker stays last. `sysinfo` shows the existing
  five-cell gauges: `▓` remaining reserve, `░` consumed, `?` unavailable.
  Four or five filled cells are green, two or three amber, and one red (zero
  is empty); gauge colors represent fill levels, not warning thresholds.
  CPU and memory samples refresh after five seconds (15 on Windows), either
  on a new prompt or when running `sysinfo`. Linux uses CPU idle tick deltas
  and MemAvailable (or a
  cache-aware fallback); macOS estimates CPU from per-process usage and memory
  from free/inactive/speculative pages. FreeBSD Bash/Zsh use kern.cp_time and
  VM page counters. Windows PowerShell uses processor idle and free memory CIM
  counters. Unsupported readings and the first CPU delta show `?`.
  DSK measures user-available space divided by total filesystem capacity,
  using POSIX df on Unix and .NET DriveInfo on Windows drive-letter volumes.
  It refreshes when the working directory changes or after 30 seconds, not
  on Vi-mode repaint. Windows uses the drive root; folder-mounted volumes and
  UNC paths may not be represented correctly or may show `?`.
  Disk space is not disk I/O throughput. Network mounts may delay a refresh.
  Each profile is self-contained; no sleep, daemon, Git query or third-party tool.
  Samples can span idle time between commands; this is not live monitoring.
- Arrowless Insert-mode editing: Ctrl+F (forward / accept history suggestion
  in Zsh and PSReadLine), Ctrl+B (back), Ctrl+A/E (line start/end), Ctrl+P/N
  (previous/next history), Ctrl+R (reverse history search), Ctrl+Space (complete),
  Tab and Shift+Tab (completion / previous candidate). Zsh also uses Ctrl+P/N
  to cycle completion-menu candidates. Menu behavior in Bash and PowerShell
  follows native Readline/PSReadLine. Some terminals intercept Ctrl+Space.
  Native Ctrl+R takes precedence over optional fzf's Ctrl+R binding.

## Editors and terminal

Vim/Neovim keep relative line numbers, `jk`, native completion, persistent undo,
whitespace visibility, native matching-bracket highlighting and explicit saves.
Both use 2-space defaults, 4-space Python indentation, hard tabs for Make/Go,
Alt+J/K to move lines, Esc to clear search, Space+W/Q/X for save/quit, and
Space+C followed by O/C/N/P for quickfix open/close/next/previous. Use `:grep`
with ripgrep when installed. Neovim retains native EditorConfig support where
available, yank feedback and dedicated TODO/trailing-whitespace highlighting.
No automatic save or whitespace rewrite. For sensitive files, use
`:setlocal noundofile` before editing.

tmux retains Vi copy mode, Ctrl-A, pane navigation/resize, synchronized panes,
session picker and popup (Ctrl-A then Ctrl-G), OSC 52 and large scrollback.
A red SYNC warning stays visible while synchronized panes are enabled.
Use tmux 3.2+; Ghostty retains the cursor shader and appearance settings.

Older general system administration notes are retained in [workstation notes](docs/workstation.md).
