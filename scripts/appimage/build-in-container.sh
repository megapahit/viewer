#!/bin/bash
# Builds the Megapahit viewer and packs it into an AppImage.
#
# Runs as root inside a Debian trixie container: either through
# build-appimage.sh on any Linux or macOS host with Docker, or directly as a
# GitHub Actions container job. Uses the Debian build steps from README.md.
#
# Environment (all optional):
#   SRC_DIR    source checkout            (default: this script's repo)
#   BUILD_DIR  CMake build + AppDir dir   (default: $SRC_DIR/build-appimage/<arch>)
#   OUT_DIR    where the .AppImage goes   (default: $SRC_DIR/build-appimage)
#   JOBS       parallel compile jobs      (default: nproc)
#   AUDIO      audio backend: openal      (fmod is not supported yet)
#   USE_DISCORD=ON  Discord status      (default: OFF; x86_64 only, needs the SDK
#              zip named in indra/cmake/Discord.cmake in ~/Downloads)
#   SKIP_APT=1 don't install build packages (they're already there)
#   HOST_UID / HOST_GID  chown the output to this user when done

set -euo pipefail

info() { echo "[appimage] $*"; }
die()  { echo "[appimage] ERROR: $*" >&2; exit 1; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="${SRC_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"
ARCH="$(uname -m)"
MULTIARCH="${ARCH}-linux-gnu"
BUILD_DIR="${BUILD_DIR:-$SRC_DIR/build-appimage/$ARCH}"
OUT_DIR="${OUT_DIR:-$SRC_DIR/build-appimage}"
JOBS="${JOBS:-$(nproc)}"
AUDIO="${AUDIO:-openal}"
USE_DISCORD="${USE_DISCORD:-OFF}"
TOOLS_DIR="$BUILD_DIR/tools"
APPDIR="$BUILD_DIR/Megapahit.AppDir"

case "$ARCH" in
    x86_64|aarch64) ;;
    *) die "unsupported architecture: $ARCH" ;;
esac

case "$AUDIO" in
    openal) AUDIO_FLAGS=(-DUSE_OPENAL:BOOL=ON -DUSE_FMODSTUDIO:BOOL=OFF) ;;
    fmod)   die "AUDIO=fmod is not supported yet" ;;
    *)      die "unknown AUDIO backend: $AUDIO (use openal)" ;;
esac

# --- Build packages ------------------------------------------------------

if [ "${SKIP_APT:-0}" != 1 ]; then
    info "Installing build packages"
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -qq
    # The Debian list from README.md, plus what the build and packaging
    # steps need on a bare image.
    apt-get install -y --no-install-recommends \
        cmake patchelf pkg-config libxml2-utils libalut-dev libaprutil1-dev \
        libexpat1-dev libfontconfig-dev libfreetype-dev libhunspell-dev \
        libjpeg-dev libmeshoptimizer-dev libminizip-dev libnanosvg-dev \
        libnghttp2-dev libopengl-dev libopenjp2-7-dev libosmesa6-dev \
        libpipewire-0.3-dev libpng-dev libvlc-dev libvlccore-dev \
        libvorbis-dev libxft-dev libxml2-dev libxxhash-dev \
        build-essential git python3 ca-certificates curl file zstd xz-utils \
        bzip2 desktop-file-utils vlc-plugin-base
    # On aarch64 the build compiles SDL3 itself, which needs the X11 and
    # Wayland headers (README-linux.md in SDL). Harmless on x86_64.
    apt-get install -y --no-install-recommends \
        libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxfixes-dev \
        libxi-dev libxss-dev libxtst-dev libxkbcommon-dev libwayland-dev \
        wayland-protocols libdecor-0-dev libegl-dev libgles-dev libdrm-dev \
        libgbm-dev libdbus-1-dev libudev-dev libasound2-dev libpulse-dev
    # Libraries libcef.so links against; needed to link dullahan_host (on
    # aarch64, where Dullahan is built here) and bundled into the AppImage.
    apt-get install -y --no-install-recommends \
        libnss3 libnspr4 libasound2t64 libatk1.0-0t64 libatk-bridge2.0-0t64 \
        libcups2t64 libdrm2 libgbm1 libxcomposite1 libxdamage1 libxrandr2 \
        libxkbcommon0 libpango-1.0-0 libcairo2 libdbus-1-3 libglib2.0-0t64
fi

# --- Configure, build, install -------------------------------------------

mkdir -p "$BUILD_DIR" "$OUT_DIR" "$TOOLS_DIR"

export LL_BUILD_RELEASE="-O3 -std=c++20 -fPIC -DLL_RELEASE=1 -DLL_RELEASE_FOR_DOWNLOAD=1 -DNDEBUG -DLL_LINUX=1 -DPIC -DLL_OS_DRAGDROP_ENABLED=1"
export LL_BUILD_RELWITHDEBINFO="-O0 -g -std=c++20 -fPIC -DLL_RELEASE=1 -DLL_RELEASE_WITH_DEBUG_INFO=1 -DNDEBUG -DLL_LINUX=1 -DPIC -DLL_OS_DRAGDROP_ENABLED=1"

# CMake writes the Makefile only when configure finished, so a run that
# stopped part-way configures again.
if [ ! -f "$BUILD_DIR/Makefile" ]; then
    info "Configuring"
    cmake -S "$SRC_DIR/indra" -B "$BUILD_DIR" \
        -DCMAKE_BUILD_TYPE:STRING=Release \
        -DADDRESS_SIZE:STRING=64 \
        "${AUDIO_FLAGS[@]}" \
        "-DUSE_DISCORD:BOOL=$USE_DISCORD" \
        -DENABLE_MEDIA_PLUGINS:BOOL=ON \
        -DLL_TESTS:BOOL=OFF \
        -DNDOF:BOOL=ON \
        -DROOT_PROJECT_NAME:STRING=Megapahit \
        -DVIEWER_CHANNEL:STRING=Megapahit \
        -DVIEWER_BINARY_NAME:STRING=megapahit \
        -DBUILD_SHARED_LIBS:BOOL=OFF \
        -DINSTALL:BOOL=ON \
        -DPACKAGE:BOOL=ON \
        -DOPENGL_glx_LIBRARY:FILEPATH=/usr/lib/$MULTIARCH/libGLX.so \
        -DOPENGL_opengl_LIBRARY:FILEPATH=/usr/lib/$MULTIARCH/libOpenGL.so \
        -DX11_X11_LIB:FILEPATH=/usr/lib/$MULTIARCH/libX11.so
fi

info "Building with $JOBS jobs"
cmake --build "$BUILD_DIR" --parallel "$JOBS"

info "Installing into the AppDir"
rm -rf "$APPDIR"
DESTDIR="$APPDIR" cmake --install "$BUILD_DIR" --prefix /usr
[ -x "$APPDIR/usr/bin/megapahit" ] || die "install did not produce usr/bin/megapahit"

VERSION="$(cat "$BUILD_DIR/newview/viewer_version.txt" 2>/dev/null || echo unknown)"
info "Viewer version: $VERSION"

# --- VLC plugins -----------------------------------------------------------
# libvlc loads these at run time, so ldd never sees them. Skip the GUI
# (Qt/skins) interfaces, which the viewer never uses and which are large.

VLC_PLUGINS="$APPDIR/usr/lib/$MULTIARCH/vlc/plugins"
if [ -d "/usr/lib/$MULTIARCH/vlc/plugins" ]; then
    info "Copying VLC plugins"
    mkdir -p "$VLC_PLUGINS"
    cp -a "/usr/lib/$MULTIARCH/vlc/plugins/." "$VLC_PLUGINS/"
    rm -rf "$VLC_PLUGINS/gui" "$VLC_PLUGINS/skins2" "$VLC_PLUGINS/visualization"
    rm -f "$VLC_PLUGINS/plugins.dat"
fi

# --- Packaging tools -------------------------------------------------------

fetch_tool() {
    local name="$1" url="$2"
    if [ ! -x "$TOOLS_DIR/$name" ]; then
        info "Downloading $name"
        curl -fsSL -o "$TOOLS_DIR/$name" "$url"
        chmod +x "$TOOLS_DIR/$name"
    fi
}
fetch_tool linuxdeploy \
    "https://github.com/linuxdeploy/linuxdeploy/releases/download/continuous/linuxdeploy-$ARCH.AppImage"
fetch_tool appimagetool \
    "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-$ARCH.AppImage"
# Containers have no FUSE, so run both tools by extracting them.
export APPIMAGE_EXTRACT_AND_RUN=1

# --- AppRun ----------------------------------------------------------------
# The viewer finds its data, helper and plugin folders relative to its own
# location (see LLDir_Linux), so AppRun only needs to point libvlc at its
# bundled plugins. No sudo and nothing outside the AppImage.

cat > "$BUILD_DIR/AppRun" <<EOF
#!/bin/sh
HERE="\$(dirname "\$(readlink -f "\$0")")"
export VLC_PLUGIN_PATH="\$HERE/usr/lib/$MULTIARCH/vlc/plugins"
exec "\$HERE/usr/bin/megapahit" "\$@"
EOF
chmod +x "$BUILD_DIR/AppRun"

# --- Bundle libraries ----------------------------------------------------
# linuxdeploy copies every library these files need into usr/lib, points
# their rpaths there, and leaves out what every desktop already has (glibc,
# libGL, X11, ...).

info "Bundling libraries"
deps_only=()
for d in "usr/libexec/megapahit" "usr/lib/$MULTIARCH/megapahit" "usr/lib/$MULTIARCH/vlc/plugins"; do
    [ -d "$APPDIR/$d" ] && deps_only+=(--deploy-deps-only "$APPDIR/$d")
done

# packages/lib/release holds libraries the build made itself (Boost on
# aarch64, for example); the CMake install doesn't copy those.
LD_LIBRARY_PATH="$APPDIR/usr/lib/$MULTIARCH/megapahit:$BUILD_DIR/packages/lib/release:/usr/lib/$MULTIARCH/pulseaudio:/usr/lib/$MULTIARCH/vlc:${LD_LIBRARY_PATH:-}" \
    "$TOOLS_DIR/linuxdeploy" \
        --appdir "$APPDIR" \
        --executable "$APPDIR/usr/bin/megapahit" \
        "${deps_only[@]}" \
        --desktop-file "$SRC_DIR/indra/newview/linux_tools/megapahit.desktop" \
        --icon-file "$SRC_DIR/indra/newview/icons/hicolor/256x256/apps/megapahit.png" \
        --custom-apprun "$BUILD_DIR/AppRun"

# --- CEF ---------------------------------------------------------------------
# CEF looks for its resources (icudtl.dat, *.pak, the V8 snapshots) next to
# the libcef.so it loaded. linuxdeploy copies libcef.so into usr/lib and
# points the CEF plugin and dullahan_host there, away from those files, so
# every CEF process aborts at startup (SIGTRAP). Drop the copy and point both
# back at the original.

CEF_DIR="$APPDIR/usr/lib/$MULTIARCH/megapahit"
if [ -f "$CEF_DIR/libcef.so" ]; then
    info "Pointing CEF at its own libcef.so"
    rm -f "$APPDIR/usr/lib/libcef.so"
    patchelf --set-rpath '$ORIGIN:$ORIGIN/../..' "$CEF_DIR/libmedia_plugin_cef.so"
    patchelf --set-rpath "\$ORIGIN/../../lib/$MULTIARCH/megapahit:\$ORIGIN/../../lib" \
        "$APPDIR/usr/libexec/megapahit/dullahan_host"
fi

# --- Pack ------------------------------------------------------------------

OUTPUT="$OUT_DIR/Megapahit-$VERSION-$ARCH.AppImage"
info "Packing $OUTPUT"
rm -f "$OUTPUT"
ARCH="$ARCH" "$TOOLS_DIR/appimagetool" --no-appstream "$APPDIR" "$OUTPUT"

if [ -n "${HOST_UID:-}" ]; then
    chown "$HOST_UID:${HOST_GID:-$HOST_UID}" "$OUT_DIR" "$OUTPUT"
fi

info "Done: $OUTPUT"
