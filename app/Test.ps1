# CS2 Latency Test: menu, run, restarts, restore. Windows PowerShell 5.1. Started by cs2bench.ps1, as administrator.
# -Window: started by Window.ps1. The answers come with -Answer, one letter per question; the state goes to pencere.json. -Status starts no measurement.
param([string]$Test = '', [switch]$Continue, [switch]$Window, [switch]$Status, [string]$Answer = '', [int]$Sessions = 0)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# The program is in app\, the running test in calisma\, both in a folder that only administrators can write.
$Root = Split-Path $PSScriptRoot
$Work = Join-Path $Root 'calisma'
$StateFile = Join-Path $Work 'durum.xml'
$TaskName = Split-Path $Root -Leaf
$CleanFile = Join-Path $PSScriptRoot 'Clean.ps1'
$DoneFile = Join-Path $Root 'bitti.json'
if ($Root -ne (Join-Path $env:ProgramFiles 'cs2bench')) { Write-Host 'Testi cs2bench.ps1 ile başlat' -ForegroundColor Yellow; return }
$MinutesPerSession = 10
$MinutesPerRestart = 7
$ControlEvery = 5
$Turkish = [Globalization.CultureInfo]::GetCultureInfo('tr-TR')
$HasNvidia = $false
$State = $null
$Restarting = $false

function Format-Number($Value, $Format = '0.00') { ([double]$Value).ToString($Format, $Turkish) }
function Format-Duration($Minutes) {
    $h = [math]::Floor($Minutes / 60); $m = [math]::Round($Minutes % 60)
    if (-not $h) { "$m dakika" } elseif ($m) { "$h saat $m dakika" } else { "$h saat" }
}
function Write-Log($Text, $Color = 'Gray') {
    Write-Host $Text -ForegroundColor $Color
    if (Test-Path -LiteralPath $Work) { [IO.File]::AppendAllText((Join-Path $Work 'gunluk.txt'), (Get-Date -Format 'dd.MM HH:mm:ss ') + $Text + "`r`n") }
    if ($Window) { $script:Line = $Text.Trim(); if ($Color -eq 'Red') { $script:Problem = $Line -replace '^(DURDU|HATA|UYARI): ', '' -replace '\. Kapat, sonra komutu yeniden çalıştır$', ', kapat' }; Write-Screen }
}
function Read-Answer($Question) {
    if (-not $Window) { return Read-Host $Question }
    if (-not $Answer) { return '' }
    $Answer.Substring(0, 1); $script:Answer = $Answer.Substring(1)
}

. (Join-Path $PSScriptRoot 'Measure.ps1')
. (Join-Path $PSScriptRoot 'Settings.ps1')
. (Join-Path $PSScriptRoot 'Check.ps1')
. (Join-Path $PSScriptRoot 'Report.ps1')
. (Join-Path $PSScriptRoot 'Change.ps1')
if (-not ('Cs2Test.Keys' -as [type])) { Add-Type -TypeDefinition ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'Native.cs'))) -IgnoreWarnings }

$GroupNames = [ordered]@{ NVIDIA = 'NVIDIA ayarları'; WINDOWS = 'Windows ayarları'; CS2 = 'CS2 ayarları'; OC = 'Ekran kartı hız aşırtma' }
$Control = New-Option 'KONTROL' 'Kontrol (mevcut ayarlar)'

function New-List($Items) { $l = New-Object System.Collections.ArrayList; foreach ($i in $Items) { $null = $l.Add($i) }; , $l }

# --- State: saved after every step, so that a test survives a restart, a crash and a closed window.
function Save-State {
    $State | Export-Clixml "$StateFile.yeni" -Depth 6
    if (Test-Path -LiteralPath $StateFile) { [IO.File]::Replace("$StateFile.yeni", $StateFile, "$StateFile.eski") } else { Move-Item -LiteralPath "$StateFile.yeni" $StateFile }
}
function Read-State {
    foreach ($f in $StateFile, "$StateFile.eski") {
        if (-not (Test-Path -LiteralPath $f)) { continue }
        try { $x = Import-Clixml $f } catch { continue }
        foreach ($n in 'Queue', 'Results', 'Skipped') { $x.$n = New-List $x.$n }
        return $x
    }
}
function Get-BootTime { (Get-CimInstance Win32_OperatingSystem).LastBootUpTime }
function Wait-Boot {
    $wait = [int](300 - ((Get-Date) - (Get-BootTime)).TotalSeconds)
    if ($wait -gt 0) { Write-Log "Windows açılışının bitmesi için $wait saniye bekleniyor"; Start-Sleep -Seconds $wait }
}

# --- The task that continues after a restart. It runs as this user and exists only while a test is unfinished.
function Register-Continue {
    $user = [Security.Principal.WindowsIdentity]::GetCurrent().Name
    $action = New-ScheduledTaskAction -Execute (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') -Argument ('-NoProfile ' + $(if ($Window) { '-STA -WindowStyle Hidden ' }) + '-ExecutionPolicy Bypass -File "' + (Join-Path $PSScriptRoot $(if ($Window) { 'Window.ps1' } else { 'Test.ps1' })) + '" -Continue')
    $trigger = New-ScheduledTaskTrigger -AtLogOn -User $user
    $trigger.Delay = 'PT30S'
    $principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Highest
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -Priority 5
    $null = Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force
}
function Unregister-Continue { if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) { Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false } }

# --- Order of the test: a control block first, after every 5 options and at the end; options that need a restart come last.
function New-Step($Key, $Round = 1) { [pscustomobject]@{ Key = $Key; Round = $Round; Tries = 0 } }
function New-Queue($Options) {
    $q = @(New-Step $Control.Key)
    $live = @($Options | Where-Object { -not $_.Restart }); $restart = @($Options | Where-Object { $_.Restart })
    for ($i = 0; $i -lt $live.Count; $i++) {
        $q += New-Step $live[$i].Key
        if (($i + 1) % $ControlEvery -eq 0 -or $i + 1 -eq $live.Count) { $q += New-Step $Control.Key }
    }
    # "?" measures the options that came out better than the control once more
    if ($live.Count) { $q += New-Step '?' }
    if ($restart.Count) { foreach ($o in $restart) { $q += New-Step $o.Key }; $q += New-Step '?'; $q += New-Step $Control.Key }
    $q
}
function Get-Minutes($Options) {
    $restarts = @($Options | Where-Object { $_.Restart }).Count
    $sessions = @(New-Queue $Options | Where-Object { $_.Key -ne '?' }).Count
    $sessions * $MinutesPerSession + $(if ($restarts) { ($restarts + 1) * $MinutesPerRestart } else { 0 })
}
function Get-Remaining {
    $keys = @($State.Queue | Where-Object { '?', '!' -notcontains $_.Key } | ForEach-Object { $_.Key })
    $restarts = @($Options | Where-Object { $_.Restart -and $keys -contains $_.Key }).Count
    $keys.Count * $MinutesPerSession + $(if ($restarts) { ($restarts + 1) * $MinutesPerRestart } else { 0 })
}

# Writes the values that need a restart ("" = the original ones) and restarts the PC. The task continues the test.
function Restart-For($Key) {
    Restore-Settings -All
    foreach ($o in $Options) { if ($Key -and $o.Key -eq $Key) { foreach ($c in $o.Changes) { Set-RegOption $c } } }
    $State.Next = $Key; $State.Restarting = $true; $State.Boot = Get-BootTime
    Save-State
    Register-Continue
    Write-Log ('YENİDEN BAŞLATILIYOR: ' + $(if ($Key) { $Key } else { 'ilk değerler' }) + '. Oturum açıldıktan birkaç dakika sonra test kendiliğinden devam eder') Yellow
    $script:Restarting = $true
    shutdown.exe /r /t 15 | Out-Null
    if ($LASTEXITCODE -ne 0) { $script:Restarting = $false; throw "bilgisayar yeniden başlatılamadı (shutdown $LASTEXITCODE)" }
}

function Invoke-Step($Item, $Option) {
    Assert-NoFaceit
    $Item.Tries++; $State.Boot = Get-BootTime
    Save-State
    $number = $State.Results.Count + 1
    $title = $Option.Key + $(if ($Item.Round -gt 1) { ' (doğrulama)' })
    Write-Log ("$number. $title  " + '(kalan yaklaşık ' + (Format-Duration (Get-Remaining)) + ')') Cyan
    if ($Window) { Write-Screen 'olcum' }
    try {
        if ($Item.Tries -gt 2) { throw 'bilgisayar ya da pencere bu ölçümde iki kez kapandı' }
        Restore-Settings
        Set-Option $Option
        $file = $number.ToString('000') + '-' + ($Option.Key -replace '[^0-9A-Za-zçğıöşüÇĞİÖŞÜ]+', '-').Trim('-')
        $r = Invoke-Session $Option $file
        foreach ($c in $Option.Changes) { if (-not (Test-Change $c)) { throw 'ayar ölçüm sırasında değişti' } }
        $null = $State.Results.Add([pscustomobject]@{ Key = $Option.Key; Group = $Option.Group; Round = $Item.Round; File = $file; Time = (Get-Date -Format 'dd.MM HH:mm'); Recordings = $r.Recordings; Trace = $r.Trace })
        if (-not $State.Reference) { $State.Reference = $r.Recordings[0].Series }
        $State.Queue.RemoveAt(0); $State.Failures = 0; $script:Problem = ''
    } catch {
        Write-Log ('  HATA: ' + (Get-Message $_)) Red
        Close-Program cs2
        if ($Item.Tries -ge 2) {
            if ($Option.Key -eq $Control.Key -or (Test-ChangeRun)) { throw ('mevcut ayarlarla ölçüm iki denemede olmadı: ' + (Get-Message $_)) }
            $null = $State.Skipped.Add([pscustomobject]@{ Key = $Option.Key; Group = $Option.Group; Reason = (Get-Message $_) })
            $State.Queue.RemoveAt(0); $State.Failures++
            if ($State.Failures -ge 3) { $State.Failures = 0; Save-State; throw 'art arda 3 seçenek ölçülemedi' }
        }
    }
    Save-State
}
# Returns $true when everything is measured, $false when the PC restarts first or the user has to change a setting.
function Invoke-Queue {
    while ($State.Queue.Count) {
        $item = $State.Queue[0]
        if ($item.Key -eq '!') { return $false }
        if ($item.Key -eq '?') {
            $State.Queue.RemoveAt(0)
            $again = @(Get-Rows | Where-Object { $_.Verdict -eq 'daha iyi' -and $_.Sessions -eq 1 } | ForEach-Object { $_.Key })
            $add = @(foreach ($o in $Options) { if ($again -contains $o.Key -and $o.Restart -eq [bool]$State.BootSet) { New-Step $o.Key 2 } })
            if ($add.Count) {
                Write-Log ('Kontrolden iyi çıkanlar bir kez daha ölçülecek: ' + (@($add | ForEach-Object { $_.Key }) -join ', ')) Green
                if (-not $State.BootSet) { $add += New-Step $Control.Key }
                $State.Queue.InsertRange(0, $add)
            }
            Save-State
            continue
        }
        $option = $Control
        foreach ($o in $Options) { if ($o.Key -eq $item.Key) { $option = $o } }
        $need = if ($option.Restart) { $option.Key } else { '' }
        if ($State.BootSet -ne $need) { Restart-For $need; return $false }
        Invoke-Step $item $option
    }
    $true
}

# Puts the PC back into the state before the test: settings, CapFrameX, scheduled task.
function Restore-Pc { Restore-Settings -All; Restore-CapFrameX; if (-not (Test-Waiting)) { Unregister-Continue } }
function Show-RestartNote { if ($State.BootSet) { Write-Host 'Yeniden başlatma isteyen ayarlar geri yazıldı. Etkili olmaları için bilgisayarı yeniden başlat' -ForegroundColor Yellow } }

function Start-Run {
    [Cs2Test.Keys]::StayAwake(); [Cs2Test.Keys]::NoQuickEdit()
    $done = $false
    try {
        Wait-Boot
        Set-CapFrameXConfig
        $done = Invoke-Queue
    } catch { Write-Log ('DURDU: ' + (Get-Message $_)) Red }
    finally {
        if (-not $Restarting) {
            try { Restore-Pc; if (-not (Test-ChangeRun)) { Write-Log 'Bütün ayarlar ilk değerinde' Green } } catch { Write-Log ('UYARI: ' + (Get-Message $_) + '. Komutu yeniden çalıştırınca yeniden denenir') Red }
            Save-State
        }
    }
    if ($Restarting) { return }
    if (Test-Waiting) { Wait-Change; return }
    if ($done) { Complete-Run } else { Write-Host 'Kaldığı yerden devam etmek için aynı komutu yeniden çalıştır' -ForegroundColor Yellow; Show-RestartNote }
}
# Writes the report and removes the working folder.
function Complete-Run {
    Restore-Pc
    if (@($State.Results | Where-Object { $_.Key -eq $Control.Key }).Count) {
        $rows = @(Get-Rows)
        if (Test-ChangeRun) { Show-Comparison $rows }
        else {
            $better = @($rows | Where-Object { $_.Verdict -eq 'daha iyi' -and $_.Sessions -gt 1 } | ForEach-Object { $_.Key })
            if ($State.Skipped.Count) { Write-Log ('Ölçülemeyen: ' + (@($State.Skipped | ForEach-Object { $_.Key }) -join ', ')) Yellow }
            Write-Log $(if ($better.Count) { 'Mevcut ayarlardan iki ölçümde de iyi çıkan: ' + ($better -join ', ') } else { 'Mevcut ayarlardan iki ölçümde de iyi çıkan seçenek yok' }) Green
        }
        $zip = Write-Report $rows
        Write-Host 'BİTTİ. Sonuç masaüstünde:' -ForegroundColor Green
        Write-Host $zip -ForegroundColor Yellow
        # with Clean.ps1 the result comes back after a restart, until the window is closed and has cleaned up
        $script:Zip = $zip
        if ($Window) {
            $script:Rows = $rows; Write-Screen 'bitti'
            if (Test-Path -LiteralPath $CleanFile) { Copy-Item -LiteralPath (Join-Path $Root 'pencere.json') $DoneFile -Force; Register-Continue }
        }
    } else { Write-Host 'Ölçüm yok, rapor yazılmadı' -ForegroundColor Yellow }
    Remove-Item -LiteralPath $Work -Recurse -Force
    Show-RestartNote
}

function New-Run($Groups, $Original) {
    $script:Options = @(Get-Options $Original | Where-Object { $Groups -contains $_.Group })
    if (-not $Options.Count) { Write-Host 'Bu grupta denenecek seçenek yok' -ForegroundColor Yellow; return }
    $restarts = @($Options | Where-Object { $_.Restart }).Count
    Write-Host ''
    foreach ($g in $GroupNames.Keys) {
        $names = @($Options | Where-Object { $_.Group -eq $g } | ForEach-Object { $_.Key })
        if ($names.Count) { Write-Host ($GroupNames[$g] + ', sırayla: ') -ForegroundColor Cyan -NoNewline; Write-Host ($names -join ', ') }
    }
    Write-Host ('Her seçenek denendikten sonra ayar ilk değerine döner. Süre yaklaşık ' + (Format-Duration (Get-Minutes $Options)) + $(if ($restarts) { ', bilgisayar ' + ($restarts + 1) + ' kez kendiliğinden yeniden başlar' }) + '.')
    Write-Host 'CS2 kendiliğinden açılıp kapanır. Test bitene kadar fareye ve klavyeye dokunma.' -ForegroundColor Yellow
    if ((Read-Host 'Başlamak için E yaz') -ne 'E') { Write-Host 'Vazgeçildi, hiçbir ayar değişmedi'; return }
    Assert-NoFaceit; Assert-Console
    Install-CapFrameX
    foreach ($d in $Work, (Join-Path $Work 'kayit'), (Join-Path $Work 'dpc')) { $null = New-Item -ItemType Directory -Force $d }
    Close-Program cs2
    Write-Log 'Bilgisayarın durumu okunuyor'
    $now = Read-Settings
    $script:State = [pscustomobject]@{
        Id = (Get-Date -Format 'MMdd-HHmm'); Date = (Get-Date -Format 'dd.MM.yyyy HH:mm'); Groups = @($Groups); Original = $now; Pc = (Get-PcState $now)
        Queue = $null; Results = (New-List @()); Skipped = (New-List @())
        Reference = ''; Failures = 0; Boot = (Get-BootTime); BootSet = ''; Next = ''; Restarting = $false
    }
    $script:Options = @(Get-Options $State.Original | Where-Object { $Groups -contains $_.Group })
    $State.Queue = New-List (New-Queue $Options)
    Backup-Settings
    Save-State
    Register-Continue
    Start-Run
}
function Resume-Run {
    if (Test-Waiting) { Use-ChangeOptions; Wait-Change; return }
    if (Test-ChangeRun) { Use-ChangeOptions } else { $script:Options = @(Get-Options $State.Original | Where-Object { @($State.Groups) -contains $_.Group }) }
    $restarted = [math]::Abs(((Get-BootTime) - $State.Boot).TotalSeconds) -gt 60
    if ($restarted -and $State.Restarting) { $State.BootSet = $State.Next; $State.Restarting = $false; $State.Boot = Get-BootTime; Save-State; if ($Continue) { Start-Run; return } }
    # after an unplanned restart it is not known which values Windows started with: the next measurement restarts the PC first
    if ($restarted -and $State.BootSet) { $State.BootSet = 'bilinmiyor' }
    $State.Restarting = $false; $State.Boot = Get-BootTime
    Restore-Pc
    Save-State
    $text = 'Yarım kalan test var: ' + $State.Date + ', ' + $State.Results.Count + ' ölçüm bitti, kalan yaklaşık ' + (Format-Duration (Get-Remaining)) + '.' + $(if (-not (Test-ChangeRun)) { ' Bütün ayarlar ilk değerinde.' })
    if ($Continue) { Write-Host ('Test bitmeden pencere kapandı ya da bilgisayar yeniden başladı. ' + $text + ' Devam etmek için komutu yeniden çalıştır') -ForegroundColor Yellow; Show-RestartNote; return }
    Write-Host $text -ForegroundColor Yellow
    $a = Read-Answer 'D: devam et   B: bitir ve biten ölçümlerin raporunu yaz'
    if ($a -eq 'D') {
        if ($State.Queue.Count -and ($State.Queue[0].Key -eq $Control.Key -or (Test-ChangeRun))) { $State.Queue[0].Tries = 0 }
        if (Test-ChangeRun) { Repair-Half }
        Register-Continue
        Start-Run
    } elseif ($a -eq 'B') { Complete-Run }
}

function Open-Gpu { try { [Cs2Test.Gpu]::Open(); $script:HasNvidia = $true } catch { Write-Host ('NVIDIA ekran kartı yok ya da okunamadı: ' + (Get-Message $_)) -ForegroundColor Yellow } }

function Show-Menu {
    $original = Read-Settings
    $all = @(Get-Options $original)
    $choices = @('') + @($GroupNames.Keys) + @('KONTROL', 'DEGISTIR')
    $pick = @($Test.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if (-not $pick.Count) {
        Write-Host ''
        Write-Host 'CS2 Latency Test by cullewie' -ForegroundColor Green
        Write-Host ('  1  ' + 'Hepsi'.PadRight(28) + $all.Count + ' seçenek, yaklaşık ' + (Format-Duration (Get-Minutes $all)))
        $n = 1
        foreach ($g in $GroupNames.Keys) {
            $n++; $own = @($all | Where-Object { $_.Group -eq $g })
            Write-Host ("  $n  " + $GroupNames[$g].PadRight(28) + $(if ($own.Count) { '' + $own.Count + ' seçenek, yaklaşık ' + (Format-Duration (Get-Minutes $own)) } else { 'denenecek seçenek yok' }))
        }
        Write-Host ('  6  ' + 'Yalnızca bilgisayarı oku'.PadRight(28) + 'hiçbir ayar değişmez, 1 dakika')
        Write-Host ('  7  ' + 'Ayar değiştir'.PadRight(28) + 'ölçer, sen ayarı değiştirirsin, yeniden ölçer ve karşılaştırır, yaklaşık ' + (Format-Duration (2 * $SessionsPerHalf * $MinutesPerSession)))
        $pick = @((Read-Host 'Numara (birden fazlası için virgülle ayır)').Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    }
    $groups = @()
    foreach ($p in $pick) {
        if ($p -match '^[1-7]$') { $p = if ($p -eq '1') { 'HEPSI' } else { $choices[[int]$p - 1] } }
        if ($p -eq 'KONTROL') { Show-Check $original $all; return }
        if ($p -eq 'DEGISTIR') { New-ChangeRun; return }
        if ($p -eq 'HEPSI') { $groups = @($GroupNames.Keys) } elseif ($GroupNames.Contains($p)) { $groups += $p } else { Write-Host "Bilinmeyen seçim: $p" -ForegroundColor Yellow; return }
    }
    if ($groups.Count) { New-Run $groups $original }
}

# one test at a time
$mutex = New-Object System.Threading.Mutex($false, 'Global\cs2bench')
$free = $false
try { $free = $mutex.WaitOne(0) } catch { $free = $true }
if (-not $free) { Write-Host 'Test başka bir pencerede çalışıyor' -ForegroundColor Yellow; return }
$State = Read-State
if ($Status) {
    if (-not $State -and (Test-Path -LiteralPath $DoneFile)) { Copy-Item -LiteralPath $DoneFile (Join-Path $Root 'pencere.json') -Force; return }
    if (-not $State) { Unregister-Continue }
    # an interrupted test: Resume-Run below puts CapFrameX back and, without an answer, measures nothing
    if ((Get-Phase) -ne 'yarim') { Write-Screen (Get-Phase); return }
}
if ($Window -and -not $State -and -not $Test) { Write-Screen 'bos'; return }
if ($Window) { Write-Screen 'hazirlik' }
if ($Continue -and -not $State) { Unregister-Continue; return }
if ($Continue -and -not (Test-Waiting)) { Wait-Boot }
try {
    if (-not (Test-Waiting)) { Open-Gpu }
    if ($State) { Resume-Run } else { if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force }; Show-Menu }
} catch { Write-Log ('DURDU: ' + (Get-Message $_)) Red }
if ($Window) { if ($Phase -ne 'bitti') { Write-Screen (Get-Phase) }; return }
# no test left to continue: only the zip on the desktop stays
if (-not $Restarting -and -not (Test-Path -LiteralPath $StateFile)) {
    if ($Zip) {
        $old = @(Get-ChildItem ([Environment]::GetFolderPath('MyDocuments') + '\CapFrameX\Captures') -Filter *.json -Recurse -File -ErrorAction SilentlyContinue).Count
        $keep = $old -and (Read-Host "CapFrameX ve test dosyaları siliniyor. $old eski CapFrameX kaydı da silinsin mi? Silmek için E yaz") -ne 'E'
        & $CleanFile -KeepRecordings:$keep
        foreach ($f in [IO.File]::ReadAllText((Join-Path $Root 'temizlik.json')) | ConvertFrom-Json | ForEach-Object { $_ }) { Write-Host "Silinemedi: $f" -ForegroundColor Red }
    }
    Start-Process (Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe') -ArgumentList "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$CleanFile`" -Own" -WindowStyle Hidden
}
if ($Continue -and -not $Restarting) { $null = Read-Host 'Pencereyi kapatmak için Enter' }
