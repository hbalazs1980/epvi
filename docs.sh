#!/bin/sh
# docs.sh: the PDF documents -> build/docs/
#   epvi_kezikonyv.pdf    the manual: every feature, usage, screenshots
#                         (tools/mkmanual.py: README.md chapters +
#                          docs/kezikonyv_eleje.md + docs/kepek/*.png)
#   EPVI_regex_puska.pdf  (docs/regex_puska.html)
#   epvi_gyorstalpalo.pdf (docs/epvi_gyorstalpalo.html)
# Needs python3 (with pypdf), Chrome or Chromium (BROWSER=... to choose) and the
# DejaVu fonts.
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
       --print-to-pdf="build/docs/$2" "file://$PWD/$1" 2>/dev/null
  echo "build/docs/$2"
}
# the manual: the build id of this source on its cover
N=$(git rev-list --count HEAD 2>/dev/null || echo 0)
H=$(git rev-parse --short=7 HEAD 2>/dev/null || echo nogit)
rm -rf build/docs/kepek
cp -r docs/kepek build/docs/kepek
# two prints: the first gives the page of every heading (the PDF's named
# destinations), the second puts them in the table of contents
EPVI_ID="build $N  git $H" python3 tools/mkmanual.py build/docs/epvi_kezikonyv.html
pdf build/docs/epvi_kezikonyv.html epvi_kezikonyv.pdf >/dev/null
python3 tools/pdfpages.py build/docs/epvi_kezikonyv.pdf > build/docs/pages.json
PAGES=build/docs/pages.json EPVI_ID="build $N  git $H" python3 tools/mkmanual.py build/docs/epvi_kezikonyv.html
pdf build/docs/epvi_kezikonyv.html epvi_kezikonyv.pdf
python3 tools/pdfpages.py build/docs/epvi_kezikonyv.pdf build/docs/pages.json
pdf docs/regex_puska.html EPVI_regex_puska.pdf
pdf docs/epvi_gyorstalpalo.html epvi_gyorstalpalo.pdf
