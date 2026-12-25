# What is tested: the values before the test, the list of options, applying one option, putting everything back.

$PlanCpu = '54533251-82be-4824-96c1-47b60b740d00'
$PlanInterrupt = '48672f38-7a9a-4bb2-8bf8-3d85be19de4e'
$PlanSteering = '2bfc24f9-5ea2-4801-8213-3dbae01aa39d'
$PlanBoost = 'be337238-0d82-4146-a960-4f3749d470c7'
$PlanAutonomous = '8baa4a8a-14c6-4451-8e8b-14bdbd197537'
$PlanIdleOff = '5d76a2ca-e8c0-402f-a133-2158492d58ad'
# the copy of the active power plan that options are written to; the plan itself is never edited
$TestPlan = 'c5270000-7e57-4e57-8e57-c52700000001'

$LayerFso = 'DISABLEDXMAXIMIZEDWINDOWEDMODE'
$TimerServices = 'STR', 'Set Timer Resolution Service'
$BackgroundServices = 'SysMain', 'DiagTrack', 'PcaSvc', 'TrkWks', 'WSearch', 'DPS', 'WdiSystemHost', 'SSDPSRV', 'lfsvc'

# NVIDIA profile settings: every value listed is tested unless it is the current one. "x" = not set, Default = what "x" means.
# Shader cache, V-Sync, G-Sync, low latency mode, the frame rate limit and the quality values of texture filtering are left out on purpose.
$NvSettings = @(
    @{ Ids = '282245910,270426537'; Name = 'Anizotropik filtre'; Default = 'x,x'; Values = [ordered]@{ 'x,x' = 'oyun belirler'; '1,0' = 'Off [Point]'; '1,1' = 'Off [Linear]'; '1,2' = '2x'; '1,4' = '4x'; '1,8' = '8x'; '1,12' = '12x'; '1,16' = '16x' } }
    @{ Ids = '549528094'; Name = 'Threaded optimization'; Default = '0'; Values = [ordered]@{ '0' = 'Auto'; '1' = 'On'; '2' = 'Off' } }
    @{ Ids = '8102046'; Name = 'Kare kuyruğu'; Default = '0'; Values = [ordered]@{ '0' = 'oyun belirler'; '1' = '1'; '2' = '2'; '3' = '3'; '4' = '4' } }
    @{ Ids = '983226'; Name = 'rBAR'; Values = [ordered]@{ '0' = 'kapalı'; '1' = 'açık' } }
    @{ Ids = '13510289'; Name = 'Doku filtreleme'; Values = [ordered]@{ '10' = 'Performans'; '20' = 'Yüksek performans' } }
    @{ Ids = '274197361'; Name = 'Güç modu'; Default = '5'; Values = [ordered]@{ '0' = 'Adaptif'; '1' = 'En yüksek performans'; '5' = 'Normal' } }
    @{ Ids = '3066610'; Name = 'Trilinear optimizasyonu'; Default = '0'; Values = [ordered]@{ '0' = 'On'; '1' = 'Off' } }
    @{ Ids = '8703344'; Name = 'Anizotropik filtre optimizasyonu'; Default = '0'; Values = [ordered]@{ '0' = 'Off'; '1' = 'On' } }
    @{ Ids = '15151633'; Name = 'Anizotropik örnek optimizasyonu'; Default = '0'; Values = [ordered]@{ '0' = 'Off'; '1' = 'On' } }
    @{ Ids = '1686376'; Name = 'Negatif LOD'; Default = '0'; Values = [ordered]@{ '0' = 'Allow'; '1' = 'Clamp' } }
    @{ Ids = '6524559'; Name = 'Sürücü LOD'; Default = '1'; Values = [ordered]@{ '0' = 'Off'; '1' = 'On' } }
    @{ Ids = '276757595,282555346'; Name = 'Kenar yumuşatma'; Default = '0,0'; Values = [ordered]@{ '0,0' = 'oyun belirler'; '1,0' = 'Off' } }
    @{ Ids = '276089202'; Name = 'FXAA'; Default = '0'; Values = [ordered]@{ '0' = 'Off'; '1' = 'On' } }
)
$NvIds = @($NvSettings | ForEach-Object { $_.Ids }) -join ','

# "else { $null }" in the functions that read a value: a function that returns nothing gives an object that is no longer empty in the saved state
function Get-RegValue($Path, $Name) { if (Test-Path -LiteralPath $Path) { (Get-Item -LiteralPath $Path).GetValue($Name) } else { $null } }
function Set-RegValue($Path, $Name, $Value, $Type) {
    if ($null -eq $Value) { if ($null -ne (Get-RegValue $Path $Name)) { Remove-ItemProperty -LiteralPath $Path -Name $Name } }
    else {
        if (-not (Test-Path -LiteralPath $Path)) { $null = New-Item -Path $Path -Force }
        $null = New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -PropertyType $Type -Force
    }
    if ((Get-RegValue $Path $Name) -ne $Value) { throw "$Name yazılamadı" }
}

function Get-ActivePlan { [regex]::Match((powercfg.exe /getactivescheme) -join ' ', '[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}').Value }
function Get-Plans {
    foreach ($line in powercfg.exe /list) {
        $m = [regex]::Match($line, '([0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12})\s+\((.*)\)')
        if ($m.Success) { [pscustomobject]@{ Guid = $m.Groups[1].Value; Name = $m.Groups[2].Value } }
    }
}
# the plugged-in value of the active plan; the last two hexadecimal lines are plugged in and battery
function Get-PlanValue($Sub, $Setting) {
    $h = @(powercfg.exe /qh SCHEME_CURRENT $Sub $Setting | Where-Object { $_ -match '0x[0-9a-fA-F]{8}' })
    if ($h.Count -ge 2) { [Convert]::ToInt32([regex]::Match($h[$h.Count - 2], '0x([0-9a-fA-F]{8})').Groups[1].Value, 16) } else { $null }
}
function Set-ActivePlan($Guid) {
    if ((Get-ActivePlan) -ne $Guid) { powercfg.exe /setactive $Guid | Out-Null }
    if ((Get-ActivePlan) -ne $Guid) { throw 'güç planı değişmedi' }
}
function Remove-TestPlan { if (@(Get-Plans | Where-Object { $_.Guid -eq $TestPlan }).Count) { powercfg.exe /delete $TestPlan | Out-Null } }

function Get-NicProperty($Name) { Get-NetAdapterAdvancedProperty -Name $Name -ErrorAction SilentlyContinue | Where-Object { $_.RegistryKeyword -eq '*InterruptModeration' } | Select-Object -First 1 }
function Get-NicValue($Name) { '' + @((Get-NicProperty $Name).RegistryValue)[0] }
function Set-NicValue($Name, $Value) {
    if ((Get-NicValue $Name) -eq $Value) { return }
    Set-NetAdapterAdvancedProperty -Name $Name -RegistryKeyword '*InterruptModeration' -RegistryValue $Value
    foreach ($i in 1..60) { Start-Sleep -Seconds 1; if ((Get-NetAdapter -Name $Name).Status -eq 'Up') { break } }
    if ((Get-NetAdapter -Name $Name).Status -ne 'Up') { throw 'ağ kartı 60 saniyede açılmadı' }
    if ((Get-NicValue $Name) -ne $Value) { throw 'ağ kartı ayarı yazılamadı' }
    Start-Sleep -Seconds 25
}

function Set-GpuClocks($Core, $Memory, $Power) {
    if ([Cs2Test.Gpu]::Offset(0) -ne $Core) { [Cs2Test.Gpu]::SetOffset(0, $Core) }
    if ([Cs2Test.Gpu]::Offset(2) -ne $Memory) { [Cs2Test.Gpu]::SetOffset(2, $Memory) }
    if ([Cs2Test.Gpu]::PowerLimit() -ne $Power) { [Cs2Test.Gpu]::SetPowerLimit($Power) }
    if ([Cs2Test.Gpu]::Offset(0) -ne $Core -or [Cs2Test.Gpu]::Offset(2) -ne $Memory -or [Cs2Test.Gpu]::PowerLimit() -ne $Power) { throw 'ekran kartı saat ayarı yazılamadı' }
}

# cs2_video.txt: lines of the form "name" "value"
function Get-VideoValue($File, $Name) { foreach ($l in [IO.File]::ReadAllLines($File)) { $p = $l.Split('"'); if ($p.Count -ge 5 -and $p[1] -eq $Name) { return $p[3] } }; $null }
function Set-VideoValue($File, $Name, $Value) {
    $lines = [IO.File]::ReadAllLines($File)
    for ($i = 0; $i -lt $lines.Count; $i++) { $p = $lines[$i].Split('"'); if ($p.Count -ge 5 -and $p[1] -eq $Name) { $p[3] = $Value; $lines[$i] = $p -join '"' } }
    [IO.File]::WriteAllLines($File, $lines)
    if ((Get-VideoValue $File $Name) -ne $Value) { throw "$Name yazılamadı" }
}

function Get-RegistryItems($Exe) {
    $base = 'HKLM:\SYSTEM\CurrentControlSet\Control'
    $mmcss = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile'
    $l = @(
        @{ Id = 'PRIORITY'; Path = "$base\PriorityControl"; Name = 'Win32PrioritySeparation'; Type = 'DWord' }
        @{ Id = 'GAMEMODE'; Path = 'HKCU:\Software\Microsoft\GameBar'; Name = 'AutoGameModeEnabled'; Type = 'DWord' }
        @{ Id = 'LAYERS'; Path = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'; Name = $Exe; Type = 'String' }
        @{ Id = 'HAGS'; Path = "$base\GraphicsDrivers"; Name = 'HwSchMode'; Type = 'DWord'; Restart = $true }
        @{ Id = 'NTI'; Path = $mmcss; Name = 'NetworkThrottlingIndex'; Type = 'DWord'; Restart = $true }
        @{ Id = 'SR'; Path = $mmcss; Name = 'SystemResponsiveness'; Type = 'DWord'; Restart = $true }
    )
    foreach ($d in Get-PnpDevice -Class Display, Net, USB -PresentOnly -ErrorAction SilentlyContinue) {
        $k = 'HKLM:\SYSTEM\CurrentControlSet\Enum\' + $d.InstanceId + '\Device Parameters\Interrupt Management\Affinity Policy'
        if ((Get-RegValue $k 'DevicePriority') -eq 3) { $l += @{ Id = 'DEVICEPRIORITY'; Path = $k; Name = 'DevicePriority'; Type = 'DWord'; Restart = $true } }
    }
    foreach ($n in 0..9) {
        $k = "$base\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\" + $n.ToString('0000')
        if ((Get-RegValue $k 'DisableDynamicPstate') -eq 1) { $l += @{ Id = 'PSTATE'; Path = $k; Name = 'DisableDynamicPstate'; Type = 'DWord'; Restart = $true } }
    }
    foreach ($r in $l) { [pscustomobject]@{ Id = $r.Id; Path = $r.Path; Name = $r.Name; Type = $r.Type; Restart = [bool]$r.Restart; Value = (Get-RegValue $r.Path $r.Name) } }
}

# Reads everything the options change. Nothing is written except the backups in $Work.
function Read-Settings {
    $library = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\Steam App 730' -ErrorAction SilentlyContinue).InstallLocation
    $exe = if ($library) { Join-Path $library 'game\bin\win64\cs2.exe' }
    if (-not $exe -or -not (Test-Path -LiteralPath $exe)) { throw 'CS2 kurulu değil' }
    $steam = ('' + (Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath).Replace('/', '\')
    if (-not $steam) { throw 'Steam kurulu değil' }
    $video = Get-ChildItem (Join-Path $steam 'userdata') -Directory | ForEach-Object { Get-Item (Join-Path $_.FullName '730\local\cfg\cs2_video.txt') -ErrorAction SilentlyContinue } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $video) { throw 'cs2_video.txt bulunamadı, CS2 en az bir kez açılmış olmalı' }
    $o = [pscustomobject]@{
        Exe = $exe; Video = $video.FullName; Reflex = (Get-VideoValue $video.FullName 'setting.r_low_latency')
        Map = (Join-Path (Split-Path (Split-Path $library)) "workshop\content\730\$MapId")
        Reg = @(Get-RegistryItems $exe); Nv = ''; Gpu = $null; Nic = ''; NicValue = ''
        Plan = (Get-ActivePlan); Plans = @(Get-Plans | Where-Object { $_.Guid -ne $TestPlan })
        Steering = (Get-PlanValue $PlanInterrupt $PlanSteering); Boost = (Get-PlanValue $PlanCpu $PlanBoost); Autonomous = (Get-PlanValue $PlanCpu $PlanAutonomous); IdleOff = (Get-PlanValue $PlanCpu $PlanIdleOff)
        Timer = @(); Services = @(); Cores = @(Get-CimInstance Win32_Processor | Select-Object -First 1)[0].NumberOfCores
    }
    if ($o.Plan -eq $TestPlan -or -not $o.Plan) { throw 'etkin güç planı okunamadı' }
    if ($HasNvidia) {
        $o.Nv = [Cs2Test.NvProfile]::Read($NvIds)
        $o.Gpu = [pscustomobject]@{ Core = [Cs2Test.Gpu]::Offset(0); Memory = [Cs2Test.Gpu]::Offset(2); Power = [Cs2Test.Gpu]::PowerLimit(); DefaultPower = [Cs2Test.Gpu]::DefaultPowerLimit() }
    }
    $nic = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' -and (Get-NicProperty $_.Name) } | Select-Object -First 1
    if ($nic) { $o.Nic = $nic.Name; $o.NicValue = Get-NicValue $nic.Name }
    $running = @(Get-Service -Name ($TimerServices + $BackgroundServices) -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Running' } | ForEach-Object { $_.Name })
    $o.Timer = @($running | Where-Object { $TimerServices -contains $_ }); $o.Services = @($running | Where-Object { $BackgroundServices -contains $_ })
    $o
}
function Backup-Settings {
    Copy-Item -LiteralPath $State.Original.Video (Join-Path $Work 'cs2_video.txt') -Force
    if ($State.Original.Nv) {
        $f = Join-Path $Work 'nvidia.bin'
        [Cs2Test.NvProfile]::Backup($f)
        if ((Get-Item $f).Length -lt 10000) { throw 'NVIDIA profil yedeği alınamadı' }
    }
}

function New-Option($Group, $Name, $Changes, $Arguments = @(), $Priority = '', [switch]$Restart) {
    [pscustomobject]@{ Key = $Name; Group = $Group; Changes = @($Changes | Where-Object { $_ }); Arguments = @($Arguments); Priority = $Priority; Restart = [bool]$Restart }
}
# All options except the current values, in the order they are tested. Depends only on the values read before the test.
function Get-Options($o) {
    if ($o.Nv) {
        $ids = $NvIds.Split(','); $values = $o.Nv.Split(','); $now = @{}
        for ($i = 0; $i -lt $ids.Count; $i++) { $now[$ids[$i]] = $values[$i] }
        foreach ($s in $NvSettings) {
            $own = $s.Ids.Split(','); $current = @($own | ForEach-Object { $now[$_] }) -join ','
            foreach ($v in $s.Values.Keys) {
                if ($v -eq $current -or ($current.Contains('x') -and $v -eq $s.Default)) { continue }
                $q = $v.Split(',')
                New-Option 'NVIDIA' ($s.Name + ' ' + $s.Values[$v]) @{ T = 'nvidia'; V = (@(for ($i = 0; $i -lt $own.Count; $i++) { $own[$i] + '=' + $q[$i] }) -join ',') }
            }
        }
    }

    $reg = @{}; foreach ($r in $o.Reg) { $reg[$r.Id] = $r.Value }
    foreach ($v in 38, 42, 26, 24, 22, 40, 36) { if ($v -ne $reg['PRIORITY'] -and -not ($v -eq 38 -and $reg['PRIORITY'] -eq 2)) { New-Option 'WINDOWS' "Win32PrioritySeparation $v" @{ T = 'reg'; Id = 'PRIORITY'; V = $v } } }
    if ($reg['GAMEMODE'] -eq 0) { New-Option 'WINDOWS' 'Oyun Modu açık' @{ T = 'reg'; Id = 'GAMEMODE'; V = 1 } } else { New-Option 'WINDOWS' 'Oyun Modu kapalı' @{ T = 'reg'; Id = 'GAMEMODE'; V = 0 } }
    $layer = ('' + $reg['LAYERS']).Trim()
    if ($layer.Contains($LayerFso)) {
        $v = $layer.Replace($LayerFso, '').Replace('  ', ' ').Trim(); if ($v -eq '~' -or $v -eq '') { $v = $null }
        New-Option 'WINDOWS' 'Tam ekran iyileştirmeleri açık' @{ T = 'reg'; Id = 'LAYERS'; V = $v }
    } else {
        $v = if ($layer) { "$layer $LayerFso" } else { "~ $LayerFso" }
        New-Option 'WINDOWS' 'Tam ekran iyileştirmeleri kapalı' @{ T = 'reg'; Id = 'LAYERS'; V = $v }
    }
    New-Option 'WINDOWS' 'CS2 işlem önceliği Yüksek' -Priority 'High'
    if ($o.Nic) { if ($o.NicValue -eq '0') { New-Option 'WINDOWS' 'Ağ kartı kesme birleştirme açık' @{ T = 'nic'; V = '1' } } else { New-Option 'WINDOWS' 'Ağ kartı kesme birleştirme kapalı' @{ T = 'nic'; V = '0' } } }
    if ($null -ne $o.Steering) { if ($o.Steering -eq 0) { New-Option 'WINDOWS' 'Kesme yönlendirme kilitli' @{ T = 'plan'; Sub = $PlanInterrupt; Set = $PlanSteering; V = 4 } } else { New-Option 'WINDOWS' 'Kesme yönlendirme varsayılan' @{ T = 'plan'; Sub = $PlanInterrupt; Set = $PlanSteering; V = 0 } } }
    if ($null -ne $o.Boost) { foreach ($v in 2, 5) { if ($v -ne $o.Boost) { New-Option 'WINDOWS' "Boost modu $v" @{ T = 'plan'; Sub = $PlanCpu; Set = $PlanBoost; V = $v } } } }
    if ($null -ne $o.Autonomous) { if ($o.Autonomous -eq 0) { New-Option 'WINDOWS' 'İşlemci otonom modu açık' @{ T = 'plan'; Sub = $PlanCpu; Set = $PlanAutonomous; V = 1 } } else { New-Option 'WINDOWS' 'İşlemci otonom modu kapalı' @{ T = 'plan'; Sub = $PlanCpu; Set = $PlanAutonomous; V = 0 } } }
    if ($o.IdleOff -eq 0) { New-Option 'WINDOWS' 'İşlemci uykusu kapalı' @{ T = 'plan'; Sub = $PlanCpu; Set = $PlanIdleOff; V = 1 } }
    foreach ($p in $o.Plans) {
        if ($p.Guid -eq $o.Plan) { continue }
        $same = @($o.Plans | Where-Object { $_.Name -eq $p.Name }).Count -gt 1
        New-Option 'WINDOWS' ('Güç planı ' + $p.Name + $(if ($same) { ' ' + $p.Guid.Substring(0, 8) })) @{ T = 'scheme'; V = $p.Guid }
    }
    if (@($o.Timer).Count) { New-Option 'WINDOWS' 'Zamanlayıcı servisi kapalı' @{ T = 'stop'; V = @($o.Timer) } }
    if (@($o.Services).Count) { New-Option 'WINDOWS' 'Arka plan servisleri kapalı' @{ T = 'stop'; V = @($o.Services) } }
    if ($reg['HAGS'] -eq 1) { New-Option 'WINDOWS' 'HAGS açık' @{ T = 'reg'; Id = 'HAGS'; V = 2 } -Restart } else { New-Option 'WINDOWS' 'HAGS kapalı' @{ T = 'reg'; Id = 'HAGS'; V = 1 } -Restart }
    if ($reg['NTI'] -eq 10) { New-Option 'WINDOWS' 'NetworkThrottlingIndex kapalı' @{ T = 'reg'; Id = 'NTI'; V = -1 } -Restart } else { New-Option 'WINDOWS' 'NetworkThrottlingIndex 10' @{ T = 'reg'; Id = 'NTI'; V = 10 } -Restart }
    if ($reg['SR'] -eq 10) { New-Option 'WINDOWS' 'SystemResponsiveness 20' @{ T = 'reg'; Id = 'SR'; V = 20 } -Restart } else { New-Option 'WINDOWS' 'SystemResponsiveness 10' @{ T = 'reg'; Id = 'SR'; V = 10 } -Restart }
    if ($reg.ContainsKey('DEVICEPRIORITY')) { New-Option 'WINDOWS' 'DevicePriority varsayılan' @{ T = 'reg'; Id = 'DEVICEPRIORITY'; V = $null } -Restart }
    if ($reg.ContainsKey('PSTATE')) { New-Option 'WINDOWS' 'DisableDynamicPstate varsayılan' @{ T = 'reg'; Id = 'PSTATE'; V = $null } -Restart }

    $reflex = [ordered]@{ '0' = 'Reflex kapalı'; '1' = 'Reflex açık'; '2' = 'Reflex açık + Boost' }
    if ($null -ne $o.Reflex) { foreach ($v in $reflex.Keys) { if ($v -ne $o.Reflex) { New-Option 'CS2' $reflex[$v] @{ T = 'video'; N = 'setting.r_low_latency'; V = $v } } } }
    $threads = '' + ($o.Cores + 1)
    New-Option 'CS2' "-threads $threads -mainthreadpriority 2" -Arguments '-threads', $threads, '-mainthreadpriority', '2'
    New-Option 'CS2' '-nojoy grubu' -Arguments '-nojoy', '+violence_hblood', '0', '+engine_low_latency_sleep_after_client_tick', 'true'
    New-Option 'CS2' 'Vulkan' -Arguments '-vulkan'

    $g = $o.Gpu
    if ($g -and ($g.Core -ne 0 -or $g.Memory -ne 0)) {
        New-Option 'OC' 'Ekran kartı stok' @{ T = 'gpu'; C = 0; M = 0; P = $g.DefaultPower }
        # the driver's memory unit is twice the one shown by overclocking tools
        if ($g.Core -ne 0 -and $g.Memory -ne 0) {
            New-Option 'OC' ('Yalnızca çekirdek ' + $g.Core.ToString('+0;-0')) @{ T = 'gpu'; C = $g.Core; M = 0; P = $g.Power }
            New-Option 'OC' ('Yalnızca bellek ' + ($g.Memory / 2).ToString('+0;-0')) @{ T = 'gpu'; C = 0; M = $g.Memory; P = $g.Power }
        }
        if ($g.Power -ne $g.DefaultPower) { New-Option 'OC' ('OC, güç sınırı ' + ($g.DefaultPower / 1000).ToString('0') + ' W') @{ T = 'gpu'; C = $g.Core; M = $g.Memory; P = $g.DefaultPower } }
    }
}

function Set-RegOption($Change) { foreach ($r in $State.Original.Reg) { if ($r.Id -eq $Change.Id) { Set-RegValue $r.Path $r.Name $Change.V $r.Type } } }
# Is a change in effect? Checked after it is written and once more after the recordings.
function Test-Change($Change) {
    $c = $Change; $o = $State.Original
    switch ($c.T) {
        'nvidia' {
            $pairs = @($c.V.Split(','))
            [Cs2Test.NvProfile]::Read((@($pairs | ForEach-Object { $_.Split('=')[0] }) -join ',')) -eq (@($pairs | ForEach-Object { $_.Split('=')[1] }) -join ',')
        }
        'reg' { -not @($o.Reg | Where-Object { $_.Id -eq $c.Id -and (Get-RegValue $_.Path $_.Name) -ne $c.V }).Count }
        'video' { (Get-VideoValue $o.Video $c.N) -eq $c.V }
        'nic' { (Get-NicValue $o.Nic) -eq $c.V }
        'plan' { (Get-ActivePlan) -eq $TestPlan -and (Get-PlanValue $c.Sub $c.Set) -eq $c.V }
        'scheme' { (Get-ActivePlan) -eq $c.V }
        'stop' { @(Get-Service -Name $c.V | Where-Object { $_.Status -eq 'Stopped' }).Count -gt 0 }
        'gpu' { [Cs2Test.Gpu]::Offset(0) -eq $c.C -and [Cs2Test.Gpu]::Offset(2) -eq $c.M -and [Cs2Test.Gpu]::PowerLimit() -eq $c.P }
    }
}
# Applies one option on top of the original values. A value that needs a restart was already written before the restart.
function Set-Option($Option) {
    foreach ($c in $Option.Changes) {
        switch ($c.T) {
            'nvidia' { [Cs2Test.NvProfile]::Write($c.V) }
            'reg' { Set-RegOption $c; Start-Sleep -Seconds 3 }
            'video' { Set-VideoValue $State.Original.Video $c.N $c.V }
            'nic' { Set-NicValue $State.Original.Nic $c.V }
            'plan' {
                Remove-TestPlan
                powercfg.exe /duplicatescheme $State.Original.Plan $TestPlan | Out-Null
                powercfg.exe /changename $TestPlan 'cs2bench' | Out-Null
                powercfg.exe /setacvalueindex $TestPlan $c.Sub $c.Set $c.V | Out-Null
                Set-ActivePlan $TestPlan
                Start-Sleep -Seconds 5
            }
            'scheme' { Set-ActivePlan $c.V; Start-Sleep -Seconds 5 }
            'stop' { Stop-Service -Name $c.V -Force -ErrorAction SilentlyContinue -WarningAction SilentlyContinue }
            'gpu' { Set-GpuClocks $c.C $c.M $c.P }
        }
        if (-not (Test-Change $c)) { throw 'ayar yazılamadı' }
    }
}

# Puts every value back, whatever option was active. -All also writes the values that need a restart.
function Restore-Settings([switch]$All) {
    # "Ayar değiştir" writes no setting: what differs from the values read before is the user's change
    if (Test-ChangeRun) { if ($State.Queue.Count) { Close-Program cs2 }; return }
    $o = $State.Original
    $steps = [ordered]@{
        'CS2' = { Close-Program cs2 }
        'CS2 video ayarı' = {
            $copy = Join-Path $Work 'cs2_video.txt'
            if ((Get-FileHash -LiteralPath $o.Video).Hash -ne (Get-FileHash -LiteralPath $copy).Hash) { Copy-Item -LiteralPath $copy $o.Video -Force }
            if ((Get-FileHash -LiteralPath $o.Video).Hash -ne (Get-FileHash -LiteralPath $copy).Hash) { throw 'dosya farklı' }
        }
        'NVIDIA profili' = {
            if ($o.Nv -and [Cs2Test.NvProfile]::Read($NvIds) -ne $o.Nv) { [Cs2Test.NvProfile]::Restore((Join-Path $Work 'nvidia.bin')); if ([Cs2Test.NvProfile]::Read($NvIds) -ne $o.Nv) { throw 'değerler farklı' } }
        }
        'ekran kartı saatleri' = { if ($o.Gpu) { Set-GpuClocks $o.Gpu.Core $o.Gpu.Memory $o.Gpu.Power } }
        'kayıt defteri' = { foreach ($r in $o.Reg) { if (($All -or -not $r.Restart) -and (Get-RegValue $r.Path $r.Name) -ne $r.Value) { Set-RegValue $r.Path $r.Name $r.Value $r.Type } } }
        'güç planı' = { Set-ActivePlan $o.Plan; Remove-TestPlan }
        'servisler' = { foreach ($n in @($o.Timer) + @($o.Services)) { if ((Get-Service -Name $n).Status -ne 'Running') { Start-Service -Name $n -WarningAction SilentlyContinue } } }
        'ağ kartı' = { if ($o.Nic) { Set-NicValue $o.Nic $o.NicValue } }
    }
    $failed = @()
    foreach ($name in $steps.Keys) { try { & $steps[$name] } catch { $failed += $name + ': ' + (Get-Message $_) } }
    if ($failed.Count) { throw ('geri alınamayan ayar: ' + ($failed -join '; ')) }
}
