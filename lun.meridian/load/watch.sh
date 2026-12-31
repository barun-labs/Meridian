#!/bin/bash
# watch.sh  What the load panel shows and the shell cannot read by itself, for as long
# as that is open: once at first, again after a third of a second, then every second
# and a half. Lines, and a dot at the end of each round:
#   T  ticks of all processors since the last round, 0 in the first
#   C  degrees
#   G  how much of what they can do the graphics did, in percent, and MHz
#   D  bytes used and in all, on the disk the system is on
#   process, parent, ticks used since the last round, KB of its own, name
#            for every process; the kernel's own are added up under 2
set -u; export LC_ALL=C; shopt -s nullglob
heat="" busy="" gt=""
for dir in /sys/class/hwmon/hwmon*; do
  read -r name <"$dir/name" && [[ $name =~ ^(coretemp|k10temp|zenpower|cpu_thermal)$ && -r $dir/temp1_input ]] && heat=$dir/temp1_input
done
for card in /sys/class/drm/card[0-9]; do
  [[ -r $card/device/gpu_busy_percent ]] && busy=$card/device/gpu_busy_percent
  [[ -r $card/gt/gt0/rc6_residency_ms && -r $card/gt/gt0/rps_max_freq_mhz ]] && gt=$card/gt/gt0
done

# Which processes there are, as often as a round is due. Waiting on a pipe nobody
# writes to is a sleep that starts no program.
rounds() {
  local pause=(0.3 1.5) round=0 size blocks free nap all
  exec {nap}<> <(:)
  while :; do
    ((round++ % 20 == 0)) && read -r size blocks free < <(stat -f -c '%S %b %a' /) && echo "D $(((blocks - free) * size)) $((blocks * size))"
    all=(/proc/[0-9]*)
    echo "${all[*]}" || return
    read -rt "${pause[round > 1]}" -u "$nap"
  done
}
exec gawk -v heat="$heat" -v busy="$busy" -v gt="$gt" '
  function first(file,  line) { if ((getline line < file) <= 0) line = ""; close(file); return line }
  /^D/ { print; next }
  {
    count = split($0, all)
    split(first("/proc/stat"), f); total = 0; for (i = 2; i <= 9; i++) total += f[i]
    print "T", round ? total - before : 0; before = total
    if (heat) print "C", int(first(heat) / 1000)
    if (busy) print "G", first(busy) + 0, 0
    else if (gt) {
      # Awake at a third of its clock is a third of what it can do.
      split(first("/proc/uptime"), f); slept = first(gt "/rc6_residency_ms"); span = (f[1] - then) * 1000
      mhz = first(gt "/rps_act_freq_mhz") + 0; if (!mhz) mhz = first(gt "/rps_cur_freq_mhz") + 0
      if (round && span > 0) { share = (100 - 100 * (slept - asleep) / span) * mhz / first(gt "/rps_max_freq_mhz"); print "G", int(share < 0 ? 0 : share > 100 ? 100 : share), mhz }
      then = f[1]; asleep = slept
    }
    kernel = 0
    for (i = 1; i <= count; i++) {
      pid = substr(all[i], 7); line = first(all[i] "/stat"); end = 0
      for (at = length(line); at > 0; at--) if (substr(line, at, 1) == ")") { end = at; break }
      if (!end) continue
      from = index(line, "("); split(substr(line, end + 2), f); used = f[12] + f[13]
      now[pid] = used; used = round && (pid in last) ? used - last[pid] : 0; if (used < 0) used = 0
      if (pid == 2 || f[2] == 2) { kernel += used; continue }
      split(first(all[i] "/statm"), m)
      print pid, f[2], used, (m[2] - m[3]) * 4, substr(line, from + 1, end - from - 1)
    }
    print 2, 0, kernel, 0, "kernel"; print "."; fflush()
    delete last; for (pid in now) last[pid] = now[pid]; delete now
    round++
  }' < <(rounds)
