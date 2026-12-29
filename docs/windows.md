# PowerShell 7 on Windows

Set up the same PowerShell profile used on Linux and macOS: native Vi editing,
native completion, optional history predictions, a two-line prompt and everyday helpers.
No WSL, Oh My Posh, plugin manager or GNU utilities are required.

## 1. Install PowerShell and Git

From Windows Terminal or Windows PowerShell, install the prerequisites if they
are not already available:

```powershell
winget install --id Microsoft.PowerShell -e
winget install --id Git.Git -e
```

Close and reopen the terminal so that PATH changes take effect, then run
`pwsh -NoProfile`. Use PowerShell 7.2 or newer (prefer a currently supported
release), not Windows PowerShell 5.1 (`powershell.exe`).

```powershell
$PSVersionTable.PSVersion
git --version
```

PSReadLine is normally bundled with PowerShell 7. Windows Terminal is optional;
use a font with Unicode box-drawing support, such as Cascadia Mono.

## 2. Install the dotfiles

The repository uses a bare Git repository at `$HOME/.dotfiles`, with `$HOME`
as its working tree. This checks out the whole repository, not just the
PowerShell profile. Back up existing configuration files before checkout.

Run the following in PowerShell 7 for a new installation. If `$HOME/.dotfiles`
already exists and is your installed repository, skip the clone and checkout.

```powershell
git clone --bare https://github.com/tiendu/dotfiles.git "$HOME/.dotfiles"
```

Once cloning succeeds:

```powershell
git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" checkout main
```

If checkout reports conflicts, back up the listed files and retry. Do not use
`--force` or delete files indiscriminately. After a successful checkout:

```powershell
git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" config --local status.showUntrackedFiles no
```

## 3. Load the profile

Windows PowerShell 7 looks for its startup profile at `$PROFILE`, which can
vary by host and Windows folder redirection. Use that variable rather than
hardcoding the Documents directory.

The following block backs up an existing profile, then replaces it with a
one-line loader. Your previous customizations remain in the backup; merge any
that you still need after confirming the new profile works.

```powershell
& {
    $source = Join-Path $HOME '.config/powershell/Microsoft.PowerShell_profile.ps1'
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
        throw "Profile not found: $source. Complete the checkout first."
    }

    if (Test-Path -LiteralPath $PROFILE) {
        $backup = "$PROFILE.$(Get-Date -Format yyyyMMdd-HHmmss-fff).bak"
        if (Test-Path -LiteralPath $backup) { throw "Backup already exists: $backup" }
        Copy-Item -LiteralPath $PROFILE -Destination $backup -ErrorAction Stop
        Write-Host "Previous profile saved to: $backup"
    }

    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $PROFILE) -ErrorAction Stop | Out-Null
    Set-Content -LiteralPath $PROFILE -Value '. "$HOME/.config/powershell/Microsoft.PowerShell_profile.ps1"' -Encoding utf8 -ErrorAction Stop
}
```

The loader keeps the real profile under Git management. It does not load the
Unix Bash or Zsh configurations into Windows applications. Install Neovim or
Vim separately; `e` selects the first available editor (`nvim`, `vim`, `vi`).

Vim can read the tracked `$HOME/.vimrc` (an existing `_vimrc` may take priority).
Neovim uses `$env:LOCALAPPDATA/nvim/init.lua` by default on Windows. If neither
`init.vim` nor `init.lua` already exists there, create the small loader:

```powershell
$dir = Join-Path $env:LOCALAPPDATA 'nvim'
if (-not (Test-Path (Join-Path $dir 'init.vim')) -and
    -not (Test-Path (Join-Path $dir 'init.lua'))) {
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item -LiteralPath "$HOME/.config/nvim/init.lua" -Destination $dir
}
```

If you have an existing configuration or set `XDG_CONFIG_HOME`, inspect the
actual config path (`:echo stdpath('config')`) and merge the loader manually.

`$PROFILE` is the current user's profile for the current host. If using a
separate host such as the VS Code PowerShell extension, check its `$PROFILE`
there too. Avoid loading the same profile twice.

## 4. Execution policy (only if necessary)

If scripts are blocked, inspect the effective policies:

```powershell
Get-ExecutionPolicy -List
```

On a personal machine, where permitted, use `RemoteSigned` for your user:

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

Do not change organization-managed policies or use `Bypass` to work around
restrictions. If Group Policy blocks the profile, contact your administrator.
See [Microsoft's execution policy documentation](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies).

Close PowerShell and open `pwsh` normally (without `-NoProfile`). Confirm that
the custom prompt appears and the helpers are available:

```powershell
Get-Command config, mkcd, f, l, c, gr, bak, ports, paths
config status
```

## 5. Optional tools

Install only the tools you actually use. The profile works without them.
`ll`/`la` are shortcuts for `l -l`/`l -la`; `ls` remains native. zoxide is initialized
when installed; fzf is available as a standalone CLI. `DOTFILES_PLAIN=1`
skips optional shell integrations; set `$env:DOTFILES_PLAIN = '1'` before
starting a fresh `pwsh`.

| Tool | WinGet package ID |
| --- | --- |
| Neovim | `Neovim.Neovim` |
| Vim | `vim.vim` |
| Windows Terminal | `Microsoft.WindowsTerminal` |
| fd | `sharkdp.fd` |
| ripgrep | `BurntSushi.ripgrep.MSVC` |
| fzf | `junegunn.fzf` |
| zoxide | `ajeetdsouza.zoxide` |
| eza | `eza-community.eza` |
| bat | `sharkdp.bat` |
| jq | `jqlang.jq` |

For example:

```powershell
winget install --id sharkdp.fd -e
```

Reopen PowerShell after installation. Use `winget search` if a package is not
available for your system. `fd.exe` is the same tool packaged as `fd-find` on
Debian/Ubuntu. Windows' built-in `find.exe` searches text, not filesystem paths;
there is no need to install GNU find for the native PowerShell file helpers.

## 6. Everyday use

| Shortcut | Action |
| --- | --- |
| Esc | Enter Vi command mode |
| i / a | Insert / append |
| h / l | Move left / right in command mode |
| w / b | Move by word in command mode |
| 0 / $ | Beginning / end of line in command mode |
| k / j | Navigate history in command mode |
| Tab / Shift+Tab | Native completion (behavior depends on PSReadLine) |

Use `Get-PSReadLineKeyHandler -Bound` to inspect the actual bindings.

Search current-session history with `h`, or filter by a literal,
case-insensitive substring using `h docker` or `h 'git commit'`. Results
contain unique commands, oldest first, with their original IDs. Use `r 123`
(`Invoke-History 123`) to rerun an entry. PSReadLine also keeps persistent
history across sessions. `h` lookups are omitted from the view;
`Get-History` still provides native history.

```powershell
f -f readme
ports
paths
config status
```

The file helpers work without installing additional tools:

```powershell
f readme
f -fd config
f -t 'connection refused' $HOME
l -d
l -f
l -a
l -l
l -lad
l -lf
l -s $HOME
c settings.json settings-copy.json
Get-Content settings.json | gr timeout
bak settings.json
```

`f pattern` searches file names, directory names and literal file contents,
case-insensitively. Use `-f`, `-d` and `-t` to select modes; flags can be
combined. Content results use ripgrep or native `Select-String` with a basic
binary-file filter. The native `ft` (Format-Table) alias is left intact.
`l` lists immediate entries, `-a` includes hidden entries, `-d` or `-f`
selects directories or files. `-l` shows a native metadata table and can be
combined with `-a`, `-d` or `-f`; `ll` and `la` expand to `l -l` and `l -la`.
`l -s` summarizes logical file sizes,
largest first. Ordinary listing modes preserve PowerShell objects; long mode is display-only.
`c` uses recursive `Copy-Item` with confirmation. `gr` prefers `rg` or `grep`
for case-insensitive regex filtering (extended regex with grep), or uses native `Select-String` for basic
pattern matching when neither is installed.
`bak` copies one existing file to a timestamped
backup beside it. None of these helpers changes the current location.

The profile provides `g`, `gs`, `gl` and `gb`, matching Bash and Zsh.
Use native Git subcommands (e.g. `g add`, `g commit`, `g push`) for other tasks.
See [Git shortcuts](../README.md#git-shortcuts) for migration and optional defaults.

## 7. Update and recover

Inspect local changes before updating the entire dotfiles checkout:

```powershell
config status
config pull --ff-only origin main
```

Restart PowerShell after a successful update. If Git reports conflicts or
local modifications, resolve them before trying again.

If the profile prevents PowerShell from starting normally, launch
`pwsh -NoProfile`. To inspect the configuration:

```powershell
$PROFILE
Get-Content -LiteralPath $PROFILE
Get-ExecutionPolicy -List
Get-Module -ListAvailable PSReadLine
```

To disable the loader without deleting it:

```powershell
Move-Item -LiteralPath $PROFILE -Destination "$PROFILE.disabled" -ErrorAction Stop
```

If that destination exists, choose another unused name. To restore an earlier
profile, inspect the backup files created in step 3 and copy the desired backup
back to `$PROFILE`. Restart `pwsh`. The Git repository is left unchanged.

For more information, see Microsoft's [PowerShell installation guide](https://learn.microsoft.com/en-us/powershell/scripting/install/installing-powershell-on-windows)
and [about profiles](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_profiles).
