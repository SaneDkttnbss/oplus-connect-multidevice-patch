<#
.SYNOPSIS
    O+ Connect (OPPO Connect) multi-device concurrency + screen synergy patch tool.

.DESCRIPTION
    Applies or reverts two byte-level patches on the locally installed O+ Connect 17.100.15:
      1. daemon\devicespace.exe: disable single-device conflict policy so a phone and tablet
         can stay connected to the same PC at the same time.
      2. resources\app.asar: fix screen synergy / switchStatus handling when two devices
         are connected at the same time.

    This repository does NOT distribute any OPPO/OPPO Connect binaries. It only modifies
    the copy already installed on the user's PC, after verifying exact hashes/bytes.

.PARAMETER Revert
    Restore the original bytes (uninstall the patch).

.PARAMETER Check
    Check current state without modifying files.

.PARAMETER InstallPath
    Manually specify the O+ Connect installation directory.

.EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\apply_patches.ps1
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\apply_patches.ps1 -Revert
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\apply_patches.ps1 -Check
#>
param(
    [switch]$Revert,
    [switch]$Check,
    [switch]$Elevated,
    [string]$InstallPath = '',
    [string]$LogFile = ''
)
$ErrorActionPreference = 'Stop'
$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot = $ScriptDir
$LogDir = Join-Path $RepoRoot 'logs'
$BackupRoot = Join-Path $env:ProgramData 'OPlusConnectMultiDevicePatch\backup\original'
if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Force -Path $LogDir | Out-Null }
if (-not $LogFile) {
    $mode = if ($Check) { 'check' } elseif ($Revert) { 'revert' } else { 'apply' }
    $LogFile = Join-Path $LogDir ($mode + '_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.log')
}

$DoneFile = $LogFile + '.done'

function Complete {
    param([int]$Code)
    try { [System.IO.File]::WriteAllText($DoneFile, [string]$Code, (New-Object System.Text.UTF8Encoding($false))) } catch {}
    exit $Code
}

function Write-Log {
    param([string]$Message)
    $line = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ' + $Message
    Write-Host $line
    try { Add-Content -LiteralPath $LogFile -Value $line -Encoding UTF8 } catch {}
}

$DevicespaceOrigSha = 'FFC6AFCCE147B9FE0E9AEDB9566C10132A41B300347A2F30AA6CE7BDA2FA3EF6'
$DevicespacePatchedSha = '5E4C4DE45EEC8E84BB834F4AE14A796D493912E500ED734244620F735F9E162C'
$OrigAppAsarSha = 'D1D68D1068956AAE81E4A973CF91577EF93A8DEB8D9C71089D54F6308D27E18E'
$PatchedAppAsarSha = '895EA52B6787D26D6B3FFA44E15D37C8FB4483CED57DAD97D8CC0FC7A2E0A2E1'
$DevicespacePatches = @(
    @{
        Name = 'multi_conn_jcc_force'
        Offset = 0x6a3d08
        OrigHex = '0f8419010000'
        NewHex  = '909090909090'
    },
    @{
        Name = 'multi_conn_conflict_skip'
        Offset = 0x6a3d60
        OrigHex = '0f859c000000'
        NewHex  = 'e99d00000090'
    }
)
$AsarPatches = @(
    @{
        Name = 'screen_synergy_missing_deviceId'
        Offset = 0xcf5a0
        Length = 192
        OrigB64 = 'Y29uc3QgdD1PYmplY3QoJC5lKSgpLG49QXQuZ2V0Q3VycmVudENvbm5lY3RlZERldmljZUluZm9MaXN0KCl8fFtdO2xldCBhPW51bGw7MT09PW4ubGVuZ3RoJiZuWzBdJiYoYT1uWzBdLmRldmljZV9pZHx8blswXS5kZXZpY2VJZHx8bnVsbCk7Y29uc3Qgbz1lLmRldmljZUlkfHxlLmRldmljZV9pZHx8bnVsbCxfPW98fHR8fGF8fG51bGw7'
        NewB64  = 'Y29uc3QgdD1PYmplY3QoJC5lKSgpLG49QXQuZ2V0Q3VycmVudENvbm5lY3RlZERldmljZUluZm9MaXN0KCl8fFtdLHA9bi5maW5kKHg9PnguZGV2aWNlX3R5cGU9PTEwKXx8blswXSxhPXAmJihwLmRldmljZV9pZHx8cC5kZXZpY2VJZCl8fG51bGwsbz1lLmRldmljZUlkfHxlLmRldmljZV9pZHx8bnVsbCxfPW98fHR8fGF8fG51bGw7ICAg'
    },
    @{
        Name = 'switchStatus_missing_deviceId'
        Offset = 0xce573
        Length = 179
        OrigB64 = 'bC5sb2dnZXIuaW5mbyhFdCwic3dpdGNoU3RhdHVzIGNhbGxiYWNrICIrSlNPTi5zdHJpbmdpZnkoZSkpO2NvbnN0IHQ9ZS5kZXZpY2VJZCxhPWUuYWJpbGl0eVZlcnNpb247bC5sb2dnZXIuaW5mbyhFdCxgc3dpdGNoU3RhdHVzIGNhbGxiYWNrOiBkZXZpY2VJZDogJHt0fSwgYWJpbGl0eVZlcnNpb246ICR7YX1gKTs='
        NewB64  = 'Y29uc3QgdD1lLmRldmljZUlkfHxlLmRldmljZV9pZHx8KChBdC5nZXREZXZpY2VJbmZvQnlEZXZpY2VUeXBlKDEwKXx8W10pWzBdfHx7fSkuZGV2aWNlX2lkLGE9ZS5hYmlsaXR5VmVyc2lvbjtsLmxvZ2dlci5pbmZvKEV0LCJzd2l0Y2hTdGF0dXMgIit0KyIgIitKU09OLnN0cmluZ2lmeShlKSk7ICAgICAgICAgICA='
    }
)

function Test-IsAdmin {
    $principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

if (-not $Check -and -not $Elevated -and -not (Test-IsAdmin)) {
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', ('"' + $PSCommandPath + '"'))
    if ($Revert) { $argList += '-Revert' }
    if ($InstallPath) { $argList += @('-InstallPath', ('"' + $InstallPath + '"')) }
    $argList += @('-Elevated', '-LogFile', ('"' + $LogFile + '"'))
    if (Test-Path -LiteralPath $DoneFile) { Remove-Item -LiteralPath $DoneFile -Force -ErrorAction SilentlyContinue }
    $elevatedProc = Start-Process -FilePath 'powershell.exe' -Verb RunAs -WindowStyle Hidden -ArgumentList $argList -PassThru
    if (-not $elevatedProc) { Write-Host '无法启动管理员 PowerShell 进程（UAC 可能被取消）。'; exit 1 }
    $printedLines = 0
    for ($i = 0; $i -lt 900; $i++) {
        if (Test-Path -LiteralPath $LogFile) {
            try {
                $lines = @(Get-Content -LiteralPath $LogFile -Encoding UTF8 -ErrorAction SilentlyContinue)
                while ($printedLines -lt $lines.Count) {
                    Write-Host $lines[$printedLines]
                    $printedLines++
                }
            } catch {}
        }
        if (Test-Path -LiteralPath $DoneFile) { break }
        Start-Sleep -Milliseconds 300
    }
    if (Test-Path -LiteralPath $DoneFile) {
        if (Test-Path -LiteralPath $LogFile) {
            try {
                $lines = @(Get-Content -LiteralPath $LogFile -Encoding UTF8 -ErrorAction SilentlyContinue)
                while ($printedLines -lt $lines.Count) {
                    Write-Host $lines[$printedLines]
                    $printedLines++
                }
            } catch {}
        }
        $exitCode = 1
        try {
            $txt = Get-Content -LiteralPath $DoneFile -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($txt) { $exitCode = [int]($txt.Trim()) }
        } catch { $exitCode = 1 }
        Remove-Item -LiteralPath $DoneFile -Force -ErrorAction SilentlyContinue
        exit $exitCode
    } else {
        Write-Host '等待管理员权限执行超时（未收到完成标记）。请确认 UAC 提示后重试。'
        exit 1
    }
}

function Test-OPlusDir {
    param([string]$Dir)
    if (-not $Dir) { return $false }
    try {
        $d = $Dir.Trim().Trim('"').TrimEnd('\')
        return ((Test-Path -LiteralPath (Join-Path $d 'resources\app.asar')) -and (Test-Path -LiteralPath (Join-Path $d 'daemon\devicespace.exe')))
    } catch { return $false }
}

function Resolve-OPlusInstallPath {
    param([string]$Override)
    if ($Override) {
        if (Test-OPlusDir $Override) { return (Resolve-Path -LiteralPath $Override).Path.TrimEnd('\') }
        throw ('指定的 O+互联 安装路径无效（缺少 resources\app.asar 或 daemon\devicespace.exe）: ' + $Override)
    }

    # 1) 注册表卸载项（最可靠）
    $regRoots = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $regItems = Get-ItemProperty $regRoots -ErrorAction SilentlyContinue | Where-Object {
        ($_.DisplayName -match '^\s*OPPO\s*互联\s*$') -or ($_.DisplayName -match '^Oppo\s*Connect$') -or ($_.DisplayIcon -match 'O\+Connect\.exe') -or ($_.UninstallString -match 'O\+Connect|Oppo Connect')
    }
    foreach ($ri in $regItems) {
        $cands = @()
        if ($ri.InstallLocation) { $cands += ($ri.InstallLocation.Trim().Trim('"')) }
        if ($ri.DisplayIcon) {
            $icon = ($ri.DisplayIcon -replace ',\s*-?\d+\s*$', '').Trim().Trim('"')
            if ($icon) { $cands += (Split-Path -Path $icon -Parent) }
        }
        if ($ri.UninstallString) {
            $un = $ri.UninstallString.Trim()
            if ($un -match '^"([^"]+)"') { $exe = $Matches[1] } elseif ($un -match '^(\S+)') { $exe = $Matches[1] } else { $exe = $null }
            if ($exe) { $cands += (Split-Path -Path $exe -Parent) }
        }
        foreach ($c in $cands) { if (Test-OPlusDir $c) { return (Resolve-Path -LiteralPath $c).Path.TrimEnd('\') } }
    }

    # 2) 服务路径 O+Connect Service -> ...\daemon\devicespace.exe
    try {
        $svc = Get-CimInstance Win32_Service -Filter "Name='O+Connect Service'" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($svc -and $svc.PathName) {
            $pn = $svc.PathName.Trim()
            if ($pn -match '^"([^"]+)"') { $exe = $Matches[1] } elseif ($pn -match '^(\S+)') { $exe = $Matches[1] } else { $exe = $null }
            if ($exe) {
                $daemonDir = Split-Path -Path $exe -Parent
                $root = Split-Path -Path $daemonDir -Parent
                if (Test-OPlusDir $root) { return (Resolve-Path -LiteralPath $root).Path.TrimEnd('\') }
            }
        }
    } catch {}

    # 3) 正在运行的 O+Connect.exe
    try {
        Get-Process -Name 'O+Connect' -ErrorAction SilentlyContinue | ForEach-Object {
            if ($_.Path) {
                $root = Split-Path -Path $_.Path -Parent
                if (Test-OPlusDir $root) { return (Resolve-Path -LiteralPath $root).Path.TrimEnd('\') }
            }
        } | ForEach-Object { if ($_ -and (Test-OPlusDir $_)) { return $_ } }
    } catch {}

    # 4) 常见安装目录
    $common = @(
        (Join-Path $env:ProgramFiles 'Oppo Connect'),
        (Join-Path ${env:ProgramFiles(x86)} 'Oppo Connect'),
        (Join-Path $env:LOCALAPPDATA 'Programs\Oppo Connect'),
        (Join-Path $env:LOCALAPPDATA 'Oppo Connect'),
        (Join-Path $env:APPDATA 'Oppo Connect'),
        (Join-Path $env:ProgramFiles 'OPPO 互联'),
        (Join-Path ${env:ProgramFiles(x86)} 'OPPO 互联')
    )
    foreach ($c in $common) { if (Test-OPlusDir $c) { return (Resolve-Path -LiteralPath $c).Path.TrimEnd('\') } }

    # 5) 各固定盘根目录向下 2 层目录扫描（兼容 D:\1软件\Oppo Connect 这类结构）
    foreach ($drive in (Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Where-Object { $_.Root -match '^[A-Za-z]:\\$' })) {
        $root = $drive.Root
        try {
            foreach ($d1 in (Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue)) {
                if ($d1.Name -eq 'Oppo Connect') { if (Test-OPlusDir $d1.FullName) { return $d1.FullName.TrimEnd('\') } }
                $cand = Join-Path $d1.FullName 'Oppo Connect'
                if (Test-OPlusDir $cand) { return (Resolve-Path -LiteralPath $cand).Path.TrimEnd('\') }
                if ($d1.Name -match '^(Windows|Program Files|Program Files \(x86\)|ProgramData|Users|\$Recycle\.Bin|System Volume Information|Recovery|PerfLogs)$') { continue }
                try {
                    foreach ($d2 in (Get-ChildItem -LiteralPath $d1.FullName -Directory -ErrorAction SilentlyContinue)) {
                        if ($d2.Name -eq 'Oppo Connect') { if (Test-OPlusDir $d2.FullName) { return $d2.FullName.TrimEnd('\') } }
                        $cand2 = Join-Path $d2.FullName 'Oppo Connect'
                        if (Test-OPlusDir $cand2) { return (Resolve-Path -LiteralPath $cand2).Path.TrimEnd('\') }
                    }
                } catch {}
            }
        } catch {}
    }
    throw '未找到 O+互联安装目录（已检查注册表、服务、运行进程、常见目录及磁盘目录）。可用 -InstallPath 手动指定，例如: -InstallPath "D:\Apps\Oppo Connect"'
}

function Test-BytesEqual {
    param([byte[]]$A, [byte[]]$B)
    if ($null -eq $A -or $null -eq $B) { return $false }
    if ($A.Length -ne $B.Length) { return $false }
    for ($i = 0; $i -lt $A.Length; $i++) { if ($A[$i] -ne $B[$i]) { return $false } }
    return $true
}

function Read-FileBlock {
    param([string]$Path, [long]$Offset, [int]$Length)
    $fs = [System.IO.File]::Open($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::Read, [System.IO.FileShare]::ReadWrite)
    try {
        $fs.Seek($Offset, [System.IO.SeekOrigin]::Begin) | Out-Null
        $buf = New-Object 'byte[]' $Length
        $total = 0
        while ($total -lt $Length) {
            $r = $fs.Read($buf, $total, $Length - $total)
            if ($r -le 0) { break }
            $total += $r
        }
        if ($total -ne $Length) { throw ('读取文件块不足: ' + $Path + ' offset=' + $Offset + ' read=' + $total) }
        return ,$buf
    } finally { $fs.Close() }
}

function Write-FileBlock {
    param([string]$Path, [long]$Offset, [byte[]]$Bytes)
    $fs = [System.IO.File]::Open($Path, [System.IO.FileMode]::Open, [System.IO.FileAccess]::ReadWrite, [System.IO.FileShare]::ReadWrite)
    try {
        $fs.Seek($Offset, [System.IO.SeekOrigin]::Begin) | Out-Null
        $fs.Write($Bytes, 0, $Bytes.Length)
        $fs.Flush($true)
    } finally { $fs.Close() }
}

function Get-Sha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToUpperInvariant()
}

function Convert-HexToBytes {
    param([string]$Hex)
    $clean = ($Hex -replace '\s', '')
    if ($clean.Length % 2 -ne 0) { throw ('无效的十六进制字节串: ' + $Hex) }
    $out = New-Object 'byte[]' ($clean.Length / 2)
    for ($i = 0; $i -lt $out.Length; $i++) {
        $out[$i] = [Convert]::ToByte($clean.Substring($i * 2, 2), 16)
    }
    return ,$out
}

function Ensure-OriginalBackup {
    param([string]$Path, [string]$Name, [string]$ExpectedSha)
    if (-not (Test-Path -LiteralPath $BackupRoot)) {
        New-Item -ItemType Directory -Force -Path $BackupRoot | Out-Null
    }
    $dst = Join-Path $BackupRoot $Name
    if (Test-Path -LiteralPath $dst) {
        if ($ExpectedSha) {
            $existSha = Get-Sha256 -Path $dst
            if ($existSha -ne $ExpectedSha) { throw ('本地原厂备份文件校验失败: ' + $dst + ' SHA256=' + $existSha) }
        }
        return
    }
    Copy-Item -LiteralPath $Path -Destination $dst -Force
    if ($ExpectedSha) {
        $copySha = Get-Sha256 -Path $dst
        if ($copySha -ne $ExpectedSha) { throw ('创建原厂备份后校验失败: ' + $dst) }
    }
    Write-Log ('[备份] 已保存原厂文件: ' + $dst)
}

function Get-AsarBlockStates {
    param([string]$AsarPath)
    $states = @{}
    foreach ($p in $AsarPatches) {
        $orig = [Convert]::FromBase64String($p.OrigB64)
        $new = [Convert]::FromBase64String($p.NewB64)
        $cur = Read-FileBlock -Path $AsarPath -Offset $p.Offset -Length $p.Length
        if (Test-BytesEqual $cur $orig) { $states[$p.Name] = 'ORIGINAL' }
        elseif (Test-BytesEqual $cur $new) { $states[$p.Name] = 'PATCHED' }
        else { $states[$p.Name] = 'UNKNOWN' }
    }
    return $states
}

function Stop-OPlusGui {
    $procs = Get-Process -Name 'O+Connect' -ErrorAction SilentlyContinue
    if (-not $procs) { return $false }
    $procs | Stop-Process -Force -ErrorAction SilentlyContinue
    for ($i = 0; $i -lt 30; $i++) {
        if (-not (Get-Process -Name 'O+Connect' -ErrorAction SilentlyContinue)) { break }
        Start-Sleep -Milliseconds 300
    }
    Start-Sleep -Milliseconds 500
    return $true
}

function Start-OPlusGui {
    param([string]$InstallPath)
    $exe = Join-Path $InstallPath 'O+Connect.exe'
    if (-not (Test-Path -LiteralPath $exe)) { Write-Log ('[警告] 找不到 O+Connect.exe，无法自动启动: ' + $exe); return $false }
    Start-Process -FilePath $exe
    Start-Sleep -Seconds 2
    return $true
}

function Stop-OPlusService {
    $svc = Get-Service -Name 'O+Connect Service' -ErrorAction SilentlyContinue
    if (-not $svc) { return $false }
    if ($svc.Status -eq 'Stopped') { return $false }
    Stop-Service -Name 'O+Connect Service' -Force
    for ($i = 0; $i -lt 30; $i++) {
        $s = Get-Service -Name 'O+Connect Service' -ErrorAction SilentlyContinue
        if (-not $s -or $s.Status -eq 'Stopped') { break }
        Start-Sleep -Milliseconds 300
    }
    Start-Sleep -Milliseconds 500
    return $true
}

function Start-OPlusService {
    $svc = Get-Service -Name 'O+Connect Service' -ErrorAction SilentlyContinue
    if (-not $svc) { Write-Log '[警告] 未找到 O+Connect Service 服务，跳过启动'; return }
    if ($svc.Status -ne 'Running') { Start-Service -Name 'O+Connect Service' }
    for ($i = 0; $i -lt 30; $i++) {
        $s = Get-Service -Name 'O+Connect Service' -ErrorAction SilentlyContinue
        if ($s -and $s.Status -eq 'Running') { break }
        Start-Sleep -Milliseconds 300
    }
    Start-Sleep -Milliseconds 500
}

$modeText = if ($Check) { '检查' } elseif ($Revert) { '卸载/还原' } else { '打补丁' }
Write-Log ('===== O+ Connect 多设备并发 + 屏幕协同补丁工具 v1.0.1 [' + $modeText + '] =====')
Write-Log ('脚本目录: ' + $ScriptDir)

try {
    $install = Resolve-OPlusInstallPath -Override $InstallPath
    Write-Log ('检测到 O+互联 安装路径: ' + $install)
    $version = ''
    try {
        $ri = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue | Where-Object {
            ($_.DisplayName -match '^\s*OPPO\s*互联\s*$') -or ($_.DisplayIcon -match 'O\+Connect\.exe')
        } | Select-Object -First 1
        if ($ri -and $ri.DisplayVersion) { $version = $ri.DisplayVersion }
    } catch {}
    if ($version) { Write-Log ('检测到 O+互联 版本: ' + $version) }

    $daemonPath = Join-Path $install 'daemon\devicespace.exe'
    $asarPath = Join-Path $install 'resources\app.asar'
    if (-not (Test-Path -LiteralPath $daemonPath)) { throw ('缺少文件: ' + $daemonPath) }
    if (-not (Test-Path -LiteralPath $asarPath)) { throw ('缺少文件: ' + $asarPath) }

    $devSha = Get-Sha256 -Path $daemonPath
    if ($devSha -eq $DevicespaceOrigSha) { $devState = 'ORIGINAL' }
    elseif ($devSha -eq $DevicespacePatchedSha) { $devState = 'PATCHED' }
    else { $devState = 'UNKNOWN' }
    $asarStates = Get-AsarBlockStates -AsarPath $asarPath

    Write-Log ('[状态] devicespace.exe: ' + $devState + ' (SHA256=' + $devSha + ')')
    foreach ($p in $AsarPatches) {
        Write-Log ('[状态] app.asar / ' + $p.Name + ': ' + $asarStates[$p.Name] + ' (offset=' + ('0x{0:x}' -f [long]$p.Offset) + ', len=' + $p.Length + ')')
    }
    $asarSha = Get-Sha256 -Path $asarPath
    Write-Log ('[状态] app.asar 整文件 SHA256=' + $asarSha + ' (原厂=' + $OrigAppAsarSha + ', 已打补丁=' + $PatchedAppAsarSha + ')')

    if ($Check) {
        if ($devState -eq 'PATCHED' -and ($AsarPatches | Where-Object { $asarStates[$_.Name] -ne 'PATCHED' }).Count -eq 0) {
            Write-Log '[结果] 全部补丁已生效 (PATCHED)'
        } elseif ($devState -eq 'ORIGINAL' -and ($AsarPatches | Where-Object { $asarStates[$_.Name] -ne 'ORIGINAL' }).Count -eq 0) {
            Write-Log '[结果] 当前为原厂状态，未打补丁 (ORIGINAL)'
        } else {
            Write-Log '[结果] 补丁状态不一致或未知，请检查上面状态 (MIXED/UNKNOWN)'
        }
        exit 0
    }

    if ($devState -eq 'UNKNOWN') { throw ('devicespace.exe 不是已知的原厂/补丁版本，中止操作。SHA256=' + $devSha) }
    foreach ($p in $AsarPatches) {
        if ($asarStates[$p.Name] -eq 'UNKNOWN') { throw ('app.asar 块 ' + $p.Name + ' 不是已知原厂/补丁字节，中止操作（可能 O+互联版本变化）') }
    }

    $needDev = $false
    $needAsar = $false
    if ($Revert) {
        if ($devState -eq 'PATCHED') { $needDev = $true }
        foreach ($p in $AsarPatches) { if ($asarStates[$p.Name] -eq 'PATCHED') { $needAsar = $true } }
    } else {
        if ($devState -eq 'ORIGINAL') { $needDev = $true }
        foreach ($p in $AsarPatches) { if ($asarStates[$p.Name] -eq 'ORIGINAL') { $needAsar = $true } }
    }

    if (-not $needDev -and -not $needAsar) {
        if ($Revert) { Write-Log '[结果] 当前已是原厂状态，无需卸载' }
        else { Write-Log '[结果] 当前补丁已全部生效，无需重复打补丁' }
        Complete 0
    }

    $stoppedService = $false
    $stoppedGui = $false
    if (-not $Revert) {
        if ($needDev -and $devState -eq 'ORIGINAL') {
            Ensure-OriginalBackup -Path $daemonPath -Name 'devicespace.exe' -ExpectedSha $DevicespaceOrigSha
        }
        if ($needAsar) {
            $needAsarBackup = $false
            foreach ($p in $AsarPatches) { if ($asarStates[$p.Name] -eq 'ORIGINAL') { $needAsarBackup = $true } }
            if ($needAsarBackup) { Ensure-OriginalBackup -Path $asarPath -Name 'app.asar' -ExpectedSha '' }
        }
    }
    try {
        if ($needDev) {
            Write-Log '[步骤] 停止 O+Connect Service 服务...'
            $stoppedService = Stop-OPlusService
        }
        if ($needAsar) {
            Write-Log '[步骤] 关闭 O+互联 客户端进程...'
            $stoppedGui = Stop-OPlusGui
        }

        if ($needDev) {
            $targetDevSha = if ($Revert) { $DevicespaceOrigSha } else { $DevicespacePatchedSha }
            foreach ($p in $DevicespacePatches) {
                $bytes = if ($Revert) { Convert-HexToBytes $p.OrigHex } else { Convert-HexToBytes $p.NewHex }
                Write-FileBlock -Path $daemonPath -Offset $p.Offset -Bytes $bytes
                $verify = Read-FileBlock -Path $daemonPath -Offset $p.Offset -Length $bytes.Length
                if (-not (Test-BytesEqual $verify $bytes)) { throw ('devicespace.exe 块写入校验失败: ' + $p.Name) }
            }
            $newSha = Get-Sha256 -Path $daemonPath
            if ($newSha -ne $targetDevSha) { throw ('devicespace.exe 写入后整文件校验失败: ' + $newSha) }
            Write-Log ('[完成] devicespace.exe 写入 ' + $DevicespacePatches.Count + ' 处补丁字节并校验通过')
        }

        if ($needAsar) {
            $changed = 0
            foreach ($p in $AsarPatches) {
                $targetState = if ($Revert) { 'ORIGINAL' } else { 'PATCHED' }
                if ($asarStates[$p.Name] -eq $targetState) { continue }
                $bytes = if ($Revert) { [Convert]::FromBase64String($p.OrigB64) } else { [Convert]::FromBase64String($p.NewB64) }
                Write-FileBlock -Path $asarPath -Offset $p.Offset -Bytes $bytes
                $verify = Read-FileBlock -Path $asarPath -Offset $p.Offset -Length $p.Length
                if (-not (Test-BytesEqual $verify $bytes)) { throw ('app.asar 块写入校验失败: ' + $p.Name) }
                Write-Log ('[完成] app.asar / ' + $p.Name + ' -> ' + $targetState)
                $changed++
            }
            $asarShaAfter = Get-Sha256 -Path $asarPath
            Write-Log ('[完成] app.asar 共写入 ' + $changed + ' 处，整文件 SHA256=' + $asarShaAfter)
        }
    } finally {
        if ($stoppedService) {
            try { Write-Log '[步骤] 启动 O+Connect Service 服务...'; Start-OPlusService } catch { Write-Log ('[错误] 启动服务失败: ' + $_.Exception.Message) }
        }
        if ($stoppedGui) {
            try { if (Start-OPlusGui -InstallPath $install) { Write-Log '[完成] 已重新启动 O+互联 客户端' } } catch { Write-Log ('[错误] 启动 O+互联 客户端失败: ' + $_.Exception.Message) }
        }
    }

    $devShaAfter = Get-Sha256 -Path $daemonPath
    $asarStatesAfter = Get-AsarBlockStates -AsarPath $asarPath
    $svc = Get-Service -Name 'O+Connect Service' -ErrorAction SilentlyContinue
    $proc = Get-Process -Name 'O+Connect' -ErrorAction SilentlyContinue | Select-Object -First 1
    Write-Log ('[最终状态] devicespace.exe=' + $(if ($devShaAfter -eq $DevicespacePatchedSha) { 'PATCHED' } elseif ($devShaAfter -eq $DevicespaceOrigSha) { 'ORIGINAL' } else { 'UNKNOWN' }))
    foreach ($p in $AsarPatches) { Write-Log ('[最终状态] app.asar / ' + $p.Name + '=' + $asarStatesAfter[$p.Name]) }
    Write-Log ('[最终状态] 服务=' + $(if ($svc) { $svc.Status } else { '未找到' }) + '，客户端进程=' + $(if ($proc) { '运行中(pid=' + $proc.Id + ')' } else { '未运行' }))
    if ($Revert) { Write-Log '[结果] 卸载补丁完成：已恢复原厂状态' } else { Write-Log '[结果] 一键打补丁完成：全部补丁已生效' }
    Complete 0
} catch {
    Write-Log ('[失败] ' + $_.Exception.Message)
    Complete 2
}