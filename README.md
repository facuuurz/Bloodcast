# Bloodcast

A native command launcher for Windows and Linux, written in [Blood](https://blood-lang.org). Press a shortcut, type a few letters, press Enter.

No Electron, no browser engine, no bundled runtime: one 5.3 MB program that uses about 52 MB of memory while it waits.

![Bloodcast](docs/images/home.jpg)

## Optional local AI

[Guía paso a paso para Windows en español](docs/AI-WINDOWS-ES.md)

[Bloodcast AI](docs/AI.md) uses a separately installed Ollama and Qwen3. It starts off. Enable it in Settings → AI, test the connection and select an installed model. Try `ai What is Docker?`. Press Enter to review, then Enter again to send. See [privacy](docs/AI-SECURITY.md) before pasting private data.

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

* **Windows 10 and 11, x86-64.** The program is not signed, so SmartScreen may ask you to confirm the first start.
* **Linux, x86-64, X11.** Needs glibc 2.38 or newer and a Vulkan driver. On Wayland, bind a key to `bloodcast toggle` in your compositor. See [limitations](docs/LIMITATIONS.md).

To build it yourself, see [building](docs/BUILDING.md).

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
| Installed size | 5.3 MB | 345.7 MB | 558.1 MB |
| Memory while hidden | 52 MB | 187 MB | not comparable, see caveats |
| Start to usable window | 0.38 s | 2.69 s | not comparable, see caveats |

Search takes about 0.01 ms on the home list and 7 to 8 ms per keystroke over 99,466 files.

## Read more

* [Architecture](docs/ARCHITECTURE.md)
* [Writing extensions](docs/EXTENSIONS.md)
* [What Blood could and could not do](docs/LIMITATIONS.md)
* [Benchmarks](docs/BENCHMARKS.md)
* [Building and testing](docs/BUILDING.md)
* [Recording the demo](docs/DEMO.md)

## License

Bloodcast is open source under the [MIT License](LICENSE). The software it is built on keeps its own licenses, listed in [THIRD-PARTY.md](THIRD-PARTY.md).

Bloodcast is an independent project. It is not affiliated with Raycast or with Anomaly, the authors of Blood. Blood is pre-alpha and its TLS and cryptography are unaudited, so treat this as a demonstration and not as a security product.
