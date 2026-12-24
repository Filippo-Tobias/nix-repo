#!/usr/bin/env bash

set -euo pipefail

echo "Fetching latest Linux Nightly release from Brave's GitHub releases..."

API_URL="https://api.github.com/repos/brave/brave-browser/releases?per_page=100"
CURL_ARGS=(-fsS)

if [ -n "${GITHUB_TOKEN:-}" ]; then
  CURL_ARGS+=(-H "$(printf 'Authorization: %s %s' 'Bearer' "$GITHUB_TOKEN")")
fi

if ! RELEASES=$(curl "${CURL_ARGS[@]}" "$API_URL"); then
  echo "Error: Could not fetch Brave release metadata." >&2
  exit 1
fi

RELEASE=$(echo "$RELEASES" | jq -r 'if type == "array" then [ .[] | select(any(.assets[]?; .name | test("^brave-browser-nightly_.*_amd64\\.deb$"))) ][0] // empty else empty end')

if [ -z "$RELEASE" ]; then
  echo "Error: Could not fetch the latest Brave Nightly release."
  exit 1
fi

VERSION=$(echo "$RELEASE" | jq -r '.tag_name' | sed 's/^v//')

if [ -z "$VERSION" ] || [ "$VERSION" = "null" ]; then
  echo "Error: Could not parse the version from the release."
  exit 1
fi

DOWNLOAD_URL="https://github.com/brave/brave-browser/releases/download/v${VERSION}/brave-browser-nightly_${VERSION}_amd64.deb"

echo "Found official version: $VERSION"
echo "Download URL: $DOWNLOAD_URL"

# Calculate the Nix hash using the exact, verified URL
echo "Downloading and calculating Nix hash"
HASH=$(nix-prefetch-url "$DOWNLOAD_URL")

echo "{
  \"version\": \"$VERSION\",
  \"url\": \"$DOWNLOAD_URL\",
  \"hash\": \"$HASH\"
}" > brave-nightly.json
