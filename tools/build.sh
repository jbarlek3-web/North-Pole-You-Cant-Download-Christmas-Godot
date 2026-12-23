#!/bin/sh
# Builds build/web and build/windows.
cd "$(dirname "$0")/.."
tools/godot.sh --headless --import >/dev/null 2>&1
tools/godot.sh --headless --export-release "Web" build/web/index.html 2>&1 | grep -iE "error" 
tools/godot.sh --headless --export-release "Windows" "build/windows/North Pole.exe" 2>&1 | grep -iE "error"
# Godot puts the project name in a JS string; keep apostrophes out of the cache key
sed -i "s/^const CACHE_PREFIX = .*/const CACHE_PREFIX = 'north-pole-world-';/" build/web/index.service.worker.js
node --check build/web/index.service.worker.js && ls -la build/web build/windows | awk '{print $5,$9,$10}'
