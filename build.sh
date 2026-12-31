#!/bin/sh
# EPVI build: SJASMPLUS=/path/to/sjasmplus ./build.sh  -> build/epvi.com
set -e
cd "$(dirname "$0")"
mkdir -p build
python3 tools/mkhelp.py tools/help.txt src/help.inc
python3 tools/mkkhelp.py tools/khelp.txt src/khelp.inc
python3 tools/segcheck.py || { echo "segcheck: direct call into another page-3 segment"; exit 1; }
# build id for the status line: version, commit count, commit (+ = changed)
N=$(git rev-list --count HEAD 2>/dev/null || echo 0)
H=$(git rev-parse --short=7 HEAD 2>/dev/null || echo none)
git diff --quiet HEAD -- src tools 2>/dev/null || H="$H+"
V="EPVI 1.24.3  build $N  git $H"
printf "m_ver: db '%s',0\n db '   :help for keys',0  ; (the welcome: m_ver + this)\n" "$V" > src/version.inc
printf " db '%s',0\n" "$V" > src/verstr.inc
(cd src && ${SJASMPLUS:-sjasmplus} --nologo --msg=war --lst=../build/epvi.lst --sym=../build/epvi.sym main.asm)
cat build/epvi_x.bin build/epvi_x2.bin build/epvi_x3.bin >> build/epvi.com   # the X parts at the end
# the start guard of EPDIAG 1.2.5 (EPBA + EXOS 2.0) (tools/guard.s, made there; a relocatable EXOS
# module in front of the program): stops the rare hang when the EXOS starts
# the program and an interrupt comes at the wrong moment (BASIC LOAD)
[ $(stat -c %s tools/guard.bin) = 171 ] || { echo "guard.bin: GUARD_N in main.asm"; exit 1; }
cat tools/guard.bin build/epvi.com > build/epvi.tmp && mv build/epvi.tmp build/epvi.com
ls -l build/epvi.com
