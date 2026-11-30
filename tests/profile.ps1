$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$profileFile = Join-Path $root '.config/powershell/Microsoft.PowerShell_profile.ps1'
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($profileFile, [ref]$tokens, [ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
# Load only the declared helpers; do not activate PSReadLine, clipboard, or optional tool initializers in CI.
$functions = $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)
foreach ($name in 'config','mkcd','extract','watch','path_entries','ports','clipcopy','clippaste','Find-DotfilePaths','ff','fdir','bak') {
    $definition = $functions | Where-Object Name -eq $name | Select-Object -First 1
    if (-not $definition) { throw "Missing function: $name" }
    . ([scriptblock]::Create($definition.Extent.Text))
}
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('dotfiles-check-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $tmp | Out-Null
Push-Location $tmp
try {
    mkcd 'test dir'
    if ((Get-Location).Path -ne (Join-Path $tmp 'test dir')) { throw 'mkcd failed' }
    $entries = @(path_entries)
    if (-not $entries.Count) { throw 'path_entries returned nothing' }
    $failed = $false
    try { extract 'missing.zip' } catch { $failed = $true }
    if (-not $failed) { throw 'extract accepted a nonexistent file' }
    $fixture = Join-Path $tmp 'file helpers'
    $dir = Join-Path $fixture 'Config Dir'
    $hidden = Join-Path $fixture '.hidden'
    $git = Join-Path $fixture '.git'
    foreach ($folder in $dir, $hidden, $git) {
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
    }
    $src = Join-Path $dir 'Config[1].txt'
    $other = Join-Path $hidden 'CONFIG[1].TXT'
    [IO.File]::WriteAllText($src, 'original')
    [IO.File]::WriteAllText($other, 'hidden')
    [IO.File]::WriteAllText((Join-Path $git 'config[1].txt'), 'ignored')
    [IO.File]::WriteAllText((Join-Path $dir 'config1.txt'), 'unrelated')
    $before = (Get-Location).Path
    $found = @(ff 'config[1]' $fixture)
    if ($found.Count -ne 2 -or $found -notcontains $src -or $found -notcontains $other) { throw 'ff failed' }
    $dirs = @(fdir 'config' $fixture)
    if ($dirs.Count -ne 1 -or $dirs[0] -ne $dir) { throw 'fdir failed' }
    if (@(ff 'missing' $fixture).Count -or (Get-Location).Path -ne $before) { throw 'search changed state' }
    function Get-Date { param([string]$Format) '20261130-120000' }
    $backup = bak $src
    if ($backup -ne "$src.20261130-120000.bak" -or [IO.File]::ReadAllText($backup) -ne 'original') { throw 'bak failed' }
    [IO.File]::WriteAllText($src, 'changed')
    $failed = $false
    try { bak $src } catch { $failed = $true }
    if (-not $failed -or [IO.File]::ReadAllText($backup) -ne 'original') { throw 'bak overwrote existing backup' }
    foreach ($invalid in $fixture, (Join-Path $fixture 'missing')) {
        $failed = $false
        try { bak $invalid } catch { $failed = $true }
        if (-not $failed) { throw 'bak accepted an invalid file' }
    }
} finally {
    Pop-Location
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
Write-Output 'PASS: PowerShell parser and selected helpers'
