#!/bin/sh
# run.sh test.src  -> screenshots in /tmp/epvi/run/<name>/*.png
set -e
T=$1; N=$(basename $T .src)
D=/tmp/epvi/run/$N; rm -rf $D; mkdir -p $D
cp ${COM:-/tmp/epvi/build/epvi.com} $D/epvi.com
[ -d /tmp/epvi/test/files ] && cp /tmp/epvi/test/files/* $D/ 2>/dev/null || true
python3 /tmp/epvi/tools/gen.py $T $D/script.txt
cd $D && EP_RAM=${EP_RAM:-128} ${HARN:-/tmp/harness/ephl80} /tmp/roms $D $D/script.txt
for f in $D/*.ppm; do [ -f "$f" ] && python3 -c "
import sys; from PIL import Image
im=Image.open(sys.argv[1]); im.crop((0,40,768,560)).save(sys.argv[1][:-4]+'.png')" $f && rm $f; done
ls $D
