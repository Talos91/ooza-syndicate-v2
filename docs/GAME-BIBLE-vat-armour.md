# GAME-BIBLE addition - Vat armour (sim-armour, 2026-11-03; for GAME-BIBLE §4 "Nodes and structures")

**Armour** (Daniele, 2026-11-03; lowered and given to the Gooket Launcher in 0.35.0, Daniele 2026-12-26). An owned vat's garrison takes less damage the higher its tier: armour T1 x1.0, T2 x1.1, T3 x1.2, T4 x1.3
(`Rules.ARMOUR_TIER`); a Gooket Launcher T1 x1.1, T2 x1.2, T3 x1.3 (`Rules.ARMOUR_GAT`); relay nodes, laser and juicer none;, multiplied with Fortify / Aegis and the forge's defence in `Sim.garrison_div`. A capture keeps the tier rules as before
(T1-T3 lose one, a T4 stays T4) but the armour starts again at x1.0 and regains 0.01 a second (`ARMOUR_REGAIN_PER_S`) up to its tier's value:
a vat T2 in 10 s, T3 20 s, T4 30 s. An upgrade climbs the same way to the new tier; a swap between vat and Gooket climbs to, or is cut to, the new value. Neutral nodes have none.
Readout: 1-3 small shields (one per 0.1) under the number on the machine's own screen, every seat's, and on the node card; they fill as it regains. Telemetry (same branch): the match event carries `match_id` and `relay_types`.
