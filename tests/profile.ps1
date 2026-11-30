$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$profileFile = Join-Path $root '.config/powershell/Microsoft.PowerShell_profile.ps1'
$tokens = $null
$errors = $null
$ast = [System.Management.Automation.Language.Parser]::ParseFile($profileFile, [ref]$tokens, [ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
# Load only the declared helpers; do not activate PSReadLine, clipboard, or optional tool initializers in CI.
$functions = $ast.FindAll({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)
foreach ($name in 'config','mkcd','extract','watch','path_entries','ports','clipcopy','clippaste') {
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
} finally {
    Pop-Location
    Remove-Item -LiteralPath $tmp -Recurse -Force
}
Write-Output 'PASS: PowerShell parser and selected helpers'
