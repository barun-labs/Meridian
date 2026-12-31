# leaving.py <run dir> <rounds> <key> <line>...: opens a panel by its key, does the given hand lines, and
# says how long after the last of them the stage was back under the windows, in ms.
import json, os, socket, sys, time
run, n, key, lines = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4:]
folder = os.environ["XDG_RUNTIME_DIR"] + "/hypr/" + os.environ["HYPRLAND_INSTANCE_SIGNATURE"]
def ask(what):
    s = socket.socket(socket.AF_UNIX); s.connect(folder + "/.socket.sock"); s.sendall(what.encode()); out = b""
    while part := s.recv(65536): out += part
    return out
def level():
    for m in json.loads(ask("j/layers")).values():
        for k, v in m["levels"].items():
            if any(x["namespace"] == "meridian-stage" for x in v): return int(k)
def hand(*lines):
    s = socket.socket(socket.AF_UNIX); s.connect(run + "/hand.sock"); s.sendall(("\n".join(lines) + "\n").encode()); s.shutdown(socket.SHUT_WR)
    while s.recv(4096): pass
out = []
for _ in range(n):
    ask("/dispatch o.workspaces.focus(1, \"WAYLAND-1\")"); time.sleep(0.4)
    hand("key " + key, "sleep 1200", *lines); start = time.monotonic()
    while level() != 1 and time.monotonic() - start < 3: time.sleep(0.004)
    out.append(round((time.monotonic() - start) * 1000))
print(f"{key}:", *lines, "->", sorted(out), json.loads(ask("j/activewindow")).get("title"))
