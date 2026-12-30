# What Blood could and could not do

Blood had been public for seven days when this was written. Version 0.0.26 is pre-alpha. This is what was checked in its source and compiler, not in articles about it.

## What worked without help

| Need | Blood has |
|---|---|
| Native window, GPU drawing, text, animation | `pkg/ui`: Direct3D 12 on Windows, Vulkan on Linux, Metal on macOS |
| Floating transparent panel | `ui.app.Runner` with `FloatingPanel` |
| Files, processes, threads, clock, environment | `std` |
| Fuzzy matching, regular expressions, HTTP with TLS, JSON, hashes | Official packages and `std` |
| A sandbox for extensions | `pkg/lua`, an interpreter with no access of its own |
| Calling the operating system | `extern service`, checked by the compiler, no C needed |

## What was missing, and the smallest way around it

| Gap in 0.0.26 | What Bloodcast does |
|---|---|
| Global shortcuts do nothing on Linux: the function exists and always answers no | Its own small X11 connection, called from Blood through libxcb |
| Panels keep their title bar on some X11 window managers | Sets `_MOTIF_WM_HINTS` on the hidden window from that same connection |
| Panels get the border and shadow of Windows 11 around their transparent margin | Turns both off through `dwmapi`, again each time `pkg/ui` puts them back |
| No way to drag a window by its content | Asks Windows to move it. On X11, follows the pointer |
| No event when another program copies | XFixes on Linux. On Windows, compares the system's clipboard counter |
| No API for CPU, memory, disk or network readings | Reads `/proc` and `statvfs` on Linux. Calls kernel32 and iphlpapi on Windows |
| `ui.desktop` answers `Unsupported` on Linux | Opens files with `xdg-open`, always from an argument list |
| Icon names map to text symbols outside macOS | Draws its own 33 icons |

## Limits today

* **Wayland.** It has no way for a program to claim a global shortcut that works everywhere. Bind a key to `bloodcast toggle` in your compositor. Clipboard history and placement there are untested. The window cannot be dragged there, because Wayland tells programs nothing about positions.
* **macOS.** `pkg/ui` supports it, but Bloodcast's system readings and application list do not exist for it, and nothing was tested.
* **Application icons** come from the shell on Windows, and from the hicolor theme or `pixmaps` on Linux. Other icon themes and XPM files are not read, so those applications keep the plain tile.
* **Images and rich text** in the clipboard are not recorded, only text up to 64 KB. Files copied in Explorer or a file manager are recorded only when the system also offers them as text.
* **Passwords.** Bloodcast cannot tell a password from other text, so one that you copy enters the history. Delete it with Ctrl+D, or lower the limit in Settings. The history is not encrypted.
* **File search** covers names in your home folder, not contents, and stops at 300,000 entries. New files appear after five minutes or a restart.
* **JWT** shows what a token says and does not check its signature.
* **HTTP** has no saved requests. Blood's TLS is unaudited, so do not send secrets with it.
* **Windows program is not signed.** SmartScreen warns on the first start. The [README](../README.md#windows-protected-your-pc) says why and how to check the download.
* **The search field** selects text with the keyboard only. The mouse places the cursor. That is how fields of `pkg/ui` work.
* **Screen readers** are not supported on Linux by `pkg/ui`.
* **Interface language** is English only.

## Bloodcast AI

The connection test detects a responding service. An absent installation and a stopped daemon look alike. Local inference needs enough RAM for a separate model process. The UI retains one prior chat turn when it fits and displays the latest response. Formatting is deliberately limited. Copy Code selects the first complete fenced block. Templates are managed in settings.json. Models can invent facts and misread control tokens, especially at 0.6B. Review all output. [Security boundaries](AI-SECURITY.md) and [measurements](AI-BENCHMARKS.md).
