# After the test: removes CapFrameX with what its own setup leaves behind, then everything this test put on the PC.
# Only the CS2TEST_*.zip on the desktop stays. Run as administrator (Window.ps1, or Test.ps1 without the window).
#   (no switch)       CapFrameX; what could not be removed goes to temizlik.json, an empty list when all is gone
#   -KeepRecordings   leaves Documents\CapFrameX (recordings from before this test)
#   -Own              the test's own files; waits until the window and the test are closed
param([switch]$KeepRecordings, [switch]$Own)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$Root = Split-Path $PSScriptRoot
$Installed = Join-Path $Root 'capframex.txt'
$Failed = New-Object System.Collections.ArrayList
Set-Location -LiteralPath $env:SystemRoot
[Environment]::CurrentDirectory = $env:SystemRoot

function Invoke-Part([string]$Name, [scriptblock]$Part) { try { & $Part } catch { [void]$Failed.Add($Name + ' (' + $_.Exception.Message.Trim() + ')') } }
# a link inside the folder is removed, not what it points to
function Remove-Folder([string]$Parent, [string]$Name) {
    if (-not $Parent -or -not $Name) { return }
    $path = Join-Path $Parent $Name
    for ($i = 1; Test-Path -LiteralPath $path; $i++) {
        try { [IO.Directory]::Delete($path, $true) }
        catch {
            if ($i -ge 20) { throw }
            Get-ChildItem -LiteralPath $path -Recurse -Force -File -ErrorAction SilentlyContinue | Where-Object { $_.IsReadOnly } | ForEach-Object { $_.IsReadOnly = $false }
            Start-Sleep -Milliseconds 500
        }
    }
}
function Remove-Files([string]$Folder, [string[]]$Names) {
    if (-not $Folder -or -not (Test-Path -LiteralPath $Folder)) { return }
    foreach ($n in $Names) { Get-ChildItem -LiteralPath $Folder -Filter $n -File -Force | Remove-Item -Force }
}
function Remove-Task([string]$Name) { if (Get-ScheduledTask -TaskName $Name -ErrorAction SilentlyContinue) { Unregister-ScheduledTask -TaskName $Name -Confirm:$false } }
function Get-Downloads {
    $p = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders' -ErrorAction SilentlyContinue).'{374DE290-123F-4565-9164-39C4925E467B}'
    if ($p) { [Environment]::ExpandEnvironmentVariables($p) } else { Join-Path $env:USERPROFILE 'Downloads' }
}
function Get-Installed([string]$Name) {
    $keys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    @(Get-ItemProperty $keys -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like $Name })
}
function Start-Uninstall([string]$File, [string]$Arguments) {
    $p = Start-Process -FilePath $File -ArgumentList $Arguments -Wait -PassThru -WindowStyle Hidden
    # 3010: gone after the next restart, 1605: was not installed
    if ($p.ExitCode -notin 0, 3010, 1605) { throw "kaldırıcı hata kodu $($p.ExitCode)" }
}

if ($Own) {
    if ($Root -ne (Join-Path $env:ProgramFiles 'cs2bench')) { return }
    for ($i = 0; $i -lt 7200; $i++) {
        $open = $false
        foreach ($name in 'Global\cs2bench-window', 'Global\cs2bench') { $m = $null; if ([Threading.Mutex]::TryOpenExisting($name, [ref]$m)) { $m.Dispose(); $open = $true } }
        if (-not $open) { break }
        Start-Sleep -Milliseconds 500
    }
    # opened again in the meantime: that window cleans up when it is closed
    if ($open -or (Test-Path -LiteralPath (Join-Path $Root 'calisma\durum.xml'))) { return }
    # cs2bench.ps1 waits for this one
    $cleaning = New-Object Threading.Mutex($true, 'Global\cs2bench-clean')
    # given up before a result: CapFrameX goes too if this test installed it
    if (Test-Path -LiteralPath $Installed) { & $PSCommandPath -KeepRecordings }
    Invoke-Part 'görev' { Remove-Task (Split-Path $Root -Leaf) }
    Invoke-Part 'geçici dosyalar' { Remove-Files $env:TEMP 'CS2TEST_*.html' }
    Invoke-Part 'pencere verisi' {
        $c = Join-Path $env:LOCALAPPDATA 'cullewie'
        Remove-Folder $c 'WebView2-cs2bench'; Remove-Folder $c 'WebView2-compare'
        if ((Test-Path -LiteralPath $c) -and -not (Get-ChildItem -LiteralPath $c -Force)) { Remove-Folder $env:LOCALAPPDATA 'cullewie' }
    }
    # this window under its name before cs2bench; an unfinished test stays
    Invoke-Part 'eski sürüm' {
        if (-not (Test-Path -LiteralPath (Join-Path $env:ProgramFiles 'cs2-compare-setting\calisma\durum.xml'))) { Remove-Task 'cs2-compare-setting'; Remove-Folder $env:ProgramFiles 'cs2-compare-setting' }
        Remove-Files (Get-Downloads) 'cs2-latency-test*.zip', 'cs2-ayar-testi*.zip', 'cs2-test-ayar-degistir*.zip'
        Remove-Folder $env:TEMP 'cs2-latency-test'; Remove-Folder $env:TEMP 'cs2-ayar-testi'
    }
    Remove-Folder (Split-Path $Root) (Split-Path $Root -Leaf)
    $cleaning.Dispose()
    return
}

$programs = @($env:ProgramFiles, ${env:ProgramFiles(x86)} | Where-Object { $_ })
$driver = ''
foreach ($p in $programs) { $f = Join-Path $p 'CapFrameX\PawnIo\PawnIO.sys'; if (Test-Path -LiteralPath $f) { $driver = (Get-FileHash -LiteralPath $f).Hash } }

Invoke-Part 'CapFrameX' {
    Get-Process -Name CapFrameX -ErrorAction SilentlyContinue | ForEach-Object { [void]$_.CloseMainWindow(); [void]$_.WaitForExit(10000) }
    Get-Process -Name 'CapFrameX*', 'PresentMon*' -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like 'CapFrameX*' -or $_.Path -like '*\CapFrameX\*' } | Stop-Process -Force
    # the setup program first: it takes its own package with it
    foreach ($e in Get-Installed 'CapFrameX*') { if (('' + $e.QuietUninstallString) -match '^"([^"]+)"\s*(.*)$') { Start-Uninstall $Matches[1] ($Matches[2] + ' /norestart') } }
    foreach ($e in Get-Installed 'CapFrameX*') { if ($e.PSChildName -match '^\{[0-9A-F-]{36}\}$') { Start-Uninstall "$env:SystemRoot\System32\msiexec.exe" ('/x ' + $e.PSChildName + ' /qn /norestart') } }
    if (@(Get-Installed 'CapFrameX*').Count) { throw 'hâlâ kurulu' }
    foreach ($p in $programs) { Remove-Folder $p 'CapFrameX' }
    Remove-Task 'CapFrameX'
}
# the .NET runtime only if this test installed it
$dotnet = Join-Path $Root 'dotnet.txt'
if (-not $Failed.Count -and (Test-Path -LiteralPath $dotnet)) {
    Invoke-Part '.NET 11' {
        foreach ($e in Get-Installed ('Microsoft Windows Desktop Runtime - ' + [IO.File]::ReadAllText($dotnet).Trim() + ' (x64)')) { if (('' + $e.QuietUninstallString) -match '^"([^"]+)"\s*(.*)$') { Start-Uninstall $Matches[1] ($Matches[2] + ' /norestart') } }
    }
}
# while the program is still there its files stay too, so that it can be uninstalled by hand
if (-not @(Get-Installed 'CapFrameX*').Count) {
    Invoke-Part 'CapFrameX ayarları' { Remove-Folder $env:APPDATA 'CapFrameX'; Remove-Folder $env:LOCALAPPDATA 'CapFrameX'; Remove-Folder $env:TEMP 'cfx-osd-logs'; Remove-Files (Join-Path $env:LOCALAPPDATA 'CrashDumps') 'CapFrameX*.dmp'; Remove-ItemProperty 'HKCU:\Environment' -Name CFX_HOOK_LOG, CFX_VKLAYER_LOG, CFX_OSD_VERBOSE_LOG -ErrorAction SilentlyContinue }
    if (-not $KeepRecordings) { Invoke-Part 'CapFrameX kayıtları' { Remove-Folder ([Environment]::GetFolderPath('MyDocuments')) 'CapFrameX' } }
    Invoke-Part 'CapFrameX kurulum dosyası' { Remove-Files (Get-Downloads) 'CapFrameX*.exe', 'CapFrameX*.msi', 'CapFrameX*.zip' }
    # CapFrameX's sensor driver, which its setup leaves behind. Only the very file that CapFrameX brought: another program's copy stays
    Invoke-Part 'PawnIO sürücüsü' {
        $service = 'HKLM:\SYSTEM\CurrentControlSet\Services\PawnIO'
        $image = ('' + (Get-ItemProperty $service -ErrorAction SilentlyContinue).ImagePath) -replace '^\\\?\?\\', '' -replace '^\\?SystemRoot(?=\\)', $env:SystemRoot -replace '^System32(?=\\)', "$env:SystemRoot\System32"
        if (-not $driver -or -not $image -or -not (Test-Path -LiteralPath $image)) { return }
        if ((Get-FileHash -LiteralPath $image).Hash -ne $driver -or @(Get-Installed 'PawnIO*').Count) { return }
        foreach ($d in @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.HardwareID -contains 'Root\PawnIO' })) {
            $inf = '' + (Get-PnpDeviceProperty -InstanceId $d.PNPDeviceID -KeyName DEVPKEY_Device_DriverInfPath).Data
            pnputil.exe /remove-device $d.PNPDeviceID | Out-Null
            if ($LASTEXITCODE -notin 0, 3010) { throw "pnputil $LASTEXITCODE" }
            if ($inf -match '^oem\d+\.inf$') { pnputil.exe /delete-driver $inf /uninstall /force | Out-Null; if ($LASTEXITCODE -notin 0, 3010) { throw "pnputil $LASTEXITCODE" } }
        }
        if (Test-Path $service) { sc.exe delete PawnIO | Out-Null; if ($LASTEXITCODE -notin 0, 1060, 1072) { throw "sc $LASTEXITCODE" } }
    }
}
Remove-Item -LiteralPath $Installed -Force -ErrorAction SilentlyContinue
[IO.File]::WriteAllText((Join-Path $Root 'temizlik.json'), (ConvertTo-Json -InputObject @($Failed.ToArray()) -Compress))
