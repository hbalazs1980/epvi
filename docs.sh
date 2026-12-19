#!/bin/sh
# docs.sh: the PDF guides from docs/*.html -> build/docs/*.pdf
#   EPVI_regex_puska.pdf  (docs/regex_puska.html)
#   epvi_gyorstalpalo.pdf (docs/epvi_gyorstalpalo.html)
# Needs Chrome or Chromium (BROWSER=... to choose) and the DejaVu fonts.
set -e
cd "$(dirname "$0")"
B=${BROWSER:-}
if [ -z "$B" ]; then
  for c in google-chrome google-chrome-stable chromium chromium-browser; do
    if command -v $c >/dev/null 2>&1; then B=$c; break; fi
  done
fi
[ -n "$B" ] || { echo "docs.sh: no Chrome/Chromium found (set BROWSER=...)"; exit 1; }
mkdir -p build/docs
pdf() {
  "$B" --headless --no-sandbox --disable-gpu --no-pdf-header-footer \
       --print-to-pdf="build/docs/$2" "file://$PWD/docs/$1" 2>/dev/null
  echo "build/docs/$2"
}
pdf regex_puska.html EPVI_regex_puska.pdf
pdf epvi_gyorstalpalo.html epvi_gyorstalpalo.pdf
