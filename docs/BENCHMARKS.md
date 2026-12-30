# Benchmarks

Measured on 29 December 2026 with Blood 0.0.26. Run them yourself with the commands below: your numbers will differ.

## Against other launchers

`scripts/compare.ps1` installs and measures each launcher on the same machine, one after another. Machine: GitHub's `windows-latest` runner, Windows Server 2025, 2 cores, no GPU (drawing falls back to software). Raw data: [`compare-2026-12-29.json`](compare-2026-12-29.json).

| | Bloodcast 0.1.0 | Flow Launcher 2.1.4 | Raycast 2.18.1 |
|---|---|---|---|
| Installed size | 5.4 MB | 345.7 MB | 558.1 MB |
| Processes | 1 | 1 | 11 |
| Working set, idle | 51.9 MB | 252.2 MB | 1,044.6 MB, not hidden |
| Private memory, idle | 50.4 MB | 116.4 MB | 572.0 MB, not hidden |
| CPU, idle | 0.3 % | 0.5 % | 3.3 %, not hidden |
| Start to visible window, median of 5 | 281 ms | 1,664 ms | 2,452 ms, to its welcome page |

How each number is taken:

* **Installed size**: every file in the program's folder.
* **Idle**: 25 seconds after starting, summed over the program and every process it started.
* **Start to visible window**: from starting the program until its window is visible, pressing Alt+Space every 250 ms until it is. The first start after installing is not counted.

Read these with care:

* **Raycast's memory, CPU and start time are not comparable.** It opens a welcome page that asks you to sign in or accept its terms, and the test does neither. Its window was visible during the idle measurement, and its start time ends at that page. Only its installed size is a fair comparison.
* **Bloodcast does much less.** Flow Launcher and Raycast have large extension stores and years of features. Some of the difference is that work.
* Working set counts memory shared with other programs. Private memory does not, and there the distance to Flow Launcher is smaller: 50 against 116 MB.
* Numbers move between runs on these shared machines. An earlier run the same day gave Flow Launcher 187 MB, 65 MB private and 2,689 ms, and Bloodcast 376 ms and 0.0 % of CPU.
* This is a virtual machine without a GPU. With a real one, some memory moves to the graphics driver.

```powershell
pwsh -File scripts/compare.ps1 -Exe path\to\bloodcast.exe
```

## Search

`bloodcast bench`, median of 50 runs. Home folder with 99,466 files and folders, already in the disk cache, on a 2 core Linux virtual machine.

| | Time |
|---|---|
| Index the home folder | 52 to 58 ms |
| Home list, `clip` | 0.009 ms |
| Files, `main` | 7.2 ms |
| Files, `read me` | 8.4 ms |
| By extension, `md guide` | 1.3 ms |

One frame at 60 Hz is 16.7 ms, so a search over a hundred thousand files fits in the frame of the keystroke that caused it.

## On Linux

Same virtual machine, X11, drawing in software (llvmpipe).

| | |
|---|---|
| Program | 6.5 MB, plus 9.7 MB for `libwgpu_native.so` |
| Start to visible window, 5 runs | 178 to 216 ms, median 201 ms |
| Resident memory, hidden and never opened | 137 MB, of which 52 MB is its own |
| Resident memory, after some use | about 190 MB, of which 70 MB is its own |
| CPU, hidden | 0 %, 5 or 6 wakes per second |

Linux uses more memory than Windows because of the graphics stack. wgpu-native reserves large blocks, and here the software Vulkan driver (LLVM included) lives inside the process. Most of the rest is mapped files.

## Three things measuring found

1. A hidden window was redrawing for every clipboard check on Windows: 9.4 % of a core. Now 0.
2. An animation started while closing never settled in a hidden window on Linux: 772 wakes per second. Now 5 or 6.
3. Every usage meter shared one animation name, so they pulled each other forever: 92 % of a core on the CPU page with software rendering. Now each has its own.
