#!/usr/bin/env bash
# download.sh — Download train_helper from GitHub Releases (bash)
#
# Version-agnostic: matches assets by filename pattern, no version number needed.
#
# Two download strategies (tried in order):
#   1. GitHub API (fast, structured) — needs GITHUB_TOKEN for reliability
#   2. HTML page scrape (no rate limit) — fallback when API rate-limited
#
# Asset matching priority:
#   1. *_x64-setup.exe   (Windows installer)
#   2. *_x64_en-US.msi   (MSI installer, fallback)
#
# Usage:
#   bash scripts/download.sh                          # download latest
#   bash scripts/download.sh --check                  # only check if installed
#   GITHUB_TOKEN="ghp_xxx" bash scripts/download.sh   # avoid rate limits
set -euo pipefail

# ---- Configuration ----
REPO_OWNER="FishNoNoNo"
REPO_NAME="train_helper"
PAGE_URL="https://github.com/${REPO_OWNER}/${REPO_NAME}/releases/latest"
API_URL="https://api.github.com/repos/${REPO_OWNER}/${REPO_NAME}/releases/latest"
INSTALL_DIR="${HOME}/bin"

# ---- Check mode ----
if [[ "${1:-}" == "--check" ]]; then
    if [[ -x "${INSTALL_DIR}/train_helper.exe" ]]; then
        echo "${INSTALL_DIR}/train_helper.exe"
        exit 0
    fi
    echo "Not installed. Run without --check to download." >&2
    exit 1
fi

# ---- Platform check ----
OS="$(uname -s)"
case "$OS" in
    Linux|Darwin)
        echo "ERROR: train_helper currently only supports Windows." >&2
        exit 1 ;;
    MINGW*|MSYS*|CYGWIN*) ;;
    *) echo "ERROR: Unsupported OS: $OS" >&2; exit 1 ;;
esac

# ---- Helper: match asset URL from a list ----
match_asset() {
    local pattern="$1"
    shift
    for url in "$@"; do
        if [[ "$url" == $pattern ]]; then
            echo "$url"
            return 0
        fi
    done
    return 1
}

ALL_URLS=""

# ---- Strategy 1: GitHub API ----
echo "[1/2] Trying GitHub API..." >&2
AUTH_HEADER=""
[[ -n "${GITHUB_TOKEN:-}" ]] && AUTH_HEADER="Authorization: Bearer ${GITHUB_TOKEN}"

if API_JSON=$(curl -sfL --max-time 10 \
    -H "Accept: application/vnd.github+json" \
    ${AUTH_HEADER:+-H "$AUTH_HEADER"} \
    "$API_URL" 2>/dev/null); then

    TAG=$(echo "$API_JSON" | grep -o '"tag_name": *"[^"]*"' | head -1 | sed 's/.*"\(.*\)"/\1/')
    echo "       Release: ${TAG}" >&2

    # Extract all browser_download_url values
    while IFS= read -r url; do
        ALL_URLS="${ALL_URLS}${url}
"
    done < <(echo "$API_JSON" | grep -o '"browser_download_url": *"[^"]*"' | sed 's/.*"\(https:[^"]*\)"/\1/')
else
    echo "       API request failed (rate limited or network error)." >&2
fi

# ---- Strategy 2: HTML page scrape (no API, no rate limit) ----
if [[ -z "${ALL_URLS// }" ]]; then
    echo "[2/2] Scraping release page (no rate limit)..." >&2
    if HTML=$(curl -sfL --max-time 15 "$PAGE_URL" 2>/dev/null); then
        while IFS= read -r url; do
            ALL_URLS="${ALL_URLS}${url}
"
        done < <(echo "$HTML" | grep -oP 'https://github\.com/[^"<>\s]*?/_x64-(?:setup|en-US)\.(?:exe|msi)[^"<>\s]*' | sed 's/&amp;/\&/g' | sort -u)
        [[ -n "${ALL_URLS// }" ]] && echo "       Found matching link(s) on page." >&2
    else
        echo "       Page scrape failed." >&2
    fi
fi

# ---- No URLs found ----
if [[ -z "${ALL_URLS// }" ]]; then
    echo ""
    echo "ERROR: Could not find any download URL." >&2
    echo "" >&2
    echo "Manual download:" >&2
    echo "  1. Open ${PAGE_URL}" >&2
    echo "  2. Download the installer (train_helper_*_x64-setup.exe)" >&2
    echo "  3. Install and set: export TRAIN_HELPER_BIN='<path>/train_helper.exe'" >&2
    echo "" >&2
    echo "Avoid rate limits next time:" >&2
    echo '  export GITHUB_TOKEN="ghp_xxxxxxxxxxxx"' >&2
    exit 1
fi

# ---- Match by filename pattern ----
ASSET_URL=$(match_asset "*_x64-setup.exe" $ALL_URLS)
[[ -z "$ASSET_URL" ]] && ASSET_URL=$(match_asset "*_x64_en-US.msi" $ALL_URLS)

if [[ -z "$ASSET_URL" ]]; then
    echo "ERROR: No matching asset found." >&2
    echo "Available URLs:" >&2
    echo "$ALL_URLS" | while read -r u; do [[ -n "$u" ]] && echo "  $u" >&2; done
    exit 1
fi

echo "Matched: ${ASSET_URL}" >&2
FILENAME=$(basename "$ASSET_URL")

# ---- Download ----
TEMP_DIR="$(mktemp -d)"
trap "rm -rf '${TEMP_DIR}'" EXIT
INSTALLER_PATH="${TEMP_DIR}/${FILENAME}"

echo "Downloading ${FILENAME} ..." >&2
curl -fSL --progress-bar -o "$INSTALLER_PATH" "$ASSET_URL" || {
    echo "ERROR: Download failed." >&2
    exit 1
}

echo ""
echo "=============================================="
echo "Downloaded: ${INSTALLER_PATH}"
echo ""
echo "Run the installer, then set:"
echo '  export TRAIN_HELPER_BIN="<install_dir>/train_helper.exe"'
echo "=============================================="
echo ""
echo "Installer kept at: ${INSTALLER_PATH}"
