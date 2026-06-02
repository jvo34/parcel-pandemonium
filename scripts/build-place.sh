#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if ! command -v rojo >/dev/null 2>&1; then
  echo "Rojo is not installed."
  echo "Install options:"
  echo "  brew install rojo"
  echo "  or download release from https://github.com/rojo-rbx/rojo/releases"
  exit 1
fi

OUTPUT="ParcelPandemonium.rbxlx"
rojo build default.project.json -o "$OUTPUT"
echo "Built $OUTPUT"
