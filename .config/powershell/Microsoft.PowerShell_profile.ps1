# PowerShell 7: native PSReadLine, optional CLI tools, no framework.
foreach ($candidate in 'nvim', 'vim', 'vi') {
    if (Get-Command $candidate -CommandType Application -ErrorAction SilentlyContinue) {
        $env:EDITOR = $candidate
        $env:VISUAL = $candidate
        if ($candidate -eq 'nvim') {
            Set-Alias vi nvim -Scope Global -Force
            Set-Alias vim nvim -Scope Global -Force
        }
        break
    }
}

function config {
    & git --git-dir="$HOME/.dotfiles" --work-tree="$HOME" @args
}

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

function path_entries {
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

# List matching paths; optional fd/fdfind only accelerates discovery.
function Find-DotfilePaths {
    param([string]$Kind, [string]$Pattern = '', [string]$Root = '.')
    $rootItem = Get-Item -LiteralPath $Root -Force -ErrorAction Stop
    if (-not ($rootItem -is [IO.DirectoryInfo])) { throw 'Expected a filesystem directory' }
    $finder = Get-Command fd, fdfind -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($finder) {
        $matchArgs = if ($Pattern.Length) { @("--fixed-strings", "--", $Pattern) } else { @("--", ".") }
        & $finder.Source --hidden --no-ignore --exclude .git --ignore-case --color never --type $Kind @matchArgs $rootItem.FullName |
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
            if (($Kind -eq 'd') -eq $item.PSIsContainer -and
                $item.Name.IndexOf($Pattern, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                $item.FullName
            }
        }
    }
}

function ff {
    param([string]$Pattern = '', [string]$Root = '.')
    if ($args.Count) { throw 'usage: ff [pattern] [root]' }
    Find-DotfilePaths f $Pattern $Root
}

function fdir {
    param([string]$Pattern = '', [string]$Root = '.')
    if ($args.Count) { throw 'usage: fdir [pattern] [root]' }
    Find-DotfilePaths d $Pattern $Root
}

# ft is the short text-search command; Format-Table remains available by name.
function Find-DotfileText {
    param([string]$Pattern, [string]$Root = '.')
    if (-not $Pattern -or $Pattern.Contains("`n") -or $args.Count) {
        throw 'usage: ft pattern [root] (nonempty, single-line pattern)'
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
Set-Alias -Name ft -Value Find-DotfileText -Scope Global -Force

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

if (Get-Command zoxide -CommandType Application -ErrorAction SilentlyContinue) {
    $init = & zoxide init powershell | Out-String
    if ($LASTEXITCODE -eq 0) { Invoke-Expression $init }
}

if (Get-Command eza -CommandType Application -ErrorAction SilentlyContinue) {
    function ll { & eza -l @args }
    function la { & eza -la @args }
} else {
    function ll { Get-ChildItem @args }
    function la { Get-ChildItem -Force @args }
}

# Preserve command status and cached directory statistics when repainting.
$global:PromptState = @{
    Mode = 'INS'
    Repaint = $false
    Failed = $false
    LastJ = $null
    DirectoryPath = $null
    DirectoryTime = 0L
    DirectoryInfo = 'FILE ? │ DIR ? │ ?'
    ReserveTime = -15000L
    ReserveCpuTicks = $null
    ReserveDiskTime = -30000L
    ReserveDiskPath = $null
    ReserveCpu = '?'
    ReserveMem = '?'
    ReserveDsk = '?'
    PromptRows = 1
}

function Get-PromptDirectoryInfo {
    param([string]$Path)
    $files = 0; $dirs = 0; $seen = 0
    $bytes = 0L; $complete = $true; $valid = $true
    $entries = $null
    try {
        $options = [IO.EnumerationOptions]::new()
        $options.AttributesToSkip = 0
        $options.IgnoreInaccessible = $false
        $options.RecurseSubdirectories = $false
        $entries = [IO.DirectoryInfo]::new($Path).EnumerateFileSystemInfos('*', $options).GetEnumerator()
        while ($entries.MoveNext()) {
            if ($seen -ge 512) { $complete = $false; break }
            $seen++
            $entry = $entries.Current
            try {
                if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
                if ($entry -is [IO.DirectoryInfo]) { $dirs++ }
                elseif ($entry -is [IO.FileInfo]) {
                    $files++
                    $bytes += $entry.Length
                }
            } catch { $valid = $false; $complete = $false }
        }
    } catch {
        if ($seen -eq 0) { return 'FILE ? │ DIR ? │ ?' }
        $complete = $false
    } finally {
        if ($null -ne $entries) { $entries.Dispose() }
    }
    $size = '?'
    if ($valid) {
        $unit = 1L
        foreach ($label in 'B', 'KiB', 'MiB', 'GiB', 'TiB') {
            if ($bytes / $unit -lt 1024 -or $label -eq 'TiB') { break }
            $unit *= 1024
        }
        if ($unit -eq 1) { $size = "$bytes B" }
        else {
            $value = [math]::Floor(($bytes / $unit) * 10) / 10
            $size = $value.ToString('0.0', [Globalization.CultureInfo]::InvariantCulture) + " $label"
        }
    }
    $suffix = if ($complete) { '' } else { '+' }
    # Partial counts and measured bytes are lower bounds, not estimates.
    if (-not $complete -and $size -ne '?') {
        $size = $size.Replace(' ', '+ ')
    }
    "FILE ${files}${suffix} │ DIR ${dirs}${suffix} │ $size"
}

function Get-TextCells {
    param([string]$Text)
    try { $Host.UI.RawUI.LengthInBufferCells($Text) }
    catch { [Text.Encoding]::UTF8.GetByteCount($Text.Replace('…', '.').Replace('≡', '=').Replace('□', '+').Replace('·', '.').Replace('│', '|').Replace('┃', '|')) }
}

# Use text-element boundaries so we do not split surrogate pairs or graphemes.
function Get-FitText {
    param([string]$Text, [int]$Budget, [switch]$End, [switch]$Tail)
    if ((Get-TextCells $Text) -le $Budget) { return $Text }
    if ($Budget -le 0) { return '' }
    $offsets = [Globalization.StringInfo]::ParseCombiningCharacters($Text)
    for ($n = [math]::Min($Budget - 1, $offsets.Length - 1); $n -gt 0; $n--) {
        if ($End) { $piece = $Text.Substring(0, $offsets[$n]) + '…' }
        else {
            $left = [int][math]::Ceiling($n / 2)
            if ($Tail -and $n -gt 2) { $left = [int][math]::Floor($n * 2 / 5) }
            $right = $n - $left
            $piece = $Text.Substring(0, $offsets[$left]) + '…'
            if ($right -gt 0) { $piece += $Text.Substring($offsets[$offsets.Length - $right]) }
        }
        if ((Get-TextCells $piece) -le $Budget) { return $piece }
    }
    '…'
}

# Keep all sampling logic in this profile; no Unix shell helper.
function ConvertTo-PromptReserve {
    param([double]$Value)
    [int][math]::Floor([math]::Max(0.0, [math]::Min(100.0, $Value)) + 0.5)
}

# Disk space for the active filesystem; no performance counters or sampling delay.
function Update-PromptReserveDisk {
    param($State, $Location)
    $now = [Environment]::TickCount64
    if ($Location.Provider.Name -ne 'FileSystem') {
        $State.ReserveDsk = '?'; $State.ReserveDiskPath = $null
        return
    }
    $path = $Location.ProviderPath
    if ($State.ReserveDiskPath -ceq $path -and $now - $State.ReserveDiskTime -ge 0 -and $now - $State.ReserveDiskTime -lt 30000) { return }
    $State.ReserveDiskPath = $path
    $State.ReserveDiskTime = $now
    $State.ReserveDsk = '?'
    try {
        if ($IsWindows) {
            # GetDiskFreeSpaceEx via .NET DriveInfo for normal drive-letter volumes.
            $drive = [IO.DriveInfo]::new([IO.Path]::GetPathRoot($path))
            if ($drive.IsReady -and $drive.TotalSize -gt 0) {
                $State.ReserveDsk = ConvertTo-PromptReserve (100.0 * $drive.AvailableFreeSpace / $drive.TotalSize)
            }
        } else {
            # Absolute paths cannot be mistaken for df options. No locale-sensitive decimals.
            $report = & df -Pk $path 2>$null
            if ($LASTEXITCODE -ne 0) { return }
            foreach ($line in ($report | Select-Object -Skip 1)) {
                if ($line -match '\s+(\d+)\s+\d+\s+(-?\d+)\s+\d+%\s+.+$') {
                    $total = [double]$Matches[1]; $available = [double]$Matches[2]
                    if ($total -gt 0) { $State.ReserveDsk = ConvertTo-PromptReserve (100.0 * $available / $total) }
                    break
                }
            }
        }
    } catch {}
}

function Update-PromptReserve {
    param($State)
    $now = [Environment]::TickCount64
    # CIM queries can be expensive; avoid polling them as often as Unix counters.
    $interval = if ($IsWindows) { 15000 } else { 5000 }
    if ($now - $State.ReserveTime -ge 0 -and $now - $State.ReserveTime -lt $interval) { return }
    $State.ReserveTime = $now
    $State.ReserveCpu = '?'; $State.ReserveMem = '?'
    if ($IsWindows) {
        try {
            $cpu = Get-CimInstance -ClassName Win32_PerfFormattedData_PerfOS_Processor -Filter "Name='_Total'" -OperationTimeoutSec 2 -ErrorAction Stop
            if ($null -ne $cpu.PercentIdleTime) { $State.ReserveCpu = ConvertTo-PromptReserve $cpu.PercentIdleTime }
        } catch {}
        try {
            $os = Get-CimInstance -ClassName Win32_OperatingSystem -OperationTimeoutSec 2 -ErrorAction Stop
            if ($os.TotalVisibleMemorySize -gt 0 -and $null -ne $os.FreePhysicalMemory) {
                $State.ReserveMem = ConvertTo-PromptReserve (100.0 * $os.FreePhysicalMemory / $os.TotalVisibleMemorySize)
            }
        } catch {}
    } elseif ($IsLinux) {
        # Read each Linux counter independently, with no external process.
        try {
            $fields = [IO.File]::ReadLines('/proc/stat').GetEnumerator()
            try {
                if ($fields.MoveNext()) {
                    $parts = $fields.Current.Trim() -split '\s+'
                    if ($parts[0] -eq 'cpu' -and $parts.Count -ge 9) {
                        $total = 0L
                        foreach ($i in 1..8) { $total += [long]$parts[$i] }
                        $idle = [long]$parts[4]
                        $old = $State.ReserveCpuTicks
                        if ($null -ne $old -and $total -gt $old.Total -and $idle -ge $old.Idle -and
                            $idle - $old.Idle -le $total - $old.Total) {
                            $State.ReserveCpu = ConvertTo-PromptReserve (100.0 * ($idle - $old.Idle) / ($total - $old.Total))
                        }
                        $State.ReserveCpuTicks = @{ Total = $total; Idle = $idle }
                    } else { $State.ReserveCpuTicks = $null }
                } else { $State.ReserveCpuTicks = $null }
            } finally { $fields.Dispose() }
        } catch { $State.ReserveCpuTicks = $null }
        try {
            $total = $null; $available = $null; $free = $null
            $buffers = 0L; $cached = 0L; $reclaim = 0L; $shmem = 0L
            foreach ($line in [IO.File]::ReadLines('/proc/meminfo')) {
                if ($line -match '^MemTotal:\s+(\d+)') { $total = [long]$Matches[1] }
                elseif ($line -match '^MemAvailable:\s+(\d+)') { $available = [long]$Matches[1] }
                elseif ($line -match '^MemFree:\s+(\d+)') { $free = [long]$Matches[1] }
                elseif ($line -match '^Buffers:\s+(\d+)') { $buffers = [long]$Matches[1] }
                elseif ($line -match '^Cached:\s+(\d+)') { $cached = [long]$Matches[1] }
                elseif ($line -match '^SReclaimable:\s+(\d+)') { $reclaim = [long]$Matches[1] }
                elseif ($line -match '^Shmem:\s+(\d+)') { $shmem = [long]$Matches[1] }
            }
            if ($null -eq $available -and $null -ne $free) {
                $available = $free + $buffers + $cached + $reclaim - $shmem
            }
            if ($total -gt 0 -and $null -ne $available) {
                $State.ReserveMem = ConvertTo-PromptReserve (100.0 * $available / $total)
            }
        } catch {}
    } elseif ($IsMacOS) {
        try {
            $ncpu = [int](& /usr/sbin/sysctl -n hw.logicalcpu 2>$null)
            $sum = 0.0; $seen = 0
            foreach ($line in (& /bin/ps -A -o '%cpu=' 2>$null)) {
                $value = 0.0
                if ([double]::TryParse($line.Trim().Replace(',', '.'), [Globalization.NumberStyles]::AllowDecimalPoint,
                    [Globalization.CultureInfo]::InvariantCulture, [ref]$value)) { $sum += $value; $seen++ }
            }
            if ($ncpu -gt 0 -and $seen -gt 0) { $State.ReserveCpu = ConvertTo-PromptReserve (100.0 - $sum / $ncpu) }
        } catch {}
        try {
            $bytes = [double](& /usr/sbin/sysctl -n hw.memsize 2>$null)
            $page = $null; $free = $null; $inactive = $null; $speculative = 0.0
            foreach ($line in (& /usr/bin/vm_stat 2>$null)) {
                if ($line -match 'page size of\s+(\d+)') { $page = [double]$Matches[1] }
                elseif ($line -match '^Pages free:\s+(\d+)') { $free = [double]$Matches[1] }
                elseif ($line -match '^Pages inactive:\s+(\d+)') { $inactive = [double]$Matches[1] }
                elseif ($line -match '^Pages speculative:\s+(\d+)') { $speculative = [double]$Matches[1] }
            }
            if ($bytes -gt 0 -and $page -gt 0 -and $null -ne $free -and $null -ne $inactive) {
                $State.ReserveMem = ConvertTo-PromptReserve (100.0 * $page * ($free + $inactive + $speculative) / $bytes)
            }
        } catch {}
    }
}

function Get-PromptReserveBar {
    param($Value)
    $Cells = 5
    $dim = $PSStyle.Foreground.BrightBlack
    $reset = $PSStyle.Reset
    if ("$Value" -notmatch '^\d{1,3}$' -or [int]$Value -gt 100) { return $dim + '  ?  ' + $reset }
    $v = [int]$Value
    $filled = [int][math]::Floor(($v * $Cells + 50) / 100)
    $color = if ($filled -ge 4) { $PSStyle.Foreground.Green } elseif ($filled -ge 2) { $PSStyle.Foreground.Yellow } else { $PSStyle.Foreground.Red }
    $PSStyle.Bold + $color + ('▓' * $filled) + $reset + $dim + ('░' * ($Cells - $filled)) + $reset
}

function Get-PromptReserveLine {
    param($State)
    $minor = $PSStyle.Foreground.BrightBlack + '│' + $PSStyle.Reset
    "CPU $(Get-PromptReserveBar $State.ReserveCpu) $minor MEM $(Get-PromptReserveBar $State.ReserveMem) $minor DSK $(Get-PromptReserveBar $State.ReserveDsk)"
}

# Detailed statistics on demand; do not enumerate directories in the prompt.
function sysinfo {
    $nativeExit = $global:LASTEXITCODE
    $state = $global:PromptState
    $location = $executionContext.SessionState.Path.CurrentLocation
    try {
        Update-PromptReserve $state
        Update-PromptReserveDisk $state $location
        if ($location.Provider.Name -eq 'FileSystem') {
            $directory = $location.ProviderPath
            $now = [Environment]::TickCount64
            if ($state.DirectoryPath -cne $directory -or $now - $state.DirectoryTime -ge 30000) {
                $state.DirectoryInfo = Get-PromptDirectoryInfo $directory
                $state.DirectoryPath = $directory
                $state.DirectoryTime = [Environment]::TickCount64
            }
        } else {
            $state.DirectoryPath = $null
            $state.DirectoryInfo = 'FILE ? │ DIR ? │ ?'
        }
        Get-PromptReserveLine $state
        $state.DirectoryInfo
    } finally {
        $global:LASTEXITCODE = $nativeExit
    }
}

function global:prompt {
    $ok = $?
    $nativeExit = $global:LASTEXITCODE
    $state = $global:PromptState
    $location = $executionContext.SessionState.Path.CurrentLocation

    try {
        if (-not $state.Repaint) {
            $state.Failed = -not $ok
            $state.LastJ = $null
            $state.Mode = 'INS'
            Update-PromptReserve $state
            Update-PromptReserveDisk $state $location
        }

        $p = $location.Path
        $sep = [IO.Path]::DirectorySeparatorChar

        if ($p -eq $HOME) {
            $p = '~'
        }
        elseif ($p.StartsWith($HOME.TrimEnd($sep) + $sep, $(if ($IsWindows) { [StringComparison]::OrdinalIgnoreCase } else { [StringComparison]::Ordinal }))) {
            $p = '~' + $p.Substring($HOME.TrimEnd($sep).Length)
        }

        $p = $p -replace '[\x00-\x1f\x7f]', '?'
        $fail = if ($state.Failed) { ' ✗' } else { '' }

        $modeColor = if ($state.Mode -eq 'NOR') {
            $PSStyle.Foreground.Yellow
        } else {
            $PSStyle.Foreground.Green
        }

        $reset = $PSStyle.Reset

        $width = 80
        try { $width = $Host.UI.RawUI.WindowSize.Width } catch {}
        if ($width -le 0) { $width = 80 }
        $rail = $PSStyle.Bold + $PSStyle.Foreground.Blue
        $cyan = $PSStyle.Foreground.Cyan
        $major = $rail + '┃' + $reset
        $minor = $PSStyle.Foreground.BrightBlack + '│' + $reset
        $red = $PSStyle.Foreground.Red
        $compact = $width -lt 20 -or $width -lt (17 + $fail.Length) -or $env:TERM -eq 'dumb'
        $rows = 0
        $first = ''
        if (-not $compact) {
            $symbol = if ($state.Mode -eq 'NOR') { '■' } else { '●' }
            $label = "$symbol $($state.Mode)"
            $machine = Get-FitText ([Environment]::MachineName) ($width - 20 - $fail.Length)
            $meta = [DateTime]::Now.ToString('dd MMM HH:mm', [Globalization.CultureInfo]::InvariantCulture).ToUpperInvariant()
            if ($machine) { $meta = "$meta ┃ $machine" }
            $first = "${rail}┏━━┫ $reset$modeColor$label$reset${rail} ┣━━$reset"
            $firstCells = 15 + (Get-TextCells $meta) + $fail.Length
            $meta = $meta.Replace(' ┃ ', " $major ")
            if ($firstCells -lt $width) {
                $first += " $meta"
                $rows = 1
            } else {
                $first += "`n${rail}┣━━ $reset$meta"
                $rows = 2
                $firstCells = $width
            }
            # Resource warnings only; reserve space for the failure marker.
            $separator = " $major "
            $separatorCells = Get-TextCells ' ┃ '
            foreach ($spec in @(
                @{ Name = 'CPU'; Value = $state.ReserveCpu; Warn = 20; Critical = 5 }
                @{ Name = 'MEM'; Value = $state.ReserveMem; Warn = 20; Critical = 10 }
                @{ Name = 'DSK'; Value = $state.ReserveDsk; Warn = 15; Critical = 5 }
            )) {
                if ("$($spec.Value)" -notmatch '^\d{1,3}$' -or [int]$spec.Value -ge $spec.Warn) { continue }
                if ([int]$spec.Value -lt $spec.Critical) {
                    $mark = '▲'; $color = $red
                } else {
                    $mark = '△'; $color = $PSStyle.Foreground.Yellow
                }
                $warning = "$mark $($spec.Name)"
                $warningCells = Get-TextCells $warning
                if ($firstCells + $separatorCells + $warningCells -lt $width) {
                    $first += $separator
                    $firstCells += $separatorCells + $warningCells
                } else {
                    $first += "`n${rail}┣━━ $reset"
                    $firstCells = 4 + $warningCells + $fail.Length
                    $rows++
                }
                $first += $PSStyle.Bold + $color + $warning + $reset
                $separator = " $minor "
                $separatorCells = Get-TextCells ' │ '
            }
            $first += "$red$fail$reset`n"
            $p = Get-FitText $p ([math]::Min(40, $width - 5)) -Tail
            $first += "${rail}┣━━ $reset$cyan$p$reset`n"
            $rows++
        }
        # PSReadLine needs the number of metadata lines above input.
        if ($state.PromptRows -ne $rows -and (Get-Module PSReadLine)) {
            Set-PSReadLineOption -ExtraPromptLineCount $rows
            $state.PromptRows = $rows
        }
        if ($compact) { return '> ' }
        $first + "${rail}┗━━$reset${modeColor}❯$reset "
    }
    finally {
        $global:LASTEXITCODE = $nativeExit
    }
}

# PSReadLine
if ($Host.Name -eq 'ConsoleHost' -and
    -not [Console]::IsInputRedirected -and
    (Get-Module -ListAvailable -Name PSReadLine)) {

    Import-Module PSReadLine

    Set-PSReadLineOption `
        -EditMode Vi `
        -HistorySaveStyle SaveIncrementally `
        -HistoryNoDuplicates `
        -MaximumHistoryCount 10000 `
        -ExtraPromptLineCount 1

    if ((Get-Module PSReadLine).Version -ge [version]'2.1.0') {
        Set-PSReadLineOption -PredictionSource History

        if ((Get-Module PSReadLine).Version -ge [version]'2.2.0') {
            Set-PSReadLineOption -PredictionViewStyle InlineView
        }
    }

    $bindings = @{
        Tab             = 'MenuComplete'
        'Ctrl+Spacebar' = 'MenuComplete'
        UpArrow         = 'HistorySearchBackward'
        DownArrow       = 'HistorySearchForward'
        'Ctrl+r'        = 'ReverseSearchHistory'
        RightArrow      = 'ForwardChar'
        'Ctrl+f'        = 'ForwardChar'
        'Ctrl+b'        = 'BackwardChar'
        'Ctrl+p'        = 'HistorySearchBackward'
        'Ctrl+n'        = 'HistorySearchForward'
        'Ctrl+a'        = 'BeginningOfLine'
        'Ctrl+e'        = 'EndOfLine'
        'Shift+Tab'     = 'TabCompletePrevious'
        Enter           = 'ValidateAndAcceptLine'
        F1              = 'ShowCommandHelp'
        'Alt+e'         = 'ViEditVisually'
        Backspace       = 'BackwardDeleteChar'
    }

    $available = (Get-PSReadLineKeyHandler -Bound -Unbound).Function

    foreach ($key in $bindings.Keys) {
        if ($bindings[$key] -in $available) {
            Set-PSReadLineKeyHandler -ViMode Insert -Chord $key -Function $bindings[$key]
        }
    }

    # jk escapes Insert mode.
    Set-PSReadLineKeyHandler -ViMode Insert -Chord j -ScriptBlock {
        [Microsoft.PowerShell.PSConsoleReadLine]::Insert('j')

        $line = ''
        $cursor = 0

        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState(
            [ref]$line, [ref]$cursor
        )

        $global:PromptState.LastJ = @{
            Line = $line
            Cursor = $cursor
            Time = [Environment]::TickCount64
        }
    }

    Set-PSReadLineKeyHandler -ViMode Insert -Chord k -ScriptBlock {
        $line = ''
        $cursor = 0

        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState(
            [ref]$line, [ref]$cursor
        )

        $j = $global:PromptState.LastJ
        $global:PromptState.LastJ = $null

        if ($j -and
            $cursor -gt 0 -and
            $cursor -eq $j.Cursor -and
            $line -ceq $j.Line -and
            ([Environment]::TickCount64 - $j.Time) -le 250) {

            [Microsoft.PowerShell.PSConsoleReadLine]::Replace(
                $cursor - 1, 1, ''
            )

            [Microsoft.PowerShell.PSConsoleReadLine]::ViCommandMode(
                $null, $null
            )
        } else {
            [Microsoft.PowerShell.PSConsoleReadLine]::Insert('k')
        }
    }

    Set-PSReadLineOption -ViModeIndicator Script -ViModeChangeHandler {
        param($mode)

        $state = $global:PromptState
        $state.Mode = if ($mode -eq 'Command') { 'NOR' } else { 'INS' }
        $state.LastJ = $null
        $state.Repaint = $true

        try {
            [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt(
                $null, $null
            )
        }
        finally {
            $state.Repaint = $false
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
