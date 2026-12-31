# qml.py <trace.qtd> [n] [per]: what ran, by its own time (without what it called), how often, and the memory it took.
import collections, sys
import xml.etree.ElementTree as ET
events, stack, own, runs, took, total = {}, [], collections.Counter(), collections.Counter(), collections.Counter(), 0
rows = []
for _, node in ET.iterparse(sys.argv[1]):
    if node.tag == "event":
        file = (node.findtext("filename") or "").split("/")[-1]
        events[node.get("index")] = (node.findtext("type"), f'{file}:{node.findtext("line")} {(node.findtext("details") or "").strip()[:80]}')
    elif node.tag == "range":
        rows.append((int(node.get("startTime")), int(node.get("duration") or 0), node.get("eventIndex"), int(node.get("amount") or 0))); node.clear()
rows.sort(key=lambda r: (r[0], -r[1]))
work = {"Binding", "HandlingSignal", "Javascript", "Creating", "Compiling"}
collected = 0
for start, length, index, amount in rows:
    kind, name = events[index]
    while stack and stack[-1][0] <= start: stack.pop()
    if kind == "MemoryAllocation":
        if stack and amount > 0: took[stack[-1][1]] += amount
        continue
    if kind not in work or not length: continue
    key = (kind[:7], name)
    if stack: own[stack[-1][1]] -= length
    else: total += length
    own[key] += length; runs[key] += 1; stack.append((start + length, key))
per = float(sys.argv[3]) if len(sys.argv) > 3 else 1
print(f"{total/1e6/per:.2f} ms, {sum(took.values())/1024/per:.0f} KB")
for key, t in own.most_common(int(sys.argv[2]) if len(sys.argv) > 2 else 40):
    print(f"{t/1e6/per:7.3f} ms {runs[key]/per:7.1f}x {took[key]/1024/per:7.1f} KB  {key[0]:7s} {key[1]}")
