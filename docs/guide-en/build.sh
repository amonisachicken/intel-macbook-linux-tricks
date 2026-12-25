#!/usr/bin/env bash
# Build the English PDF guide. Requires WeasyPrint (see README.md).
set -euo pipefail
cd "$(dirname "$0")"

cat src/*.html > guide.html

if command -v weasyprint >/dev/null 2>&1; then
  weasyprint guide.html "MacBook-Pro-2017-CachyOS-Revival-Guide.pdf"
elif python3 -m weasyprint --version >/dev/null 2>&1; then
  python3 -m weasyprint guide.html "MacBook-Pro-2017-CachyOS-Revival-Guide.pdf"
else
  echo "WeasyPrint not found. See README.md for a one-line venv setup." >&2
  exit 1
fi

echo "Wrote MacBook-Pro-2017-CachyOS-Revival-Guide.pdf"
