#!/bin/sh
# bisall.sh cases.txt out.txt: bisect every DIFF case of a pvdiff output
grep "^DIFF" $2 | sed 's/^DIFF \([^:]*\):.*/\1/' | while read n; do grep "^$n|" $1; done > /tmp/fz/bis_in.txt
cat /tmp/fz/bis_in.txt | xargs -P 4 -d '\n' -I{} sh -c 'L="{}"; n=${L%%|*}; r=${L#*|}; f=${r%%|*}; k=${r#*|}; python3 /tmp/epvi/tools/vbisect.py "$f" "$k" "$n" > /tmp/fz/bis_$n.txt 2>&1'
for n in $(cut -d'|' -f1 /tmp/fz/bis_in.txt); do echo "## $n $(grep "^$n|" $1 | cut -d'|' -f2)"; head -12 /tmp/fz/bis_$n.txt; done
