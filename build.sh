#!/bin/sh
# EPVI build: SJASMPLUS=/path/to/sjasmplus ./build.sh  -> build/epvi.com
set -e
cd "$(dirname "$0")"
mkdir -p build
(cd src && ${SJASMPLUS:-sjasmplus} --nologo --msg=war --lst=../build/epvi.lst --sym=../build/epvi.sym main.asm)
ls -l build/epvi.com
