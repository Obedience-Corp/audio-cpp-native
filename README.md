# audio-cpp-native

A pinned, checksummed build of [audio.cpp](https://github.com/0xShug0/audio.cpp), packaged so
[Obey Voice](https://github.com/Obedience-Corp/obey-voice) can narrate with Drama 3 and make sound effects
with MOSS-SoundEffect v2. Native code only: no Python at runtime.

You would not normally use this directly. Obey Voice downloads the package and the models.

## What it ships

```text
audio-cpp-native-darwin-arm64/
  bin/audiocpp_server   speech and sound over HTTP, on a local port or a private Unix socket
  bin/audiocpp_cli      one-shot generation
  models.json           the models it was tested with: pinned URLs, sizes, SHA-256, licenses
  licenses/             engine and dependency licenses
  install.json          versions and binary checksums
  SHA256SUMS
```

Model files are separate downloads: Drama 3 is 24.6 GB, MOSS-SoundEffect v2 is 4.0 GB.

Only macOS on Apple Silicon is packaged. The engine also supports Linux and Windows; those packages do not exist yet.

## Build

Needs Xcode command line tools with the Metal compiler, CMake, Ninja and `just`.

```bash
just build
just package
just smoke                             # unpacks the tarball elsewhere and runs it
just smoke speech path/to/drama3.gguf  # also speaks a line
just smoke sound path/to/moss.gguf     # also makes a sound
```

The engine version lives in `engine.env`. Model versions live in `models.json`. After changing either, run all three
smoke checks.

## Model licenses

- **Drama 3:** Fish Audio Community License 1.0. Commercial use is free under $500,000 total yearly revenue.
  Products that use it must show "Built with Fish Audio". Hosted text-to-speech services and cloning someone without
  their consent are not allowed.
- **MOSS-SoundEffect v2:** Apache-2.0.
