#!/usr/bin/env bash
# Builds the film program on Ubuntu 24.04 and packs it with every library it loads into bundle/,
# so the machines that draw need no installs. Usage: scripts/build.sh <empty work folder>
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"; work="$1"; mkdir -p "$work"
BLOODSHOT=5010e684d7e6e9b88bf018bb15b43722c033cc2a
sudo apt-get update -q
sudo apt-get install -qy --no-install-recommends clang-20 zlib1g-dev rsync unzip xz-utils libfribidi-dev libfreetype-dev libharfbuzz-dev \
  libfontconfig-dev libpng-dev libcairo2-dev libexif-dev libglu1-mesa-dev libicu-dev pkg-config libwayland-dev libxcb1-dev libxkbcommon-dev \
  glslc libvulkan1 mesa-vulkan-drivers
get() { curl -fsSL --retry 3 -o "$work/$3" "$1"; echo "$2  $work/$3" | sha256sum -c -; }
get https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/download/autobuild-2026-11-30-12-45/ffmpeg-n8.1.3-1018-g945159fc5b-linux64-gpl-shared-8.1.tar.xz e74164b65c9ea1487ace76af2c1ff7b3b1476bd4d62bd584b0fd986e0a8f3222 ff.tar.xz
get https://github.com/gfx-rs/wgpu-native/releases/download/v29.0.1.1/wgpu-linux-x86_64-release.zip 95a4d90c071005a98d03eab348beaa6b07e16eb00d1dcdb9f8348f75eb97ec5a wgpu.zip
mkdir -p "$work/ff" "$work/wgpu"
tar -xJf "$work/ff.tar.xz" -C "$work/ff" --strip-components=1
unzip -q "$work/wgpu.zip" -d "$work/wgpu"
for d in ff wgpu; do sudo cp -r "$work/$d/include/." /usr/local/include/; sudo cp -a "$work/$d"/lib/*.so* /usr/local/lib/; done
sudo ldconfig
git init -q "$work/src"
git -C "$work/src" fetch -q --depth 1 https://github.com/anomalyco/bloodshot "$BLOODSHOT"
git -C "$work/src" checkout -q FETCH_HEAD
mkdir -p "$work/src/src/examples/flagship/waveflow3d"; cp "$here/films/waveflow3d/main.blood" "$work/src/src/examples/flagship/waveflow3d/"
install -d -m 700 "$work/cache"
export PATH="$work/ff/bin:$PATH" CC=clang-20 BLOOD_CC=/usr/bin/clang-20 WGPU_HOME="$work/wgpu" BLOOD_CACHE_DIR="$work/cache"
cd "$work/src"
bash scripts/install-toolchain.sh
./scripts/bloodshot build waveflow3d
bash "$here/scripts/pack.sh" "$work/src/target/waveflow3d" "$work/ff/bin/ffmpeg" "$here/bundle"
