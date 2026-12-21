#!/usr/bin/env bash
# Unpack the tarball somewhere unrelated and prove it runs there.
#   scripts/smoke.sh                       checksums, version, Metal device, server over a private socket
#   scripts/smoke.sh speech <drama3.gguf>  also speaks one line through the server
#   scripts/smoke.sh sound <moss.gguf>     also makes one short sound through the CLI
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tar="$root/dist/audio-cpp-native-darwin-arm64.tar.gz"
kind="${1:-}"; model="${2:-}"
[[ -z "$kind" || -f "$model" ]] || { echo "Model file not found: $model" >&2; exit 1; }

# /tmp, not TMPDIR: a Unix socket path is limited to about 100 characters.
work="$(mktemp -d "/tmp/acn smoke.XXXXXX")"
tar -xzf "$tar" -C "$work"
pkg="$work/audio-cpp-native-darwin-arm64"
(cd "$pkg" && shasum -a 256 -c SHA256SUMS >/dev/null) && echo "checksums ok"
[[ "$(lipo -archs "$pkg/bin/audiocpp_server")" == arm64 ]] && echo "arm64 ok"
# Read each command's whole output before searching it: with pipefail, grep -q closing early looks like a failure.
devices="$(cd / && "$pkg/bin/audiocpp_server" --list-devices 2>&1)"
grep -q '^MTL:0' <<<"$devices" && echo "Metal device ok"

if [[ "$kind" == sound ]]; then
  (cd / && "$pkg/bin/audiocpp_cli" --task gen --family moss_soundeffect --backend metal --model "$model" \
    --text "A dog barking." --request-option duration_sec=2 --request-option num_steps=20 --request-option seed=1 \
    --out "$work/sound.wav") > "$work/sound.log" 2>&1 || { tail -20 "$work/sound.log" >&2; exit 1; }
  echo "sound ok: $work/sound.wav ($(stat -f %z "$work/sound.wav") bytes)"
  exit 0
fi

args=()
[[ "$kind" != speech ]] || args=(--model "$model" --family fish_drama3 --model-id drama-3 --task tts --mode streaming \
  --session-option moe_cpu_expert_layers=0)
sock="$work/s.sock"
(cd / && exec "$pkg/bin/audiocpp_server" --host "unix:$sock" --backend metal --no-ui ${args[@]+"${args[@]}"}) > "$work/server.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
until curl -sf --unix-socket "$sock" http://localhost/health >/dev/null; do
  kill -0 "$pid" 2>/dev/null || { echo "Server exited:" >&2; tail -20 "$work/server.log" >&2; exit 1; }
  sleep 0.5
done
echo "server on private socket ok"
if [[ "$kind" == speech ]]; then
  curl -sSf --unix-socket "$sock" http://localhost/v1/audio/speech -H 'Content-Type: application/json' \
    -d '{"model":"drama-3","input":"[sighs] Fine. The package works.","seed":1}' -o "$work/speech.wav"
  [[ "$(head -c 4 "$work/speech.wav")" == RIFF ]] || { echo "Server did not return a WAV." >&2; exit 1; }
  echo "speech ok: $work/speech.wav ($(stat -f %z "$work/speech.wav") bytes)"
fi
