# Measures launchers the same way, on the same machine, one after another.
#   ready_ms   from starting the program to its window being visible after pressing its shortcut
#   idle_*     25 seconds after starting, window hidden, summed over every process it owns
param([string]$Exe = "dist\bloodcast.exe", [string]$Out = "compare", [int]$Settle = 25)
New-Item -ItemType Directory -Force $Out | Out-Null
Add-Type @"
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Text;
public static class Win {
  [DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, UIntPtr extra);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  public struct R { public int L, T, Rt, B; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  delegate bool P(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
  // Visible, real-sized top-level windows of any of these processes.
  public static int Visible(uint[] pids) {
    var set = new HashSet<uint>(pids); int n = 0;
    EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); R r; GetWindowRect(h, out r);
      if (set.Contains(p) && IsWindowVisible(h) && r.Rt - r.L > 200 && r.B - r.T > 40) n++; return true; }, IntPtr.Zero);
    return n;
  }
}
"@
function Press([byte[]]$keys) {
  foreach ($k in $keys) { [Win]::keybd_event($k, 0, 0, [UIntPtr]::Zero) }
  [array]::Reverse($keys); foreach ($k in $keys) { [Win]::keybd_event($k, 0, 2, [UIntPtr]::Zero) }
}
function Owned([string]$pattern) { @(Get-Process | Where-Object { $_.ProcessName -match $pattern }) }
# Every process a launcher owns, including helpers with other names (web views, Node).
function Tree([string]$pattern) {
  $all = Get-CimInstance Win32_Process | Select-Object ProcessId, ParentProcessId
  $ids = New-Object 'System.Collections.Generic.HashSet[int]'
  Owned $pattern | ForEach-Object { [void]$ids.Add($_.Id) }
  do { $n = $ids.Count; foreach ($p in $all) { if ($ids.Contains([int]$p.ParentProcessId)) { [void]$ids.Add([int]$p.ProcessId) } } } while ($ids.Count -gt $n)
  @(Get-Process | Where-Object { $ids.Contains($_.Id) })
}
function Ids([string]$pattern) { [uint32[]]@(Owned $pattern | ForEach-Object { [uint32]$_.Id }) }
function Stop-All([string]$pattern) { Owned $pattern | Stop-Process -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2 }
function Size([string]$dir) { [math]::Round((Get-ChildItem -Recurse -File $dir -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum / 1MB, 1) }

function Measure-Launcher($name, $path, $pattern, [byte[]]$keys, $dir, $app) {
  # Store apps can only be started through the shell.
  $start = if ($app) { { Start-Process "explorer.exe" "shell:AppsFolder\$app" } } else { { Start-Process $path } }
  if (-not $path -or -not (Test-Path $path)) { return [ordered]@{ name = $name; note = "could not be installed" } }
  Stop-All $pattern
  $version = (Get-Item $path).VersionInfo.ProductVersion
  # The first start creates profiles and shows welcome pages, so it is not measured.
  & $start; Start-Sleep -Seconds $Settle; Stop-All $pattern
  & $start; Start-Sleep -Seconds $Settle
  $visible = [Win]::Visible((Ids $pattern))
  $ps = Tree $pattern
  $cpu0 = ($ps | Measure-Object { $_.TotalProcessorTime.TotalMilliseconds } -Sum).Sum; Start-Sleep -Seconds 10
  $ps = Tree $pattern
  $cpu1 = ($ps | Measure-Object { $_.TotalProcessorTime.TotalMilliseconds } -Sum).Sum
  $r = [ordered]@{ name = $name; version = $version; installed_mb = if ($dir) { Size $dir } else { [math]::Round((Get-Item $path).Length / 1MB, 1) }
    processes = $ps.Count
    process_names = (($ps | Group-Object ProcessName | ForEach-Object { "$($_.Count)x $($_.Name)" }) -join ", ")
    idle_working_set_mb = [math]::Round(($ps | Measure-Object WorkingSet64 -Sum).Sum / 1MB, 1)
    idle_private_mb = [math]::Round(($ps | Measure-Object PrivateMemorySize64 -Sum).Sum / 1MB, 1)
    idle_cpu_percent = [math]::Round(($cpu1 - $cpu0) / 100, 2)
    windows_shown_at_idle = $visible }
  $times = @()
  foreach ($i in 1..5) {
    Stop-All $pattern
    $t = [Diagnostics.Stopwatch]::StartNew(); & $start; $next = 0; $ready = $null
    while ($t.ElapsedMilliseconds -lt 30000) {
      $ids = Ids $pattern
      if ($ids.Count -and [Win]::Visible($ids)) { $ready = $t.ElapsedMilliseconds; break }
      if ($ids.Count -and $t.ElapsedMilliseconds -ge $next) { Press $keys; $next = $t.ElapsedMilliseconds + 250 }
      Start-Sleep -Milliseconds 5
    }
    if ($ready) { $times += $ready }
  }
  $r.ready_ms = if ($times.Count) { ($times | Sort-Object)[[int][math]::Floor($times.Count / 2)] } else { $null }
  $r.ready_ms_all = $times
  Stop-All $pattern
  $r
}

$alt = [byte[]]@(0x12, 0x20)
$env:BLOODCAST_HOME = Join-Path (Resolve-Path $Out).Path "home"
$rows = @()
$rows += Measure-Launcher "Bloodcast" (Resolve-Path $Exe).Path "^bloodcast$" $alt $null

choco install flow-launcher -y --no-progress | Select-Object -Last 3 | Write-Host
$flow = Get-ChildItem "$env:LOCALAPPDATA\FlowLauncher" -Filter "Flow.Launcher.exe" -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
$rows += Measure-Launcher "Flow Launcher" $flow.FullName "^Flow\.Launcher" $alt $flow.DirectoryName

# Raycast for Windows ships through the Microsoft Store.
winget install --id 9PFXXSHC64H3 --source msstore --accept-source-agreements --accept-package-agreements --disable-interactivity 2>&1 | Select-Object -Last 6 | Write-Host
Get-AppxPackage *raycast* | Format-List Name, Version, InstallLocation | Out-String | Write-Host
$ray = Get-ChildItem "$env:LOCALAPPDATA\Programs", "$env:LOCALAPPDATA\Raycast", "$env:ProgramFiles" -Filter "Raycast.exe" -Recurse -Depth 4 -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $ray) { $pkg = Get-AppxPackage *raycast* | Select-Object -First 1; if ($pkg) { $ray = Get-ChildItem $pkg.InstallLocation -Filter "Raycast*.exe" -Recurse | Select-Object -First 1 } }
$app = (Get-StartApps | Where-Object { $_.Name -match "raycast" } | Select-Object -First 1).AppID
Write-Host "Raycast: $($ray.FullName) $app"
$rows += Measure-Launcher "Raycast" $ray.FullName "^Raycast" $alt $ray.DirectoryName $app
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
& { Start-Process "explorer.exe" "shell:AppsFolder\$app"; Start-Sleep -Seconds 15
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  [System.Drawing.Graphics]::FromImage($bmp).CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
  $m = New-Object IO.MemoryStream; $bmp.Save($m, [System.Drawing.Imaging.ImageFormat]::Jpeg)
  "PIC-BEGIN raycast"; [Convert]::ToBase64String($m.ToArray(), 'InsertLineBreaks'); "PIC-END" }

$rows | ConvertTo-Json -Depth 4 | Tee-Object (Join-Path $Out "compare.json")
