<h1 align="center">audio-cpp-native</h1>

<p align="center">
  <strong>Expressive speech and sound effects, running natively on your own machine.</strong><br>
  Pinned, checksummed <a href="https://github.com/0xShug0/audio.cpp">audio.cpp</a> builds for
  <a href="https://github.com/Obedience-Corp/obey-voice">Obey Voice</a>. No Python at runtime.
</p>

<p align="center">
  <a href="https://github.com/Obedience-Corp/audio-cpp-native/releases/latest"><img src="https://img.shields.io/github/v/release/Obedience-Corp/audio-cpp-native?color=1ABC9C" alt="Latest release"></a>
  <a href="https://github.com/0xShug0/audio.cpp/tree/v0.9.9"><img src="https://img.shields.io/badge/engine-audio.cpp%20v0.9.9-FF6F3C" alt="Engine: audio.cpp v0.9.9"></a>
  <a href="#packages"><img src="https://img.shields.io/badge/platforms-macOS%20%7C%20Linux-555" alt="Platforms: macOS and Linux"></a>
  <a href="#packages"><img src="https://img.shields.io/badge/GPU-Metal%20%7C%20CUDA%20%7C%20Vulkan-2EA44F" alt="GPU: Metal, CUDA and Vulkan"></a>
  <a href="#models"><img src="https://img.shields.io/badge/voice-Built%20with%20Fish%20Audio-3775A9" alt="Voice: Built with Fish Audio"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-blue" alt="License: Apache-2.0"></a>
  <a href="https://github.com/Obedience-Corp/festival"><img src="https://img.shields.io/badge/built%20with-Festival-7c3aed.svg" alt="Built with Festival"></a>
</p>

<p align="center">
  Voices that laugh, sigh, whisper and sing · animal and scene sounds from a description
</p>

<p align="center">
  <a href="#packages">Packages</a> ·
  <a href="#use-it-with-obey-voice">Use it</a> ·
  <a href="#models">Models</a> ·
  <a href="#build">Build</a> ·
  <a href="#built-with-festival">Festival</a>
</p>

## Packages

Download one from the [latest release](https://github.com/Obedience-Corp/audio-cpp-native/releases/latest):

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

**Tested with real speech** on an Apple M4 Max (Metal), an RTX 5060 Ti 16 GB (CUDA and Vulkan) and a Ryzen 9 3900X
(CPU). Vulkan has not been tried on an AMD or Intel card, and sound effects have not been run on Linux.

## Use it with Obey Voice

1. Download and unpack the package for your machine. This uses the default models folder; change `models` if you moved
   yours.

   ```bash
   package=audio-cpp-native-darwin-arm64   # or a Linux one from the table above
   models=~/.cache/obey-voice/models
   curl -fLO "https://github.com/Obedience-Corp/audio-cpp-native/releases/latest/download/$package.tar.gz"
   curl -fLO "https://github.com/Obedience-Corp/audio-cpp-native/releases/latest/download/$package.tar.gz.sha256"
   shasum -a 256 -c "$package.tar.gz.sha256"   # sha256sum -c on Linux
   mkdir -p "$models/audio-cpp"
   tar -xzf "$package.tar.gz" -C "$models/audio-cpp" --strip-components=1
   ```

2. Download the Drama 3 model into `drama-3` in the same folder.
3. Add a voice from a short recording.

The [Obey Voice narration guide](https://github.com/Obedience-Corp/obey-voice/blob/main/docs/narration.md#expressive-speech-with-drama-3)
covers each step, memory needs, and using the voice in chat. Obey Voice uses this engine for speech; sound effects are
available through `audiocpp_cli` for now.

## Models

Model files are separate downloads. [`models.json`](models.json) pins the exact version and checksum of each.

| Model | Makes | Size | License |
| --- | --- | --- | --- |
| [Drama 3](https://huggingface.co/Jmica/Drama-3-GGUF) | Speech | 24.6 GB | Fish Audio Community License 1.0 |
| [MOSS-SoundEffect v2](https://huggingface.co/audio-cpp/audio.cpp-gguf/tree/main/MOSS-SoundEffect-v2-GGUF) | Sound effects | 4.0 GB | Apache-2.0 |

**Drama 3's license:** commercial use is free under $500,000 total yearly revenue. Products that use it must show
"Built with Fish Audio". Hosted text-to-speech services and cloning someone without their consent are not allowed.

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

## License

The build scripts and docs here are [Apache-2.0](LICENSE), and so is audio.cpp. Each package carries the licenses of
everything inside it, including NVIDIA's for the CUDA runtime. The [models](#models) have their own.

## Built with Festival

This project is planned and built with [Festival](https://github.com/Obedience-Corp/festival), our framework for
running long projects with AI agents. More at [fest.build](https://fest.build).

---

<p align="center">
  Built by <a href="https://obediencecorp.com">Obedience Corp</a> ·
  <a href="https://github.com/Obedience-Corp">GitHub</a>
</p>
