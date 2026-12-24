param(
    [string]$InstallPath = '',
    [switch]$Check
)
$script = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'apply_patches.ps1'
$argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', ('"' + $script + '"'), '-Revert')
if ($InstallPath) { $argList += @('-InstallPath', ('"' + $InstallPath + '"')) }
if ($Check) { $argList += '-Check' }
& powershell.exe @argList
exit $LASTEXITCODE