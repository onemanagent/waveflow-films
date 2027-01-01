#!/usr/bin/env bash
# Copies the program, ffmpeg, the CPU part of Open Image Denoise, the software Vulkan driver and the libraries they load (all but glibc) into one folder.
set -euo pipefail
film="$1" ffmpeg="$2" oidn="$3" out="$4"
rm -rf "$out"; mkdir -p "$out/lib"
cp "$film" "$out/waveflow3d"; cp "$ffmpeg" "$out/ffmpeg"
mkdir "$out/oidn"; cp -L "$oidn/bin/oidnDenoise" "$oidn"/lib/libOpenImageDenoise.so.2 "$oidn"/lib/libOpenImageDenoise_core.so.* "$oidn"/lib/libOpenImageDenoise_device_cpu.so.* "$oidn"/lib/libtbb.so.12 "$out/oidn/"
lvp=$(find /usr/lib/x86_64-linux-gnu -name 'libvulkan_lvp.so' | head -1); vk=/usr/lib/x86_64-linux-gnu/libvulkan.so.1
cp -L "$lvp" "$vk" "$out/lib/"
for f in "$film" "$ffmpeg" "$lvp" "$vk"; do ldd "$f"; done | awk '$2=="=>" && $3 ~ /^\// {print $3}' | sort -u |
  grep -Ev '/(libc|libm|libdl|librt|libpthread|libmvec|ld-linux[^/]*)\.so' | while read -r l; do [ -e "$out/lib/${l##*/}" ] || cp -L "$l" "$out/lib/"; done
for w in /usr/local/lib/libwgpu*.so; do [ ! -e "$w" ] || cp -L "$w" "$out/lib/"; done
api=$(python3 -I -c "import json,glob;print(json.load(open(sorted(glob.glob('/usr/share/vulkan/icd.d/lvp_icd*.json'))[0]))['ICD']['api_version'])")
printf '{"file_format_version":"1.0.0","ICD":{"library_path":"./lib/libvulkan_lvp.so","api_version":"%s"}}\n' "$api" > "$out/lvp.json"
du -sh "$out"
