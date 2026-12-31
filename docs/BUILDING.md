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
sudo apt install libcurl4-openssl-dev libsecret-1-dev clang-19 lld-19 patchelf mesa-vulkan-drivers libwayland-dev libfreetype-dev libharfbuzz-dev \
  libfontconfig-dev libxkbcommon-dev libxkbcommon-x11-dev libxcb1-dev libxcb-randr0-dev libxcb-xfixes0-dev libxcb-shape0-dev
# wgpu-native v29: copy include/webgpu to /usr/local/include and libwgpu_native.so to /usr/local/lib
export BLOOD_CC=clang-19
blood build bloodcast.main -o bloodcast
```

`scripts/package-linux.sh` builds the release archive.

## Tests

| Command | Checks |
|---|---|
| `blood test` | Tests cover every tool, the ranking, the keyboard rules, dragging, storage, the extension sandbox, and one frame of every page in every theme |
| `scripts/linux-smoke.sh ./bloodcast` | The real program on a virtual X11 desktop, driven by the keyboard and the mouse, with and without a compositor |
| `pwsh -File scripts/windows-smoke.ps1` | The same on a Windows desktop. On CI, also every theme at 100 % and 150 %, and the icon inside the program |

All three run on every push. The desktop tests use a light background, because a dark one hides whatever is drawn around the panel by mistake.

GitHub's Windows machines have no GPU, and Windows 11 leaves out its rounded frame there. A box caused by that frame shows only on a real PC, so look at one before a release.

## Icon

`assets/bloodcast.svg` is the drawing, and `assets/bloodcast-small.svg` a simpler one for 32 pixels and less. `scripts/make-icon.sh` turns them into the `.ico` that `package.blood` puts into the Windows program.

## AI

Blood compiles scripts/cloud.c via package.blood. Windows uses WinHTTP and Advapi32 from the SDK. Linux builds use the Ubuntu x86-64 include paths for libsecret and GLib. At runtime libcurl is required and libsecret is optional. See [AI testing](AI-TESTING.md) for the separate test executable, Python fixtures and optional real inference. Production archives contain neither the test server nor model files.
