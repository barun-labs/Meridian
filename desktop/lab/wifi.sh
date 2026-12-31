#!/bin/bash
# wifi.sh <lab-id>   restarts that lab's shell against a NetworkManager of its own (fakes.py)
cd "$(dirname "$0")"; export LAB_ID=$1; RUN=$PWD/run/$LAB_ID
sed "s|unix:path=/run/user/1000/bus|unix:path=$RUN/fakesys|" bus.conf >"$RUN/fakesys.conf"
mkdir -p "$RUN/stubs"; printf '#!/bin/bash\nprintf "wifi\\tStudio 5G\\t82\\t5180\\t\\n"\n' >"$RUN/stubs/omarchy-network-status"; chmod +x "$RUN/stubs/omarchy-network-status"
cat >"$RUN/stubs/omarchy-network-wifi" <<'W'
#!/bin/bash
# "letmein99" is every network's password here
IFS= read -r secret; { printf 'omarchy-network-wifi'; printf ' %q' "$@"; echo "   (${#secret} characters on its input)"; } >>"$RUN/calls.log"
sleep 1.2; [[ $secret == letmein99 ]] || { echo "Secrets were required, but not provided" >&2; exit 4; }
echo "join ${@: -1}" >"$RUN/network.tell"; sleep 0.8
W
chmod +x "$RUN/stubs/omarchy-network-wifi"
./lab sh "pkill -f 'fakes.py network'; rm -f $RUN/fakesys; setsid dbus-daemon --nofork --config-file=$RUN/fakesys.conf >/dev/null 2>&1 & sleep 0.4
  setsid /usr/bin/python3 $PWD/fakes.py network unix:path=$RUN/fakesys >$RUN/network.log 2>&1 & sleep 0.8; cat $RUN/network.log"
LAB_ENV="DBUS_SYSTEM_BUS_ADDRESS=unix:path=$RUN/fakesys PATH=$RUN/stubs:$PWD/stubs:/usr/share/omarchy/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin" ./lab restart >/dev/null
