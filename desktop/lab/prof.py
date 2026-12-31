# prof.py <prof.txt>: which functions the sampled time went through, most first, demangled.
import collections, subprocess, sys
rows = [line.split(" ", 1)[1].strip().split("<")[:-1] for line in open(sys.argv[1], errors="replace")]
through = collections.Counter(); [through.update(set(s)) for s in rows]
names = [n for n, _ in through.most_common(400)]
plain = dict(zip(names, subprocess.run(["c++filt"], input="\n".join(names), capture_output=True, text=True).stdout.split("\n")))
print(len(rows), "samples")
want = sys.argv[2:] or [""]
shown = 0
for n in names:
    p = plain[n].split("(")[0]
    if p.startswith("[") or p in ("?", "__libc_start_main", "main", "ppoll", "g_main_context_iteration"): continue
    if any(w in p for w in want): print(f"{through[n]:5d}  {p[:110]}"); shown += 1
    if shown >= 60: break
