"""Joins place_b2.py's side results (OUT=<folder>/<code>.json) into assets/arena_a/b2/places.json: python place_join.py <folder>"""
import sys, os, json, glob
f = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'arena_a', 'b2', 'places.json')
r = json.load(open(f))
for g in sorted(glob.glob(sys.argv[1] + '/*.json')): r.update(json.load(open(g)))
json.dump({k: r[k] for k in sorted(r)}, open(f, 'w'), indent=0); print(len(r), sorted(r))
