# audio-cpp-native

A pinned, checksummed build of [audio.cpp](https://github.com/0xShug0/audio.cpp), packaged so
[Obey Voice](https://github.com/Obedience-Corp/obey-voice) can narrate with Drama 3 and make sound effects
with MOSS-SoundEffect v2. Native code only: no Python at runtime.

You would not normally use this directly. Obey Voice downloads the package and the models.

## What it ships

One package per platform:

| Package | Runs on |
| --- | --- |
| `audio-cpp-native-darwin-arm64` | Apple Silicon Macs (Metal), macOS 14 or newer |
| `audio-cpp-native-linux-amd64-cuda` | x86-64 Linux with an NVIDIA card and a driver that supports CUDA 12 |
| `audio-cpp-native-linux-amd64-vulkan` | x86-64 Linux with another graphics card |
| `audio-cpp-native-linux-amd64-cpu` | x86-64 Linux without a usable graphics card |

The Linux packages need glibc 2.39 or newer (Ubuntu 24.04, Fedora 40, Arch). There is no Windows package yet, though
the engine supports it.

```text
audio-cpp-native-<platform>/
  bin/audiocpp_server   speech and sound over HTTP, on a local port or a private Unix socket
  bin/audiocpp_cli      one-shot generation
  models.json           the models it was tested with: pinned URLs, sizes, SHA-256, licenses
  bin/*.so*             Linux only: the engine's own libraries, and NVIDIA's CUDA runtime in the cuda package
  licenses/             engine and dependency licenses
  install.json          versions and binary checksums
  SHA256SUMS
```

Model files are separate downloads: Drama 3 is 24.6 GB, MOSS-SoundEffect v2 is 4.0 GB.

## Build

On a Mac this needs Xcode command line tools with the Metal compiler, CMake, Ninja and `just`.

```bash
just build
just package
just smoke                             # unpacks the tarball elsewhere and runs it
just smoke speech path/to/drama3.gguf  # also speaks a line
just smoke sound path/to/moss.gguf     # also makes a sound
```

On Linux it needs Docker and `just`. The build runs in a container; the smoke check runs on the machine itself.
`cuda` below can also be `vulkan` or `cpu`:

```bash
just build-linux cuda
just package cuda
just smoke cuda speech path/to/drama3.gguf   # CPU_LAYERS=24 for a 16 GB card
```

On the CPU, or with some layers there, always pass `moe_cpu_expert_mmap=true` as the smoke check does. The CPU
package then needs about 7 GB of memory plus whatever file cache is free; without it, over 23 GB.

The engine version lives in `engine.env`. Model versions live in `models.json`. After changing either, run all three
smoke checks.

## Model licenses

- **Drama 3:** Fish Audio Community License 1.0. Commercial use is free under $500,000 total yearly revenue.
  Products that use it must show "Built with Fish Audio". Hosted text-to-speech services and cloning someone without
  their consent are not allowed.
- **MOSS-SoundEffect v2:** Apache-2.0.
