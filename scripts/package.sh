#!/usr/bin/env bash
# Pack a build into dist/. Model files are never included.
#   scripts/package.sh                   the macOS build
#   scripts/package.sh cuda|vulkan|cpu   that Linux x86-64 build
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/engine.env"
src="$root/third_party/audio.cpp"
backend="${1:-metal}"
case "$backend" in
  metal) os=darwin; arch=arm64; bin="$root/build/engine/bin"; name="audio-cpp-native-darwin-arm64"; rebuild="just build" ;;
  cuda|vulkan|cpu) os=linux; arch=amd64; bin="$root/build/linux-$backend/bin"; name="audio-cpp-native-linux-amd64-$backend"; rebuild="just build-linux $backend" ;;
  *) echo "Usage: package.sh [cuda|vulkan|cpu]" >&2; exit 1 ;;
esac
fail() { echo "$1" >&2; exit 1; }
if command -v sha256sum >/dev/null; then sum=(sha256sum); else sum=(shasum -a 256); fi

[[ "$(git -C "$src" rev-parse HEAD)" == "$ENGINE_SHA" ]] || fail "Engine source is not the pinned commit; run '$rebuild'."
for b in audiocpp_server audiocpp_cli; do
  [[ -x "$bin/$b" ]] || fail "Missing $b; run '$rebuild'."
done
if [[ "$os" == darwin ]]; then
  for b in audiocpp_server audiocpp_cli; do
    [[ "$(lipo -archs "$bin/$b")" == arm64 ]] || fail "$b is not an arm64 binary."
    version="$("$bin/$b" --version)"
    [[ "$version" == *"${ENGINE_SHA:0:7}"* ]] || fail "$b was not built from the pinned commit; run '$rebuild'."
    if otool -L "$bin/$b" | tail -n +2 | grep -vE '^\s+(/usr/lib/|/System/Library/)'; then
      fail "$b needs the libraries above, which other Macs do not have."
    fi
  done
else
  # The engine source has no .git inside the build container, so --version cannot name the commit there.
  [[ "$(cat "$bin/../ENGINE_SHA")" == "$ENGINE_SHA" ]] || fail "The build is not from the pinned commit; run '$rebuild'."
  # Only glibc, libstdc++ and the graphics driver's own libraries may come from the user's system.
  needed="$(for f in "$bin"/*; do readelf -d "$f" 2>/dev/null; done | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p' | sort -u)"
  for lib in $needed; do
    case "$lib" in
      libc.so.6|libm.so.6|libstdc++.so.6|libgcc_s.so.1|ld-linux-x86-64.so.2|libpthread.so.0|libdl.so.2|librt.so.1) ;;
      libvulkan.so.1) [[ "$backend" == vulkan ]] || fail "The $backend build needs Vulkan." ;;
      libcuda.so.1) [[ "$backend" == cuda ]] || fail "The $backend build needs CUDA." ;;
      *) [[ -e "$bin/$lib" ]] || fail "The build needs $lib, which is not in the package." ;;
    esac
  done
  [[ "$backend" == cpu || -e "$bin/libggml-$backend.so" ]] || fail "The build has no $backend support."
fi

stage="$(mktemp -d "${TMPDIR:-/tmp}/audio-cpp-native.XXXXXX")"
out="$stage/$name"
mkdir -p "$out/bin" "$out/licenses" "$root/dist"
if [[ "$os" == darwin ]]; then
  cp "$bin/audiocpp_server" "$bin/audiocpp_cli" "$out/bin/"
else
  # Real files, not links: installers often refuse links in an archive, and SHA256SUMS would not cover them.
  cp -L "$bin"/* "$out/bin/"
  if [[ "$backend" == cuda ]]; then cp "$bin/../CUDA-EULA.txt" "$out/licenses/"; fi
fi
cp "$root/models.json" "$out/"
cp "$src/LICENSE" "$out/licenses/audio.cpp.txt"
for dep in cJSON cpp-httplib ggml libyaml lz4 sentencepiece utf8proc; do
  found="$(find "$src/external/$dep" -maxdepth 1 -iname 'LICENSE*' | head -1)"
  [[ -n "$found" ]] || { echo "No license file for $dep in the engine source." >&2; exit 1; }
  cp "$found" "$out/licenses/$dep.txt"
done
# The engine vendors this from llama.cpp without its license file. llama.cpp is MIT, by the same authors as ggml.
{ echo "llama_tokenizer is adapted from llama.cpp (https://github.com/ggml-org/llama.cpp), under this license:"; echo; cat "$src/external/ggml/LICENSE"; } > "$out/licenses/llama_tokenizer.txt"

commit="$(git -C "$root" rev-parse HEAD)"
[[ -z "$(git -C "$root" status --porcelain)" ]] || commit="$commit-dirty"
sha() { "${sum[@]}" "$1" | cut -d' ' -f1; }
if [[ "$os" == darwin ]]; then os_min="\"macos_min\": \"$MACOS_MIN\""; else os_min="\"glibc_min\": \"$GLIBC_MIN\""; fi
cat > "$out/install.json" <<J
{
  "schema": "audio-cpp-native.install.v1",
  "product": "audio-cpp-native",
  "repo_commit": "$commit",
  "engine_repo": "$ENGINE_REPO",
  "engine_tag": "$ENGINE_TAG",
  "engine_sha": "$ENGINE_SHA",
  "engine_models": "$ENGINE_MODELS",
  "os": "$os",
  "arch": "$arch",
  $os_min,
  "backend_hint": "$backend",
  "bin": {
    "server": {"path": "bin/audiocpp_server", "sha256": "$(sha "$out/bin/audiocpp_server")"},
    "cli": {"path": "bin/audiocpp_cli", "sha256": "$(sha "$out/bin/audiocpp_cli")"}
  },
  "models": "models.json"
}
J
(cd "$out" && find . -type f ! -name SHA256SUMS | sort | sed 's|^\./||' | tr '\n' '\0' | xargs -0 "${sum[@]}" > SHA256SUMS)
COPYFILE_DISABLE=1 tar -C "$stage" -czf "$root/dist/$name.tar.gz" "$name"
(cd "$root/dist" && "${sum[@]}" "$name.tar.gz" | tee "$name.tar.gz.sha256")
