#!/usr/bin/env bash
# Installs what a clean Ubuntu 24.04 runner needs to build and test Bloodcast.
set -euo pipefail
sudo apt-get update -q
sudo apt-get install -y -q libcurl4-openssl-dev libsecret-1-dev gnome-keyring dbus-x11 clang-19 lld-19 patchelf mesa-vulkan-drivers libwayland-dev libfreetype-dev \
  libharfbuzz-dev libfontconfig-dev libxkbcommon-dev libxkbcommon-x11-dev libxcb1-dev libxcb-randr0-dev \
  libxcb-xfixes0-dev libxcb-shape0-dev xvfb openbox picom hsetroot x11-utils xdotool xclip imagemagick fonts-inter
work=$(mktemp -d); cd "$work"
curl -fsSL -o wgpu.zip https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.0.0/wgpu-linux-x86_64-release.zip
echo "cf614af80f23c6364a13f6569e7ae4ca7367ebf6062e3d3d6e80e205264636b4  wgpu.zip" | sha256sum -c
unzip -q wgpu.zip
sudo cp -r include/webgpu /usr/local/include/
sudo cp lib/libwgpu_native.so /usr/local/lib/
sudo ldconfig
curl -fsSL -o install.sh https://raw.githubusercontent.com/anomalyco/blood/v0.0.26/tools/install/install.sh
sh install.sh --version 0.0.26
echo "$HOME/.blood/bin" >> "$GITHUB_PATH"
