#!/bin/sh
# run the feature tests and compare o.txt with test/expect
cd /tmp/epvi
for t in "$@"; do
  tools/run.sh test/$t.src >/dev/null 2>&1
  if cmp -s run/$t/o.txt test/expect/$t.txt; then echo "$t PASS"; else echo "$t FAIL"; diff run/$t/o.txt test/expect/$t.txt | head -10; fi
done
