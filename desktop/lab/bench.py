#!/usr/bin/python3 -I
"""What Meridian costs, measured on the real shell in a lab.

  bench.py idle   <lab-id> [seconds] [repeats]   CPU while nothing happens
  bench.py bursts <lab-id> [seconds]             when an idle shell wakes, and for how long
  bench.py events <lab-id> [repeats]             CPU per workspace switch and per window opened and closed
  bench.py memory <lab-id>                       PSS and USS now
  bench.py panel  <lab-id> <key> <x,y,w,h> [n]   key press to panel, timed on the pixels of that patch
  bench.py pace   <lab-id> <key> [repeats]       how evenly its frames come; start the lab with
      LAB_ARGS="--log-times --log-rules qt.scenegraph.time.renderloop=true"
CPU is the scheduler's own nanosecond count, summed over the shell's threads,
plus the processes it started and waited for. Hyprland's is reported beside it."""
import json, os, re, statistics, subprocess, sys, time
from pathlib import Path

LAB = Path(__file__).resolve().parent

class Lab:
    def __init__(self, name):
        self.name, self.run = name, LAB / "run" / name
        self.root = int((self.run / "lab.pid").read_text())
        self.shell, self.hypr = self.find("quickshell"), self.find("Hyprland")

    def find(self, comm):
        children = {}
        for stat in Path("/proc").glob("[0-9]*/stat"):
            try: text = stat.read_text()
            except OSError: continue
            pid, rest = int(text.split(" ", 1)[0]), text.rsplit(")", 1)
            children.setdefault(int(rest[1].split()[1]), []).append((pid, rest[0].split("(", 1)[1]))
        todo, best = [self.root], None
        while todo:
            for pid, name in children.get(todo.pop(), []):
                todo.append(pid)
                if name == comm or (comm == "Hyprland" and name == ".Hyprland-wrapp"): best = best or pid
        # quickshell is reparented to the sandbox's first process
        if not best: raise SystemExit(f"no {comm} in lab {self.name}")
        return best

    def threads(self, pid):
        out = {}
        for task in Path(f"/proc/{pid}/task").iterdir():
            try: out[task.name] = int((task / "schedstat").read_text().split()[0])
            except OSError: pass
        return out

    def helpers(self, pid):
        fields = Path(f"/proc/{pid}/stat").read_text().rsplit(")", 1)[1].split()
        return (int(fields[13]) + int(fields[14])) * 10_000_000   # cutime + cstime, 10 ms ticks

    def sample(self): return self.threads(self.shell), self.helpers(self.shell), self.threads(self.hypr)

    def since(self, before):
        now = self.sample()
        spent = lambda a, b: sum(ns - a.get(tid, 0) for tid, ns in b.items()) / 1e6
        return {"shell": spent(before[0], now[0]), "helpers": (now[1] - before[1]) / 1e6, "hypr": spent(before[2], now[2])}

    def call(self, *args):
        return subprocess.run([str(LAB / "lab"), *args], env={**os.environ, "LAB_ID": self.name}, capture_output=True, text=True).stdout

    def sh(self, command): return self.call("sh", command)
    def hand(self, *moves): return self.call("hand", *moves)

def summary(rows, per=1.0):
    return {key: {"median": round(statistics.median(r[key] / per for r in rows), 3), "min": round(min(r[key] / per for r in rows), 3),
                  "max": round(max(r[key] / per for r in rows), 3)} for key in rows[0]}

def idle(lab, seconds=10, repeats=5):
    rows = []
    for _ in range(repeats):
        before = lab.sample(); time.sleep(seconds); rows.append(lab.since(before))
    return {"idle_ms_per_minute": summary(rows, seconds / 60), "runs": repeats, "seconds": seconds}

def events(lab, repeats=5):
    switches = ";".join(f"hyprctl -q dispatch 'hl.dsp.focus({{ workspace = \"{n}\" }})'; sleep 0.04" for n in [2, 3, 2, 1] * 5)
    windows = "for i in 1 2 3 4 5; do foot -e sleep 0.25 >/dev/null 2>&1 & sleep 0.12; done; wait; sleep 0.3"
    out = {"switch": [], "window": []}
    lab.sh(switches); lab.sh(windows)
    for _ in range(repeats):
        before = lab.sample(); lab.sh(switches); time.sleep(0.4); out["switch"].append(lab.since(before))
        before = lab.sample(); lab.sh(windows); out["window"].append(lab.since(before))
    return {"ms_per_switch": summary(out["switch"], 20), "ms_per_window": summary(out["window"], 5), "runs": repeats}

def bursts(lab, seconds=65, step=0.1):
    """When an idle shell works, and for how long: moments in which it spent over 0.3 ms"""
    out, last, began = [], lab.sample(), time.time()
    while time.time() - began < seconds:
        time.sleep(step); spent = lab.since(last); last = lab.sample()
        if spent["shell"] > 0.3: out.append((time.strftime("%S", time.localtime()) + f"{time.time() % 1:.1f}"[1:], round(spent["shell"], 1), round(spent["hypr"], 1)))
    return {"bursts": len(out), "shell_ms": round(sum(b[1] for b in out), 1), "at_shell_hypr": out}

FRAME = re.compile(r"^\S+ (\d+):(\d+):(\d+)\.(\d+) .*\[window (0x[0-9a-f]+)\]\[render thread.*frame rendered in (\d+)ms, sync=(\d+), render=(\d+)")

def frames(lab, start):
    """(milliseconds of the day, window, milliseconds to make) for each frame drawn since a byte of the log"""
    out = []
    with open(lab.run / "shell.log") as log:
        log.seek(start)
        for line in log:
            m = FRAME.match(line)
            if m: h, mi, sec, ms = map(int, m.groups()[:4]); out.append((((h * 60 + mi) * 60 + sec) * 1000 + ms, m[5], int(m[7]) + int(m[8])))
    return out

def panel(lab, key, spot, repeats=10):
    """From the key to the screen: a patch of the panel is photographed after every frame the compositor
    makes. It is seen when the patch is a tenth of the way to its final look, and solid at nine tenths."""
    x, y, w, h = map(int, spot.split(","))
    rows = []
    for _ in range(repeats + 1):
        before = lab.sample()
        shots = [tuple(map(float, line.split()[1:])) for line in
                 lab.hand("sleep 150", f"mark {x} {y} {w} {h}", f"key {key}", "watch 420", f"key {key}", "sleep 350").splitlines() if line.startswith("@")]
        cost = lab.since(before)
        final = shots[-1][1] if shots else 0
        if final < 1: raise SystemExit(f"nothing changed at {spot} after {key}")
        when = lambda share: next(t for t, apart in shots if apart >= share * final)
        rows.append({"seen_ms": when(0.1), "solid_ms": when(0.9), "cpu_ms": cost["shell"], "hypr_ms": cost["hypr"]})
    return {"key": key, "first_open": {k: round(v, 1) for k, v in rows[0].items()}, "later_opens": summary(rows[1:]), "runs": repeats}

def pace(lab, key, repeats=5):
    """How evenly the panel's frames come while it opens; needs LAB_ARGS=$FRAMES at start"""
    rows, log = [], lab.run / "shell.log"
    for _ in range(repeats):
        start = log.stat().st_size
        lab.hand(f"key {key}", "sleep 400"); seen = frames(lab, start); lab.hand(f"key {key}", "sleep 300")
        windows = {}
        for t, w, ms in seen: windows.setdefault(w, []).append((t, ms))
        if not windows: raise SystemExit("nothing was drawn; is LAB_ARGS set and the key bound?")
        times = max(windows.values(), key=len); stamps = [t for t, _ in times]
        gaps = [b - a for a, b in zip(stamps[1:], stamps[2:]) if b - a < 200]
        rows.append({"frames": len(stamps), "worst_gap_ms": max(gaps or [0]), "late_frames": sum(g > 11 for g in gaps), "slowest_frame_ms": max(ms for _, ms in times)})
    return {"key": key, **summary(rows), "runs": repeats}

def memory(lab):
    text = Path(f"/proc/{lab.shell}/smaps_rollup").read_text()
    kb = {line.split(":")[0]: int(line.split()[1]) for line in text.splitlines()[1:]}
    return {"pss_mb": round(kb["Pss"] / 1024, 1), "uss_mb": round((kb["Private_Clean"] + kb["Private_Dirty"]) / 1024, 1)}

if __name__ == "__main__":
    if len(sys.argv) < 3: sys.exit(__doc__)
    kind, lab, rest = sys.argv[1], Lab(sys.argv[2]), [int(a) if a.isdigit() else a for a in sys.argv[3:]]
    print(json.dumps({"lab": lab.name, **{"idle": idle, "events": events, "memory": memory, "panel": panel, "pace": pace, "bursts": bursts}[kind](lab, *rest)}))
