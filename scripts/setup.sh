#!/usr/bin/env bash
# setup.sh — Auto-detect train_helper binary path
# Usage: source scripts/setup.sh && echo "$TRAIN_HELPER_BIN"
set -euo pipefail

# 1. Check environment variable
if [[ -n "${TRAIN_HELPER_BIN:-}" ]] && [[ -x "${TRAIN_HELPER_BIN}" ]]; then
    echo "$TRAIN_HELPER_BIN"
    exit 0
fi

# 2. Determine skill root (directory containing SKILL.md)
SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SIBLING_DIR="${SKILL_DIR}/../train_helper"

# 3. Check download install path (~/.local/bin)
CANDIDATE="${HOME}/.local/bin/train_helper"
if [[ -x "$CANDIDATE" ]]; then
    echo "$CANDIDATE"
    exit 0
fi

# 4. Check sibling project release build
CANDIDATE="${SIBLING_DIR}/src-tauri/target/release/train_helper"
if [[ -x "$CANDIDATE" ]]; then
    echo "$CANDIDATE"
    exit 0
fi

# 5. Check sibling project debug build
CANDIDATE="${SIBLING_DIR}/src-tauri/target/debug/train_helper"
if [[ -x "$CANDIDATE" ]]; then
    echo "$CANDIDATE"
    exit 0
fi

# 6. Check PATH
if CANDIDATE=$(which train_helper 2>/dev/null); then
    echo "$CANDIDATE"
    exit 0
fi

# 7. Not found — attempt to build
echo "[setup] train_helper not found, attempting build..." >&2
if [[ -f "${SIBLING_DIR}/package.json" ]]; then
    cd "$SIBLING_DIR"
    npm install --silent
    npm run build
    cd src-tauri
    cargo build --release
    CANDIDATE="${SIBLING_DIR}/src-tauri/target/release/train_helper"
    if [[ -x "$CANDIDATE" ]]; then
        echo "[setup] Build successful: $CANDIDATE" >&2
        echo "$CANDIDATE"
        exit 0
    fi
fi

echo "[setup] ERROR: Could not find or build train_helper binary." >&2
echo "[setup] Set TRAIN_HELPER_BIN=/path/to/train_helper or build from ../train_helper" >&2
exit 1
