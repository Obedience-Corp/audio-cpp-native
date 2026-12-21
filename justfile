# Native audio.cpp package for Obey Voice. No Python at runtime.

[private]
default:
    @just --list --unsorted

# Fetch the pinned engine and build it for Apple Silicon
build:
    scripts/build.sh

# Pack the build into dist/ (no model files)
package:
    scripts/package.sh

# Unpack and run the package elsewhere; add "speech <gguf>" or "sound <gguf>" to generate audio
smoke *args:
    scripts/smoke.sh {{args}}
