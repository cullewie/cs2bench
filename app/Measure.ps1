# Steam, CapFrameX and CS2: start and stop them, play the benchmark map, record it.

$Api = 'http://localhost:1337/api'
$MapId = '3240880604'
$Clock = New-Object System.Diagnostics.Stopwatch

function Get-Message($ErrorRecord) { $m = $ErrorRecord.Exception; while ($m.InnerException) { $m = $m.InnerException }; $m.Message }
function Get-Cs2 { Get-Process cs2 -ErrorAction SilentlyContinue | Select-Object -First 1 }
function Assert-NoFaceit { if (@(Get-Process | Where-Object { $_.Name.IndexOf('faceit', [StringComparison]::OrdinalIgnoreCase) -ge 0 }).Count) { throw 'FACEIT açık. Kapat, sonra komutu yeniden çalıştır' } }
function Wait-Until($Second) { while ($Clock.Elapsed.TotalSeconds -lt $Second) { Start-Sleep -Milliseconds 200 } }
function Close-Program($Name) {
    foreach ($p in @(Get-Process $Name -ErrorAction SilentlyContinue)) {
        $closed = $false
        if ($p.CloseMainWindow()) { $closed = $p.WaitForExit(20000) }
        if (-not $closed) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue; $null = $p.WaitForExit(10000) }
    }
}

function Get-CapFrameXPath {
    $p = Get-Process CapFrameX -ErrorAction SilentlyContinue | Select-Object -First 1 | ForEach-Object { $_.Path }
    if ($p) { return $p }
    foreach ($k in ${env:ProgramFiles(x86)}, $env:ProgramFiles) { if ($k) { $q = Join-Path $k 'CapFrameX\CapFrameX.exe'; if (Test-Path $q) { return $q } } }
    throw 'CapFrameX kurulu değil (https://www.capframex.com)'
}
function Start-CapFrameX {
    $new = -not (Get-Process CapFrameX -ErrorAction SilentlyContinue)
    if ($new) { $exe = Get-CapFrameXPath; Start-Process $exe -WorkingDirectory (Split-Path $exe) }
    foreach ($i in 1..60) { try { $null = Invoke-RestMethod "$Api/version" -TimeoutSec 3; if ($new) { Start-Sleep -Seconds 15 }; return } catch { Start-Sleep -Seconds 1 } }
    throw 'CapFrameX cevap vermiyor'
}
function Stop-CapFrameX {
    $folder = Split-Path (Get-CapFrameXPath)
    Close-Program CapFrameX
    foreach ($p in @(Get-Process | Where-Object { $_.Name -like 'PresentMon*' -and $_.Path -and $_.Path.StartsWith($folder) })) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue; $null = $p.WaitForExit(10000) }
}
# CapFrameX 1.9.3 and the .NET 11 Desktop Runtime that its setup asks for. Both files must match these hashes before they run.
$Packages = @{
    CapFrameX = @{ File = 'CapFrameX.zip'; Algorithm = 'SHA256'; Hash = 'AA0B9B4B0A9B41CCE587F33F13337ECA6C0AD071E7695D48B50ED19C86CCA6CC'
        Url = 'https://github.com/CXWorld/CapFrameX/releases/download/v1.9.3/release_1.9.3_installer.zip', 'https://cxblobs.blob.core.windows.net/releases/release_1.9.3_installer.zip' }
    DotNet = @{ File = 'dotnet.exe'; Algorithm = 'SHA512'; Hash = '67B50FB87A8DF58CDD7E346575F89567CE89812AF7BCA319583868CC6F48FD75472D98477392A5F2A488C9D7819F5B880E15D8426B528FE4F51359CC4F3AB9AD'
        Url = , 'https://builds.dotnet.microsoft.com/dotnet/WindowsDesktop/11.0.1/windowsdesktop-runtime-11.0.1-win-x64.exe' }
}
function Test-CapFrameX { try { $null = Get-CapFrameXPath; $true } catch { $false } }
function Test-DotNet {
    foreach ($f in @{ 'Microsoft.NETCore.App' = 'System.Private.CoreLib.dll'; 'Microsoft.WindowsDesktop.App' = 'PresentationFramework.dll' }.GetEnumerator()) {
        if (-not @(Get-ChildItem (Join-Path $env:ProgramFiles "dotnet\shared\$($f.Key)\11.*\$($f.Value)") -ErrorAction SilentlyContinue).Count) { return $false }
    }
    $true
}
function Save-Package($Package, $Folder) {
    $file = Join-Path $Folder $Package.File; $why = ''
    foreach ($u in $Package.Url) {
        try {
            Invoke-WebRequest $u -OutFile $file -UseBasicParsing
            if ((Get-FileHash -LiteralPath $file -Algorithm $Package.Algorithm).Hash -eq $Package.Hash) { return $file }
            $why = 'dosyanın özeti tutmuyor'
        } catch { $why = Get-Message $_ }
        Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
    }
    throw "$($Package.File) indirilemedi: $why"
}
function Start-Setup($File, $Name) {
    $p = Start-Process $File -ArgumentList '/install /quiet /norestart' -Wait -PassThru
    # 3010: complete after the next restart
    if ($p.ExitCode -notin 0, 3010) { throw "$Name kurulamadı (kurulum hata kodu $($p.ExitCode))" }
}
# dotnet.txt and capframex.txt tell Clean.ps1 what came with this test
function Install-CapFrameX {
    if (Test-CapFrameX) { return }
    $folder = Join-Path $Root 'kurulum'
    $progress = $global:ProgressPreference; $global:ProgressPreference = 'SilentlyContinue'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        if (Test-Path -LiteralPath $folder) { Remove-Item -LiteralPath $folder -Recurse -Force }
        $null = New-Item -ItemType Directory -Force $folder
        Write-Log 'CapFrameX indiriliyor'
        $zip = Save-Package $Packages.CapFrameX $folder
        # before the first setup, so that a setup that fails halfway is cleaned up too
        [IO.File]::WriteAllText((Join-Path $Root 'capframex.txt'), '1.9.3')
        if (-not (Test-DotNet)) {
            Write-Log '.NET 11 kuruluyor'
            Start-Setup (Save-Package $Packages.DotNet $folder) '.NET 11'
            [IO.File]::WriteAllText((Join-Path $Root 'dotnet.txt'), '11.0.1')
        }
        Write-Log 'CapFrameX kuruluyor'
        Expand-Archive -LiteralPath $zip -DestinationPath $folder -Force
        Start-Setup (Join-Path $folder 'CapFrameXBootstrapper.exe') 'CapFrameX'
        if (-not (Test-CapFrameX)) { throw 'CapFrameX kurulamadı' }
    } finally {
        $global:ProgressPreference = $progress
        Remove-Item -LiteralPath $folder -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# CapFrameX's own settings during the test. The overlay and the sensor log read the hardware during a recording and cause
# long frames themselves. Sounds, notices, the update check and the FrameView question are off, so that nothing gets in the way.
$CapFrameXSettings = [ordered]@{
    IsOverlayActive = $false; UseSensorLogging = $false; UsePcLatency = $true; WebservicePort = '1337'; HotkeySoundMode = 'None'
    AppNotificationsActive = $false; AutoUpdateCheckActive = $false; SuppressFrameViewServiceWarning = $true
}
function Get-TestConfig($Text) {
    if ($Text -notmatch '"') { return ($CapFrameXSettings | ConvertTo-Json) }
    foreach ($k in $CapFrameXSettings.Keys) {
        $value = ConvertTo-Json $CapFrameXSettings[$k] -Compress
        $find = '"' + $k + '"\s*:\s*(true|false|null|"[^"\\]*"|-?[0-9.]+)'
        if ($Text -match $find) { $Text = $Text -replace $find, ('"' + $k + '": ' + $value) } else { $Text = $Text.Insert($Text.IndexOf('{') + 1, '"' + $k + '": ' + $value + ',') }
    }
    $j = $Text | ConvertFrom-Json
    foreach ($k in $CapFrameXSettings.Keys) { if ($j.$k -cne $CapFrameXSettings[$k]) { throw 'CapFrameX ayar dosyası beklenen biçimde değil' } }
    $Text
}
function Set-CapFrameXConfig {
    $file = Join-Path $env:APPDATA 'CapFrameX\Configuration\AppSettings.json'; $copy = Join-Path $Work 'capframex.json'
    $text = if (Test-Path $file) { [IO.File]::ReadAllText($file) } else { '' }
    if ($text -and (Get-TestConfig $text) -eq $text) { return }
    Stop-CapFrameX
    if (Test-Path $file) { $text = [IO.File]::ReadAllText($file) }
    if ($text -and -not (Test-Path $copy)) { [IO.File]::WriteAllText($copy, $text) }
    $null = New-Item -ItemType Directory -Force (Split-Path $file)
    [IO.File]::WriteAllText($file, (Get-TestConfig $text))
}
function Restore-CapFrameX {
    $copy = Join-Path $Work 'capframex.json'
    if (Test-Path $copy) { Stop-CapFrameX; Copy-Item -LiteralPath $copy (Join-Path $env:APPDATA 'CapFrameX\Configuration\AppSettings.json') -Force; Remove-Item -LiteralPath $copy }
}

function Start-Steam {
    if (Get-Process steam -ErrorAction SilentlyContinue) { return }
    $exe = (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamExe
    if (-not $exe) { throw 'Steam kurulu değil' }
    # through Explorer, so that Steam does not run as administrator
    Start-Process explorer.exe -ArgumentList ('"' + $exe.Replace('/', '\') + '"')
    foreach ($i in 1..180) {
        Start-Sleep -Seconds 1
        if ((Get-Process steam -ErrorAction SilentlyContinue) -and (Get-ItemProperty 'HKCU:\Software\Valve\Steam\ActiveProcess' -ErrorAction SilentlyContinue).ActiveUser) { Start-Sleep -Seconds 15; return }
    }
    throw 'Steam 3 dakikada oturum açmadı'
}
function Start-Cs2($Arguments) {
    $exe = (Get-ItemProperty 'HKCU:\Software\Valve\Steam').SteamExe.Replace('/', '\')
    Start-Process $exe -ArgumentList (@('-applaunch', '730') + @($Arguments))
    $c = $null
    foreach ($i in 1..120) { Start-Sleep -Seconds 1; $c = Get-Cs2; if ($c -and $c.MainWindowHandle -ne 0) { break } }
    if (-not $c -or $c.MainWindowHandle -eq 0) { throw 'CS2 2 dakikada açılmadı' }
    Start-Sleep -Seconds 60
    $line = '' + (Get-CimInstance Win32_Process -Filter "ProcessId=$($c.Id)").CommandLine
    foreach ($a in $Arguments) { if (-not $line.Contains($a)) { throw "CS2 başlatma seçeneğini almadı: $a" } }
}
# Types the map command into the console and starts the clock.
function Start-Map {
    $c = Get-Cs2
    if (-not $c) { throw 'CS2 kapandı' }
    if (-not [Cs2Test.Keys]::ToFront($c.MainWindowHandle)) { throw 'CS2 öne gelmedi' }
    [Cs2Test.Keys]::Press(0x29); Start-Sleep -Milliseconds 600
    [Cs2Test.Keys]::Text("map_workshop $MapId de_dust2"); Start-Sleep -Milliseconds 300
    [Cs2Test.Keys]::Press(0x1C); Start-Sleep -Milliseconds 500
    [Cs2Test.Keys]::Press(0x29)
    $Clock.Restart()
    $c
}

# Seconds of processor time per program since it started
function Get-CpuSeconds { $h = @{}; foreach ($p in Get-Process) { if ($p.Id -gt 4 -and $p.CPU) { $h[$p.Name] = $p.CPU + $h[$p.Name] } }; $h }
function Get-Median($Values) { $q = @($Values | Sort-Object); if ($q.Count) { $q[[int][math]::Floor(($q.Count - 1) / 2)] } else { $null } }

# One recording of 100 seconds, from second 25 of the map.
function New-Recording($Label, $Summary) {
    $c = Start-Map
    $folder = Join-Path $env:TEMP ('cs2-test-' + [guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Force $folder
    try {
        Wait-Until 20
        $before = Get-CpuSeconds; $gpu = @()
        Wait-Until 25
        $body = @{ ProcessName = 'cs2'; CaptureTime = 100; RecordDirectory = $folder; Comment = $Label } | ConvertTo-Json
        try { $null = Invoke-RestMethod "$Api/capture" -Method Post -Body ([Text.Encoding]::UTF8.GetBytes($body)) -ContentType 'application/json' -TimeoutSec 15 }
        catch { throw ('CapFrameX kaydı başlamadı: ' + $_.Exception.Message + ' ' + $_.ErrorDetails.Message) }
        if (-not [Cs2Test.Keys]::InFront($c.MainWindowHandle)) { throw 'CS2 kayıt başında önde değildi' }
        foreach ($t in 5..24) { Wait-Until (5 * $t); if ($HasNvidia) { $gpu += , @([Cs2Test.Gpu]::Sample().Split(',') | ForEach-Object { [int]$_ }) } }
        Wait-Until 126
        if (-not (Get-Cs2)) { throw 'CS2 kayıt sırasında kapandı' }
        if (-not [Cs2Test.Keys]::InFront($c.MainWindowHandle)) { throw 'CS2 kayıt sonunda önde değildi' }
        $after = Get-CpuSeconds; $r = $null; $why = 'dosya yazılmadı'
        foreach ($i in 1..30) {
            Start-Sleep -Seconds 1
            $j = Get-ChildItem $folder -Filter *.json | Select-Object -First 1
            if ($j) { try { $r = [Cs2Test.Frames]::Analyze($j.FullName, $Summary); break } catch { $why = Get-Message $_ } }
        }
        if (-not $r) { throw "CapFrameX kaydı okunamadı: $why" }
        if ($r.Seconds -lt 90) { throw ('kayıt ' + (Format-Number $r.Seconds '0') + ' saniyede kesildi') }
    } finally { Remove-Item -LiteralPath $folder -Recurse -Force -ErrorAction SilentlyContinue }
    $busy = @($after.Keys | Where-Object { 'cs2', 'Idle' -notcontains $_ } | ForEach-Object { [pscustomobject]@{ Name = $_; Seconds = [math]::Round($after[$_] - $before[$_], 2) } } | Where-Object { $_.Seconds -gt 0.2 } | Sort-Object Seconds -Descending | Select-Object -First 6)
    $o = [ordered]@{}
    foreach ($n in 'Fps', 'Low1', 'Low01', 'Latency', 'LatencyP99', 'Step', 'StepP99', 'FrameP99', 'Longest', 'Over4', 'Over5', 'GpuMs', 'CpuMs', 'Seconds', 'Frames', 'Series') { $o[$n] = $r.$n }
    $n = 'Core', 'Memory', 'Watt', 'Temperature'
    for ($i = 0; $i -lt 4; $i++) { $o[$n[$i]] = Get-Median @($gpu | ForEach-Object { $_[$i] }) }
    $o['CoreSeries'] = @($gpu | ForEach-Object { $_[0] }) -join ';'
    $o['Background'] = @($busy | ForEach-Object { $_.Name + ' ' + (Format-Number $_.Seconds '0.0') }) -join '; '
    [pscustomobject]$o
}

# DPC and ISR durations for some seconds of the map. The trace file is read and deleted, a text summary stays.
function Get-Trace($Seconds, $Summary) {
    $etl = Join-Path $Root 'iz.etl'
    Remove-Item -LiteralPath $etl -Force -ErrorAction SilentlyContinue
    logman.exe start 'NT Kernel Logger' -p 'Windows Kernel Trace' '(dpc,isr,img)' -ct perf -bs 1024 -nb 64 640 -o $etl -ets | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "DPC/ISR izi başlamadı (logman $LASTEXITCODE)" }
    try { Start-Sleep -Seconds $Seconds } finally { logman.exe stop 'NT Kernel Logger' -ets | Out-Null }
    try { $t = [Cs2Test.KernelTrace]::Read($etl) } finally { Remove-Item -LiteralPath $etl -Force -ErrorAction SilentlyContinue }
    if ($t.Seconds -lt $Seconds - 5) { throw 'DPC/ISR izi eksik' }
    if ($Summary) { [IO.File]::WriteAllText($Summary, $t.Text) }
    $o = [ordered]@{}
    foreach ($n in 'DpcPerSecond', 'DpcAverage', 'DpcP99', 'DpcMax', 'DpcBusy', 'DpcOver100', 'IsrPerSecond', 'IsrAverage', 'IsrP99', 'IsrMax', 'IsrBusy', 'IsrOver100', 'Lost') { $o[$n] = $t.$n }
    [pscustomobject]$o
}

# One session: CS2 opens, a warm-up run with the DPC/ISR trace, two recordings, CS2 closes.
function Invoke-Session($Option, $File) {
    Assert-NoFaceit
    Start-Steam
    Start-CapFrameX
    Start-Cs2 $Option.Arguments
    if ($Option.Priority) { (Get-Cs2).PriorityClass = $Option.Priority }
    if (-not (Test-Path -LiteralPath $State.Original.Map)) {
        Write-Log '  Benchmark haritası indiriliyor'
        $null = Start-Map
        foreach ($i in 1..120) { if (Test-Path -LiteralPath $State.Original.Map) { break }; Start-Sleep -Seconds 5 }
        if (-not (Test-Path -LiteralPath $State.Original.Map)) { throw 'benchmark haritası 10 dakikada inmedi' }
        Start-Sleep -Seconds 60
    }
    $null = Start-Map
    Wait-Until 45
    $trace = $null
    try { $trace = Get-Trace 40 (Join-Path $Work "dpc\$File.txt") } catch { Write-Log ('  UYARI: ' + (Get-Message $_)) Yellow }
    $recordings = @()
    foreach ($n in 1, 2) {
        foreach ($try in 1, 2) {
            Wait-Until 165
            try {
                $r = New-Recording "$($Option.Key) $n" (Join-Path $Work "kayit\$File-$n.txt")
                # the frame rate curve shows whether the benchmark map played
                $reference = if ($State.Reference) { $State.Reference } elseif ($recordings.Count) { $recordings[0].Series }
                if ($reference) { $k = [Cs2Test.Frames]::Similarity($reference, $r.Series); if ($k -lt 0.6) { throw ('benchmark haritası oynamadı (benzerlik ' + (Format-Number $k) + ')') } }
                break
            } catch { if ($try -eq 2 -or -not (Get-Cs2)) { throw }; Write-Log ('  kayıt ' + $n + ' yenileniyor: ' + (Get-Message $_)) Yellow }
        }
        $recordings += $r
        Write-Log ('  kayıt ' + $n + ': gecikme ' + (Format-Number $r.Latency) + ' ms, kareden kareye ' + (Format-Number $r.Step '0.000') + ' ms, 4 ms üstü kare ' + $r.Over4 + ', ' + (Format-Number $r.Fps '0') + ' FPS')
    }
    if ($Option.Priority -and '' + (Get-Cs2).PriorityClass -ne $Option.Priority) { throw 'CS2 önceliği değişti' }
    Close-Program cs2
    [pscustomobject]@{ Recordings = $recordings; Trace = $trace }
}
