# Builds the pinned engine for Linux x86-64. Called by scripts/build_linux.sh with the engine source as context.
# Ubuntu 24.04 sets the oldest glibc the package runs on (2.39).
ARG BASE=docker.io/ubuntu:24.04
FROM ${BASE} AS build
ARG BACKEND MODELS JOBS=8
RUN apt-get update && apt-get install -y --no-install-recommends gcc-14 g++-14 cmake ninja-build git ca-certificates \
      $([ "$BACKEND" = vulkan ] && echo glslc libvulkan-dev spirv-headers) && rm -rf /var/lib/apt/lists/*
ENV CC=gcc-14 CXX=g++-14 CUDAHOSTCXX=g++-14
WORKDIR /src
# NCCL only helps several GPUs work together, and few machines have it installed.
COPY . .
RUN git config --global --add safe.directory /src && cmake -S . -B /build -G Ninja \
      -DCMAKE_BUILD_TYPE=Release -DAUDIOCPP_DEPLOYMENT_BUILD=ON \
      -DAUDIOCPP_MODEL_SET=custom "-DAUDIOCPP_MODELS=$MODELS" \
      -DENGINE_ENABLE_CPU_ALL_VARIANTS=ON -DENGINE_ENABLE_OPENMP=ON \
      -DENGINE_ENABLE_CUDA=$([ "$BACKEND" = cuda ] && echo ON || echo OFF) \
      -DGGML_CUDA_NCCL=OFF \
      -DENGINE_ENABLE_CUDA_GRAPHS=$([ "$BACKEND" = cuda ] && echo ON || echo OFF) \
      -DENGINE_ENABLE_VULKAN=$([ "$BACKEND" = vulkan ] && echo ON || echo OFF) \
      -DCMAKE_EXE_LINKER_FLAGS=-Wl,--allow-shlib-undefined \
    && cmake --build /build --parallel "$JOBS" --target audiocpp_server --target audiocpp_cli
# Everything goes in one directory because the binaries look for libraries beside themselves.
RUN mkdir -p /out/bin && cp /build/bin/audiocpp_server /build/bin/audiocpp_cli /out/bin/ \
    && find /build -name '*.so*' -exec cp -P {} /out/bin/ \; \
    && cp -L /usr/lib/x86_64-linux-gnu/libgomp.so.1 /out/bin/ \
    && if [ "$BACKEND" = cuda ]; then \
         for l in libcudart libcublas libcublasLt; do cp -L /usr/local/cuda/lib64/$l.so.12 /out/bin/; done; \
         cp -L /usr/share/doc/libcublas-12-9/copyright /out/CUDA-EULA.txt; fi \
    && strip --strip-unneeded /out/bin/audiocpp_* /out/bin/libggml*
FROM scratch
COPY --from=build /out/ /
