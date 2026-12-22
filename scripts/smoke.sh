#!/usr/bin/env bash
# Unpack the tarball somewhere unrelated and prove it runs there.
# On Linux put the backend first: scripts/smoke.sh cuda|vulkan|cpu ...
#   scripts/smoke.sh                       checksums, architecture, GPU
#   scripts/smoke.sh speech <drama3.gguf>  also speaks one line through the server on a private socket
#   scripts/smoke.sh sound <moss.gguf>     also makes one short sound through the CLI
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
backend=metal
case "${1:-}" in cuda|vulkan|cpu) backend="$1"; shift ;; esac
if [[ "$backend" == metal ]]; then name=audio-cpp-native-darwin-arm64; else name="audio-cpp-native-linux-amd64-$backend"; fi
tar="${PACKAGE:-$root/dist/$name.tar.gz}"
bytes() { wc -c < "$1" | tr -d ' '; }
fail() { echo "$1" >&2; exit 1; }
kind="${1:-}"; model="${2:-}"
case "$kind" in ""|speech|sound) ;; *) echo "Unknown check: $kind (use speech or sound)" >&2; exit 1 ;; esac
[[ -z "$kind" || -f "$model" ]] || { echo "Model file not found: $model" >&2; exit 1; }

# /tmp, not TMPDIR: a Unix socket path is limited to about 100 characters.
work="$(mktemp -d "/tmp/acn smoke.XXXXXX")"
tar -xzf "$tar" -C "$work"
pkg="$work/$name"
if command -v sha256sum >/dev/null; then sum=(sha256sum); else sum=(shasum -a 256); fi
(cd "$pkg" && "${sum[@]}" -c SHA256SUMS >/dev/null) || fail "Checksums do not match."
echo "checksums ok"
if [[ "$backend" == metal ]]; then
  [[ "$(lipo -archs "$pkg/bin/audiocpp_server")" == arm64 ]] || fail "Not an arm64 build."
fi
# Read each command's whole output before searching it: with pipefail, grep -q closing early looks like a failure.
devices="$(cd / && "$pkg/bin/audiocpp_server" --list-devices --json 2>"$work/devices.log")" || { tail -5 "$work/devices.log" >&2; exit 1; }
grep -q "\"backend\":\"$backend\"" <<<"$devices" || fail "No $backend device found."
echo "$backend device ok"

if [[ "$kind" == sound ]]; then
  (cd / && "$pkg/bin/audiocpp_cli" --task gen --family moss_soundeffect --backend "$backend" --model "$model" \
    --text "A dog barking." --request-option duration_sec=2 --request-option num_steps=20 --request-option seed=1 \
    --out "$work/sound.wav") > "$work/sound.log" 2>&1 || { tail -20 "$work/sound.log" >&2; exit 1; }
  echo "sound ok: $work/sound.wav ($(bytes "$work/sound.wav") bytes)"
  exit 0
fi

# The server refuses to start without a model.
[[ "$kind" == speech ]] || { echo "server not checked: needs 'speech <gguf>'"; exit 0; }
sock="$work/s.sock"
# Layers on the CPU read the model file's own pages. Without mmap the engine copies them, which can run a machine
# out of memory: the CPU backend then needs over 23 GB instead of about 7.
layers="${CPU_LAYERS:-0}"
if [[ "$backend" == cpu ]]; then layers=40; fi
(cd / && exec "$pkg/bin/audiocpp_server" --host "unix:$sock" --backend "$backend" --no-ui \
  --model "$model" --family fish_drama3 --model-id drama-3 --task tts --mode streaming \
  --threads "${THREADS:-8}" --session-option "moe_cpu_expert_layers=$layers" \
  --session-option moe_cpu_expert_mmap=true --session-option fish_drama3.context_length=4096) > "$work/server.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
until curl -sf --unix-socket "$sock" http://localhost/health >/dev/null; do
  kill -0 "$pid" 2>/dev/null || { echo "Server exited:" >&2; tail -20 "$work/server.log" >&2; exit 1; }
  sleep 0.5
done
echo "server on private socket ok"
curl -sSf --unix-socket "$sock" http://localhost/v1/audio/speech -H 'Content-Type: application/json' \
  -d '{"model":"drama-3","input":"[sighs] Fine. The package works.","seed":1}' -o "$work/speech.wav"
[[ "$(head -c 4 "$work/speech.wav")" == RIFF ]] || { echo "Server did not return a WAV." >&2; exit 1; }
echo "speech ok: $work/speech.wav ($(bytes "$work/speech.wav") bytes)"
