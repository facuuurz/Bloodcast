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
}
"@
function Key([byte[]]$keys) {
  foreach ($k in $keys) { [Win]::keybd_event($k, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 15 }
  [array]::Reverse($keys)
  foreach ($k in $keys) { [Win]::keybd_event($k, 0, 2, [UIntPtr]::Zero); Start-Sleep -Milliseconds 15 }
}
function Enter-Text([string]$text) { [System.Windows.Forms.SendKeys]::SendWait($text); Start-Sleep -Milliseconds 450 }
function Shot([string]$name) {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
  $bmp.Save((Join-Path $Out "$name.png")); $g.Dispose(); $bmp.Dispose()
}
function Window { [Win]::FindWindowW("BloodUiWindowClass", "Bloodcast") }
function Shown { $h = Window; ($h -ne [IntPtr]::Zero) -and [Win]::IsWindowVisible($h) }
$report = [ordered]@{}
$failed = @()
function Check([string]$what, [bool]$ok) { "{0}  {1}" -f $(if ($ok) { "ok  " } else { "FAIL" }), $what | Write-Host; if (-not $ok) { $script:failed += $what } }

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
$p.Refresh(); $report.used_working_set_mb = [math]::Round($p.WorkingSet64 / 1MB, 1)
Enter-Text "^q"; Start-Sleep -Milliseconds 1500; $p.Refresh()
Check "Ctrl+Q quits cleanly" $p.HasExited
if (-not $p.HasExited) { $p.Kill() }

Start-Process $Exe -ArgumentList "bench" -Wait -RedirectStandardOutput (Join-Path $Out "bench.txt")
Get-Content (Join-Path $Out "bench.txt")
$report.exe_mb = [math]::Round((Get-Item $Exe).Length / 1MB, 2)
$report.gpu = (Get-CimInstance Win32_VideoController | Select-Object -First 1).Name
$report.failed = $failed
$report | ConvertTo-Json | Tee-Object (Join-Path $Out "report.json")
if ($failed.Count) { exit 1 }
