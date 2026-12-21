#!/usr/bin/env bash
# Fetch the pinned engine and build it for Apple Silicon.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/engine.env"
src="$root/third_party/audio.cpp"

[[ "$(uname -s)" == Darwin ]] || { echo "Only macOS on Apple Silicon is packaged so far." >&2; exit 1; }

if [[ ! -d "$src/.git" ]]; then
  git clone --depth 1 --branch "$ENGINE_TAG" "$ENGINE_REPO" "$src"
elif [[ "$(git -C "$src" rev-parse HEAD)" != "$ENGINE_SHA" ]]; then
  git -C "$src" fetch --depth 1 origin "refs/tags/$ENGINE_TAG:refs/tags/$ENGINE_TAG"
  git -C "$src" checkout --detach "$ENGINE_TAG"
fi
head="$(git -C "$src" rev-parse HEAD)"
[[ "$head" == "$ENGINE_SHA" ]] || { echo "Engine $ENGINE_TAG is $head, expected $ENGINE_SHA." >&2; exit 1; }
[[ -z "$(git -C "$src" status --porcelain --untracked-files=no)" ]] || { echo "Engine source has local changes." >&2; exit 1; }

# arm64 is explicit: under a translated (Rosetta) shell the default is an Intel binary that works but runs slowly.
# Native CPU tuning is off so a package built on one Mac runs on every Apple Silicon Mac.
for target in audiocpp_server audiocpp_cli; do
  "$src/scripts/build_metal.sh" --deployment-build --build-type Release --archs arm64 \
    --deployment-target "$MACOS_MIN" --native-cpu OFF \
    --model-set custom --models "$ENGINE_MODELS" --target "$target" --build-dir "$root/build/engine"
  archs="$(lipo -archs "$root/build/engine/bin/$target")"
  [[ "$archs" == arm64 ]] || { echo "$target was built for '$archs', expected arm64." >&2; exit 1; }
done
