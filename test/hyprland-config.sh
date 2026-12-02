#!/usr/bin/env bash
# Check the managed config with the installed Hyprland, without starting a desktop.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
command -v Hyprland >/dev/null || { echo "Hyprland required" >&2; exit 2; }
[ "$(id -u)" -ne 0 ] || { echo "Run as a regular user" >&2; exit 2; }
test_home=$(mktemp -d)
trap 'rm -rf "$test_home"' EXIT
mkdir -p "$test_home/.config/hypr" "$test_home/runtime/hypr"
chmod 700 "$test_home/runtime"
cp "$repo/dot_config/hypr/create_local.lua" "$test_home/.config/hypr/local.lua"
env HOME="$test_home" XDG_RUNTIME_DIR="$test_home/runtime" \
    Hyprland --verify-config --config "$repo/dot_config/hypr/hyprland.lua" > "$test_home/result" 2>&1
cat "$test_home/result"
grep -qx 'config ok' "$test_home/result"
echo "PASS: installed Hyprland accepts the managed Lua config"
