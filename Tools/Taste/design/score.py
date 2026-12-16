"""Scores one or more judge runs against the key. Usage: score.py <key.json> <cases.json> run1.json [run2.json ...]"""
import json, sys
key = json.load(open(sys.argv[1])); cases = {c["id"]: c for c in json.load(open(sys.argv[2]))}
for f in sys.argv[3:]:
    r = json.load(open(f)); r = r.get("answers", r)
    out = {}
    for split in ("train", "test"):
        ids = [i for i, c in cases.items() if c["split"] == split]
        out[split] = (sum(r.get(i) == key[i]["chosen"] for i in ids), len(ids))
    wrong = sorted(i for i in cases if r.get(i) != key[i]["chosen"])
    print(f"{f}: train {out['train'][0]}/{out['train'][1]}  test {out['test'][0]}/{out['test'][1]}  wrong: {' '.join(wrong)}")
