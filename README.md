# Bloodcast

A native command launcher for Windows and Linux, written in [Blood](https://blood-lang.org). Press a shortcut, type a few letters, press Enter.

No Electron, no browser engine, no bundled runtime: one small native program. See [benchmarks](docs/BENCHMARKS.md) for measurements of the launcher before local AI was added.

![Bloodcast](docs/images/home.jpg)

## Optional AI

AI starts off. **Settings → AI → Enable AI** defaults to local Ollama with Qwen3. Once installed, this works offline without a key. For cloud inference select OpenAI, Anthropic or Google, import your own API key, test the connection and choose a text model. Cloud requests require confirmation and may incur API charges. There is no automatic fallback.

Try `translate to Spanish Good morning`. Review the input before sending. Read [setup](docs/AI.md), [instrucciones en español](docs/AI-WINDOWS-ES.md) and [privacy](docs/PRIVACY.md) before copying sensitive text.

## What it does

| Area | Commands |
|---|---|
| Anywhere | Start applications, fuzzy search with highlights, inline math, unit and color answers, recent commands, past searches |
| System | CPU, memory, disks, processes, network, uptime. All live |
| Productivity | Calculator, clipboard history with search and pins, date and time conversion, unit conversion, quick notes, timers, stopwatch |
| Files | Search files, folders, or by extension. Open the file, open its folder, copy its path |
| Developer | JSON, Base64, UUID, hashes, JWT, URL, colors, regular expressions, HTTP requests |
| Extensions | Lua commands in a sandbox, each with permissions you approve |

## Get it

Download the archive for your system from the [releases](../../releases), or from the artifacts of the latest [Actions run](../../actions), unpack it and run `bloodcast`. It starts hidden: press **Alt+Space**.

* **Windows 10 and 11, x86-64.** The program is not signed, so Windows asks before the first start. See [below](#windows-protected-your-pc).
* **Linux, x86-64, X11.** Needs system libcurl 4, glibc 2.38 or newer and a Vulkan driver. On Wayland, bind a key to `bloodcast toggle` in your compositor. See [limitations](docs/LIMITATIONS.md).

Drag the window by the empty parts of its top or bottom bar. It opens where you left it.

To build it yourself, see [building](docs/BUILDING.md).

### Windows protected your PC

SmartScreen shows this message for programs that have no signature and that few people have downloaded yet. Bloodcast is both. The message does not mean that something was found in the file.

First check that your download is the one published here. In PowerShell, compare this with the line for the same file in `SHA256SUMS.txt`, next to the download:

```powershell
Get-FileHash .\bloodcast-0.3.0-windows-x86_64.zip
```

If they match, unpack it, start `bloodcast.exe`, choose **More info** and then **Run anyway**. If they do not match, delete the file.

### On Linux

To check the download, run this in its folder, with `SHA256SUMS.txt` beside it:

```sh
sha256sum --check --ignore-missing SHA256SUMS.txt
```

The archive has an icon and a menu entry. To install them, from the unpacked folder:

```sh
mkdir -p ~/.local/share/applications ~/.local/share/icons/hicolor/scalable/apps
sed "s|^Exec=bloodcast|Exec=\"$PWD/bloodcast\"|" bloodcast.desktop > ~/.local/share/applications/bloodcast.desktop
cp bloodcast.svg ~/.local/share/icons/hicolor/scalable/apps/
```

### Uninstall

1. Delete saved keys for each cloud provider in Settings → AI. In Settings, turn off **Start With the System** if you turned it on.
2. Press Ctrl+Q with the window open.
3. Delete the folder you unpacked.
4. Delete your settings and history: `%APPDATA%\Bloodcast` on Windows, `~/.config/bloodcast` and `~/.local/share/bloodcast` on Linux.
5. On Linux, delete the menu entry if you installed it: `~/.local/share/applications/bloodcast.desktop` and `~/.local/share/icons/hicolor/scalable/apps/bloodcast.svg`.

## Keys

| Key | Does |
|---|---|
| Alt+Space | Opens or closes the window from anywhere. Change it in Settings |
| Up, Down, Page Up, Page Down | Move. On an empty search, Up brings back past searches |
| Enter | Runs the highlighted action |
| Ctrl+Enter | Runs the second action, such as opening a file's folder |
| Ctrl+P | Pins a clipboard entry, or copies a file's path |
| Ctrl+D | Deletes a clipboard entry or note |
| Escape | Closes the page, then clears the search, then hides the window |
| Ctrl+Q | Quits |

## Command line

```
bloodcast            start in the background
bloodcast --show     start with the window open
bloodcast toggle     show or hide the running launcher
bloodcast check DIR  check an extension folder
bloodcast bench      measure indexing and search on this machine
```

## Measured

Same Windows Server 2025 virtual machine, one after another, 29 December 2026. The [method, raw data and caveats](docs/BENCHMARKS.md) matter: Bloodcast also does much less than either of the others.

| | Bloodcast 0.1.0 | Flow Launcher 2.1.4 | Raycast 2.18.1 |
|---|---|---|---|
| Installed size | 5.4 MB | 345.7 MB | 558.1 MB |
| Memory while hidden | 52 MB | 252 MB | not comparable, see caveats |
| Start to usable window | 0.28 s | 1.66 s | not comparable, see caveats |

Search takes about 0.01 ms on the home list and 7 to 8 ms per keystroke over 99,466 files.

## Read more

* [Architecture](docs/ARCHITECTURE.md)
* [Writing extensions](docs/EXTENSIONS.md)
* [What Blood could and could not do](docs/LIMITATIONS.md)
* [Benchmarks](docs/BENCHMARKS.md)
* [Building and testing](docs/BUILDING.md)
* [Recording the demo](docs/DEMO.md)

## Code signing policy

Releases are not signed yet. The [code signing policy](docs/CODE_SIGNING.md) says who builds and approves them, and how signing will work. The [privacy policy](docs/PRIVACY.md) says what Bloodcast keeps and when it uses the network: only when you ask it to.

## License

Bloodcast is open source under the [MIT License](LICENSE). The software it is built on keeps its own licenses, listed in [THIRD-PARTY.md](THIRD-PARTY.md).

Bloodcast is an independent project. It is not affiliated with Raycast or with Anomaly, the authors of Blood. Blood is pre-alpha and its TLS and cryptography are unaudited, so treat this as a demonstration and not as a security product.
