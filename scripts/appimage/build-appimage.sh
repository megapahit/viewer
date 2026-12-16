#!/bin/bash
# Builds a Megapahit AppImage in a Debian trixie Docker container, so the
# host can be any Linux distribution (or macOS with Docker Desktop).
#
# Usage: scripts/appimage/build-appimage.sh [--arch x86_64|aarch64] [--jobs N]
#
# The AppImage is written to build-appimage/ in the checkout. The CMake build
# lives in a Docker volume (megapahit-appimage-<arch>), so rebuilds are
# incremental and no root-owned files end up in your checkout; remove it with
#   docker volume rm megapahit-appimage-<arch>
# Building for a different architecture than the host's runs under emulation
# and is very slow.

set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ARCH="$(uname -m)"
[ "$ARCH" = arm64 ] && ARCH=aarch64
JOBS=""

while [ $# -gt 0 ]; do
    case "$1" in
        --arch) ARCH="$2"; shift 2 ;;
        --jobs) JOBS="$2"; shift 2 ;;
        -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 1 ;;
    esac
done

case "$ARCH" in
    x86_64)  PLATFORM=linux/amd64 ;;
    aarch64) PLATFORM=linux/arm64 ;;
    *) echo "unsupported architecture: $ARCH" >&2; exit 1 ;;
esac

command -v docker >/dev/null || { echo "docker is required" >&2; exit 1; }

docker run --rm \
    --platform "$PLATFORM" \
    -v "$SRC_DIR:/src" \
    -v "megapahit-appimage-$ARCH:/build" \
    -e SRC_DIR=/src \
    -e BUILD_DIR=/build \
    -e OUT_DIR=/src/build-appimage \
    -e HOST_UID="$(id -u)" \
    -e HOST_GID="$(id -g)" \
    ${JOBS:+-e JOBS="$JOBS"} \
    ${AUDIO:+-e AUDIO="$AUDIO"} \
    debian:trixie \
    /src/scripts/appimage/build-in-container.sh
