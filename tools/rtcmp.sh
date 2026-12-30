#!/bin/sh
# rtcmp.sh OLD.COM [NEW.COM]: every test/files file under 62 KB loaded and
# saved (:e, :w!) by both builds at 1024 KB; the saved files must be equal
O=$1; N=${2:-/tmp/epvi/build/epvi.com}; W=/tmp/rtcmp; mkdir -p $W
cp "$O" $W/old.com; cp "$N" $W/new.com
cat > $W/one.sh <<'Q'
f=$1; v=$2; n=rt_${v}_$(echo $f | tr '.' '_')
printf 'B\nT :e file:%s{ENTER}\nwait 800\nT :w! file:o_%s{ENTER}\nwait 800\n' $f $f > /tmp/rtcmp/$n.src
COM=/tmp/rtcmp/$v.com EP_RAM=1024 sh /tmp/epvi/tools/run.sh /tmp/rtcmp/$n.src >/dev/null 2>&1
Q
ls /tmp/epvi/test/files | while read f; do [ $(stat -c %s /tmp/epvi/test/files/$f) -lt 62000 ] && echo $f; done > $W/list.txt
while read f; do echo "$f old"; echo "$f new"; done < $W/list.txt | xargs -P 8 -n 2 sh $W/one.sh
while read f; do a=/tmp/epvi/run/rt_old_$(echo $f|tr . _)/o_$f; b=/tmp/epvi/run/rt_new_$(echo $f|tr . _)/o_$f
  cmp -s $a $b || echo "DIFF $f"; done < $W/list.txt
echo "rtcmp: $(wc -l < $W/list.txt) files"
