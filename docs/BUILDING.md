# Building and testing

Bloodcast pins nothing beyond Blood 0.0.26 and its official packages. Blood is pre-alpha, and a later version may need changes.

## Windows

You need LLVM (Clang 16 or newer with `lld-link`), Visual Studio Build Tools with the C++ workload, and Blood:

```powershell
Invoke-WebRequest https://raw.githubusercontent.com/anomalyco/blood/v0.0.26/tools/install/install.ps1 -OutFile install.ps1
pwsh -File install.ps1 -Version 0.0.26
blood build bloodcast.main -o bloodcast.exe
```

## Linux

```sh
sudo apt install clang-19 lld-19 patchelf mesa-vulkan-drivers libwayland-dev libfreetype-dev libharfbuzz-dev \
  libfontconfig-dev libxkbcommon-dev libxkbcommon-x11-dev libxcb1-dev libxcb-randr0-dev libxcb-xfixes0-dev
# wgpu-native v29: copy include/webgpu to /usr/local/include and libwgpu_native.so to /usr/local/lib
export BLOOD_CC=clang-19
blood build bloodcast.main -o bloodcast
```

`scripts/package-linux.sh` builds the release archive.

## Tests

| Command | Checks |
|---|---|
| `blood test` | Tests cover every tool, the ranking, the keyboard rules, storage, the extension sandbox, and one frame of every page in every theme |
| `scripts/linux-smoke.sh ./bloodcast` | The real program on a virtual X11 desktop, driven by the keyboard |
| `pwsh -File scripts/windows-smoke.ps1` | The same on a Windows desktop |

All three run on every push.

## Local AI

No extra dependencies are needed to build the launcher. See [AI testing](AI-TESTING.md) for the separate test executable, Python fixtures and optional real inference. Production archives contain neither the test server nor model files.
