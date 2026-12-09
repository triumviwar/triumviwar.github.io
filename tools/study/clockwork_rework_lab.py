"""clockwork-rework's battle-lab table (docs/clockwork_rework.md): the Clockwork's share of the value lost, off (`cwrw:off`)
v on, paired by fight.  python3 tools/study/clockwork_rework_lab.py [docs/clockwork_rework/lab] [rows_on.jsonl]"""
import json, sys, os, statistics as st
from collections import defaultdict
D=(sys.argv[1] if len(sys.argv) > 1 else "docs/clockwork_rework/lab") + "/"
def load(f):
    out={}
    try:
        for l in open(D+f):
            r=json.loads(l)
            if "err" in r: continue
            cw_a = r["fa"]=="clockwork"
            s = r["score"] if cw_a else 1-r["score"]
            other = (r["fb"],r["cb"]) if cw_a else (r["fa"],r["ca"])
            cwc = r["ca"] if cw_a else r["cb"]
            win = (r["winner"]=="a")==cw_a if r["winner"] in ("a","b") else None
            out[(cwc,other[0],other[1],r["size"],r["ground"],r["seed"])]=(s,win)
    except FileNotFoundError: pass
    return out
on=load(sys.argv[2] if len(sys.argv) > 2 else "rows_on.jsonl"); off=load("rows_off.jsonl")
cells=defaultdict(lambda: {"on":[], "off":[], "won_on":0, "won_off":0, "pairs":[]})
for k,v in on.items():
    c=cells[k[:5]]; c["on"].append(v[0]); c["won_on"]+= v[1] is True
    if k in off:
        c["pairs"].append(v[0]-off[k][0])
for k,v in off.items():
    c=cells[k[:5]]; c["off"].append(v[0]); c["won_off"]+= v[1] is True
print("| Clockwork army | against | size | ground | share off | share on | change (paired) | Clockwork won off / on |")
print("|---|---|---|---|---|---|---|---|")
for k in sorted(cells):
    c=cells[k]
    mo=st.mean(c["off"])*100 if c["off"] else float('nan'); mn=st.mean(c["on"])*100 if c["on"] else float('nan')
    p=c["pairs"]; t=""
    if len(p)>1 and st.stdev(p)>0: t=" (t %.1f)" % (st.mean(p)/(st.stdev(p)/len(p)**.5))
    pc=("%+.0f%s" % (st.mean(p)*100,t)) if p else "-"
    print(f"| {k[0]} | {k[1]} {k[2]} | {k[3]} | {k[4]} | {mo:.0f} | {mn:.0f} | {pc} | {c['won_off']}/{len(c['off'])} / {c['won_on']}/{len(c['on'])} |")
