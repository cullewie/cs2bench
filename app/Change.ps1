# "Ayar değiştir": measures the PC as it is, waits while the user changes a setting, measures again and compares. Writes no setting itself.

$Before = New-Option 'DEGISTIR' 'Önce'
$After = New-Option 'DEGISTIR' 'Sonra'
$SessionsPerHalf = if ($Sessions) { $Sessions } else { 2 }

function Test-ChangeRun { $State -and @($State.Groups) -contains 'DEGISTIR' }
# Is the first half measured and the setting not changed yet?
function Test-Waiting { (Test-ChangeRun) -and $State.Queue.Count -and $State.Queue[0].Key -eq '!' }
function New-Half($Option) { foreach ($i in 1..$SessionsPerHalf) { New-Step $Option.Key } }
function Use-ChangeOptions { if ($State -and $State.Sessions) { $script:SessionsPerHalf = $State.Sessions }; $script:Control = $Before; $script:Options = @($After) }

# --- The state of the PC in each half
function Get-Values($Original) {
    $list = New-Object System.Collections.ArrayList
    $add = { param($Menu, $Name, $Value) $null = $list.Add([pscustomobject]@{ Menu = $Menu; Name = $Name; Value = '' + $Value }) }
    $screen = Get-CimInstance Win32_VideoController | Where-Object { $_.CurrentRefreshRate } | Select-Object -First 1
    & $add 'Bilgisayar' 'BIOS sürümü' (Get-CimInstance Win32_BIOS).SMBIOSBIOSVersion
    & $add 'Bilgisayar' 'Bellek hızı (MT/s)' @(Get-CimInstance Win32_PhysicalMemory)[0].ConfiguredClockSpeed
    & $add 'Bilgisayar' 'Windows derlemesi' (Get-CimInstance Win32_OperatingSystem).BuildNumber
    if ($screen) { & $add 'Bilgisayar' 'Ekran' ('' + $screen.CurrentHorizontalResolution + ' × ' + $screen.CurrentVerticalResolution + ', ' + $screen.CurrentRefreshRate + ' Hz') }
    if ($HasNvidia) {
        $g = $Original.Gpu
        & $add 'Ekran kartı' 'Sürücü' ([Cs2Test.Gpu]::Driver)
        & $add 'Ekran kartı' 'Çekirdek (MHz)' $g.Core.ToString('+0;-0;0')
        & $add 'Ekran kartı' 'Bellek (MHz)' ($g.Memory / 2).ToString('+0;-0;0')
        & $add 'Ekran kartı' 'Güç sınırı (W)' ($g.Power / 1000)
    }
    foreach ($n in Get-NvTexts $Original.Nv) { & $add 'NVIDIA profili' $n.Name $n.Value }
    & $add 'Güç planı' 'Etkin plan' (@($Original.Plans | Where-Object { $_.Guid -eq $Original.Plan } | ForEach-Object { $_.Name }) -join '')
    & $add 'Güç planı' 'En düşük işlemci durumu (%)' (Get-PlanValue $PlanCpu '893dee8e-2bef-41e0-89c6-b55d0929964c')
    & $add 'Güç planı' 'EPP' (Get-PlanValue $PlanCpu '36687f9e-e3a5-4dbf-b1dc-15eb381c6863')
    & $add 'Güç planı' 'Boost modu' $Original.Boost
    & $add 'Güç planı' 'Otonom mod' $Original.Autonomous
    & $add 'Güç planı' 'İşlemci uykusu kapalı' $Original.IdleOff
    & $add 'Güç planı' 'Kesme yönlendirme' $Original.Steering
    foreach ($g in $Original.Reg | Group-Object Id) { & $add 'Windows' $(if ($g.Name -eq 'LAYERS') { 'cs2.exe uyumluluk' } else { $g.Group[0].Name }) (@($g.Group | ForEach-Object { if ($null -eq $_.Value) { 'yok' } else { $_.Value } }) -join ', ') }
    if ($Original.Nic) { & $add 'Windows' 'Ağ kartı kesme birleştirme' $Original.NicValue }
    & $add 'Windows' 'Zamanlayıcı servisi' $(if (@($Original.Timer).Count) { @($Original.Timer) -join ', ' } else { 'yok' })
    foreach ($l in [IO.File]::ReadAllLines($Original.Video)) { $p = $l.Split('"'); if ($p.Count -ge 5) { & $add 'CS2 video' $p[1] $p[3] } }
    $convars = Join-Path (Split-Path $Original.Video) 'cs2_machine_convars.vcfg'
    if (Test-Path -LiteralPath $convars) { & $add 'CS2' 'fps_max' (Get-VideoValue $convars 'fps_max') }
    $list
}
function Read-Half {
    $State.Original = Read-Settings
    [pscustomobject]@{ Pc = (Get-PcState $State.Original); Values = @(Get-Values $State.Original) }
}
# Every value that differs between two halves, the BIOS settings first
function Compare-Half($First, $Second) {
    $x = $First.Pc.Hex; $y = $Second.Pc.Hex
    if ($x -and $y) {
        $named = @{}
        foreach ($r in Import-Csv (Join-Path $PSScriptRoot 'bios-menu.csv') -Delimiter ';' -Encoding UTF8) {
            $o = [Convert]::ToInt32($r.Offset, 16); foreach ($i in 0..([int]$r.Size - 1)) { $named[$r.Variable + ($o + $i)] = $true }
            $a = Get-BiosText $x[$r.Variable] $r; $b = Get-BiosText $y[$r.Variable] $r
            if ($a -ne $b) { [pscustomobject]@{ Menu = 'BIOS > ' + $r.Menu; Name = $r.Name; Before = $a; After = $b } }
        }
        # bios-menu.csv does not name every setting: the other changed bytes by their place
        foreach ($k in $x.Keys) { for ($i = 0; $i -lt $x[$k].Length / 2; $i++) {
            $a = $x[$k].Substring(2 * $i, 2); $b = $y[$k].Substring(2 * $i, 2)
            if ($a -ne $b -and -not $named[$k + $i]) { [pscustomobject]@{ Menu = 'BIOS, adı listede yok'; Name = $k + ' ' + $i.ToString('X4'); Before = $a; After = $b } }
        } }
    }
    $old = [ordered]@{}; $new = [ordered]@{}
    foreach ($v in $First.Values) { $old[$v.Menu + '|' + $v.Name] = $v }
    foreach ($v in $Second.Values) { $new[$v.Menu + '|' + $v.Name] = $v }
    foreach ($k in @($old.Keys) + @($new.Keys | Where-Object { -not $old.Contains($_) })) {
        $a = if ($old.Contains($k)) { $old[$k].Value } else { 'yok' }; $b = if ($new.Contains($k)) { $new[$k].Value } else { 'yok' }
        if ($a -ne $b) { $v = if ($old.Contains($k)) { $old[$k] } else { $new[$k] }; [pscustomobject]@{ Menu = $v.Menu; Name = $v.Name; Before = $a; After = $b } }
    }
}
function Get-Changes { if ($State.Before -and $State.After) { Compare-Half $State.Before $State.After } }
function Show-Changes($Changes) {
    foreach ($c in $Changes | Select-Object -First 40) { Write-Log ('  ' + $c.Menu + ' > ' + $c.Name + ': ' + $c.Before + ' → ' + $c.After) }
    if ($Changes.Count -gt 40) { Write-Log ('  ve ' + ($Changes.Count - 40) + ' ayar daha, tamamı raporda') }
}

# The recordings are started from the CS2 console. The setting is per account: enough when one account has it on.
function Assert-Console {
    $steam = ('' + (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath).Replace('/', '\')
    $files = @(Get-ChildItem (Join-Path $steam 'userdata\*\730\local\cfg\cs2_*_convars*.vcfg') -ErrorAction SilentlyContinue)
    if ($files.Count -and -not ($files | Select-String -Pattern '"con_enable"\s+"(true|1)"' -Quiet)) { throw 'CS2 geliştirici konsolu kapalı. CS2 Ayarlar > Oyun bölümünden aç, sonra CS2''yi kapat' }
}

# --- The run
function New-ChangeRun {
    Use-ChangeOptions
    $half = Format-Duration ($SessionsPerHalf * $MinutesPerSession)
    Write-Host ''
    Write-Host "Şu anki durum ölçülür (yaklaşık $half). Sonra ayarı sen değiştirirsin. Ardından aynı ölçüm yinelenir (yaklaşık $half)."
    Write-Host 'CS2 kendiliğinden açılıp kapanır. Ölçüm sürerken fareye ve klavyeye dokunma.' -ForegroundColor Yellow
    if ((Read-Answer 'Başlamak için E yaz') -ne 'E') { Write-Host 'Vazgeçildi'; return }
    Assert-NoFaceit; Assert-Console
    Install-CapFrameX
    foreach ($d in $Work, (Join-Path $Work 'kayit'), (Join-Path $Work 'dpc')) { $null = New-Item -ItemType Directory -Force $d }
    Close-Program cs2
    Write-Log 'Bilgisayarın durumu okunuyor'
    $script:State = [pscustomobject]@{
        Id = (Get-Date -Format 'MMdd-HHmm'); Date = (Get-Date -Format 'dd.MM.yyyy HH:mm'); Groups = @('DEGISTIR'); Original = $null; Pc = $null; Before = $null; After = $null; Sessions = $SessionsPerHalf
        Queue = (New-List (@(New-Half $Before) + (New-Step '!') + @(New-Half $After))); Results = (New-List @()); Skipped = (New-List @())
        Reference = ''; Failures = 0; Boot = (Get-BootTime); BootSet = ''; Next = ''; Restarting = $false
    }
    $State.Before = Read-Half; $State.Pc = $State.Before.Pc
    Save-State
    Remove-Item -LiteralPath $DoneFile -Force -ErrorAction SilentlyContinue
    Register-Continue
    Start-Run
}
# Between the halves. The window may be closed and the PC restarted: the task opens this question again after sign-in.
function Wait-Change {
    if ($Window -and -not $Answer) { return }
    Write-Host ''
    Write-Host 'Şu anki durum ölçüldü. Şimdi ayarı değiştir.' -ForegroundColor Green
    Write-Host 'Yeniden başlatman gerekirse bu pencere oturum açılınca kendiliğinden gelir.'
    $a = Read-Answer 'E: ayar değişti, yeniden ölç   B: ölçmeden bitir   Enter: daha sonra'
    if ($a -eq 'B') { $State.Queue.Clear(); Complete-Run; return }
    if ($a -ne 'E') { Write-Host 'Test bekliyor. Ayarı değiştirince aynı komutu yeniden çalıştır' -ForegroundColor Yellow; return }
    Assert-NoFaceit; Assert-Console
    Wait-Boot
    Install-CapFrameX
    Open-Gpu
    Close-Program cs2
    Write-Log 'Bilgisayarın durumu okunuyor'
    $now = Read-Half
    $changes = @(Compare-Half $State.Before $now)
    if ($changes.Count) { Write-Log 'Değişen ayarlar:' Cyan; Show-Changes $changes }
    elseif ((Read-Answer 'Okunabilen ayarlarda değişiklik bulunamadı. Yine de ölçmek için E yaz') -ne 'E') { $script:NoChange = $true; Write-Host 'Test bekliyor. Ayarı değiştirince aynı komutu yeniden çalıştır' -ForegroundColor Yellow; return }
    $State.After = $now; $State.Reference = ''
    $State.Queue.RemoveAt(0)
    Save-State
    Start-Run
}
# After an interruption: recordings from before and after a changed setting must not be averaged, so that half starts again.
function Repair-Half {
    $first = [bool]@($State.Queue | Where-Object { $_.Key -eq '!' }).Count
    $name, $option = if ($first) { 'Before', $Before } else { 'After', $After }
    $now = Read-Half
    $changes = @(Compare-Half $State.$name $now)
    if (-not $changes.Count) { return }
    Write-Log ('Yarım kalan ölçümden sonra ayar değişmiş, "' + $option.Key + '" ölçümü baştan başlıyor:') Yellow
    Show-Changes $changes
    foreach ($r in @($State.Results | Where-Object { $_.Key -eq $option.Key })) { $State.Results.Remove($r) }
    $State.$name = $now; $script:Changed = -1; if ($first) { $State.Pc = $now.Pc }
    $State.Reference = ''
    $State.Queue = New-List (@(New-Half $option) + @(if ($first) { New-Step '!'; New-Half $After }))
    Save-State
}

# --- The result
function Get-Comparison($Rows) {
    $x = $Rows | Where-Object { $_.Key -eq $Before.Key }; $y = $Rows | Where-Object { $_.Key -eq $After.Key }
    if (-not $x -or -not $y) { return }
    $lines = @(
        @('PC gecikmesi (ms)', 'Latency', '0.000'), @('PC gecikmesi p99 (ms)', 'LatencyP99', '0.00'), @('Kareden kareye fark (ms)', 'Step', '0.000'), @('Kareden kareye fark p99 (ms)', 'StepP99', '0.00')
        @('4 ms üstü kare', 'Over4', '0.0'), @('En uzun kare (ms)', 'Longest', '0.0'), @('Ortalama FPS', 'Fps', '0'), @('%1 low FPS', 'Low1', '0'), @('%0,1 low FPS', 'Low01', '0')
    )
    foreach ($l in $lines) {
        $a = $x.($l[1]); $b = $y.($l[1])
        $diff = if ($a) { (100 * ($b / $a - 1)).ToString('+\%0.0;-\%0.0;\%0.0', $Turkish) } else { '–' }
        [pscustomobject]@{ Name = $l[0]; Before = (Format-Number $a $l[2]); After = (Format-Number $b $l[2]); Diff = $diff }
    }
}
function Get-Limits($Rows) { $y = $Rows | Where-Object { $_.Key -eq $After.Key }; if ($y) { 'Sayılan en küçük fark: PC gecikmesinde %' + (Format-Number $y.LatencyLimit '0.0') + ', kareden kareye farkta %' + (Format-Number $y.StepLimit '0.0') } }
function Get-Verdict($Rows) { ($Rows | Where-Object { $_.Key -eq $After.Key }).Verdict }
function Show-Comparison($Rows) {
    $lines = @(Get-Comparison $Rows)
    if (-not $lines.Count) { Write-Log 'Yalnızca önceki durum ölçüldü' Yellow; return }
    Write-Log (''.PadRight(30) + 'Önce'.PadLeft(10) + 'Sonra'.PadLeft(10) + 'Fark'.PadLeft(10)) Cyan
    foreach ($l in $lines) { Write-Log ($l.Name.PadRight(30) + $l.Before.PadLeft(10) + $l.After.PadLeft(10) + $l.Diff.PadLeft(10)) }
    Write-Log ('Sonuç: ' + (Get-Verdict $Rows) + '. ' + (Get-Limits $Rows)) Green
}

# --- The window (Window.ps1) reads this file. Phases: bos, hazirlik, olcum, bekle, yarim, bitti
$Phase = 'bos'; $Line = ''; $Problem = ''; $NoChange = $false; $Changed = -1; $Zip = ''; $Rows = @()
function Get-Phase { if (-not $State -or -not (Test-Path -LiteralPath $StateFile)) { 'bos' } elseif (Test-Waiting) { 'bekle' } else { 'yarim' } }
function Get-HalfText($Option) {
    $r = @($State.Results | Where-Object { $_.Key -eq $Option.Key } | ForEach-Object { $_.Recordings })
    if ($r.Count) { (Format-Number (Get-Average @($r | ForEach-Object { $_.Latency }))) + ' ms, ' + (Format-Number (Get-Average @($r | ForEach-Object { $_.Fps })) '0') + ' FPS' } else { '' }
}
function Write-Screen($Next) {
    if ($Next) { $script:Phase = $Next }
    $s = [ordered]@{ phase = $Phase; id = $PID; line = $Line; problem = $Problem; noChange = $NoChange; sessions = $SessionsPerHalf; before = 0; after = 0; beforeText = ''; afterText = ''; changed = 0; minutes = 0; verdict = ''; limits = ''; rows = @(); zip = $Zip }
    if (Test-ChangeRun) {
        $s.sessions = $State.Sessions
        $s.before = @($State.Results | Where-Object { $_.Key -eq $Before.Key }).Count; $s.after = @($State.Results | Where-Object { $_.Key -eq $After.Key }).Count
        $s.beforeText = Get-HalfText $Before; $s.afterText = Get-HalfText $After
        if ($State.After -and $Changed -lt 0) { $script:Changed = @(Get-Changes).Count }
        $s.changed = [math]::Max(0, $Changed)
        foreach ($q in $State.Queue) { if ($q.Key -eq '!') { break }; $s.minutes += $MinutesPerSession }
    }
    if ($Phase -eq 'bitti') { $s.verdict = '' + (Get-Verdict $Rows); $s.limits = '' + (Get-Limits $Rows); $s.rows = @(Get-Comparison $Rows) }
    $file = Join-Path $Root 'pencere.json'
    # Windows PowerShell 5.1 writes some arrays as { value, Count } while this type data is loaded
    Remove-TypeData System.Array -ErrorAction SilentlyContinue
    # the window may be reading the file: that must not stop a measurement
    foreach ($i in 1..10) {
        try { [IO.File]::WriteAllText("$file.yeni", ($s | ConvertTo-Json -Depth 4 -Compress)); Move-Item -LiteralPath "$file.yeni" $file -Force; break } catch { Start-Sleep -Milliseconds 50 }
    }
}
