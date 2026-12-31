#!/bin/bash
# closing.sh <lab> <key> [n]: how long after Escape the stage is back under the windows, in ms, each time.
export LAB_ID=$1; cd "$(dirname "$(readlink -f "$0")")"
cat >run/$1/closing.py <<'P'
import json, os, socket, subprocess, sys, time
run, key, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
folder = os.environ["XDG_RUNTIME_DIR"] + "/hypr/" + os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
def level():
    s = socket.socket(socket.AF_UNIX); s.connect(folder + "/.socket.sock"); s.sendall(b"j/layers"); out = b""
    while part := s.recv(65536): out += part
    for m in json.loads(out).values():
        for k, v in m["levels"].items():
            if any(x["namespace"] == "meridian-stage" for x in v): return int(k)
def hand(*lines):
    s = socket.socket(socket.AF_UNIX); s.connect(run + "/hand.sock"); s.sendall(("\n".join(lines) + "\n").encode()); s.shutdown(socket.SHUT_WR)
    while s.recv(4096): pass
def wait(want):
    start = time.monotonic()
    while time.monotonic() - start < 3:
        if level() == want: return round((time.monotonic() - start) * 1000)
        time.sleep(0.004)
    return None
opened, closed = [], []
for _ in range(n):
    hand("key " + key); opened.append(wait(3)); time.sleep(0.35); hand("key Escape"); closed.append(wait(1)); time.sleep(0.25)
print(key, "opened after", opened, "closed after", closed)
P
./lab sh "/usr/bin/python3 $PWD/run/$1/closing.py $PWD/run/$1 $2 ${3:-6}"
