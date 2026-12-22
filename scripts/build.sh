#!/usr/bin/env bash
# Fetch the pinned engine and build it for Apple Silicon.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
[[ "$(uname -s)" == Darwin ]] || { echo "On Linux use: just build-linux cuda|vulkan|cpu" >&2; exit 1; }
source "$root/scripts/source.sh"

# arm64 is explicit: under a translated (Rosetta) shell the default is an Intel binary that works but runs slowly.
# Native CPU tuning is off so a package built on one Mac runs on every Apple Silicon Mac.
for target in audiocpp_server audiocpp_cli; do
  "$src/scripts/build_metal.sh" --deployment-build --build-type Release --archs arm64 \
    --deployment-target "$MACOS_MIN" --native-cpu OFF \
    --model-set custom --models "$ENGINE_MODELS" --target "$target" --build-dir "$root/build/engine"
  archs="$(lipo -archs "$root/build/engine/bin/$target")"
  [[ "$archs" == arm64 ]] || { echo "$target was built for '$archs', expected arm64." >&2; exit 1; }
done
