#!/bin/bash
# Fetches the Discord Social SDK for a CI build and turns USE_DISCORD on.
#
# Discord's SDK terms don't allow sharing the SDK publicly, so the zip lives as
# a release asset in a private repository. Never put it in the Actions cache or
# in an artifact: other people can read those on a public repository.
#
# Environment:
#   DISCORD_SDK_REPO   private repository (owner/name) with the zip
#   DISCORD_SDK_TOKEN  token that can read that repository's contents
#
# The release tag is the SDK version (e.g. 1.11.25943) and the asset keeps
# Discord's file name. To upgrade: change the version in
# indra/cmake/Discord.cmake, upload the new zip and update SHA256 below.
#
# Without a token (pull requests from forks) the build goes on without Discord,
# except for v* release tags, which fail.

set -euo pipefail

SHA256=88f2ff9761f6534cfd2ed197c569d568331398386b0658220dde6e35364804c6

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
ZIP="$(grep -o 'DiscordSocialSdk-[0-9.]*\.zip' "$SRC_DIR/indra/cmake/Discord.cmake" | head -1)"
VERSION="${ZIP#DiscordSocialSdk-}"
VERSION="${VERSION%.zip}"

fail() { echo "::error::$*"; exit 1; }
use_discord() { echo "USE_DISCORD=$1" >> "$GITHUB_ENV"; echo "USE_DISCORD=$1"; }

if [ -z "${DISCORD_SDK_TOKEN:-}" ] || [ -z "${DISCORD_SDK_REPO:-}" ]; then
    if [[ "${GITHUB_REF:-}" == refs/tags/v* ]]; then
        fail "Release builds need Discord: set DISCORD_SDK_TOKEN and DISCORD_SDK_REPO"
    fi
    echo "::warning::No Discord SDK token, building without Discord"
    use_discord OFF
    exit 0
fi

# The SDK's only Linux library is x86_64.
if [ "$(uname -s)" = Linux ] && [ "$(uname -m)" != x86_64 ]; then
    echo "The Discord SDK has no Linux $(uname -m) library, building without Discord"
    use_discord OFF
    exit 0
fi

api() {
    curl -fsSL --retry 3 --retry-delay 5 \
        -H "Authorization: Bearer $DISCORD_SDK_TOKEN" \
        -H "X-GitHub-Api-Version: 2022-11-28" "$@"
}
API="${GITHUB_API_URL:-https://api.github.com}/repos/$DISCORD_SDK_REPO/releases"

release="$(api "$API/tags/$VERSION")" \
    || fail "Can't read release $VERSION in the Discord SDK repository (missing release or expired token?)"
asset="$(jq -r --arg n "$ZIP" '.assets[] | select(.name == $n) | .id' <<< "$release" | tr -d '\r')"
[ -n "$asset" ] || fail "Release $VERSION in the Discord SDK repository has no $ZIP"

# Discord.cmake looks for the zip here.
mkdir -p "$HOME/Downloads"
api -H "Accept: application/octet-stream" -o "$HOME/Downloads/$ZIP" "$API/assets/$asset" \
    || fail "Can't download $ZIP"

if command -v sha256sum >/dev/null; then sum=(sha256sum); else sum=(shasum -a 256); fi
actual="$("${sum[@]}" < "$HOME/Downloads/$ZIP" | cut -d' ' -f1)"
[ "$actual" = "$SHA256" ] || fail "$ZIP has checksum $actual, expected $SHA256"

echo "Fetched $ZIP"
use_discord ON
