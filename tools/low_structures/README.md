# Low structures (debug switch `--low-structures`, 2026-12-24)

Astra's low VatT4 / Laser / Juicer as game copies. Her files are read only; nothing here changes rules, sim or network.

- `python make.py prep <her models> <work>`: names the materials, gives the number screen its UVs (0..1 over `screen_face`).
- Then, per model, with `<work>/root` as the repo, exactly as for VatT1: `tools/repaint/build.py` (Blender), `compose.py`, `sheets.py make`
  (painting template), `sheets.py back` (painted sheet to texture), `write_glb.py`. `uv/<M>_uv.npz` = the layouts the templates were made with;
  a painted sheet only fits these, so copy them to the uv folder instead of making new ones.
- `python make.py check <her models> <game root>`: same triangles as hers, screens upright.
- `assets/low_structures/<M>_paint.png` = stand-in paint until the painted sheets come.
- `tests/low_structures_probe.gd` = strips, beams, cost, and a dump of every drawn body; `clip.py <game root> <dump>` tests the dump against the juicer.
- `digits.py <game root> <dump> <probe log>` = share of the juicer's digits hidden by unit bodies, from the game camera.
- `tests/low_bridges.gd` = share of each bridge hidden (run it with the switch).
