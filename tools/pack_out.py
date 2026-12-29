"""pack_out.py <list.txt>: adds a list's patterns to exclude_filter of the presets "Web" and "Web Lab Arena" (only the missing ones)."""
import os, re, sys
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'export_presets.cfg')
want = [l.strip() for l in open(sys.argv[1], encoding='utf8') if l.strip() and not l.startswith('#')]
s = open(R, encoding='utf8', newline='').read(); name = ''; out = []
for l in s.splitlines(True):
    m = re.match(r'name="(.*)"', l); name = m.group(1) if m else name
    m = re.match(r'exclude_filter="(.*)"', l)
    if m and name in ('Web', 'Web Lab Arena'):
        have = m.group(1).split(','); new = [w for w in want if w not in have]
        l = l.replace(m.group(1), ','.join(have + new)); print(name, 'added', len(new))
    out.append(l)
open(R, 'w', encoding='utf8', newline='').write(''.join(out))
