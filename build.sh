#!/bin/sh
# Build Mewgenics Android APK in Docker:
#   Clean-Room Lazy JIT APK (no PC copy needed at build time):
#     ./build.sh --lazy
#   Expert AOT APK (static recompilation from your own Mewgenics.exe):
#     ./build.sh /path/to/Mewgenics.exe
set -e
ROOT=$(cd "$(dirname "$0")" && pwd)
IN=${1:?usage: ./build.sh --lazy | /path/to/Mewgenics.exe}
IMAGE=${IMAGE:-mewgenics-build}

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
  echo "== building Docker image $IMAGE (first run only)"
  docker build -t "$IMAGE" "$ROOT/docker"
fi

if [ "$IN" = "--lazy" ]; then
  exec docker run --rm \
    -v "$ROOT":/w -w /w \
    -e JOBS="${JOBS:-$(nproc 2>/dev/null || echo 8)}" \
    -e FORCE="${FORCE:-}" \
    -e MEW_KEYSTORE="${MEW_KEYSTORE:-}" \
    -e MEW_KEYSTORE_PASSWORD="${MEW_KEYSTORE_PASSWORD:-}" \
    -e MEW_KEY_ALIAS="${MEW_KEY_ALIAS:-}" \
    -e MEW_KEY_PASSWORD="${MEW_KEY_PASSWORD:-}" \
    "$IMAGE" sh tools/build.sh --lazy
fi

EXE_DIR=$(cd "$(dirname "$IN")" && pwd)
EXE_NAME=$(basename "$IN")
exec docker run --rm \
  -v "$ROOT":/w -v "$EXE_DIR":/game:ro -w /w \
  -e JOBS="${JOBS:-$(nproc 2>/dev/null || echo 8)}" \
  -e FORCE="${FORCE:-}" \
  -e MEW_KEYSTORE="${MEW_KEYSTORE:-}" \
  -e MEW_KEYSTORE_PASSWORD="${MEW_KEYSTORE_PASSWORD:-}" \
  -e MEW_KEY_ALIAS="${MEW_KEY_ALIAS:-}" \
  -e MEW_KEY_PASSWORD="${MEW_KEY_PASSWORD:-}" \
  "$IMAGE" sh tools/build.sh "/game/$EXE_NAME"
