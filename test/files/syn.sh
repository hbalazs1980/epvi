#!/bin/sh
# comment line
for f in *.txt; do
    echo "file # $f"   # tail
    if [ -f $f ]; then cat $f; fi
done
echo $# 'single # x'
