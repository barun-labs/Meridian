#!/bin/bash
# threads.sh [rounds]: run inside a lab. Opens and closes five windows, and says what the shell spent, by thread.
pid=$(pgrep -xo quickshell)
spent() { for t in /proc/$pid/task/*; do echo "${t##*/} $(<$t/comm) $(awk '{print int($1/1e6)}' $t/schedstat)"; done | tr -s ' '; }
for ((r = 1; r <= ${1:-3}; r++)); do
  spent | sort >/tmp/was; jobs=()
  for i in 1 2 3 4 5; do foot -e sleep 0.25 >/dev/null 2>&1 & jobs+=($!); sleep 0.12; done; wait "${jobs[@]}"; sleep 0.3
  spent | sort >/tmp/is
  join /tmp/was /tmp/is | awk '{d=$NF-$(NF-2); s+=d; if (d>3) o=o" "$2" "d} END {print "spent", s, "ms:" o}'; sleep 1.5
done
