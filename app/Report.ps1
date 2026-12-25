# Compares the options with the control and writes the report.

# Spread between two sessions with the same settings, in percent. Measured on 11 control sessions; used until the test itself has 3.
$Spread = @{ Latency = 0.5; Step = 2.0 }
$Fields = 'Latency', 'LatencyP99', 'Step', 'StepP99', 'FrameP99', 'Longest', 'Over4', 'Over5', 'Fps', 'Low1', 'Low01', 'GpuMs', 'CpuMs', 'Core', 'Memory', 'Watt', 'Temperature'
$TraceFields = 'DpcPerSecond', 'DpcAverage', 'DpcP99', 'DpcMax', 'DpcBusy', 'DpcOver100', 'IsrPerSecond', 'IsrAverage', 'IsrP99', 'IsrMax', 'IsrBusy', 'IsrOver100'

function Get-Average($Values) { $q = @($Values | Where-Object { $null -ne $_ }); if ($q.Count) { ($q | Measure-Object -Average).Average } else { $null } }
# The larger of the known spread and the one of this test's control sessions
function Get-Spread($Field) {
    $means = @($State.Results | Where-Object { $_.Key -eq $Control.Key } | ForEach-Object { Get-Average @($_.Recordings | ForEach-Object { $_.$Field }) })
    if ($means.Count -lt 3) { return $Spread[$Field] }
    $mean = Get-Average $means; $sum = 0; foreach ($m in $means) { $sum += ($m - $mean) * ($m - $mean) }
    [math]::Max($Spread[$Field], 100 * [math]::Sqrt($sum / ($means.Count - 1)) / $mean)
}
# One row per option and one for the control: averages, difference from the control, verdict.
# A difference counts when it is larger than twice the spread of the compared averages.
function Get-Rows {
    $rows = foreach ($g in $State.Results | Group-Object Key) {
        $row = [ordered]@{ Key = $g.Name; Group = $g.Group[0].Group; Sessions = $g.Count; Verdict = ''; Files = @($g.Group | ForEach-Object { $_.File }) }
        $recordings = @($g.Group | ForEach-Object { $_.Recordings }); $traces = @($g.Group | ForEach-Object { $_.Trace } | Where-Object { $_ })
        foreach ($f in $Fields) { $row[$f] = Get-Average @($recordings | ForEach-Object { $_.$f }) }
        foreach ($f in $TraceFields) { $row[$f] = Get-Average @($traces | ForEach-Object { $_.$f }) }
        $row['LatencyDiff'] = 0; $row['StepDiff'] = 0; $row['LatencyLimit'] = 0; $row['StepLimit'] = 0
        [pscustomobject]$row
    }
    $c = $rows | Where-Object { $_.Key -eq $Control.Key }
    foreach ($r in $rows) {
        if (-not $c -or $r.Key -eq $Control.Key) { continue }
        $better = $false; $worse = $false
        foreach ($f in 'Latency', 'Step') {
            $diff = 100 * ($r.$f / $c.$f - 1); $limit = 2 * (Get-Spread $f) * [math]::Sqrt(1 / $r.Sessions + 1 / $c.Sessions)
            $r."${f}Diff" = [math]::Round($diff, 2); $r."${f}Limit" = [math]::Round($limit, 2)
            if ($diff -lt -$limit) { $better = $true } elseif ($diff -gt $limit) { $worse = $true }
        }
        $r.Verdict = if ($better -and $worse) { 'karışık' } elseif ($better) { 'daha iyi' } elseif ($worse) { 'daha kötü' } else { 'fark yok' }
    }
    $rows
}

# Writes rapor.html, sonuc.json and one zip on the desktop. Returns the name of the zip.
function Write-Report($Rows) {
    $data = [ordered]@{
        Tarih = $State.Date; Bilgisayar = @($State.Pc.Lines); Bios = @($State.Pc.Bios); Gruplar = $GroupNames; Kontrol = $Control.Key
        Satirlar = @($Rows); Atlanan = @($State.Skipped)
        Olcumler = @($State.Results | ForEach-Object { $x = $_; [ordered]@{ Key = $x.Key; Round = $x.Round; File = $x.File; Time = $x.Time; Trace = $x.Trace; Recordings = @($x.Recordings) } })
    }
    if (Test-ChangeRun) {
        $data.Degisim = $true; $data.BiosOkundu = [bool]($State.Before.Pc.Hex -and $State.After -and $State.After.Pc.Hex); $data.Degisen = @(Get-Changes)
        if ($State.After) { $data.BilgisayarSonra = @($State.After.Pc.Lines) }
        # both halves' BIOS bytes instead of the last ones read
        Remove-Item -LiteralPath (Join-Path $Work 'bios') -Recurse -Force -ErrorAction SilentlyContinue
        foreach ($h in 'Before', 'After') {
            if (-not $State.$h -or -not $State.$h.Pc.Hex) { continue }
            $folder = Join-Path $Work ('bios\' + $(if ($h -eq 'Before') { 'once' } else { 'sonra' })); $null = New-Item -ItemType Directory -Force $folder
            foreach ($k in $State.$h.Pc.Hex.Keys) { [IO.File]::WriteAllText((Join-Path $folder "$k.hex"), $State.$h.Pc.Hex[$k]) }
        }
    }
    # Windows PowerShell 5.1 writes some arrays as { value, Count } while this type data is loaded
    Remove-TypeData System.Array -ErrorAction SilentlyContinue
    $json = $data | ConvertTo-Json -Depth 8 -Compress
    $utf8 = New-Object System.Text.UTF8Encoding $false
    [IO.File]::WriteAllText((Join-Path $Work 'sonuc.json'), $json, $utf8)
    [IO.File]::WriteAllText((Join-Path $Work 'pc.txt'), (@($State.Pc.Lines) + '' + @($State.Pc.Bios | ForEach-Object { $_.Menu + ' > ' + $_.Name + ': ' + $_.Value }) -join "`r`n"), $utf8)
    $page = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'report.html'))
    [IO.File]::WriteAllText((Join-Path $Work 'rapor.html'), $page.Replace('"__VERI__"', $json.Replace('</', '<\/')), $utf8)
    $name = 'CS2TEST_' + $State.Id + '.zip'
    $desktop = [Environment]::GetFolderPath('Desktop')
    Compress-Archive -Path @('rapor.html', 'sonuc.json', 'pc.txt', 'gunluk.txt', 'kayit', 'dpc', 'bios' | ForEach-Object { Join-Path $Work $_ } | Where-Object { Test-Path $_ }) -DestinationPath (Join-Path $desktop $name) -Force
    $name
}
