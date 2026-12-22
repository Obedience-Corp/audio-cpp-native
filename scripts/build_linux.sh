#!/usr/bin/env bash
# Build the pinned engine for Linux x86-64 in a container: scripts/build_linux.sh cuda|vulkan|cpu
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
backend="${1:-}"
base="docker.io/ubuntu:24.04"
case "$backend" in
  cuda) base="docker.io/nvidia/cuda:12.9.2-devel-ubuntu24.04" ;; # the driver must support CUDA 12
  vulkan|cpu) ;;
  *) echo "Usage: build_linux.sh cuda|vulkan|cpu" >&2; exit 1 ;;
esac
source "$root/scripts/source.sh"
out="$root/build/linux-$backend"
image="audio-cpp-native-build:$backend"
docker build -f "$root/scripts/linux.Dockerfile" \
  --build-arg "BASE=$base" --build-arg "BACKEND=$backend" --build-arg "MODELS=$ENGINE_MODELS" \
  --build-arg "JOBS=${JOBS:-8}" -t "$image" "$src"
mkdir -p "$out"
container="$(docker create "$image" none)"
trap 'docker rm "$container" >/dev/null' EXIT
docker cp "$container:/." "$out"
echo "$ENGINE_SHA" > "$out/ENGINE_SHA"
ls "$out/bin"
