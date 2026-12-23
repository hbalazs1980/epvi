#!/bin/sh
# pvdiff.sh cases.txt [jobs]: vdiff.py in parallel shards, DIFF lines + details to stdout
F=$1; J=${2:-4}; T=$(mktemp -d)
split -n r/$J $F $T/s.
for s in $T/s.*; do python3 /tmp/epvi/tools/vdiff.py $s > $s.out 2>&1 & done
wait
cat $T/s.*.out | grep -v "^OK"; echo "cases: $(grep -c . $F)  diffs: $(cat $T/s.*.out | grep -c '^DIFF')"
rm -rf $T
