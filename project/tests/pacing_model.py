#!/usr/bin/env python3
"""Research pacing model: how long each era takes for a given lab setup, against the design targets
(each era ~6-10 h; first orbital launch, the end of era 4, at ~40-60 h). Reads the live content database and
the ERA_COST_SCALE table from scripts/research.gd. Usage: python3 tests/pacing_model.py"""
import json, os, re
here = os.path.dirname(os.path.abspath(__file__))
data = os.path.join(here, "..", "data")
P = json.load(open(os.path.join(data, "parts.json")))["parts"]
T = json.load(open(os.path.join(data, "research_tree.json")))["nodes"]
src = open(os.path.join(here, "..", "scripts", "research.gd")).read()
scale = {int(k): float(v) for k, v in re.findall(r"(\d):\s*([\d.]+)", re.search(r"ERA_COST_SCALE := \{([^}]*)\}", src).group(1))}
lab = {p["id"]: p["stats"]["rp_per_min"] for p in P if p["subfamily"] == "research"}
# a plausible research setup per era: (lab id, count)
setup = {1: ("research_lab_mk1", 2), 2: ("research_lab_mk2", 2), 3: ("research_lab_mk2", 7),
         4: ("research_lab_mk3", 5), 5: ("research_lab_mk3", 8), 6: ("research_lab_mk3", 16)}
total = 0.0
print(f"{'era':>3} {'nodes':>5} {'RP (catalog)':>13} {'scale':>5} {'RP (game)':>10} {'labs':>22} {'RP/min':>6} {'hours':>6} {'min/node':>8}")
for e in range(1, 7):
    ns = [n for n in T if n["era"] == e and not n.get("world_unlock")]
    rp = sum(n["cost"]["research_points"] for n in ns)
    g = rp * scale.get(e, 1.0)
    lid, k = setup[e]
    rate = lab[lid] * k
    h = g / rate / 60
    total += h
    print(f"{e:>3} {len(ns):>5} {rp:>13} {scale.get(e, 1.0):>5} {g:>10.0f} {str(k) + ' x ' + lid:>22} {rate:>6} {h:>6.1f} {h * 60 / len(ns):>8.1f}")
    if e == 4:
        print(f"    research hours to the end of era 4 (first launch): {total:.1f} h (target 40-60 h of play, research runs alongside)")
print(f"    all eras: {total:.1f} h of research")
