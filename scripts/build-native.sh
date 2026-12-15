#!/usr/bin/env bash
# Builds the native engines the app links or bundles, into ./Vendor (not committed):
#   Vendor/whisper.xcframework   whisper.cpp (speech to text), linked into the app
#   Vendor/bin/llama-server      llama.cpp server (summaries), bundled next to the app
# Needs: cmake (`brew install cmake` or `uv tool install cmake`), Xcode command line tools, Apple Silicon.
# Usage: scripts/build-native.sh        (set WORK=/some/dir to keep the clones between runs)
set -euo pipefail

WHISPER_TAG="${WHISPER_TAG:-v1.9.6}"
LLAMA_TAG="${LLAMA_TAG:-v1.1.1}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="${WORK:-$ROOT/.build-native}"
VENDOR="$ROOT/Vendor"
JOBS="$(sysctl -n hw.ncpu)"

command -v cmake >/dev/null || { echo "cmake not found. Install: brew install cmake" >&2; exit 1; }
[ "$(uname -m)" = "arm64" ] || { echo "Apple Silicon is required." >&2; exit 1; }

COMMON=(-DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DCMAKE_OSX_ARCHITECTURES=arm64
        -DCMAKE_OSX_DEPLOYMENT_TARGET=13.0
        # Apple clang 14 (Xcode 14) does not know -mcpu=native.
        -DGGML_NATIVE=OFF -DGGML_METAL=ON -DGGML_METAL_EMBED_LIBRARY=ON -DGGML_METAL_USE_BF16=OFF)

clone() { # name repo tag
    if [ ! -d "$WORK/$1/.git" ]; then
        mkdir -p "$WORK"
        git clone --quiet --depth 1 --branch "$3" "https://github.com/ggml-org/$2.git" "$WORK/$1"
    fi
}

mkdir -p "$VENDOR/bin"

# ---- whisper.cpp -> static xcframework
clone whisper.cpp whisper.cpp "$WHISPER_TAG"
cmake -S "$WORK/whisper.cpp" -B "$WORK/whisper.cpp/build" "${COMMON[@]}" \
    -DWHISPER_BUILD_EXAMPLES=OFF -DWHISPER_BUILD_TESTS=OFF -DWHISPER_BUILD_SERVER=OFF >/dev/null
cmake --build "$WORK/whisper.cpp/build" -j "$JOBS"

B="$WORK/whisper.cpp/build"
STAGE="$WORK/whisper-stage"
rm -rf "$STAGE" "$VENDOR/whisper.xcframework"
mkdir -p "$STAGE/headers"
libtool -static -o "$STAGE/libwhisper_all.a" \
    "$B/src/libwhisper.a" "$B/ggml/src/libggml.a" "$B/ggml/src/libggml-base.a" "$B/ggml/src/libggml-cpu.a" \
    "$B/ggml/src/ggml-blas/libggml-blas.a" "$B/ggml/src/ggml-metal/libggml-metal.a"
cp "$WORK/whisper.cpp/include/whisper.h" "$WORK/whisper.cpp/ggml/include/"*.h "$STAGE/headers/"
cat > "$STAGE/headers/module.modulemap" <<'MODULEMAP'
module CWhisper {
    header "whisper.h"
    link "c++"
    link framework "Accelerate"
    link framework "Metal"
    link framework "MetalKit"
    link framework "Foundation"
    export *
}
MODULEMAP
xcodebuild -create-xcframework -library "$STAGE/libwhisper_all.a" -headers "$STAGE/headers" \
    -output "$VENDOR/whisper.xcframework" >/dev/null

# ---- llama.cpp -> llama-server (separate process: it cannot share a binary with whisper.cpp, both embed ggml)
clone llama.cpp llama.cpp "$LLAMA_TAG"
cmake -S "$WORK/llama.cpp" -B "$WORK/llama.cpp/build" "${COMMON[@]}" \
    -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_SERVER=ON -DLLAMA_CURL=OFF -DLLAMA_OPENSSL=OFF >/dev/null
cmake --build "$WORK/llama.cpp/build" -j "$JOBS" --target llama-server
cp "$WORK/llama.cpp/build/bin/llama-server" "$VENDOR/bin/llama-server"

echo "Built: $VENDOR"
ls -la "$VENDOR" "$VENDOR/bin"
