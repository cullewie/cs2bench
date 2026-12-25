# Reads the state of the PC: real CPU clock, power plan, GPU, current values, BIOS settings. Nothing is written.

# bios.csv holds the CPU and memory limits of this board and BIOS version only: variable, offset, size, setting, menu, values
$BiosBoard = 'ROG STRIX X870-A GAMING WIFI'; $BiosVersion = '2604'
$BiosVariables = @{
    OCMR = 'VARSTORE_OCMR_SETTINGS_NAME', '{A3A3B874-7636-4182-BA1E-F52C584494E3}', 10398
    AOD = 'AodSetupRpl', '{5ED15DC0-EDEF-4161-9151-6014C4CC630C}', 800
    CBS = 'AmdSetupRPL', '{3A997502-647A-4C82-998E-52EF9486A247}', 2016
    SETUP = 'Setup', '{EC87D643-EBA4-4BB5-A1E5-3F3E36B20DA9}', 359
}
# The bytes of every BIOS variable as hexadecimal text
function Read-Bios {
    $data = @{}
    foreach ($k in $BiosVariables.Keys) {
        $v = $BiosVariables[$k]; $hex = [Cs2Test.Nvram]::Read($v[0], $v[1])
        if ($hex.Length -ne 2 * $v[2]) { throw ($v[0] + ' okunamadı') }
        $data[$k] = $hex
        if (Test-Path -LiteralPath $Work) { $null = New-Item -ItemType Directory -Force (Join-Path $Work 'bios'); [IO.File]::WriteAllText((Join-Path $Work "bios\$k.hex"), $hex) }
    }
    $data
}
function Get-BiosText($Hex, $Row) {
    $o = [Convert]::ToInt32($Row.Offset, 16); $value = [long]0
    for ($i = [int]$Row.Size - 1; $i -ge 0; $i--) { $value = $value * 256 + [Convert]::ToInt32($Hex.Substring(2 * ($o + $i), 2), 16) }
    foreach ($x in $Row.Values.Split(',')) { if ($x.StartsWith("$value=")) { return $x.Substring($x.IndexOf('=') + 1) } }
    "$value"
}
function Get-BiosSettings($Data) {
    foreach ($r in Import-Csv (Join-Path $PSScriptRoot 'bios.csv') -Delimiter ';' -Encoding UTF8) {
        [pscustomobject]@{ Menu = $r.Menu; Name = $r.Name; Value = (Get-BiosText $Data[$r.Variable] $r) }
    }
}

# The NVIDIA profile settings as text; $Values is what [Cs2Test.NvProfile]::Read($NvIds) returned
function Get-NvTexts($Values) {
    if (-not $Values) { return }
    $ids = $NvIds.Split(','); $q = $Values.Split(','); $now = @{}; for ($i = 0; $i -lt $ids.Count; $i++) { $now[$ids[$i]] = $q[$i] }
    foreach ($n in $NvSettings) { $v = @($n.Ids.Split(',') | ForEach-Object { $now[$_] }) -join ','; [pscustomobject]@{ Name = $n.Name; Value = $(if ($n.Values.Contains($v)) { $n.Values[$v] } elseif ($v.Contains('x')) { 'ayarlı değil' } else { $v }) } }
}

# What Windows shows as the CPU speed, in GHz
function Get-ShownClock($Base) { $p = Get-CimInstance Win32_PerfFormattedData_Counters_ProcessorInformation | Where-Object { $_.Name -eq '_Total' }; [double]$p.PercentProcessorPerformance * $Base / 100 }

function Get-PcState($Original) {
    $lines = @()
    $os = Get-CimInstance Win32_OperatingSystem; $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $board = (Get-CimInstance Win32_BaseBoard).Product; $bios = (Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion
    $ram = @(Get-CimInstance Win32_PhysicalMemory); $screen = Get-CimInstance Win32_VideoController | Where-Object { $_.CurrentRefreshRate } | Select-Object -First 1
    $base = $cpu.MaxClockSpeed / 1000; $step = [int]($cpu.NumberOfLogicalProcessors / $cpu.NumberOfCores)

    $idle = Get-ShownClock $base
    [Cs2Test.CpuClock]::Start($step, 1, 1); Start-Sleep -Seconds 4
    $one = ([Cs2Test.CpuClock]::Stop() | Measure-Object -Maximum).Maximum
    [Cs2Test.CpuClock]::Start(0, $cpu.NumberOfCores, $step); Start-Sleep -Seconds 3
    $load = Get-ShownClock $base; Start-Sleep -Seconds 3
    $all = Get-Average ([Cs2Test.CpuClock]::Stop())

    $lines += 'İşlemci: ' + $cpu.Name.Trim() + ', ' + $cpu.NumberOfCores + ' çekirdek'
    $lines += 'İşlemci saati (ölçülen): tek çekirdek ' + (Format-Number $one) + ' GHz, tüm çekirdekler ' + (Format-Number $all) + ' GHz. Windows göstergesi: boşta ' + (Format-Number $idle) + ' GHz, yükte ' + (Format-Number $load) + ' GHz'
    $lines += "Anakart: $board, BIOS $bios"
    $lines += 'Bellek: ' + $ram.Count + ' × ' + ($ram[0].Capacity / 1GB) + ' GB, ' + $ram[0].ConfiguredClockSpeed + ' MT/s'
    if ($HasNvidia) { $g = $Original.Gpu; $lines += 'Ekran kartı: ' + [Cs2Test.Gpu]::Card + ', sürücü ' + [Cs2Test.Gpu]::Driver + ', çekirdek ' + $g.Core.ToString('+0;-0;0') + ' MHz, bellek ' + ($g.Memory / 2).ToString('+0;-0;0') + ' MHz, güç sınırı ' + ($g.Power / 1000) + ' W' }
    if ($screen) { $lines += 'Ekran: ' + $screen.CurrentHorizontalResolution + ' × ' + $screen.CurrentVerticalResolution + ', ' + $screen.CurrentRefreshRate + ' Hz' }
    $lines += 'Windows: ' + $os.Caption + ' ' + $os.BuildNumber
    $plan = @($Original.Plans | Where-Object { $_.Guid -eq $Original.Plan } | ForEach-Object { $_.Name }) -join ''
    $lines += 'Güç planı: ' + $plan + ', en düşük durum %' + (Get-PlanValue $PlanCpu '893dee8e-2bef-41e0-89c6-b55d0929964c') + ', EPP ' + (Get-PlanValue $PlanCpu '36687f9e-e3a5-4dbf-b1dc-15eb381c6863') + ', boost modu ' + $Original.Boost + ', otonom mod ' + $Original.Autonomous + ', kesme yönlendirme ' + $Original.Steering
    $reg = @{}; foreach ($r in $Original.Reg) { $reg[$r.Id] = $r.Value }
    $lines += 'Windows ayarları: ' + (@(foreach ($r in $Original.Reg) { if ($reg.ContainsKey($r.Id)) { $n = if ($r.Id -eq 'LAYERS') { 'cs2.exe uyumluluk' } else { $r.Name }; $n + ' ' + $(if ($null -eq $r.Value) { 'yok' } else { $r.Value }); $reg.Remove($r.Id) } }) -join ', ')
    if ($Original.Nic) { $lines += 'Ağ kartı kesme birleştirme: ' + $Original.NicValue }
    $lines += 'Reflex: ' + $Original.Reflex
    if ($Original.Nv) { $lines += 'NVIDIA profili: ' + (@(Get-NvTexts $Original.Nv | ForEach-Object { $_.Name + ' ' + $_.Value }) -join ', ') }
    $since = @{ LogName = 'System'; StartTime = $os.LastBootUpTime }
    $whea = @(Get-WinEvent -FilterHashtable ($since + @{ ProviderName = 'Microsoft-Windows-WHEA-Logger' }) -ErrorAction SilentlyContinue).Count
    $limit = @(Get-WinEvent -FilterHashtable ($since + @{ ProviderName = 'Microsoft-Windows-Kernel-Processor-Power'; Id = 37 }) -ErrorAction SilentlyContinue).Count
    $lines += "Açılıştan beri donanım hatası (WHEA) $whea, BIOS saat kısıtlaması (olay 37) $limit"

    $settings = @(); $hex = $null
    if ($board -eq $BiosBoard -and $bios -eq $BiosVersion) { try { $hex = Read-Bios; $settings = @(Get-BiosSettings $hex) } catch { $hex = $null; $lines += 'BIOS ayarları okunamadı: ' + (Get-Message $_) } }
    [pscustomobject]@{ Lines = $lines; Bios = $settings; Hex = $hex }
}

# Menu entry 6: shows the state and whether a test can start
function Show-Check($Original, $Options) {
    Write-Host 'Okunuyor, yaklaşık 1 dakika' -ForegroundColor Yellow
    $pc = Get-PcState $Original
    $pc.Lines | ForEach-Object { Write-Host $_ }
    foreach ($b in $pc.Bios) { Write-Host ('BIOS  ' + $b.Menu + ' > ' + $b.Name + ': ' + $b.Value) }
    Write-Host ''
    $ok = $true
    $checks = [ordered]@{
        'FACEIT kapalı' = { Assert-NoFaceit }
        'Steam kurulu' = { if (-not (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamExe) { throw 'bulunamadı' } }
        'DPC/ISR izi' = { $t = Get-Trace 8; Write-Host ('  DPC saniyede ' + (Format-Number $t.DpcPerSecond '0') + ', p99 ' + (Format-Number $t.DpcP99 '0.0') + ' µs; ISR saniyede ' + (Format-Number $t.IsrPerSecond '0') + ', p99 ' + (Format-Number $t.IsrP99 '0.0') + ' µs') }
    }
    foreach ($n in $checks.Keys) { try { & $checks[$n]; Write-Host "TAMAM  $n" -ForegroundColor Green } catch { $ok = $false; Write-Host ("EKSİK  $n" + ': ' + (Get-Message $_)) -ForegroundColor Red } }
    if (-not (Test-CapFrameX)) { Write-Host 'CapFrameX kurulu değil, test başlarken kendiliğinden kurulur' }
    if (-not (Test-Path -LiteralPath $Original.Map)) { Write-Host 'Benchmark haritası kurulu değil, ilk ölçümden önce kendiliğinden iner' }
    foreach ($g in $GroupNames.Keys) { Write-Host ($GroupNames[$g] + ': ' + @($Options | Where-Object { $_.Group -eq $g }).Count + ' seçenek') }
    if ($ok) { Write-Host 'Test başlatılabilir. Hiçbir ayar değişmedi' -ForegroundColor Green } else { Write-Host 'Test başlatılamaz. Hiçbir ayar değişmedi' -ForegroundColor Red }
}
