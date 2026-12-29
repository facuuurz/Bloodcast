# Runs Bloodcast on a real Windows desktop: presses the global shortcut, types, takes pictures
# and measures. Used by CI, and works the same on any PC: pwsh -File scripts/windows-smoke.ps1
param([string]$Exe = "dist\bloodcast.exe", [string]$Out = "smoke")
$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$env:BLOODCAST_HOME = Join-Path $Out "home"
New-Item -ItemType Directory -Force $env:BLOODCAST_HOME | Out-Null
Copy-Item -Recurse -Force extensions $env:BLOODCAST_HOME

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public static class Win {
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowW(string cls, string title);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  public struct R { public int L, T, Rt, B; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint flags, int dx, int dy, uint data, UIntPtr extra);
  [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
  [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetSystemMetrics(int i);
  [DllImport("user32.dll")] public static extern bool SetSysColors(int n, int[] which, int[] colors);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfoW(uint a, int b, string c, uint d);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageTimeoutW(IntPtr h, uint m, IntPtr w, string l, uint flags, uint ms, out IntPtr result);
  [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr h, uint which, out uint value, uint size);
  [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr h, uint which, ref uint value, uint size);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern uint PrivateExtractIconsW(string file, int index, int w, int h, IntPtr[] icons, uint[] ids, uint n, uint flags);
}
"@
# Real pixels at every scale, for this script's own measurements.
[void][Win]::SetThreadDpiAwarenessContext([IntPtr](-4))
function Key([byte[]]$keys) {
  foreach ($k in $keys) { [Win]::keybd_event($k, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 15 }
  [array]::Reverse($keys)
  foreach ($k in $keys) { [Win]::keybd_event($k, 0, 2, [UIntPtr]::Zero); Start-Sleep -Milliseconds 15 }
}
function Enter-Text([string]$text) { [System.Windows.Forms.SendKeys]::SendWait($text); Start-Sleep -Milliseconds 450 }
function Shot([string]$name) {
  $bmp = Screen-Picture
  $bmp.Save((Join-Path $Out "$name.png")); $bmp.Dispose()
}
function Screen-Picture {
  $size = New-Object System.Drawing.Size ([Win]::GetSystemMetrics(0)), ([Win]::GetSystemMetrics(1))
  $bmp = New-Object System.Drawing.Bitmap $size.Width, $size.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen([System.Drawing.Point]::Empty, [System.Drawing.Point]::Empty, $size); $g.Dispose()
  $bmp
}
function Window { [Win]::FindWindowW("BloodUiWindowClass", "Bloodcast") }
function Shown { $h = Window; ($h -ne [IntPtr]::Zero) -and [Win]::IsWindowVisible($h) }
$report = [ordered]@{}
$failed = @()
function Check([string]$what, [bool]$ok) { "{0}  {1}" -f $(if ($ok) { "ok  " } else { "FAIL" }), $what | Write-Host; if (-not $ok) { $script:failed += $what } }

# Position and size of the window, and pixels per point.
function Where-Window {
  $r = New-Object Win+R; [void][Win]::GetWindowRect((Window), [ref]$r)
  [pscustomobject]@{ X = $r.L; Y = $r.T; W = $r.Rt - $r.L; H = $r.B - $r.T; K = [Win]::GetDpiForWindow((Window)) / 96 }
}
# Presses at a point of the window, moves by dx dy pixels in steps, and lets go.
function Drag([int]$x, [int]$y, [int]$dx, [int]$dy) {
  $w = Where-Window; $px = [int]($w.X + $x * $w.K); $py = [int]($w.Y + $y * $w.K)
  [void][Win]::SetCursorPos($px, $py); Start-Sleep -Milliseconds 120
  [Win]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 200
  foreach ($i in 1..10) { [void][Win]::SetCursorPos($px + $dx * $i / 10, $py + $dy * $i / 10); Start-Sleep -Milliseconds 30 }
  Start-Sleep -Milliseconds 120
  [Win]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 700
}
function Near($a, [int]$x, [int]$y) { [math]::Abs($a.X - $x) -le 2 -and [math]::Abs($a.Y - $y) -le 2 }
# On a light desktop, the edges of the window and what is around them have to look like the desktop.
function Test-Clean($w = (Where-Window)) {
  $bmp = Screen-Picture; $good = $true
  $points = @(@(3, 3), @(($w.W - 4), 3), @(3, ($w.H - 4)), @(($w.W - 4), ($w.H - 4)),
    @(0, [int]($w.H / 2)), @(($w.W - 1), [int]($w.H / 2)), @([int]($w.W / 2), 0), @(-3, [int]($w.H / 2)), @([int]($w.W / 2), ($w.H + 3)))
  foreach ($p in $points) {
    $x = $w.X + $p[0]; $y = $w.Y + $p[1]
    if ($x -lt 0 -or $y -lt 0 -or $x -ge $bmp.Width -or $y -ge $bmp.Height) { continue }
    $c = $bmp.GetPixel($x, $y); $light = ($c.R + $c.G + $c.B) / 3
    if ($light -lt 238) { Write-Host "      point $($p[0]),$($p[1]) of the window is $c"; $good = $false }
  }
  $bmp.Dispose(); $good
}
function Start-Shown {
  $q = Start-Process $Exe -ArgumentList "--show" -PassThru
  foreach ($i in 1..100) { if (Shown) { break }; Start-Sleep -Milliseconds 100 }
  Start-Sleep -Milliseconds 1200; $q
}
function Stop-Shown($q) { Enter-Text "^q"; if (-not $q.WaitForExit(5000)) { $q.Kill() }; Start-Sleep -Milliseconds 300 }

# The program carries its icon at every size, and its details.
$ico = Join-Path (Get-Location) "assets\bloodcast.ico"
foreach ($s in 16, 24, 32, 48, 64, 128, 256) {
  $h = New-Object IntPtr[] 1; $id = New-Object uint32[] 1
  $n = [Win]::PrivateExtractIconsW((Resolve-Path $Exe).Path, 0, $s, $s, $h, $id, 1, 0)
  $same = $false
  if ($n -eq 1 -and $h[0] -ne [IntPtr]::Zero) {
    $got = [System.Drawing.Icon]::FromHandle($h[0]).ToBitmap(); $got.Save((Join-Path $Out "icon-$s.png"))
    $w = New-Object IntPtr[] 1; [void][Win]::PrivateExtractIconsW($ico, 0, $s, $s, $w, $id, 1, 0)
    $want = [System.Drawing.Icon]::FromHandle($w[0]).ToBitmap(); $diff = 0
    for ($y = 0; $y -lt $s; $y++) { for ($x = 0; $x -lt $s; $x++) { if ($got.GetPixel($x, $y) -ne $want.GetPixel($x, $y)) { $diff++ } } }
    $same = $got.Width -eq $s -and $diff -eq 0
  }
  Check "the program has its $s pixel icon" $same
}
$info = (Get-Item $Exe).VersionInfo
$info | Format-List ProductName, FileDescription, CompanyName, LegalCopyright, ProductVersion | Out-String | Write-Host
Check "the program says what it is" ($info.ProductName -eq "Bloodcast" -and $info.FileDescription -and $info.CompanyName -and $info.LegalCopyright)

# A light desktop shows what a dark one hides. Only on CI: this is not ours to change on a PC.
if ($env:CI) {
  [void][Win]::SystemParametersInfoW(0x14, 0, "", 3)
  [void][Win]::SetSysColors(1, @(1), @(0xF2F2F2))
  (New-Object -ComObject Shell.Application).MinimizeAll(); Start-Sleep -Seconds 1
}

# A plain window with the frame pkg/ui asks for, to know whether this machine draws it. Windows
# leaves it out on machines like GitHub's, which have no GPU. There, "no box" only says that the
# program itself draws none, and the frame has to be looked at on a real PC.
$report.draws_frames = $false
function Frame-Of($h) {
  $c = [uint32]0; $b = [uint32]0
  $x = [Win]::DwmGetWindowAttribute($h, 33, [ref]$c, 4); $y = [Win]::DwmGetWindowAttribute($h, 34, [ref]$b, 4)
  "corners {0} (result {1:x}), border {2:x} (result {3:x})" -f $c, $x, $b, $y
}
if ($env:CI) {
  $f = New-Object System.Windows.Forms.Form -Property @{ FormBorderStyle = "None"; StartPosition = "Manual"; BackColor = [System.Drawing.Color]::FromArgb(0xF2, 0xF2, 0xF2); ShowInTaskbar = $false; TopMost = $true }
  $f.SetBounds(200, 200, 400, 300); $f.Show()
  [uint32]$round = 2; $hr = [Win]::DwmSetWindowAttribute($f.Handle, 33, [ref]$round, 4)
  foreach ($i in 1..20) { [System.Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 50 }
  $r = New-Object Win+R; [void][Win]::GetWindowRect($f.Handle, [ref]$r)
  Shot "0-frame-of-windows"
  $report.draws_frames = -not (Test-Clean ([pscustomobject]@{ X = $r.L; Y = $r.T; W = $r.Rt - $r.L; H = $r.B - $r.T; K = 1 }))
  Write-Host "info  this machine draws the frame of Windows 11: $($report.draws_frames). A window that asked for it ($hr) says: $(Frame-Of $f.Handle)"
  $f.Close(); [System.Windows.Forms.Application]::DoEvents()
}

$clock = [Diagnostics.Stopwatch]::StartNew()
$p = Start-Process $Exe -PassThru
while (-not (Window) -and $clock.ElapsedMilliseconds -lt 20000) { Start-Sleep -Milliseconds 5 }
$report.window_ready_ms = $clock.ElapsedMilliseconds
Start-Sleep -Seconds 3
Check "the process is running" (-not $p.HasExited)
Check "it starts hidden" (-not (Shown))
$p.Refresh(); $report.idle_working_set_mb = [math]::Round($p.WorkingSet64 / 1MB, 1); $report.idle_private_mb = [math]::Round($p.PrivateMemorySize64 / 1MB, 1)
$cpu = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep -Seconds 5; $p.Refresh()
$report.idle_cpu_percent = [math]::Round(($p.TotalProcessorTime.TotalMilliseconds - $cpu) / 50, 2)

Key @(0x12, 0x20)            # Alt+Space
Start-Sleep -Milliseconds 900
Check "Alt+Space opens it" (Shown)
Check "it takes the keyboard" ([Win]::GetForegroundWindow() -eq (Window))
Shot "1-home"
Enter-Text "128*4{+}2"; Shot "2-calculator"
Enter-Text "^a"; Enter-Text "cpu"; Enter-Text "{ENTER}"; Start-Sleep -Seconds 4; Shot "3-cpu"
Enter-Text "{ESC}"; Enter-Text "^a"; Enter-Text "disk"; Enter-Text "{ENTER}"; Start-Sleep -Milliseconds 1200; Shot "4-disk"
Enter-Text "{ESC}"; Enter-Text "^a"; Enter-Text "network inf"; Enter-Text "{ENTER}"; Start-Sleep -Milliseconds 2200; Shot "5-network"
Enter-Text "{ESC}"; Enter-Text "^a"; Enter-Text "running"; Enter-Text "{ENTER}"; Start-Sleep -Milliseconds 2600; Shot "6-processes"
Enter-Text "{ESC}"; Enter-Text "^a"; Enter-Text "uuid"; Enter-Text "{ENTER}"; Shot "7-uuid"
Enter-Text "{ENTER}"; Start-Sleep -Milliseconds 600
$clip = Get-Clipboard -Raw
Check "Enter copies a UUID to the clipboard" ($clip -match "^[0-9a-f]{8}-[0-9a-f]{4}-4")
Check "copying hides the window" (-not (Shown))
Set-Clipboard '{"native":true,"runtime":"none","tags":["launcher","blood"]}'; Start-Sleep -Milliseconds 900
Key @(0x12, 0x20); Start-Sleep -Milliseconds 600
Enter-Text "json"; Enter-Text "{ENTER}"; Shot "8-json"
Enter-Text "{ESC}"; Enter-Text "^a"; Enter-Text "clipboard"; Enter-Text "{ENTER}"; Shot "9-clipboard"
Enter-Text "{ESC}"; Enter-Text "^a"; Enter-Text "settings"; Enter-Text "{ENTER}"; Shot "10-settings"
Enter-Text "{ESC}"; Enter-Text "^a"; Enter-Text "{BACKSPACE}"; Shot "11-home-again"
for ($i = 0; $i -lt 6; $i++) { Enter-Text "{PGDN}" }; Start-Sleep -Milliseconds 900; Shot "12-applications"
Enter-Text "{ESC}"; Start-Sleep -Milliseconds 400
Check "Escape hides it" (-not (Shown))
Check "the clipboard history was saved" ((Get-Content -Raw (Join-Path $env:BLOODCAST_HOME "clipboard.json")) -match "launcher")
Start-Process $Exe -ArgumentList "toggle" -Wait; Start-Sleep -Milliseconds 600
Check "bloodcast toggle shows the running one" (Shown)
if ($env:CI) {
  Check "no box around the panel" (Test-Clean)
  # pkg/ui turns the border of Windows 11 on again when the system colors change.
  $answer = [IntPtr]::Zero
  [void][Win]::SendMessageTimeoutW((Window), 0x1A, [IntPtr]::Zero, "ImmersiveColorSet", 2, 3000, [ref]$answer); Start-Sleep -Milliseconds 700
  Check "nor after the system colors change" (Test-Clean)
  Write-Host "info  the launcher's window says: $(Frame-Of (Window))"
}
$a = Where-Window
Drag 600 34 120 60; $b = Where-Window; Shot "13-moved"
Check "dragging the head moves it" (Near $b ($a.X + 120) ($a.Y + 60))
Check "and does not hide it" (Shown)
Drag 300 494 -90 -40; $c = Where-Window
Check "dragging the foot moves it" (Near $c ($b.X - 90) ($b.Y - 40))
Enter-Text "zzz"; Drag 400 59 60 0
Check "dragging in the search field does not" (Near (Where-Window) $c.X $c.Y)
Enter-Text "^a"; Enter-Text "128*32"; Enter-Text "{ENTER}"; Start-Sleep -Milliseconds 500
Check "typing and selecting work after moving it" ((Get-Clipboard -Raw).Trim() -eq "4096")
Key @(0x12, 0x20); Start-Sleep -Milliseconds 900
Check "it opens where it was left" (Near (Where-Window) $c.X $c.Y)
$p.Refresh(); $report.used_working_set_mb = [math]::Round($p.WorkingSet64 / 1MB, 1)
Enter-Text "^q"; Start-Sleep -Milliseconds 1500; $p.Refresh()
Check "Ctrl+Q quits cleanly" $p.HasExited
if (-not $p.HasExited) { $p.Kill() }

$q = Start-Shown
Check "it opens where it was left after a restart" (Near (Where-Window) $c.X $c.Y)
Stop-Shown $q
$spot = Join-Path $env:BLOODCAST_HOME "window.json"
'{"placed":true,"x":9000,"y":5000}' | Set-Content $spot
$q = Start-Shown
Check "it comes back to the middle when its place is gone" (Near (Where-Window) $a.X $a.Y)
Stop-Shown $q

# Every theme, at 100 % and 150 %. Changes the scale of the display, so only on CI.
if ($env:CI) {
  Set-DisplayResolution -Width 1920 -Height 1080 -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2
  $settings = Join-Path $env:BLOODCAST_HOME "settings.json"
  foreach ($step in 0, 2) {
    # SPI_SETLOGICALDPIOVERRIDE: how many steps above the recommended scale. Not documented by Microsoft.
    [void][Win]::SystemParametersInfoW(0x9F, $step, [NullString]::Value, 1); Start-Sleep -Seconds 3
    foreach ($theme in "dark", "light", "blood") {
      Remove-Item $spot -ErrorAction SilentlyContinue
      $j = Get-Content -Raw $settings | ConvertFrom-Json; $j.theme = $theme; $j | ConvertTo-Json -Depth 6 | Set-Content $settings
      $q = Start-Shown; $percent = [int]((Where-Window).K * 100)
      Shot "20-$theme-$percent"
      Check "no box in the $theme theme at $percent %" (Test-Clean)
      Stop-Shown $q
    }
    if ($step) { Check "the display went to 150 %" ($percent -eq 150) }
  }
  [void][Win]::SystemParametersInfoW(0x9F, 0, [NullString]::Value, 1)
}

Start-Process $Exe -ArgumentList "bench" -Wait -RedirectStandardOutput (Join-Path $Out "bench.txt")
Get-Content (Join-Path $Out "bench.txt")
$report.exe_mb = [math]::Round((Get-Item $Exe).Length / 1MB, 2)
$report.gpu = (Get-CimInstance Win32_VideoController | Select-Object -First 1).Name
$report.failed = $failed
$report | ConvertTo-Json | Tee-Object (Join-Path $Out "report.json")
if ($failed.Count) { exit 1 }
