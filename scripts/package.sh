#!/usr/bin/env bash
# Pack the built engine into dist/audio-cpp-native-darwin-arm64.tar.gz. Model files are never included.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
source "$root/engine.env"
src="$root/third_party/audio.cpp"
bin="$root/build/engine/bin"
name="audio-cpp-native-darwin-arm64"

[[ "$(git -C "$src" rev-parse HEAD)" == "$ENGINE_SHA" ]] || { echo "Engine source is not the pinned commit; run 'just build'." >&2; exit 1; }
for b in audiocpp_server audiocpp_cli; do
  [[ -x "$bin/$b" ]] || { echo "Missing $b; run 'just build'." >&2; exit 1; }
  [[ "$(lipo -archs "$bin/$b")" == arm64 ]] || { echo "$b is not an arm64 binary." >&2; exit 1; }
  version="$("$bin/$b" --version)"
  [[ "$version" == *"${ENGINE_SHA:0:7}"* ]] || { echo "$b was not built from the pinned commit; run 'just build'." >&2; exit 1; }
  if otool -L "$bin/$b" | tail -n +2 | grep -vE '^\s+(/usr/lib/|/System/Library/)'; then
    echo "$b needs the libraries above, which other Macs do not have." >&2; exit 1
  fi
done

stage="$(mktemp -d "${TMPDIR:-/tmp}/audio-cpp-native.XXXXXX")"
out="$stage/$name"
mkdir -p "$out/bin" "$out/licenses" "$root/dist"
cp "$bin/audiocpp_server" "$bin/audiocpp_cli" "$out/bin/"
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
sha() { shasum -a 256 "$1" | cut -d' ' -f1; }
cat > "$out/install.json" <<J
{
  "schema": "audio-cpp-native.install.v1",
  "product": "audio-cpp-native",
  "repo_commit": "$commit",
  "engine_repo": "$ENGINE_REPO",
  "engine_tag": "$ENGINE_TAG",
  "engine_sha": "$ENGINE_SHA",
  "engine_models": "$ENGINE_MODELS",
  "os": "darwin",
  "arch": "arm64",
  "macos_min": "$MACOS_MIN",
  "backend_hint": "metal",
  "bin": {
    "server": {"path": "bin/audiocpp_server", "sha256": "$(sha "$out/bin/audiocpp_server")"},
    "cli": {"path": "bin/audiocpp_cli", "sha256": "$(sha "$out/bin/audiocpp_cli")"}
  },
  "models": "models.json"
}
J
(cd "$out" && find . -type f ! -name SHA256SUMS | sort | sed 's|^\./||' | tr '\n' '\0' | xargs -0 shasum -a 256 > SHA256SUMS)
COPYFILE_DISABLE=1 tar -C "$stage" -czf "$root/dist/$name.tar.gz" "$name"
(cd "$root/dist" && shasum -a 256 "$name.tar.gz" | tee "$name.tar.gz.sha256")
