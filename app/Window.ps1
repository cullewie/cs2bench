# The window of the before/after test. WebView2 (the Edge engine in Windows 11) draws web\index.html; Test.ps1 measures
# in its own hidden PowerShell and writes pencere.json, which this window reads and hands to the page.
# While CS2 is measured the window is minimized and WebView2 draws nothing. Started by cs2bench.ps1, as administrator.
#   -Continue   opened by the scheduled task after a sign-in: closes by itself when no test is waiting
param([switch]$Continue)

$ps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$Root = Split-Path $PSScriptRoot
$Engine = Join-Path $PSScriptRoot 'Test.ps1'
$ScreenFile = Join-Path $Root 'pencere.json'
$Folder = Join-Path $PSScriptRoot 'web'
$CleanFile = Join-Path $PSScriptRoot 'Clean.ps1'
$CleanResult = Join-Path $Root 'temizlik.json'
$DoneFile = Join-Path $Root 'bitti.json'

# one window at a time
$own = New-Object System.Threading.Mutex($false, 'Global\cs2bench-window')
$free = $false
try { $free = $own.WaitOne(0) } catch { $free = $true }
if (-not $free) { return }

$script:Worker = $null; $script:Screen = $null; $script:Action = ''; $script:NoWebView = $false; $script:First = $true
$script:Cleaner = $null; $script:Cleaned = $false
try {
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
# its own taskbar button with the logo, not one grouped under PowerShell (set before the window exists)
try {
    Add-Type -Namespace Cullewie -Name BenchShell -MemberDefinition '[DllImport("shell32.dll", CharSet = CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);'
    [void][Cullewie.BenchShell]::SetCurrentProcessExplicitAppUserModelID('Cullewie.Cs2Bench')
}
catch { }
$wv2 = Join-Path $PSScriptRoot 'WebView2'
Add-Type -Path (Join-Path $wv2 'Microsoft.Web.WebView2.Core.dll')
Add-Type -Path (Join-Path $wv2 'Microsoft.Web.WebView2.Wpf.dll')
[Microsoft.Web.WebView2.Core.CoreWebView2Environment]::SetLoaderDllFolderPath($wv2)
$ErrorActionPreference = 'Continue'

$win = New-Object Windows.Window
$win.Title = 'CS2 Latency Test by cullewie'; $win.Width = 640; $win.Height = 520
$win.WindowStyle = 'None'; $win.ResizeMode = 'CanMinimize'; $win.WindowStartupLocation = 'CenterScreen'
$win.Background = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(9, 9, 10))
$ico = Join-Path $Folder 'cullewie.ico'
if (Test-Path -LiteralPath $ico) { try { $win.Icon = (New-Object Windows.Media.Imaging.IconBitmapDecoder ([Uri]$ico), ([Windows.Media.Imaging.BitmapCreateOptions]::None), ([Windows.Media.Imaging.BitmapCacheOption]::OnLoad)).Frames[0] } catch { } }
$win.TaskbarItemInfo = New-Object Windows.Shell.TaskbarItemInfo
$wv = New-Object Microsoft.Web.WebView2.Wpf.WebView2
$cp = New-Object Microsoft.Web.WebView2.Wpf.CoreWebView2CreationProperties
$cp.UserDataFolder = Join-Path $env:LOCALAPPDATA 'cullewie\WebView2-cs2bench'
$wv.CreationProperties = $cp
$wv.DefaultBackgroundColor = [Drawing.Color]::FromArgb(255, 9, 9, 10)
$win.Content = $wv

function Send-Page($Message) {
    try { $wv.CoreWebView2.PostWebMessageAsJson((ConvertTo-Json -InputObject $Message -Depth 6 -Compress)) } catch { }
}
# recordings from before this test: the test keeps its own in the zip
function Get-OldRecordings { @(Get-ChildItem ([Environment]::GetFolderPath('MyDocuments') + '\CapFrameX\Captures') -Filter *.json -Recurse -File -ErrorAction SilentlyContinue).Count }
function Send-Screen { if ($script:Screen) { Send-Page @{ type = 'screen'; data = $script:Screen } } }
function Read-Screen {
    try {
        $fs = New-Object IO.FileStream $ScreenFile, 'Open', 'Read', 'ReadWrite, Delete'
        try { (New-Object IO.StreamReader $fs, ([Text.Encoding]::UTF8)).ReadToEnd() | ConvertFrom-Json } finally { $fs.Dispose() }
    }
    catch { $null }
}
# the test may also run without this window: closed by Windows, for example
function Test-Engine {
    if ($script:Worker -and -not $script:Worker.HasExited) { return $true }
    $m = $null
    if ([System.Threading.Mutex]::TryOpenExisting('Global\cs2bench', [ref]$m)) { $m.Dispose(); return $true }
    $false
}
function Show-Window {
    $win.WindowState = 'Normal'; $win.Topmost = $true; [void]$win.Activate(); $win.Topmost = $false
}
function New-Screen([string]$Problem) {
    [pscustomobject]@{ phase = 'bos'; id = 0; line = ''; problem = $Problem; noChange = $false; sessions = 2; before = 0; after = 0; beforeText = ''; afterText = ''; changed = 0; minutes = 0; verdict = ''; limits = ''; rows = @(); zip = '' }
}
function Send-Busy { if (-not $script:Screen) { $script:Screen = New-Screen '' }; $script:Screen.problem = 'Başka bir CS2 testi çalışıyor'; Send-Screen }
function Start-Engine([string]$Arguments, [string]$Action) {
    if (Test-Engine) { Send-Busy; return }
    $script:Action = $Action
    Remove-Item -LiteralPath $ScreenFile -Force -ErrorAction SilentlyContinue
    if ($script:Screen) { $script:Screen.phase = 'hazirlik'; $script:Screen.line = ''; $script:Screen.problem = ''; $script:Screen.noChange = $false; Send-Screen }
    $script:Worker = Start-Process -FilePath $ps -ArgumentList "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$Engine`" -Window $Arguments" -WindowStyle Hidden -PassThru
    $script:Timer.Interval = [TimeSpan]::FromMilliseconds(500)
    $script:Timer.Start()
}

$script:Timer = New-Object Windows.Threading.DispatcherTimer
$script:Timer.Add_Tick({
    $running = Test-Engine
    $now = Read-Screen
    if ($now) {
        $measures = $now.phase -eq 'olcum'
        $started = $measures -and -not ($script:Screen -and $script:Screen.phase -eq 'olcum')
        $script:Screen = $now
        if ($running) {
            $win.TaskbarItemInfo.ProgressState = $(if ($measures) { 'Normal' } else { 'None' })
            $win.TaskbarItemInfo.ProgressValue = ($now.before + $now.after) / [math]::Max(1, 2 * $now.sessions)
        }
        # out of the way of CS2, and fewer reads while it is measured
        if ($started -and $running) { $win.WindowState = 'Minimized'; $script:Timer.Interval = [TimeSpan]::FromSeconds(5) }
        if ($win.WindowState -ne 'Minimized') { Send-Screen }
    }
    if ($running) { return }
    $script:Timer.Stop()
    if ($now -and $now.phase -eq 'bitti') { $now | Add-Member old (Get-OldRecordings) }
    $win.TaskbarItemInfo.ProgressState = 'None'
    if (-not $now) {
        # not even the state file: the engine did not start
        $script:Screen = New-Screen 'Test betiği başlamadı'
    }
    elseif ($now.phase -in 'hazirlik', 'olcum') {
        # stopped in the middle: ask the engine what is left, once
        if ($script:Action -ne 'status') { Start-Engine '-Status' 'status'; return }
        $script:Screen.phase = 'bos'; $script:Screen.problem = 'Test betiği yarıda kapandı'
    }
    if ($Continue -and $script:First -and $script:Screen.phase -eq 'bos') { $win.Close(); return }
    $script:First = $false
    if ($script:Action -ne 'status' -or $win.WindowState -eq 'Minimized') { Show-Window }
    Send-Screen
})

# a finished test is cleaned up when its window is closed (Clean.ps1): CapFrameX first, then the test's own files
$script:CleanTimer = New-Object Windows.Threading.DispatcherTimer
$script:CleanTimer.Interval = [TimeSpan]::FromMilliseconds(500)
$script:CleanTimer.Add_Tick({
    if (-not $script:Cleaner.HasExited) { return }
    $script:CleanTimer.Stop()
    $failed = try { @([IO.File]::ReadAllText($CleanResult, [Text.Encoding]::UTF8) | ConvertFrom-Json | ForEach-Object { $_ }) } catch { @('temizlik betiği yarıda kapandı') }
    $script:Cleaner = $null; $script:Cleaned = $true
    if ($failed.Count) { Send-Page @{ type = 'failed'; list = [object[]]$failed } } else { $win.Close() }
})
function Start-Clean([bool]$Keep) {
    if ($script:Cleaner -or $script:Cleaned -or (Test-Engine) -or -not (Test-Path -LiteralPath $DoneFile)) { return }
    Remove-Item -LiteralPath $CleanResult -Force -ErrorAction SilentlyContinue
    $script:Cleaner = Start-Process -FilePath $ps -ArgumentList ("-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$CleanFile`"" + $(if ($Keep) { ' -KeepRecordings' })) -WindowStyle Hidden -PassThru
    Send-Page @{ type = 'cleaning' }
    $script:CleanTimer.Start()
}

function Stop-Engine {
    # the id is in the state file when this window did not start the test itself
    $id = if ($script:Worker -and -not $script:Worker.HasExited) { $script:Worker.Id } elseif ($script:Screen) { $script:Screen.id } else { 0 }
    if ($id -and (Test-Engine)) { Get-Process -Id $id -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -eq 'powershell' } | Stop-Process -Force }
}
# rapor.html from the zip on the desktop; explorer opens it without administrator rights
function Open-Report([string]$Zip) {
    if ($Zip -notmatch '^CS2TEST_[0-9-]+\.zip$') { return }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $file = Join-Path $env:TEMP ($Zip -replace '\.zip$', '.html')
    $archive = [IO.Compression.ZipFile]::OpenRead((Join-Path ([Environment]::GetFolderPath('Desktop')) $Zip))
    try { [IO.Compression.ZipFileExtensions]::ExtractToFile($archive.GetEntry('rapor.html'), $file, $true) } finally { $archive.Dispose() }
    Start-Process -FilePath "$env:SystemRoot\explorer.exe" -ArgumentList "`"$file`""
}

# the page's files, read once here (see WebResourceRequested below)
$script:WebFiles = @{}
Get-ChildItem -LiteralPath $Folder -File | ForEach-Object { $script:WebFiles[$_.Name.ToLowerInvariant()] = [IO.File]::ReadAllBytes($_.FullName) }
$wv.Add_CoreWebView2InitializationCompleted({ param($s, $e)
    if (-not $e.IsSuccess) { $script:NoWebView = $true; $win.Close(); return }
    $c = $wv.CoreWebView2
    $c.Settings.AreDevToolsEnabled = $false; $c.Settings.IsStatusBarEnabled = $false; $c.Settings.AreDefaultContextMenusEnabled = $false
    $c.Settings.IsZoomControlEnabled = $false; $c.Settings.AreBrowserAcceleratorKeysEnabled = $false
    # the page's files come from this process: the folder is readable only by administrators, and WebView2's own
    # processes run sandboxed, so a folder mapping cannot read it
    $c.AddWebResourceRequestedFilter('https://app.cullewie/*', [Microsoft.Web.WebView2.Core.CoreWebView2WebResourceContext]::All)
    $c.Add_WebResourceRequested({ param($s2, $a)
        $name = ([Uri]$a.Request.Uri).AbsolutePath.TrimStart('/').ToLowerInvariant()
        $bytes = $script:WebFiles[$name]
        if ($bytes) {
            $type = switch ([IO.Path]::GetExtension($name)) { '.html' { 'text/html; charset=utf-8' } '.png' { 'image/png' } default { 'application/octet-stream' } }
            $a.Response = $s2.Environment.CreateWebResourceResponse((New-Object IO.MemoryStream (, $bytes)), 200, 'OK', "Content-Type: $type`r`nCache-Control: no-store")
        }
        else { $a.Response = $s2.Environment.CreateWebResourceResponse($null, 404, 'Not Found', '') }
    })
    $c.Add_NewWindowRequested({ param($s2, $a) $a.Handled = $true })
    $c.Add_WebMessageReceived({ param($s2, $m)
        $msg = $null; try { $msg = $m.WebMessageAsJson | ConvertFrom-Json } catch { return }
        try {
            switch ($msg.cmd) {
                'hello' {
                    # a test that is already running is only followed
                    $now = Read-Screen
                    if ((Test-Engine) -and $now -and $now.phase -in 'hazirlik', 'olcum') { $script:Action = 'run'; $script:Timer.Interval = [TimeSpan]::FromMilliseconds(500); $script:Timer.Start() }
                    else { Start-Engine '-Status' 'status' }
                }
                'start' { Start-Engine ('-Test DEGISTIR -Answer E -Sessions ' + $(if ($msg.sessions -eq 1) { 1 } else { 2 })) 'run' }
                'answer' { if ($msg.answer -cin 'E', 'EE', 'D', 'B') { Start-Engine ('-Answer ' + $msg.answer) 'run' } }
                'stop' { Stop-Engine }
                'report' { Open-Report $msg.zip }
                'clean' { Start-Clean ([bool]$msg.keep) }
                'close' { $win.Close() }
                'min' { $win.WindowState = 'Minimized' }
                'drag' { try { $win.DragMove() } catch { } }
            }
        }
        catch { }
    })
    $c.Navigate('https://app.cullewie/index.html')
})
# minimized: WebView2 draws nothing
$win.Add_StateChanged({
    if ($win.WindowState -eq 'Minimized') { $wv.Visibility = 'Collapsed' } else { $wv.Visibility = 'Visible'; Send-Screen }
})
# closing during a measurement: the page asks first
$win.Add_Closing({ param($s, $e)
    if ($script:NoWebView -or $script:Cleaned) { return }
    if ($script:Cleaner) { $e.Cancel = $true; return }
    if (($script:Action -ne 'status' -and (Test-Engine)) -or (-not (Test-Engine) -and (Test-Path -LiteralPath $DoneFile))) {
        $e.Cancel = $true
        if ($win.WindowState -eq 'Minimized') { Show-Window }
        Send-Page @{ type = 'ask' }
    }
})
$win.Add_Loaded({ [void]$wv.EnsureCoreWebView2Async($null) })
$win.Add_ContentRendered({ Show-Window })
[void]$win.ShowDialog()
if ($script:NoWebView) { throw 'WebView2 did not start' }
# with no saved test and no result left, nothing of the test stays on the PC
if ($script:Cleaned -or -not ((Test-Path -LiteralPath (Join-Path $Root 'calisma\durum.xml')) -or (Test-Path -LiteralPath $DoneFile))) { Start-Process -FilePath $ps -ArgumentList "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$CleanFile`" -Own" -WindowStyle Hidden }
}
catch {
    # no window: the same test in a console
    $own.ReleaseMutex(); $own.Dispose(); $own = $null
    $arguments = if ($Continue) { '-Continue' } else { '-Test DEGISTIR' }
    Start-Process -FilePath $ps -ArgumentList "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$Engine`" $arguments"
}
finally { if ($own) { $own.ReleaseMutex(); $own.Dispose() } }
