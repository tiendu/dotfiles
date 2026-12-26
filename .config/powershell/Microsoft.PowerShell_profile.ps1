# PowerShell 7; native Vi editing, no frameworks or custom mappings.
$env:EDITOR = $null
foreach ($candidate in 'nvim', 'vim', 'vi') {
    if (Get-Command $candidate -CommandType Application -ErrorAction SilentlyContinue) {
        $env:EDITOR = $candidate
        break
    }
}
Remove-Variable candidate -ErrorAction SilentlyContinue
$env:VISUAL = $env:EDITOR
function e {
    if (-not $env:EDITOR) { throw 'Install Neovim or Vim and reopen PowerShell.' }
    & $env:EDITOR @args
}

# Native recursive copy with confirmation; may also prompt for new files.
function c { Copy-Item -Recurse -Confirm @args }

# Prefer native regex filters. On stock PowerShell use Select-String.
function gr {
    $filter = Get-Command rg -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    $options = @('-i')
    if (-not $filter) {
        $filter = Get-Command grep -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        $options = @('-E', '-i', '--color=auto')
    }
    if ($filter) {
        if ($MyInvocation.ExpectingInput) { $input | & $filter.Source @options @args }
        else { & $filter.Source @options @args }
        return
    }
    if ($args.Count -lt 1) { throw 'usage: gr pattern [file ...]' }
    if ($MyInvocation.ExpectingInput) {
        if ($args.Count -ne 1) { throw 'usage: text | gr pattern (Select-String fallback)' }
        $input | Select-String -Pattern $args[0] | ForEach-Object { $_.Line }
    } else {
        if ($args.Count -lt 2) { throw 'usage: gr pattern file ... (Select-String fallback)' }
        Select-String -Pattern $args[0] -LiteralPath ($args[1..($args.Count - 1)])
    }
}

function config {
    & git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" @args
}

# Git shortcuts: native subcommands and three read-only views.
Set-Alias -Name g -Value git
function gs { & git status -sb @args }
function Get-DotfileGitLog { & git log --oneline --decorate --graph --max-count=15 @args }
# Replace PowerShell's built-in gl (Get-Location); pwd still works.
Set-Alias -Name gl -Value Get-DotfileGitLog -Force
function gb { & git branch --show-current @args }

# Show up to 15 recent unique session matches, oldest first, retaining native IDs.
function Find-DotfileHistory {
    param([string]$Pattern = '')
    if ($args.Count) { throw 'usage: h [pattern]' }
    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
    $results = [Collections.Generic.List[string]]::new()
    foreach ($entry in (Get-History | Sort-Object Id -Descending)) {
        $text = $entry.CommandLine
        if ($text -match '^\s*h(\s|$)') { continue }
        if ($seen.Add($text) -and $text.IndexOf($Pattern, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
            $results.Add(('{0}{1}{2}' -f $entry.Id, [char]9, $text))
            if ($results.Count -ge 15) { break }
        }
    }
    for ($i = $results.Count - 1; $i -ge 0; $i--) {
        $results[$i]
    }
}
Set-Alias -Name h -Value Find-DotfileHistory -Scope Global -Force

function .. { Set-Location -LiteralPath '..' }
function ... { Set-Location -LiteralPath '../..' }
function .... { Set-Location -LiteralPath '../../..' }
function ..... { Set-Location -LiteralPath '../../../..' }

function mkcd {
    param([Parameter(Mandatory)][string]$Path)
    $dir = New-Item -ItemType Directory -Path $Path -Force -ErrorAction Stop
    Set-Location -LiteralPath $dir.FullName
}

function extract {
    param([Parameter(Mandatory)][string]$Path)
    $file = Get-Item -LiteralPath $Path -ErrorAction Stop
    if ($file.PSIsContainer) { throw 'Expected an archive file' }
    if ($file.Name -like '*.zip') {
        Expand-Archive -LiteralPath $file.FullName -DestinationPath .
    }
    elseif ($file.Name -match '\.(tar|tar\.gz|tgz|tar\.bz2|tar\.xz)$') {
        & tar -xf $file.FullName
        if ($LASTEXITCODE -ne 0) { throw "tar failed: $LASTEXITCODE" }
    } else { throw "Unsupported archive: $Path" }
}

# Do not shadow the built-in copy alias (Copy-Item).
function clipcopy {
    param([Parameter(ValueFromPipeline)][AllowEmptyString()][string]$Text, [string]$Path)
    begin { $lines = [System.Collections.Generic.List[string]]::new() }
    process { if ($null -ne $Text) { $lines.Add($Text) } }
    end {
        if ($Path) {
            Get-Content -LiteralPath $Path -Raw -ErrorAction Stop |
                Set-Clipboard -ErrorAction Stop
        } else {
            Set-Clipboard -Value ($lines -join [Environment]::NewLine) -ErrorAction Stop
        }
    }
}

function clippaste {
    Get-Clipboard -Raw -ErrorAction Stop
}

function watch {
    param(
        [Parameter(Mandatory,Position=0)][scriptblock]$Command,
        [ValidateRange(0.1,86400)][double]$Interval = 2
    )
    while ($true) {
        Clear-Host
        Get-Date
        & $Command | Out-Host
        Start-Sleep -Milliseconds ([int]($Interval * 1000))
    }
}

function paths {
    $env:PATH -split [IO.Path]::PathSeparator
}

function which {
    param([Parameter(Mandatory)][string]$Name)
    Get-Command $Name -All
}

function ports {
    if ($IsWindows) {
        Get-NetTCPConnection -State Listen
    }
    elseif (Get-Command ss -ErrorAction SilentlyContinue) {
        & ss -lntup
    }
    elseif (Get-Command lsof -ErrorAction SilentlyContinue) {
        & lsof -nP -iTCP -sTCP:LISTEN
    }
    else {
        throw 'No supported port inspection command available'
    }
}

# Shared Unix-style short options for f and l (including grouped flags).
function Get-DotfileFlags {
    param([object[]]$Arguments, [string]$Allowed, [string]$Usage)
    $flags = ''
    $operands = [Collections.Generic.List[string]]::new()
    $options = $true
    foreach ($argument in $Arguments) {
        $arg = [string]$argument
        if ($options -and $arg -ceq '--') { $options = $false; continue }
        if ($options -and $arg -cin @('-h', '--help')) {
            return @{ Help = $true; Flags = ''; Operands = @() }
        }
        if ($options -and $arg.StartsWith('-') -and $arg.Length -gt 1) {
            if ($arg.Substring(1) -cmatch "[^$Allowed]") { throw $Usage }
            $flags += $arg.Substring(1)
        } else {
            $options = $false
            $operands.Add($arg)
        }
    }
    @{ Help = $false; Flags = $flags; Operands = @($operands.ToArray()) }
}

# List matching paths; optional fd/fdfind only accelerates discovery.
function Find-DotfilePaths {
    param([string]$Kind, [string]$Pattern = '', [string]$Root = '.')
    $rootItem = Get-Item -LiteralPath $Root -Force -ErrorAction Stop
    if (-not ($rootItem -is [IO.DirectoryInfo])) { throw 'Expected a filesystem directory' }
    $finder = Get-Command fd, fdfind -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($finder) {
        $matchArgs = if ($Pattern.Length) { @("--fixed-strings", "--", $Pattern) } else { @("--", ".") }
        $types = if ($Kind -eq 'both') { @('--type', 'f', '--type', 'd') } else { @('--type', $Kind) }
        & $finder.Source --hidden --no-ignore --exclude .git --ignore-case --color never @types @matchArgs $rootItem.FullName |
            ForEach-Object { $_.TrimEnd([char[]]@('/', '\')) }
        if ($LASTEXITCODE -ne 0) { throw "File discovery failed: $LASTEXITCODE" }
        return
    }
    # Traverse without following symlinks or reparse points, and prune .git.
    $pending = [Collections.Generic.Stack[string]]::new()
    $pending.Push($rootItem.FullName)
    while ($pending.Count) {
        $dir = $pending.Pop()
        foreach ($item in Get-ChildItem -LiteralPath $dir -Force -ErrorAction Continue) {
            if ($item.Name -ceq '.git' -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
            if ($item.PSIsContainer) { $pending.Push($item.FullName) }
            if (($Kind -eq 'both' -or ($Kind -eq 'd') -eq $item.PSIsContainer) -and
                $item.Name.IndexOf($Pattern, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                $item.FullName
            }
        }
    }
}

function f {
    $usage = 'usage: f [-fdt] pattern [root]'
    $parsed = Get-DotfileFlags -Arguments $args -Allowed 'fdt' -Usage $usage
    if ($parsed.Help) {
        $usage
        '  -f  Search file names'
        '  -d  Search directory names'
        '  -t  Search file contents'
        '  -h  Show help'
        'Without flags, search all three. Combine flags as needed.'
        return
    }
    if ($parsed.Operands.Count -lt 1 -or $parsed.Operands.Count -gt 2) { throw $usage }
    $flags = if ($parsed.Flags) { $parsed.Flags } else { 'fdt' }
    $files = $flags.Contains('f')
    $dirs = $flags.Contains('d')
    $contents = $flags.Contains('t')
    $pattern = $parsed.Operands[0]
    $root = if ($parsed.Operands.Count -eq 2 -and $parsed.Operands[1]) { $parsed.Operands[1] } else { '.' }
    if ($pattern.Contains("`n") -or ($contents -and -not $pattern)) {
        throw 'f: expected a single-line pattern (nonempty for content search)'
    }
    $rootItem = Get-Item -LiteralPath $root -Force -ErrorAction Stop
    if ($files -or $dirs) {
        if (-not ($rootItem -is [IO.DirectoryInfo])) { throw "f: not a directory: $root" }
        $kind = if ($files -and $dirs) { 'both' } elseif ($dirs) { 'd' } else { 'f' }
        if ($contents) { '[Paths]' }
        Find-DotfilePaths $kind $pattern $root
    }
    if ($contents) {
        if ($files -or $dirs) { ''; '[Contents]' }
        Find-DotfileText $pattern $root
    }
}

function Find-DotfileText {
    param([string]$Pattern, [string]$Root = '.')
    if (-not $Pattern -or $Pattern.Contains("`n") -or $args.Count) {
        throw 'usage: f -t pattern [root] (nonempty, single-line pattern)'
    }
    $rootItem = Get-Item -LiteralPath $Root -Force -ErrorAction Stop
    if (-not ($rootItem -is [IO.FileSystemInfo])) { throw 'Expected a filesystem path' }
    $rg = Get-Command rg -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($rg) {
        # A no-match exit code (1) is normal, not a PowerShell error.
        $PSNativeCommandUseErrorActionPreference = $false
        & $rg.Source --no-config --no-heading -inHF --hidden --no-ignore --glob '!.git' --color=auto -- $Pattern $rootItem.FullName
        if ($LASTEXITCODE -gt 1) { throw "Text search failed: $LASTEXITCODE" }
        return
    }
    # Reuse file discovery to include hidden/ignored files and prune .git.
    $buffer = [byte[]]::new(8192)
    & {
        if ($rootItem -is [IO.DirectoryInfo]) { Find-DotfilePaths f '' $rootItem.FullName }
        else { $rootItem.FullName }
    } | ForEach-Object {
        $filePath = $_
        try {
            # Select-String has no binary filter. Skip NUL-containing file headers.
            $stream = [IO.File]::OpenRead($filePath)
            try { $count = $stream.Read($buffer, 0, $buffer.Length) }
            finally { $stream.Dispose() }
            if ([Array]::IndexOf($buffer, [byte]0, 0, $count) -lt 0) {
                Select-String -LiteralPath $filePath -Pattern $Pattern -SimpleMatch -ErrorAction Stop |
                    ForEach-Object { '{0}:{1}:{2}' -f $_.Path, $_.LineNumber, $_.Line }
            }
        } catch { Write-Error -ErrorRecord $_ -ErrorAction Continue }
    }
}

function bak {
    param([string]$Path)
    if (-not $Path -or $args.Count) { throw 'usage: bak file' }
    $file = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if (-not ($file -is [IO.FileInfo]) -or ($file.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'bak expects a regular file, not a directory or symlink'
    }
    $dest = $file.FullName + '.' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.bak'
    [IO.File]::Copy($file.FullName, $dest, $false)
    $dest
}


# List immediate entries; preserve native PowerShell objects except for size views.
function l {
    $usage = 'usage: l [-a] [-d|-f|-s] [root]'
    $parsed = Get-DotfileFlags -Arguments $args -Allowed 'adfs' -Usage $usage
    if ($parsed.Help) {
        $usage
        '  -a  Include hidden entries'
        '  -d  Directories only'
        '  -f  Regular files only'
        '  -s  Sort by logical file size (including hidden)'
        '  -h  Show help'
        return
    }
    if ($parsed.Operands.Count -gt 1) { throw $usage }
    $flags = $parsed.Flags
    $modes = @(@('d', 'f', 's') | Where-Object { $flags.Contains($_) })
    if ($modes.Count -gt 1) { throw $usage }
    $kind = if ($modes.Count) { $modes[0] } else { 'list' }
    $all = $flags.Contains('a')
    $root = if ($parsed.Operands.Count -eq 1 -and $parsed.Operands[0]) { $parsed.Operands[0] } else { '.' }
    $rootItem = Get-Item -LiteralPath $root -Force -ErrorAction Stop
    if (-not ($rootItem -is [IO.DirectoryInfo])) { throw 'Expected a filesystem directory' }
    $rootPath = $rootItem.FullName
    switch -CaseSensitive ($kind) {
        list { Get-ChildItem -LiteralPath $rootPath -Force:$all }
        d    { Get-ChildItem -LiteralPath $rootPath -Force:$all -Directory | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) } }
        f    { Get-ChildItem -LiteralPath $rootPath -Force:$all -File | Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) } }
        s    {
            Get-ChildItem -LiteralPath $rootPath -Force | ForEach-Object {
                $item = $_
                $bytes = if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { 0 }
                elseif ($item.PSIsContainer) {
                    (Get-ChildItem -LiteralPath $item.FullName -Recurse -Force -File -ErrorAction Stop |
                        Where-Object { -not ($_.Attributes -band [IO.FileAttributes]::ReparsePoint) } |
                        Measure-Object -Property Length -Sum).Sum
                } else { $item.Length }
                $bytes = [long]$bytes
                $value = [double]$bytes
                $units = @('B', 'K', 'M', 'G', 'T', 'P')
                $i = 0
                while ($value -ge 1024 -and $i -lt ($units.Count - 1)) { $value /= 1024; $i++ }
                [pscustomobject]@{ Size = ('{0:0.#}{1}' -f $value, $units[$i]); Name = $item.Name; Bytes = $bytes }
            } | Sort-Object Bytes -Descending | Select-Object Size, Name
        }
    }
}

# Keep PowerShell's ls alias object-producing; only ll/la opt into eza.
if ($env:DOTFILES_PLAIN -ne '1' -and (Get-Command eza -CommandType Application -ErrorAction SilentlyContinue)) {
    function ll { & eza -l @args }
    function la { & eza -la @args }
} else {
    function ll { Get-ChildItem @args }
    function la { Get-ChildItem -Force @args }
}
if ($env:DOTFILES_PLAIN -ne '1' -and (Get-Command zoxide -CommandType Application -ErrorAction SilentlyContinue)) {
    $zoxideInit = & zoxide init powershell | Out-String
    if ($LASTEXITCODE -eq 0) { Invoke-Expression $zoxideInit }
    Remove-Variable zoxideInit -ErrorAction SilentlyContinue
}

function sysinfo {
    Get-Uptime
    Get-PSDrive -PSProvider FileSystem
}

function global:prompt {
    $ok = $?
    $mark = if ($ok) { '' } else { ' [!]' }
    $p = $executionContext.SessionState.Path.CurrentLocation.Path -replace '[\x00-\x1f\x7f]', '?'
    $meta = "$(Get-Date -Format HH:mm) | $([Environment]::UserName)@$([Environment]::MachineName) | "
    if ($env:DOTFILES_PLAIN -eq '1' -or $env:NO_COLOR -or $env:TERM -eq 'dumb' -or $Host.Name -ne 'ConsoleHost' -or [Console]::IsOutputRedirected) {
        "`n# $meta$p$mark`n"
    } else {
        "`n# $meta$($PSStyle.Foreground.Cyan)$p$($PSStyle.Reset)$($PSStyle.Foreground.Red)$mark$($PSStyle.Reset)`n"
    }
}

if ($Host.Name -eq 'ConsoleHost' -and -not [Console]::IsInputRedirected -and
    (Get-Module -ListAvailable -Name PSReadLine)) {
    Import-Module PSReadLine
    Set-PSReadLineOption -EditMode Vi -ExtraPromptLineCount 2 -HistorySaveStyle SaveIncrementally -HistoryNoDuplicates -MaximumHistoryCount 10000
    if ($env:DOTFILES_PLAIN -ne '1') {
        if ($Host.UI.SupportsVirtualTerminal -and $env:TERM -ne 'dumb' -and -not [Console]::IsOutputRedirected) {
            Set-PSReadLineOption -ViModeIndicator Script -ViModeChangeHandler {
                if ($args[0] -eq 'Command') { Write-Host -NoNewline "`e[2 q" }
                else { Write-Host -NoNewline "`e[1 q" }
            }
            Write-Host -NoNewline "`e[1 q"
        } else {
            Set-PSReadLineOption -ViModeIndicator Cursor
        }
        Set-PSReadLineKeyHandler -Chord Tab -Function MenuComplete -ViMode Insert
    }
    if ((Get-Module PSReadLine).Version -ge [version]'2.1.0') {
        if ($env:DOTFILES_PLAIN -eq '1') {
            Set-PSReadLineOption -PredictionSource None
        } else {
            Set-PSReadLineOption -PredictionSource History
            if ((Get-Module PSReadLine).Version -ge [version]'2.2.0') {
                Set-PSReadLineOption -PredictionViewStyle InlineView
            }
        }
    }
}

# Native .NET CLI completion.
if (Get-Command dotnet -CommandType Application -ErrorAction SilentlyContinue) {
    Register-ArgumentCompleter -Native -CommandName dotnet -ScriptBlock {
        param($wordToComplete, $commandAst, $cursorPosition)

        & dotnet complete --position $cursorPosition $commandAst.ToString() 2>$null |
            ForEach-Object {
                [System.Management.Automation.CompletionResult]::new(
                    $_, $_, 'ParameterValue', $_
                )
            }
    }
}
