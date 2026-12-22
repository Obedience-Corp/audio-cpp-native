# Native audio.cpp package for Obey Voice. No Python at runtime.

[private]
default:
    @just --list --unsorted

# Fetch the pinned engine and build it for Apple Silicon
build:
    scripts/build.sh

# Build for Linux x86-64 in Docker: cuda, vulkan or cpu
build-linux backend:
    scripts/build_linux.sh {{backend}}

# Pack the macOS build into dist/, or name a Linux build: cuda, vulkan or cpu (no model files)
package backend="metal":
    scripts/package.sh {{backend}}

# Unpack and run the package elsewhere; on Linux name the backend first; add "speech <gguf>" or "sound <gguf>" to generate audio
smoke *args:
    scripts/smoke.sh {{args}}
