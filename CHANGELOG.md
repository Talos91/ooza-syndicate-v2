# Ooze Syndicate 2.0 - changelog

## 0.38.0 "the screens come alive" - 2027-01-03 (for STAGING and LAB; live stays 0.31.21)

- Release = 0.37.1 + vat-screens ba9004e8 + skill-popup 39e345a6 + home-lizard a057e2a2. No rule or number changed; the version string did, so the room pack is re-keyed to 0.38.0 (protocol unchanged).
- STAGING + LAB 2027-01-03: ooze3 ddbf91e3 (tag v0.38.0-staging), gh-pages 4b7602af (undo 55d2c0c4 = 0.37.1), index.pck 55,443,604 (< 85,000,000), room pack 0.38.0. Checked in emulation; no real phone.
- Number screens on the vats: painted moving pictures when a vat is captured, attacked, upgraded, full or quiet, and when units arrive or leave. Last Stand has a hazard frame, a rocket, draining goo and a 3-2-1. Shields are painted: they flash at a hit and pop when refilled. The number stays readable.
- HOME: the lizard is now the same one as on the VICTORY and DEFEAT pictures, sitting in the room with his own shadow.
- Online room: skills can be chosen reliably. A second tap no longer shuts the panel, and a press counts also while the other player is choosing. On a map without relays HIJACK says why it cannot be chosen.
- ARMIES: with a skill open, a tap on another skill's name chooses that skill.
- Build keys read GOOKET, with a missile, and JUICER, in full.

## 0.37.1 "the new hand" - 2027-01-02 (for STAGING and LAB; live stays 0.31.21)

- Release = 0.37.0 + hand-2 2617a5a2 + clips-hand-2 c97cb67d. No rule or number changed; the version string did, so the room pack is re-keyed to 0.37.1 (protocol unchanged).
- STAGING + LAB 2027-01-02: ooze3 0c3a6b4d (tag v0.37.1-staging), gh-pages 55d2c0c4 (undo 4cca9221 = 0.37.0), index.pck 54,946,052 (< 85,000,000), room pack 0.37.1. Checked in emulation; no real phone.
- Tutorial: the final painted hand. It no longer covers a letter or a number (it lay over the end of GOOKET).
- Skill films: the same hand in the 16 films that show one.

## 0.37.0 "learn it in one round" - 2027-01-02 (for STAGING and LAB; live stays 0.31.21)

- Release = 0.36.4 + tutorial-new 358e8f5a + skill-clips 7040b50d + ai-out 274e8c9b. No rule or number changed; the version string did, so the room pack is re-keyed to 0.37.0 (protocol unchanged).
- STAGING + LAB 2027-01-02: ooze3 c6c307db (tag v0.37.0-staging), gh-pages 4cca9221 (undo 0922926b = 0.36.4), index.pck 54,956,004 (< 85,000,000), room pack 0.37.0. Checked in emulation; no real phone.
- New tutorial: one guided round that covers all the basics (take, grow, shoot, drop, 5:00, win). The TUTORIAL key is on HOME; a new player is asked once. SKIP leaves at any time.
- ARMIES: tap a skill to open its sheet, with a short film of the skill and its live numbers. All 19 skills have one. The films are loose files (`clips/` beside index.html), not in the pack.
- The small screen of VICTORY / DEFEAT shows the winning army celebrating.
- The old AI characters are out of the game and the download.

## 0.36.4 "the finger takes the vat" - 2027-01-02 (for STAGING and LAB; live stays 0.31.21)

- Release = 0.36.3 + numbers-0364 933a8c92 + optimise-0364 26296e4c + balance-0364 032ae39d + touch-offset 6624465d + menu-first-dark 511c539e. Rules changed, so the room pack is re-keyed to 0.36.4 (protocol unchanged).
- STAGING + LAB 2027-01-02: ooze3 bbac4d5a (tag v0.36.4-staging), gh-pages 0922926b (undo b3faf23f = 0.36.3), index.pck 55,323,020 (< 85,000,000), room pack 0.36.4. Checked in emulation; no real phone.
- Fixed: your finger now takes the vat you touch, everywhere on the machine and its platform (the press was read beside the spot, worst on some maps and top vats).
- Balance
  - VEX is weaker: Blitz charges in 105 s (was 90) and makes lines 1.8x as fast (was 2x).
  - AEGIS is stronger: its lines are a little faster (0.93, was 0.90) and HALO lasts 20 s (was 15).
- Numbers and fights
  - The number on a vat now counts every unit as it goes in, and stays visible while it does.
  - Units lost at a vat are seen to burst.
  - Units no longer walk through the machines.
- Small fixes
  - ARMIES: tap an army's trait to read its full text.
  - AEGIS's lit keys are gold, and HALO has a new icon.
  - The defeat card shows the winner's name (or the army).
  - HOME's bottom bar is no longer dark the first time it opens and after a match.
- Faster and lighter (measured on a PC emulating a phone, not on a real phone)
  - Smoother matches: less drawn twice, less waiting for the graphics chip.
  - The second visit starts from the phone's cache, about twice as fast.
  - The download is about 55 MB (was 70).
  - Foldables keep the sharper picture with FPS set to 30.

## 0.36.3 "Pivot keeps producing" - 2026-12-30 (for STAGING and LAB; live stays 0.31.21)

- Release = 0.36.2 + pivot-capture 065d84d3. A rule changed, so the room pack is re-keyed to 0.36.3 (protocol unchanged).
  - PIVOT: the vat it turns into a Gooket Launcher keeps making units at its normal rate, as HALO's vats do since 0.36.2.

## 0.36.2 "Halo keeps producing" - 2026-12-29 (for STAGING and LAB; live stays 0.31.21)

- Release = 0.36.1 + pivot-capture 62f3eaff. A rule changed, so the room pack is re-keyed to 0.36.2 (protocol unchanged).
  - AEGIS's ultimate HALO: the vats it turns into Gooket Launchers keep making units at their normal rate. PIVOT is unchanged: its vat makes none while it is turned.

## 0.36.1 "everything new" - 2026-12-29 (for STAGING and LAB; live stays 0.31.21)

- Release = 0.36.0 (4f7721a5, only ever on the lab) + pivot-capture 0fb49161 + vat-window 32084f0c + vats-dynamo 1a36659e + relay-bridges a9366ec3 (with arena-clean). Maps and rules changed, so the room pack is re-keyed to 0.36.1 (protocol unchanged). No balance number was changed in the last merges.
  - New machines: vats, goo cannon, laser and juicer in one bronze family, and new relays on every map. The old machine models are no longer in the download.
  - Relay bridges are longer and easier to see and tap: 15 maps redrawn (GATE, FORT, CRESCENT, CROSSFIRE, STRAIT 2, FERRY, TILT, SPIRAL, HOURGLASS, OVERPASS, TWIN STARS, LADDER RING, DRAWBRIDGE CROSS, HEX SWITCH, SWITCHYARD), with new map pictures.
  - The arena floor lies deeper, so platforms and units have a real drop below them.
  - MILL is a normal map: RANDOM can pick it and it counts for challenges and XP. It is not ranked, and the result says so.
  - New skill PIVOT: turns one of your vats into a Gooket Launcher for a while. It replaces Brace.
  - Taking a machine plays the goo wave again; a departing platform takes its bridges' parts with it.
  - ARMIES shows each army's goo in a round vat window; AEGIS is gold. Armies go by their name only. AEGIS's trait is called "Long reach".
  - End of a match: tap the small map to see it large; one line says what decided the match when something stood out.
  - Softer goo sound, 13 new match sounds, sounds on the menu keys.
  - The old tutorial, the campaign and the skins are out of the game. Wallet, XP and saved picks stay.

## 0.36.0 "new interface" - 2026-12-28 (for STAGING and LAB; live stays 0.31.21)

- Release = 0.35.1 d58bd24c + maps-switch 1f0d5ff4 + skills-bridges a4b1a6bf + ui-parts 81d740e5 (with ui-lobby 70fd8bd5) + vat-t3 5d55b927 + relay rule 9c9160d1 + Gooket 346ae271 + rotor-medium a64b4cb5. The rules changed, so the room pack is re-keyed to 0.36.0 (protocol unchanged).
  - New interface in the match and in every menu page (`--hud-old` = the old one). The lobby is the same page for PLAY VS AI, HOST and RECONNECT; one tap on the map preview opens the map picker.
  - Relays never leave an orphan bridge: a rotor turns all the way round, a switch goes away for 5 s and comes back; the button and the pad say so (360, 5s).
  - A Gooket hit no longer pushes a line back: it marches on with fewer units. Its rockets split over the lines that attack.
  - Snip is a quick trap (65 s), Tremor defends your own platform (70 s), Tunnel also takes lines already pouring in.
  - 13 maps: retract bridges are switch bridges, five of them redrawn; new map pictures.
  - TEST map X-02 MILL at the end of the picker (never random, unranked). `MapPool.TEST_MAPS_ON` = false before a live promote.
  - New vats T2 and T3; HOME with the new arena; SETTINGS gear works again; a Fold opened and closed keeps its size.

## 0.35.1 "no stop" - 2026-12-27 (for STAGING and LAB; live stays 0.31.21)

- 0.35.0 + arrival-freeze d910b1dd.
  - The picture no longer stops when the first big column arrives at a machine: the machines' shapes are worked out beforehand (assets/family/unit_shapes.res).
  - After any change of a machine model run tests/bake_unit_shapes.gd again; test_unit_doors fails if the file is stale.

## 0.35.0 "rockets" - 2026-12-27 (for STAGING and LAB; live stays 0.31.21)

- Release = 0.34.0 4c741025 + gat-rockets-035 31ff61a8 + arena-bright 4ed0dcf7 + family-fix 55315fd0 + loading-pour 86503b7f. The rules changed, so the room pack is re-keyed to 0.35.0.
  - The Gooket Launcher (goo rockets) replaces the Googatling, on by default; units jump into every machine.
  - Units come out with the order (first one seen after 0.07-0.10 s, was about 2 s).
  - Armour lowered and given to the Gooket Launcher, shown as 1-3 small shields.
  - A desktop browser draws the same brightness as a phone.
  - Machines: tanks moved inward, smaller emblem, one silo for vat T1-T3, polished bronze.
  - Units go round the machines, jump in over their rims through the closest openings, never through a tank.
  - New splash and loading screen (the pour): the goo in the glass is the loading progress; a broken download says so and offers TRY AGAIN.

## 0.34.0 "the machine family" - 2026-12-26 (for STAGING and LAB; live stays 0.31.21)

- Release = 0.33.0 e416fe83 + family-rockets f4a229c6 + units-in-out. The room pack is re-keyed to 0.34.0.
  - Nine new machines in one family, with irises on their tanks.
  - Units go into the machines and come out of the floor portals.
  - Goo rockets instead of the Googatling: a trial behind a switch, off by default.
  - Lab only: buttons for units in (A / B / C), units out, rockets / Googatling, machines new / old.

## 0.33.0 "units first" - 2026-12-26 (for STAGING; live stays 0.31.21)

- Release = 0.32.2 8af48946 + laser-reach 2656d236 + menus-033 02615073. Protocol unchanged (net.gd identical, ooze20-net-9); sim.gd changed, so the room pack is re-keyed to 0.33.0.
  - New menus: the units are big and alive on the menu screens; lobby with a choose panel; VERSUS in a painted room; new VICTORY / DEFEAT screens.
  - VEX's lens and lid take the player's colour, EMBER's tongue stays red, one colour per side, the selected army has a bright frame.
  - A laser burst starts only on a line its beam can hit, so a line cut at the range edge no longer keeps the laser off other bridges.

## 0.32.2 "one bridge" - 2026-12-26 (for STAGING; live stays 0.31.21)

- Release = 0.32.1 a21479b1 + copper-calm fd815c1b + laser-one-bridge 2cdb4298. Protocol unchanged (net.gd identical, ooze20-net-9); sim.gd changed, so the room pack is re-keyed to 0.32.2.
  - Calmer copper on the nine machines: fewer and quieter copper parts (version B).
  - A laser burst stays on the one bridge (or platform) its beam lands on, and only units where the beam is die. Burst length, kills, range and reload unchanged.

## 0.32.1 "living portraits" - 2026-12-25 (for STAGING; live stays 0.31.21)

- Release = branch next-0321 (topbar-units 1275a2cc + copper-t4 8321e895) on 0.32.0 854d4272. Presentation only: net.gd, sim.gd and the maps are identical (ooze20-net-9), but VERSION must match online, so the room pack must be re-keyed to 0.32.1.
  - Daniele 12-25: both AI screens are out of the match top bar. The AIs stay on the vat screens.
  - Daniele 12-25: the two unit portraits are much bigger (81x64 pt, were 38x38), in bronze frames over the bar's ends.
  - The portraits react to the match: attacking, attacked, platform captured or lost, skill used or taken, winning, losing, Last Stand, victory, defeat. The rival's portrait shows nothing you cannot see yourself (fog, decoys).
  - A unit's skin takes the player's real colour; eyes, goggles, armour and metal keep theirs.
  - Daniele 12-25: painted copper on all nine machines (vats T1-T4, the three Googatlings, Laser, Juicer). `--grey-machines` = the grey ones.
  - Vat glass: the goo sits inside the glass, no hidden lids showing through, a clear edge line and one soft reflection.
  - New suite tests/test_unit_face.gd.

## 0.32.0 "the new look" - 2026-12-25 (for STAGING; live stays 0.31.21)

- Release = branch new-look-0320 (from hover ff238972) on ooze3 6000dde0. Protocol unchanged (net.gd and sim.gd identical, ooze20-net-9), but relay and laser times and the layout of Y-06 STRAIT 2 are new: the room pack must be re-keyed to 0.32.0 with the new scripts/rules.gd and maps4/Y-06-strait-2.json.
  - The new look is the game on every map: painted arena and platforms, cartoon rock, calmer goo, repainted vats, guns and units (one body colour per player).
  - Low VatT4, Laser and Juicer, so no machine hides a bridge; units leap into the Juicer's bowl.
  - Platforms hover over the lake; goo runs into the producing ones in its own colour (Daniele 12-25: "Keep PLAIN").
  - Y-06 STRAIT 2: the centre stands on a diagonal, so the camera sees every bridge (Daniele 12-24, option A).
  - Daniele 12-25: relays wait +50 % between two firings (switch and retract 5 -> 7.5 s, rotation 14 -> 21 s). The 1 s warning and the switch itself stay.
  - Daniele 12-25: laser tower reload +30 % (2.0 -> 2.6 s, "too strong right now"). Burst length and kills per burst stay.
  - `--old-look` = the 0.31.21 look; its art files are kept.

## 0.31.21 "lobby fixes" - 2026-12-23 (STAGING; live promote waits for the room server)

- Release = branch rel03121-release on ooze3 59bb2bcb (branch lobby-fixes), with main a5939967 merged in (changelog only). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.21 and is owed (server unreachable).
  - Daniele 12-23: in a room, tapping ARMY then SKILL no longer leaves the room. HOME returns to the lobby, ARMIES opens with SAVE - LOBBY; only LEAVE ROOM leaves.
  - Daniele 12-23: the old arena SETTING selector (5 looks) is removed from match setup and the lobby; each arena keeps its own background.
  - New suite tests/test_lobby_stay.tscn.

## 0.31.20 "guest never waits for ever" - 2026-12-19 (STAGING only; live stays 0.25.3)

- Release = branch rel03120-release on ooze3 acdcb33b (branch freeze-guest-begin). Protocol unchanged (ooze20-net-9); the room pack is re-keyed to 0.31.20.
- 0.31.20 = online: a phone that loaded but missed the round's start no longer waits for ever on WAITING FOR EVERY PLAYER TO LOAD (re-asks every 2 s, starts on the host's first snapshot, gives up after 120 s with RECONNECT); menu key crash-log fix.

## 0.31.19 "no isolated nodes" - 2026-12-17 (STAGING only; live stays 0.25.3)

- Release = branch rel03119-release on ooze3 ee4ef65c (tag v0.31.19-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.19. The sim rules changed, so site and room server must match.
  - Daniele 12-17: a node is never left unreachable (except briefly while bridges collapse). Sim: relay_cut() refuses a fire that would cut a node off (tap, Hijack, Blitz); the Last Stand / Very Last Stand keep the standing map whole over the bridges open now; a relay left with no bridge goes up with its platform. The AI skips held relays; button, card, tap reply and ready cues show why.
  - Y-03, Y-04, Y-05, Z-06 re-baked with fixed bridges where a relay could isolate a node.
  - tests/test_connectivity.gd (all 27 offered maps) is in tools/suites.sh and the CI list; it fails on 0.31.18 (201 FAILs) and passes here.

## 0.31.18 "rush 1.8x" - 2026-12-16 (STAGING only; live stays 0.25.3)

- Release = branch rel03118-release on ooze3 c328d9b6 (balance d343a833 + verify-known; tag v0.31.18-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.18.
  - Rush (surge) speed 2.0x -> 1.8x (+80 %; it was +75 % before 0.31.17). VEX's speed passive multiplies with Rush: a VEX line under Rush now peaks at 1.98x (2.20x in 0.31.17). Door speed unchanged. The 0.31.17 entry's "Rush 2.0x" is superseded.
  - tools/verify-known.json: the two test_ai_curve entries match the check names, not their measured numbers.

## 0.31.17 "balance pass" - 2026-12-16 (STAGING only; live stays 0.25.3)

- Release = branch rel03117-release on ooze3 (balance eb1d2233 + telemetry 52dfd6af as d894531b; tag v0.31.17-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.17 so the staging room server runs the same rules. All numbers in scripts/rules.gd; table: handoffs/worker-reports 2026-12/balance-0317-data/change-table.md.
  - Factions: VEX speed 1.15 -> 1.10, BLOOM speed 0.90 -> 0.95, EMBER attack 1.10 -> 1.07, AEGIS production 0.915 -> 0.94.
  - Abilities: Burnout kills_per 4 -> 8, Blitz charge 75/60 -> 90/75 s, Echoes disrupt 8 -> 12 s, Demote cd 75 -> 110 s, Overtime cd 35 -> 40 s, Rush 1.75x -> 2.0x, Evict cd 32 -> 26 s and share 65 -> 75 %.
  - Telemetry: the match event's stats gain casts, ult_casts, loadout, opp_faction (consent rules unchanged; scripts/telemetry.gd only).

## 0.31.16 "idle life" - 2026-12-15 (STAGING only; live stays 0.25.3)

- Release = branch rel03116-release on ooze3 f2c1a4a7 (tag v0.31.16-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.16. Source: anim-s5 (2 commits, presentation only; sim.gd untouched).
  - HOME: the version is back on the main menu (Daniele 12-15); test_viewports checks it (700 checks).
  - Animation pass slice 5, idle life: vat breathing, head-of-line hop, retract dock dust, forge embers (scripts/juice.gd, fx.gd, life44.gd, unit_view.gd, menu.gd).

## 0.31.15 "animation pass 4" - 2026-12-14 (STAGING only; live stays 0.25.3)

- Release = branch rel03115-release on ooze3 3f9784bc (tag v0.31.15-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.15. Source: J4 animation pass slice 4 (presentation only; sim.gd untouched).
  - Menu: a new page fades in with a 6 pt rise, the dim fades in with a 10 pt sheet rise, stepper / option values tick; all three off under reduced motion (scripts/juice.gd, menu.gd, life44.gd).

## 0.31.14 "animation pass 3" - 2026-12-14 (STAGING only; live stays 0.25.3)

- Release = branch rel03114-release on ooze3 055abc1d (tag v0.31.14-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.14. Source: J4 animation pass slice 3 (presentation only; sim.gd untouched).
  - More juice and fx (scripts/juice.gd, fx.gd, main.gd, hud12.gd, hud_p1.gd); detail in handoffs/worker-reports 2026-12/anim-pass-s3-report.md.

## 0.31.13 "animation polish" - 2026-12-14 (STAGING only; live stays 0.25.3)

- Release = branch rel03113-release on ooze3 fd57a7d8 (tag v0.31.13-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.13. Source: anim-polish (presentation only; sim.gd untouched).
  - Capture burst, VICTORY entrance and result-screen keys polished (scripts/juice.gd, match_screens.gd, hud.gd); test_viewports gains a result-screen check (it prints the same 5 `Net` SCRIPT ERRORs as test_ui_kit under -s).

## 0.31.12 "smooth bridges" - 2026-12-14 (STAGING only; live stays 0.25.3)

- Release = branch rel03112-release on ooze3 6cda8f7d (tag v0.31.12-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.12. Source: smooth-bridges (presentation only; no map, sim or rule change).
  - Switch bridges follow one smooth curved route on all maps (scripts/bridge_route.gd, kit3_relay.gd, relay_view.gd); test_crooked 3113 checks and test_routes updated.

## 0.31.11 "start juicers" - 2026-12-14 (STAGING only; live stays 0.25.3)

- Release = branch rel03111-release on ooze3 1a9ac668 (tag v0.31.11-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.11. Source: start-juicers (Daniele 2026-12-14: "at game start NO relay should be unbuilt").
  - Y-07 Ferry (relays 2, 7), Z-03 Relay Gap (9) and Z-06 Relay Clusters (10) now start with a neutral Juicer (forge, T2) on every relay that was bare. Map data only; tests/test_map_pool.gd gains _start_relays_built.

## 0.31.10 "animation pass 2" - 2026-12-14 (STAGING only; live stays 0.25.3)

- Release = branch rel03110-release on ooze3 494733a9 (tag v0.31.10-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.10. Source: J4 animation pass slice 2 (presentation only; sim.gd untouched).
  - Capture sparks back (they now draw on Web: 12 sparks + seat-colour flash), tier-up pop, build thunk, laser tower squat, hit knock + glow, Googatling recoil, skill-plate squeeze, status line slide, VICTORY/DEFEAT result entrance with reward count-up, hex-chip pick tween (scripts/juice.gd and others). Reduced motion turns it all off.

## 0.31.9 "animation pass 1" - 2026-12-14 (STAGING only; live stays 0.25.3)

- Release = branch rel0319-release on ooze3 aedaedca (tag v0.31.9-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.9. Source: J4 animation pass slice 1 (presentation only; sim.gd untouched).
  - New scripts/juice.gd: small responsive animations - button / tap punch, selection ring landing, capture squash-and-stretch, launch / arrival pops, tube ease and quota tick on the HUD (hud.gd, hud12.gd, hud_p1.gd, fx.gd, combat_fx.gd, kit45.gd, life44.gd, ui_kit.gd, main.gd).
  - Capture sparks dropped for now (CombatFx sparks did not draw in the Web capture); frame time unchanged (44.4 vs 44.5 fps headless Chrome).

## 0.31.8 "foldables" - 2026-12-14 (STAGING only; live stays 0.25.3)

- Release = branch rel0318-release on ooze3 aab32a28 (tag v0.31.8-staging). Protocol unchanged (net.gd identical, ooze20-net-9); the room pack is re-keyed to 0.31.8. Source: foldable-phone scaling rule.
  - One viewport rule (scripts/view_fit.gd, Rules VIEWPORT RULE, docs/VIEWPORT-RULE.md) scales HUD, UI kit and map framing on Fold6/7 inner + cover and Flip6/7 screens; web/fullscreen-gate.js adjusted (?v=31-8).
  - New tests/test_viewports.gd: 452 checks, 0 failed (74 failed on 0.31.7).

## 0.31.7 "curved bridges" - 2026-12-11 (STAGING only; live stays 0.25.3)

- Release = branch rel0317-release on ooze3 e1afcbdb (tag v0.31.7-staging). Protocol unchanged (net.gd identical to 0.31.6, ooze20-net-9); the room pack is re-keyed to 0.31.7. Source: curved-bridges J1 (map-builder).
  - Curved routed bridges and the relay switch animations follow the routed curve (bridge_route.gd, kit3_relay.gd, fx.gd; dev flag --relay-pose in main.gd).
  - tests/test_crooked.gd extended: 2953 checks, 0 failed.

## 0.31.6 "end rules" - 2026-12-11 (STAGING only; live stays 0.25.3)

- Release = branch rel0316-release on ooze3 b289616b (tag v0.31.6-staging). Protocol unchanged (ooze20-net-9; the snapshot's quota array gains a 4th element, additive); the room pack is re-keyed to 0.31.6. Daniele 12-11.
  - KNOCKOUT: a player with no node, line, throw or monster left loses at once, Last Stand included ("a game disappearing is a hard loss").
  - TOWERS ONLY: a player holding only laser towers (Googatling / Laser tower) with no unit out cannot win; when the rival's quota reaches 3 the match ends for the rival. The end screen names the reason (host sends it to guests).
  - New tests/test_end_rules.gd (23 FAIL on 0.31.5, 0 now); test_laststand_reach accepts a knockout end.

## 0.31.5 "room full" - 2026-12-08 (STAGING only; live stays 0.25.3)

- Release = branch rel0315-release on ooze3 55fbd0d2 (tag v0.31.5-staging). Protocol unchanged (ooze20-net-9; relay.py unchanged); the room pack is re-keyed to 0.31.5. Daniele and a friend got "room full": their phones ran different builds.
  - online: a room refused for a different build now says so (names both ALPHA builds and who must reload) and the older tab reloads itself; the match host logs each refusal.
  - web/update.js (?v=31-5): a stale tab reloads on the menu and is checked before CREATE / JOIN. New tests/test_room_version.gd.

## 0.31.4 "darker decks" - 2026-12-07 (STAGING only; live stays 0.25.3)

- Release = branch rel0314-release on ooze3 e39a4955 (tag v0.31.4-staging). Protocol unchanged (net.gd and server/ identical to 0.31.3, ooze20-net-9); the room pack is re-keyed to 0.31.4. Look change only (map-pale option B, Daniele 12-07).
  - Decks and bridges darker, cool slate so the map no longer reads pale on phones (DECK_TONE 0.55 / 0.60 / 0.70, plain-bridge light x0.5); scene light, structures, vats, pit, units and all colour rules unchanged.

## 0.31.3 "straight platforms" - 2026-12-06 (STAGING only; live stays 0.25.3)

- Release = branch rel0313-release on ooze3 d38fb190 (tag v0.31.3-staging). Protocol unchanged (net.gd and server/ identical to 0.31.2, ooze20-net-9); the room pack is re-keyed to 0.31.3. Daniele reported crooked platforms; fixed at the generator / bake (maps-crooked).
  - Relay mechanism (honeycomb) bent along curved routed bridges; mirror bridges equal on Y-07 / Y-11 / Y-14 (mirror / half-turn symmetry of platforms and routes, relay mechanism on its route within 0.10 m).
  - New tests/test_crooked.gd: 85 crooked checks on 0.31.2, 0 of 2708 now.
  - Bridge speed doc: 4.27 m/s since 0.31.1.

## 0.31.2 "approved names" - 2026-12-04 (STAGING only; live stays 0.25.3)

- Release = branch rel0312-release on ooze3 e11c6e25 (tag v0.31.2-staging). Protocol unchanged (net.gd and server/ identical to 0.31.1, ooze20-net-9); the room pack is re-keyed to 0.31.2. Names / UI change only (names-apply 3a636b83, aa808207, e11c6e25).
  - Approved skill names; Last Stand stages read COLLECTION DAY / FINAL NOTICE.

## 0.31.1 "one bridge speed, one HUD, balance" - 2026-12-04 (STAGING only; live stays 0.25.3)

- Release = branch rel0311-release on ooze3 42cf9439 (tag v0.31.1-staging). Protocol unchanged (net.gd and server/ identical to 0.31.0, ooze20-net-9); the room pack is re-keyed to 0.31.1 and carries the new timings. From Daniele's 0.31.0 phone check (12-03) and the 12-04 locks.
  - Constant bridge speed (Daniele 12-03): units cross every deck at one speed (3.63 m/s when made; 4.27 m/s since the 15 % trial ended, see balance).
  - Balance 12-04: the 15 % trial is over (BRAWL_TRIAL_15 1.0); Last Stand 5:00, Very Last Stand 7:00, match end 8:00; the pit drain follows LAST_STAND_TIME.
  - HUD P1: the ONE in-game HUD in style P1 (LOCKED 12-04), skill plates 82 x 86 pt.
  - Slim screen bezels on the 12 kit3 screen models (LOCKED 12-04).
  - SETTINGS shows COMING SOON, dead settings removed, LAST STAND switch hidden, HOME challenge fits.
  - opt-031: pck 82.93 -> 62.5 MB (headroom ~22.5 MB under 85 MB); colour maps lossy WebP q0.95 (need Daniele's eye); vat-screen textures preloaded.
  - Vat screens: 10 states (LOCKED 12-03), the screen stays on while the vat upgrades.
  - Old screens: 20 screens rebuilt on the 44 pt kit (LOCKED 12-03); hero goo pool under the heroes removed.
  - Known: far vat count 9.6 pt below the 12.5 pt probe floor; test_proto_debug, test_tutorial, test_laststand_waits (verify-known).

## 0.31.0 "painted pit, one colour, new menu" - 2026-12-03 (STAGING only; live stays 0.25.3)

- Release = branch rel0310-release on ooze3 5845d6d0 (tag v0.31.0-staging). Daniele 12-03: "version 31, so much is in it: background, HUD etc". Protocol unchanged (net.gd and server/ identical to 0.30.6, ooze20-net-9); the room pack is re-keyed to 0.31.0. Includes the whole 0.30.7 content.
  - Painted pit background (pit-0307): the painted MAP r1 pit under all 27 maps, 4 flips and a per-map lake colour.
  - Light and material: softer light (the middle of three levels); dark platform and bridge rims; owned rims glow in the owner's colour (rims-0307).
  - ONE MAIN COLOUR per player: goo, units, AI, troop count and halo all in the one seat colour (polish-0307); AI faces tinted to the seat colour.
  - Send ring (ui-0307): hold 0.3 s to open, remembers the last value, cancel cue.
  - Last Stand rule A (laststand-0307): a cutting launch waits.
  - Routed bridges (bridges-0307): spread, curved bridges keep their travel times. Known nit: relays look faceted on tight curves.
  - New 44 pt menu (menu44): 14 screens, S3 bronze keys, HOME layout G1; life pass on all 14 screens (heroes, map shots).
  - Skins out: CUSTOMIZE shows COMING SOON (skins-out).
  - Known: far vat count 9.6 pt below the 12.5 pt probe floor; test_proto_debug and test_tutorial pre-existing fails.

## 0.30.6 "light, metal and vat screens" - 2026-12-02 (STAGING only; live stays 0.25.3)

- Release = branch ooze3-release-0306 on ooze3 ef03d501 (tag v0.30.6-staging). Protocol unchanged (net.gd and server/ identical to 0.30.5, ooze20-net-9; no rule or number changed; rules.gd differs only by the version string). From Daniele's phone check of 0.30.5 ("too dark, screen art too big, face colour = digit colour") and his pick of material + light ("this works").
  - Vat screens (screen-0306): count, faces, banners and words stay inside a 10 % safe margin of the glass on every side (measured over 2,640 states; 0.30.5 touched the edge, 0 %).
  - Colour: a fresh profile plays as FACTION colour by default (an old saved "A" moves to faction once); mirror matches show two colours for each faction.
  - Player zoom is off (pinch and wheel no longer move the camera).
  - Lighting (light-0306, scripts/look.gd only): sun x0.8, fill and rim x1.0, ambient 0.4 and warm, plus a reflection-only sky so the metal has something to mirror.
  - Materials (mat-0306): the vats T1-T4 and the drill had their r8 paint read from the wrong UV set (TEXCOORD_1 ignored by Godot), so it was partly lost; fixed in the kit3 GLBs. Metal factor capped at 0.3.
  - Looks (look-0306): neutral vat goo is light grey (was near black); empty VatT2 pads grey like T1.
  - Known: the far vat count is 9.6 pt, below the 12.5 pt probe floor; accepted for Daniele's phone check.

## 0.30.5 "bridges, belts and vat screens" - 2026-12-02 (STAGING only; live stays 0.25.3)

- Release = branch ooze3-release-0305 on ooze3 c889ab5e (tag v0.30.5-staging). Protocol unchanged (net.gd and server/ identical to 0.30.4, ooze20-net-9; no rule or number changed; rules.gd differs from 0.30.4 by the version string and one comment).
  - Conveyor curves (ooze3-conveyor-0305): painted curve + length pieces baked from the r1 belt, wired for every conveyor, so curves no longer fall back to the old kit.
  - Bridge mid-deck fix (ooze3-bridges-0305): the painted r8 bridge ends replace the old white piers, and flat module joints close the black hole at the middle of bridges.
  - Bridge kit r2 (ooze3-bridgekit-0305): the designer's kit ported into the game: rim-cut ends, swept curves, L / T landings.
  - Skill rail goo (ooze3-goo-0305): the vials fill from EMPTY to the TOP in the faction goo colour (was white goo over blue stopping at about 3/4).
  - AI vat screens (ooze3-vatscreens-0305): the count, faces and reactions are drawn on each structure model's own screen_face glass; the floating count panel is removed.
  - Known: the 2 old relay-socket tiles on Y-07 show no count (by design).

## 0.30.4 "painted structures" - 2026-12-01 (STAGING only; live stays 0.25.3)

- Release = branch ooze3-structures-r8 on ooze3 806c433e (tag v0.30.4-staging). Protocol unchanged (net.gd and server/ identical to 0.30.3, ooze20-net-9).
  - Painted structures (Daniele 12-01 "Yes, import", 512 px lossless after the 1k-vs-512 test): the designer's export r8 + relays r1 art in the model slots, built into assets/kit3 by tools/kit3/make_kit3.py (each shared texture stored once). Platform, vats T1-T4, Googatling T1-T3, laser, juicer, launcher T1-T3 and the relay pedestal.
  - Bridges: every flat deck is the painted r8 bridge (7.68 m modules, stretched to fit; relay decks keep their state colour on the goo strip).
  - Relays: retract = the r1 stages and rams, sliding and collapsing with the deck slide; switch = the r1 collars at both bridge ends, the honeycomb dissolving as the drawbridge lifts; rotation = the r1 rotor round the relay, turning with the swing deck. Their neon carries the relay state colour.
  - Drill: one painted r8 drill under every column (the goo flow still shows through its glass); replaces the kit2 collar, legs and bands.
  - Conveyor (straight only; curves stay the old kit, Daniele's open question) and ferry barge: wired with the r1 pieces; no 3.0 map uses them yet.
  - Web pack cleanup ("Cleanup first, all in one", Daniele 12-01): excluded from the Web export (files stay in git), each proven unused in the 3.0 build: assets/kit/junctions (no 3.0 map has a junction), assets/art/campaign and the five faction pictures assets/art/<faction>.png (campaign pages only; campaign is COMING SOON), assets/ui/lab37 except PAINT-P2 and MASK-P2-OWNER-EDGE (tutorial coach only). Replaced by kit3 and dropped: the old decks (Deck_S, Deck_*_v2, Deck_Retract, Deck_Remote), the old retract / switch / remote gates, the old belts and ferry decks / rails, the kit2 drill parts. index.pck 74.9 MB (0.30.3: 83.7 MB).

## 0.30.3 "send ring art" - 2026-11-30 (STAGING only; live stays 0.25.3)

- Release = branch ooze3-ring-0303 on the 0.30.2 hotfix (tag v0.30.3-staging). Protocol unchanged (net.gd and server/ identical to 0.30.2, ooze20-net-9).
  - Send ring art (Daniele 11-30 approved ring geometry r01 + style r01: "so long as its clear that is 25 50 75 or all and we are good"). The full ring round the TARGET vat is now the painted bronze and smoked-glass ring, fixed at 57 / 109 pt. The game pours your faction goo into each socket, filled to that sector's share (25% a quarter of the socket, ALL full), tints the outer and centre tubes your seat colour, and writes 25% / 50% / 75% / ALL at 16 pt with each one's "-N" under it. The picked sector lights up with a seat-colour rim and the other sectors dim. The centre shows "-N" and the share it sends (the last pick, ALL at match start).
  - The full painted ring may now open over the top band or the skill rail when its target is near them; it only needs to fit the screen. Where it does not fit, the 3/4, half or 135-degree fan from 0.30.2 stays (code-drawn, same goo, labels and sizes). Behaviour unchanged otherwise. Taps >= 44 pt, ring text >= 12.5 pt.

## 0.30.2 "send ring hotfix" - 2026-11-30 (STAGING only; live stays 0.25.3)

- Release = branch ooze3-hotfix-0302 on ooze3 ae5d958e (tag v0.30.2-staging). Protocol unchanged (net.gd and server/ identical to 0.30.1, ooze20-net-9).
  - Send ring = the lab's ring (Daniele 11-30: "same as in the LAB"). It opens on the TARGET vat when the drag reaches it (0.30.1 opened it on the source), as ONE full circle of four slices 25% / 50% / 75% / ALL (a 3/4 or half ring near the pit edges), smoked glass with the seat-colour neon tube, the picked slice lit. The centre shows and sends the share you picked last (ALL at match start); let go off the ring = cancel. The source vat screen shows the units about to leave; "SEND N · share" sits above the ring. Taps >= 44 pt (centre at least 50 pt, the lab's 40 raised for the narrowest fan).

## 0.30.1 "Ooze 3.0, no left HUD" - 2026-11-30 (STAGING only; live stays 0.25.3)

- Release = branch ooze3 1e106121 + this version commit (tag v0.30.1-staging). Protocol unchanged (net.gd and server/ identical to 0.30.0, ooze20-net-9); the staging room pack moves with the build to 0.30.1.
  - UI round 12 (ui12 37dbe499): no left HUD column. Notch on the left, skill rail on the right, pause and sound top right, the send radial opens on the source node, AI face screens on.
  - Maps (maps12 a612962f): re-baked and centred on the viewport. Wider pit, longer bridges. Z maps kept.

## 0.30.0 "Ooze 3.0, first staging" - 2026-11-28 (STAGING only; live stays 0.25.3)

- Release = branch ooze3 a7e4e352 + this version commit (tag v0.30.0-staging). ooze3 = main 0.25.3 e33f9c90 + lab4 (tag lab4-final 61c2eb6e) + 3.0 work packages WP1-WP6 (plan handoffs/3.0-ARCHITECTURE-PLAN 2026-11-27.md). Protocol tag ooze20-net-9 (was net-8): the staging room pack moves with the build; live rooms stay net-8 / 0.25.3. Base build only: no new art (Daniele 11-27).
  - 3.0 rules (Daniele 11-27, from the lab): platform R 7.6 with no pier; joints (vat-to-vat edges without a deck); relays rotate / retract / switch, relays never in clusters; Last Stand = the quota (1 point per tier), quota score in the AI message area; unit speed x0.75 (trial); Googatling reach = its own platform, power x1.0, ammo 1 unit per 3 kills; vats keep producing while they upgrade; sinkhole rebuild allowed; the forge relay is now the JUICER.
  - Node categories: normal (vat or Googatling T1-T3), SPECIAL T4 vats = neutral hotspots with a big garrison and the top production (placeholder numbers to tune), relay (laser or juicer).
  - Maps: the 19 POOL G maps rebaked as Y maps for the 3.0 camera (fewer nodes, clusters, longer bridges, relays alone) + 8 new Z maps; wide bridges (deck 4.488 m); Board3 fixed camera, map and top bar centred on screen.
  - Vat screens: the count, conquests and the Last Stand line live on the vat screens; no HUD troop count, no Last Stand banner, no painted halo round a conquered vat. HUD hugs each edge by the device safe area. OPTIONS: count size stepper, 5 sizes, default 1.0.
  - Modes: BRAWL 1v1 only. SIEGE leftovers, 2v2 / FFA / co-op code and the lab build switches deleted (tag ooze3-pre-wp6 keeps them); tutorial and campaign stay COMING SOON. The Web pack ships the 3.0 pool only (index.pck about 82 MB).

## 0.25.3 "hotfix" - 2026-11-27 (staging, then LIVE 2026-11-27 on Daniele's "go live")

- main + tag v0.25.3 = e33f9c90; gh-pages 4c91619d; index.pck 83,627,200; live room ooze20-net-8 / 0.25.3, test_dedicated + test_relay PASS. Checked headless / curl; Daniele's phone check of staging was the gate.
  - Last Stand: the line counts down to the Very Last Stand and no longer ends in nothing; no OUTWARD / INWARD text.
  - Laser relays (G-02/04/06/13) and the G-07 ferry take a laser or a forge again.
  - Rebuild after a sinkhole (player and AI).
  - Relay build option on maps that lacked it (launcher-only G-05 / G-08 stay without a relay slot, Daniele OK).
  - Live app icon = cyan goo drop with the dragon crest; staging = pink goo drop with the WIP badge.

## 0.25.2 "cleanup" - 2026-11-23 (staging, then LIVE 2026-11-23 on Daniele's word after his staging phone check)

- **LIVE 2026-11-23**: main tag v0.25.2 = 229fd590; gh-pages 5e1c966c (root = staging bytes; staging/, lab/, CNAME untouched); live index.pck 82,995,348 (was 88,822,112) = staging; live room ooze20-net-8 / 0.25.2, test_dedicated + test_relay PASS. Staging first: gh-pages e17d70a4. Checked headless / curl only; no real-phone check of the live build beyond Daniele's staging check.
- Fix before release: cleanup (c) had deleted 12 of the 25 2v2 maps test_ai_coop samples (44 % vs 65 %); 229fd590 restores them (0 B in the pck).

- Daniele, Hub Desk dec-pack-clean-old-stuff = a; everything deleted is back from tag archive-2026-11-23 (= main 0.25.1 1a716645).
  - pack-clean: the Web pack ships only pooled + code-referenced maps; export templates off H:.
  - Deleted 65 archived maps4 maps + thumbnails (tests still load the other 37 archived maps).
  - Deleted SIEGE (locked off since 0.18.7) and the 5-6 seat modes (FFA5, 3v3, 2v2v2) from the code; wire format unchanged.
  - Deleted the round-19 HUD, the dev HUD fallback flags (--hud-old, --hud-lab29, --hud-40b6), the light round-3 sheets.
  - Deleted the --no-kit2 fallback vats and the lab-kit review sheets. The live HUD / menu art (lab29, lab37, hud40, hud43, menu43, menu45, armies43, round3 dark) and the live lab kit stay.

## 0.25.1 "45B menus, AI reactions, B4 background, drill node" - 2026-11-18 (STAGING only; live is 0.23.21)

- Release release-0.25.1 = main a809439f + ui-remake-45b 3a6c8607 + ai-reactions 9f1f8bb9 + b4-staging 0a9a9abf + kit2-staging 5584a520 (merge.renormalize, 0 conflicts). net.gd unchanged; protocol tag stays ooze20-net-8; staging room pack moves with the build.
  - 45B menus remade from the director's five-screen package; 16:9 SKILLS on one page at 12.5 pt.
  - AI reactions: 17 reactions x 5 AIs.
  - B4 flat background (real 3D pit), old floor world stripped.
  - Static size-D drill node (kit2), prequel to the missile update.

## 0.25.0 "copper punk UI, HUD zones, map pass, max 4 seats" - 2026-11-18 (STAGING only; live is 0.23.21)

- Release release-0.25.0 = main 2340236 + ui-build-43b ac44b3c (fast-forward-able; merge commit, 0 conflicts). net.gd changed (max 4 seats), protocol tag stays ooze20-net-8, so the staging room pack moves with the build.
  - Copper punk menus and HUD from the director's 43B packs (plum ground, copper art-deco trim); designer 10 FIX rounds applied.
  - HUD zones per Daniele's frame: notifications on the board (text / icons, no top banners), AI moods on the AI screens (1v1 each, 2v2 per team, FFA alternating), skill column and score goo shading.
  - Map pass: 17 of 19 G maps refit to the pit (G-14 and G-19: 26 bridges, Daniele's call); zone sweep 0 overlaps.
  - Max 4 seats (net.gd): FFA5, 3v3 and 2v2v2 archived; no selector, set_mode refuses them. Modes: 1v1, FFA3, FFA4, 2v2.
  - Known gap: the start note has no home in the hud-43 layout.

## 0.24.6.1 "AI screens centred" - 2026-11-17 (STAGING hotfix; live is 0.23.21)

- Release = main 0c9263e + units-models-1117 f1a6b67 (merge). Daniele saw the AIs sitting too high and cut off in the VERSUS screens: each AI is now centred in the glass, sized by the largest, nothing clipped (only the ai_screen_* PNGs and their builder change). No net.gd / protocol change (ooze20-net-8).

## 0.24.6 "five new oozes, ooze heroes, AI screens in a new frame" - 2026-11-17 (STAGING only; live is 0.23.21)

- Release release-0.24.6 = main 81169f0 + units-models-1117 149043b (fast-forward, 5 commits). No net.gd / protocol change (ooze20-net-8), so no room-server pack.
  - Five new ooze AI models (Daniele's 2026-11-17 models: VEX, EMBER, AEGIS, BLOOM, NULL) as the game units: original geometry, 1024 textures, neon line tinted the seat colour, sizes from the locked lineup heights.
  - Ooze-heroes lineup in every unit picture: ARMIES tabs, army picker, cosmetics tabs, lobby army tiles, room seat portrait, frame cards, VERSUS (new hero + seat-colour neon layer).
  - VERSUS (prematch) AI screens: each seat's ooze with its faction AI on a small screen above it, in Daniele's new bronze / steel frame, blinking on its own beat.
  - VEX neon fix: the right-side neon wedge beside the glyph now takes the seat colour (it stayed blue); AEGIS albedo 1.0 (no longer mustard).

## 0.24.5.1 "M-15 / N-06 back for 2v2 + FFA" - 2026-11-15 (STAGING hotfix; live is 0.23.21)

- The G pool is all 1v1, so 2v2 / FFA had no map. M-15 and N-06 are offered as is (Daniele: "Use M-15 / N-06 as is") through `MapPool.MULTI_FILL`, only for modes no G map seats, never for 1v1; they stay on REWORK. No net.gd / protocol change (ooze20-net-8).

## 0.24.5 "map pool G, readability D, new menus, HUD 40B6" - 2026-11-15 (STAGING only; live is 0.23.21)

- Release release-0.24.5 = main 8d50c11 + map-pool-g 8573deb, demolish-tap 7eeaf7a, readability-d 0369897, hud-40b6 19f90e1 (contains ui-import 93249a2), merged in that order, no conflicts. No net.gd / protocol change (ooze20-net-8).
  - Map pool G: 19 shrunk maps G-01..G-19 at 2 / 4 / 6 m; 18 on MapPool.REWORK; G-01/02/03/04/06 bridges straightened (curves kept G-05/10/15/16). Unit speed unchanged.
  - Demolish / Sever: tap-aim A+X+B on the connectors (piers or two-deck curve junctions); units standing on a connector fall with it.
  - New menus / navigation / modals / end screens (ui-import, 40B2 look).
  - Match HUD 40B6 with the 40B5 skill keys.
  - Readability style D on all five settings (below).

### readability D (branch readability-d)

- Daniele 2026-11-15 ("cream everywhere" -> picked D on all five settings: "yes all five but pay attention you have pit shadows even if pit are actually at ground level"). View only: no rule / number change, no net.gd / protocol change, no new textures.
  - look_theme.gd: node platforms + pillars (Platform_*, Node_Base, Relay_Mount, pillar zone) in the setting's own dark = mix(pit, deck, 0.25 base / 0.35 trim); bridges (Deck_* / Pier_*, new kind "bridge") keep the setting's deck colour. The lab gets its own slate (deck #4B535B / #454D55, rim #30363C / #5E6A72, pillar #3A4148 / #56606A) without becoming an "active" theme (surround, floor, HUD shells, walkway, vats, relays, tubes, glass unchanged). Pits keep every setting's colours.
  - contact_shade.gd + shaders/contact_shade.gdshader: seat plates (seat colour, alpha 0.4, soft edge, Rules.R x 1.86) on owned nodes, set on capture, not per frame (COLOUR RULE: neon / plate = seat, goo = faction); contact shadows 0.275: a soft floor drop shadow under each elevated platform and along each bridge (offset = height above the floor x (0.075, 0.1); band width = the measured Deck_S width x 1.2), a grounding ring under each building; nothing under 1 m above the floor, nothing on pits.

## 0.24.4 "menu, HUD 37, Rodin units" - 2026-11-15 (STAGING only; live is 0.23.21)

- Release release-0.24.4 = main 41ff925 + props-place 8d410bb, relay-v3-column f68a543, units-wire de04f0d, hud-37 8b54401 (contains play-fixes ea32f19), menu-bg-2 54b69ad, merged in that order, no conflicts. The finished branches as they are: no optimization / cleanup pass (Daniele 2026-11-15). No net.gd / protocol change (ooze20-net-8).
  - props-place: old floor decorations removed (props themselves pulled, parked in 726e6e9).
  - relay-v3-column: new relay column under the real relays, one foot per node.
  - units-wire: original Rodin units (upright, 1024 textures, crisp seat-colour neon, leg-sway walk); EMBER mask polish parked.
  - hud-37 + play-fixes: round-37B2 HUD paint (comms, buttons, P2 tags, final cues), hint strip removed; the P6 pause / out / settings shell and P8 end screen + match details are reverted to the 0.24.3.2 look (Daniele 2026-11-15 "Keep current ones"); Googatling production 0.5x the same-tier vat, auto upgrade chevron, relay ready-to-fire cue.
  - menu-bg-2: 35C2 overlord menu background on the staging HOME layout; CAMPAIGN / TRAINING COMING SOON, no tutorial auto-start; SOLAR shown as AEGIS.
  - Known: test_ui_nav --mobile 23 fails identically on ea32f19; test_map_pool 5 old-map fails.

## 0.24.3.2 "owner colour on rims + bridges" - 2026-11-14 (STAGING only; live is 0.23.21)

- Hotfix round 2 on 0.24.3.1 (main caa3866) = vat-neon 5b54ae9. Daniele's phone check of 0.24.3.1: node rims and bridge strips showed white instead of the owner colour. No rule / number change, no net.gd / protocol change (ooze20-net-8); shown as "ALPHA 24.3.2".
  - Cause: the 0.24.3.1 rim energy 4.5 pushed every colour channel above 1 so tonemapping clipped the owner colour to white.
  - Fix (look.gd, mats.gd, fx.gd): emission energy 4.5 -> 1.5; light albedo 35 %; flat owner band on kit platforms; unowned strips neutral grey-blue.
  - Checks: test_sim + test_maps4 on the release SHA. Not verified: real phone.

## 0.24.3.1 "owner neon hotfix" - 2026-11-14 (STAGING only; live is 0.23.21)

- Hotfix on 0.24.3 (main f0db6e3) = vat-neon f8c8204. Daniele 2026-11-13 ("needs fixing pronto"): the owner neon was far too faint. No rule / number change, no net.gd / protocol change (ooze20-net-8); version shown as "ALPHA 24.3.1".
  - Cause: the lab look (0.24.2) set KIT_RIM_ENERGY 2.2 (the live look was 3.0-5.0), so the kit's owner rim band, deck / bridge light strips and relay lights glowed too faintly; the cream themes (0.24.3) made it worse. The HudLab vat badge only recoloured a thin edge mask.
  - Fix: look.gd KIT_RIM_ENERGY 2.2 -> 4.5 (node rims, deck / bridge strips, every Mats.light); hud_lab.gd owned badge gets an owner-colour glow + bold outline (neutral unchanged). Bridge strip is brighter, not wider (a wider strip needs a kit mesh change).
  - Checks: test_sim + test_maps4 on the release SHA; phone_fit not re-run (no camera / layout change). Not verified: real phone.

## 0.24.3 "Alpha 24 step 6: settings + walkways" - 2026-11-13 (STAGING only; live is 0.23.21)

- Release release-0.24.3 = setting-pick 2e7f244 (feed-fix 30b9cb6 on themes 92efa7a on next-pass 6b3d682) + walkways 5ff6e0f (off 6b3d682), merged clean. No net.gd / protocol change (ooze20-net-8). Props are not in this build (Daniele).
  - AI (next-pass, Daniele 2026-11-13 "Yes, AI too"): the AI no longer builds Monster Hubs; map-placed hubs still launch. Expert AI vs AI seed 7: 0 hubs on R-01, R-17, E-03, E-06, E-08, E-10.
  - HUD (next-pass + feed-fix): 6 pt ivory tube collar with ink edges at every split of the score tube; neutral share shown as grey (#7a8285, units held on neutral nodes); inspector card keeps 6 pt off the fan rim (opens below / above the node near a screen edge); vat send feed runs to the physical left edge; skill feed back to the 0.24.2 art ("ALPHA 24.2" fully visible); vat 100 % label dropped.
  - CAMERA (next-pass): R-01 / R-17 tilt 52 and zoomed in (phone_fit 8 profiles: 0 overlaps, min tap R-01 47.3 pt, R-17 59.6 pt).
  - SETTINGS (themes + setting-pick): four new looks beside the lab - Corporate Campus, Golden Hour, Quota Parade, Wellness Retreat (material sets per zone, own floor tile, surround and HUD shells; lab unchanged and the default). PLAY VS AI and the online room get MODE | MAP | SETTING: a sheet of 5 tiles (preview, name, slogan), remembered. In a room the host picks and guests see it greyed; it rides the old BACKGROUND field (Net.room_backdrop), so no protocol change. Old battle backdrops retired (left out of the Web export). Vat shell base colour per setting.
  - WALKWAYS (walkways): lab deck is a darker sage-grey grating (#8E9F98, grate lines #5F716B; `--walkway-cream` = the old deck); every walkway keeps its deck edge >= 1.5 m from a pit rim (was over a pit on 15 layouts, < 1.5 m on 5; now min 1.62 m). tube_cache re-baked (35 files; 13 staging maps had a stale cache before). On the four other settings the walkway keeps the setting's own colour (release merge: the grating applies to the lab deck only).
  - Checks: see the release report (worker-reports 2026-11/release-0243-report.md) and the Verifier's run on the release SHA. Not verified: real phone, online room on the staging box.

## 0.24.2 "Alpha 24 step 5: the lab look" - 2026-11-13 (STAGING only; live is 0.23.21)

- The full lab look on staging (main 76d5981, tag v0.24.2, gh-pages f50dfdf, staging/ index.pck 89,062,732; staging/demo/ demo15 and live root 0.23.21 untouched). Daniele's phone check pending. Release 76d5981 = hud-lab (lab-wire edfc6a2 + lab-kit 0cb3f48 + suite-fix e08f987); Verifier PASS on 76d5981 (full suite; test_map_pool 5 KNOWN old-map fails). Staging room pack ooze20-net-8_0.24.2 deployed (protocol unchanged, no bump); live room server stays 0.23.21.
  - LOOK (Daniele 2026-11-12, "the new status quo"): lab look v2 is the default (`Rules.LOOK_LAB2`; dev `--look-old` = the 0.24.1 look): cream satin decks and walkways, owner neon band on owned platform lips, TILE-LAB floor, 26B2 WALLS surround (phone / wide plates), neutral fill light, sun x0.45, no bloom, clearer vat glass. Calm pass (calm-pass 5afd7e4): goo in the owner's faction body tone, fog neutral grey with at most an 18 % tint of the leading seat, top-band fix (in-world text never covers the status line / score bar).
  - LAB KIT (lab-kit 0cb3f48, wired by lab-wire 195a448 / edfc6a2): `Look.kit_key` takes `labkit/<key>` first (Vat_T* -> `Vat_T*_capneon`), then `_lab2`, then the normal piece: cap-neon vats, structures (Laser, Cannon T1-3, Forge 2, Googatling T1-3, relay cannons), conveyors v4, platforms / piers, Node_Base + Pit, doors v3, bottom kit. Tube audit R-01 48 / R-17 40 tubes: 0 free, 0 off-axis, 0 overlaps, 0 low-deck hits.
  - MAPS: R-17 Strait 2 (maps-strait-2 6cd16ba) joins the pool beside R-01 (12 platforms, 91 x 50 m, no neutral Googatlings, camera pitch 54, tube layout baked).
  - HUD (hud-lab, `Rules.HUD_LAB` true; dev `--hud-old` = the pre-lab HUD): round-29 / 30 lab HUD from 29-hud-pieces-FINAL with a goo shader (tint per player, vat level = the picked share, slosh, bubbles, meniscus, glass highlight). Locked sizes: keys 74 x 68 pt at pitch 72 pt, vat body 88 x 253 pt, badges 28 x 21 pt on every node (count, owner outline, tier tag, no faction emblem), score tube 288 x 42 pt at the screen top = timer only (each seat's share shown as goo, no numbers). Pie per node; the machinegoon is renamed GOOGATLING (Daniele 2026-11-13). Keys READY / COOLING / LOCKED / ARMED drawn live. phone_fit R-01 + R-17, 8 profiles: 0 overlaps (desktop emulation only).
  - TESTS: suite-fix e08f987 (tests only): test_match_report / test_dedicated / test_rematch no longer assume an FFA3 map (stale since the 0.24.1 pool); match_report quits on a missing map instead of hanging. Run recipe in handoffs/🔍 Verifier.md.
  - Size: first export with the lab pack was 90,257,308 B (over the ~90 MB cap); `assets/ui/r19/*` (dev-only) left out of the Web preset -> 89,062,732.
  - Checks (headless, empty APPDATA, Verifier on 76d5981): test_sim 828, test_net 247, test_maps4 55,999, test_ui_kit, test_tutorial 166, test_powers_ai, test_match_report 22, test_ui_nav --mobile --test 24 taps, test_dedicated 25, test_rematch 7, test_preempt 4 pass; test_map_pool 5 KNOWN fails (archived N-24 x2, N-04 x2, N-01); test_ai_curve skipped (Daniele). Server worker: test_dedicated + test_relay pass against the staging box. Not verified: real phone, a play of the export in a browser, feel.

## 0.24.1 "Alpha 24 step 4" - 2026-11-11 (STAGING only; live is 0.23.21)

- World + rules + KEEP maps on staging (main 8234b3e, tag v0.24.1, gh-pages 91965cc, staging/ index.pck 80,888,360; staging/demo/ demo15 and live root 0.23.21 untouched). Daniele's phone check pending. Release 8234b3e = staging-prep b13d1c5 + fog-maps-fix 5e6eccd + hud-tank-margin 5805aaa; Verifier PASS on 8234b3e (known failures only).
  - WORLD (fog-maps-fix, on world-fog 4f7a2cc): faction fog = node-share colour mix (gray only from neutral nodes), cloud + fog layers over the lab floor (`Rules.WORLD_LAB_FLOOR` keeps it on every map), goo tubes from every pit to its node (grid router; 17 proto maps audit clean: no low-ramp hits, no touching, no overlaps), raised walkway rings with ramps and bridges that the Locals walk (one shared queue per shared stretch), conquest tubes build as a 3 s hologram, tubes and walkways built a few ms per frame (no map-start stall), routed layout cached per map (`tube_cache/*.json`, 34 layouts baked, CACHE_VER 7). Plugs: x-face sockets flat at floor level, z-face sockets tilted up. Pits further out (Daniele: all 4 on all maps; pit rings prefer 2.6 m from tube feet; audit 37/37 clean per the commit message). R-10: 441 draw calls / 45 fps on a desktop window (optimization input).
  - RULES (rules-neutral 26fe896, Daniele 2026-11-11): neutral nodes no longer regrow (`Rules.NEUTRAL_REGEN` false; a neutral GooGat regrows no ammo) and no Local walks to a neutral node until a player captures it. A NEUTRAL relay's laser fires only at lines marching onto it (HUD "NEUTRAL LASER - FIRES ONLY IF ATTACKED"); once owned it fires at everything in range; its range is distance only, so an owned laser relay hits a line on a nearby unconnected bridge (test_round_r `_relay_fire_rules`, 4 checks). Neutral Googatlings on common nodes still shoot every seat.
  - MAPS: pool = 36 (17 proto + 19 KEEP): 34 1v1, 2v2 on M-15 and N-06, FFA4 on M-15; FFA3 / FFA5 not selectable. KEEP maps carry relays from Daniele's notes, no geometry moved (except N-17): E-01 + N-16 conveyors, E-04 / E-07 / N-17 ferries, E-05 belts on both outer hairpins, E-06 + E-09 laser relays (E-09 canopy launchers), E-07 rotor -> switch, E-10 launchers; N-17 loses its rim node (23 nodes; S04 waiver 2.4 s pending Daniele). test_sim: KEEP maps may carry round-R relay kinds.
  - HUD: `Rules.HUD_R19` false (round-19 HUD off; `--hud-r19` brings it back) = the demo's pre-r19 HUD with the GMN-2 SEND tank and skill plates; SEND vat and skill column 4 pt from the safe edges. Guide / tutorial text: relay kinds, laser relay a tower anyone can take, "Grey nodes never regrow: take them."
  - `Rules.VERSION` 0.24.1 turns off `Rules.demo` / proto_debug (full pool in the picker, no PROTO DEBUG panel). Carries the whole demo line (0.23.27-demo4..15, below).
  - Checks (headless, empty APPDATA): test_sim, test_round_r 181, test_maps4 55,669, test_net, test_tutorial, test_ui_kit pass; test_map_pool 5 KNOWN fails (archived old maps N-24 x2, N-04 x2, N-01); test_ai_curve 2 KNOWN (Veteran 74 % > Expert 71 %; skipped in release checks from now, Daniele 2026-11-11). Not verified: real phone, a play of the export, online rooms / server pack (separate step).

## Demo line (staging/demo only, never main)

- **0.23.27-demo15** - 2026-11-10 (demo-world, staging/demo/): ui-hud-demo15 64ee55a = ui-r19-import b157b48 (round-19 HUD style) on demo14 fb4d38f (Hub ui-r19-ship-2 = a).
  - Round-19 HUD style (hud.gd, hud_r19.gd, skill_dock.gd, neon_ramp shader, assets/ui/r19); shadow is neon-only (the dark side shadow is removed).
  - Known: desktop version-tag x hint-strip overlap is pre-existing, wider on r19 (open UI item).
- **0.23.27-demo14** - 2026-11-10 (demo-world, staging/demo/): ai-launcher-laser 508b713 + maps-pinwheel-r07 75572b3 on demo13. ui-r19-import 12efabd NOT included (Hub item ui-r19-ship unanswered).
  - AI upgrades launchers like any structure; Fog / Portal / Evac casts are back on the laser-relay R-01 (seed note: SeatAI.rng is seeded from seat + level, not the match seed).
  - Pinwheel (R-15 / R-16, 66 m): N / S bridged to the ferry piers like R-05; rulebook R07 dropped from R-01 / R-02 / R-09 / R-11 / R-12 / R-13 / R-15 / R-16 waivers (ruleWaivers only).
- **0.23.27-demo13** - 2026-11-10 (demo-world, staging/demo/): demo-rules-pass-2 8ce50d4 + world-v3 1ebca8a. World v3: pit-to-node pipes back, no collector bar, 2 m rack, one pit per tube, GooGat tubes, one colour per player (seats).  demo-rules-pass-2:
  - CONVEYOR CARRY (Daniele 2026-11-10, rule change): a line a belt pushes keeps the belt's speed after it leaves it - x2.25 with the flow,
    x0.3 against - until it reaches its target, any of it falls, or a belt the other way replaces the push. The line wears a speed trail
    while it moves at a belt's speed (green streaks fast, blue dashes slow); AI arrival times count the carried speed.
    (Route choice stays belt-blind as before.)
  - R-01 STRAIT symmetric (Daniele 2026-11-09, Desk laser-relay-decks): the top laser relay and its outer roads now mirror the bottom ones
    (stone on the bank, outer roads lowered); the top's raised stone and its short S-ramp to the bank are gone. Re-baked from packs/r_maps.py.
  - GooGat slower regrow (Daniele 2026-11-09, Desk googat-unlimited = c): ammo regrows at x0.25 of the same-tier vat (was x0.5) - shown
    0.21 / 0.34 / 0.51 per s at T1 / T2 / T3 against fire 1.6 / 2.8 / 4; an owned T2 refills from empty in ~171 s (was ~86 s). Under a
    steady 2-shown/s stream a T2 GooGat now runs dry at 37 s (before: it held). Readout "ammo n/cap · +x/s · fires y/s" unchanged.

- **0.23.27-demo12** - 2026-11-10 (demo-world, staging/demo/): HUD only (ui-neon-apply 8c2dfef, 43 files under assets/ui + HUD scripts, no sim change). SEND tank = one evenly scaled picture with clipped goo, level marks, no readout, 100 % under the cap, HUD_K_MAX 1.6 for foldables. NEON-RESTYLE delivery applied 1:1: steel frames with cyan spill, skill ring freed, node card frame, radial slices from the delivered PNGs, neon badge rims; desktop skill-plate fixes.
- **0.23.27-demo11** - 2026-11-09 (demo-world, staging/demo/): demo rules pass (demo-rules-pass 88da364): ferry docked 20 s + one travelling hull; laser relay replaces the lift nodes on R-01 / R-06 / R-09 / R-12 (maps re-baked); floor tube props off; conveyor and Googatling probes with no sim change. Known follow-up: AI fog / portal / evac on the new R-01 (test_powers_ai 3 fails, decided 2026-11-09).
- **0.23.27-demo10** - 2026-11-09 (demo-world, staging/demo/): proto folded in (proto-into-demo 7e99f03 = proto25 66fa9e1): launcher turret + GooGat, Googatling, R-10 launchers / R-14 / R-15 / R-16 now on demo, proto suite scoping; desktop HUD sizing fix (ui-demo-hud-scale 9dea21f). The proto line is retired (staging/proto removed, tag archive/proto-r-final).
- **0.23.27-demo9** - 2026-11-09 (demo-world, staging/demo/): vat upgrade warm-up (vat-frame-spike 070985a: the first upgrade no longer hitches on shader compile) + pits-tubes v2 (23e35c4: pits symmetric at the 4 corners, ordered tube fan-in on the stands, tubes build as the vat hologram; clip probe 0).
- **0.23.27-demo8** - 2026-11-09 (demo-world, staging/demo/): pits, tubes and columns visuals (pits-tubes 88d1b2b, Daniele's 2026-11-07 notes, visual only: 4 corner pits, column tube sockets + doors, tubes to the nearest pit, pit colour toward feeding players; clip probe tests/pits_tubes_clip 0 hits on 14 proto maps) + infra/ci 9011766 (CI trigger fix).
- **0.23.27-demo7** - 2026-11-07 (demo-world, staging/demo/): vat hologram 2 (Daniele's notes, visual only): the upgrade ring is bigger
  than the structure in the seat colour, parts it has passed show the real material, tubes stay empty until the upgrade completes (vat-column-2).
- **0.23.27-demo6** - 2026-11-07 (demo-world, staging/demo/): lab pass 3 (props 1.5x up to 4.5 m, district 10 m past the board, flush
  pavement floor; dressing 7.9k tris, was 11.1k) + fog lead: the arena's fog leans to the leading seat's colour (visual only, max 35 %).
- **0.23.27-demo5** - 2026-11-07 (demo-world, staging/demo/): world dressing (world-dressing 1fe1374): R-01 lab district past the board ends,
  side backdrop framing, lab prop kit (~11k tris, 4 draws), decals with intent, light pools; R-01 floor plan + mask baked into res:// (no Drive).
- **0.23.27-demo4** - 2026-11-07 (demo-world, staging/demo/): foldables (ui-fold cdff7d6): the HUD scales with the screen (UiKit.hud_k),
  phone_fit fold profiles, quality tier "hi" (3D at 2.0 px/pt on big capable screens, with fallback; OozeViewport.caps() in viewport-fix.js).
- **0.23.27-demo3** - 2026-11-07 (demo-world, staging/demo/): VAT COLUMN (Daniele 2026-11-07, rule change): a vat makes nothing while it
  upgrades - the badge reads PAUSED n%, the inspector card "UPGRADING T2 63% · PAUSED · 4 s"; a cyan blueprint column fills over the vat, the
  module rises out of the pit and the tier switches at 100 %; tube doors per tier (vat-column 4b278c4).
- **0.23.27-demo2** - 2026-11-07 (demo-world, staging/demo/): Daniele's demo fixes from world pass 2 (world-entrance 3b17404): lab biome
  R5 floor (lab5) + decals + side backdrop by default, true-3D falls splat where they hit, GPU Locals queue; craters layout 2 by default.
  Still R-01 STRAIT only, no URL flags.
- **0.23.27-demo1** - 2026-11-07 (demo-world, staging/demo/): one playable map, R-01 STRAIT, with the new world (lab floor
  picture, containment-ring craters at the sides, Locals march into four-door tube entrances; world-entrance 3b43f94) and the new
  interface (held release-0.23.27 30d264c = main 0.23.26 + ui-menus 07fc8c7 + ui-node def2f17, all 80 GMN-2 HUD pieces). Proto
  rules of world-entrance's base (proto19: cannon launcher) plus main's 0.23.21-0.23.26 rules. Debug panel on (offline).

## Proto line (staging/proto only, never main)

- **0.23.15-proto25** - 2026-11-09 (proto-r, staging/proto/): R-10 Crescent - the speed relays become LAUNCHERS (Daniele, Desk
  2026-11-06): the stone inside each horn is a T1 launcher sweeping the enemy horn; the outer arcs are plain decks; geometry unchanged.
  CI: long suites (ai_curve, ai_coop) run only on a manual run with long=true.
- **0.23.15-proto24** - 2026-11-07 (proto-r, staging/proto/): Launcher = a 3-tier loading cannon: tap to freeze the aim and load every
  line entering (yours and the enemy's) up to 50 / 100 / 150 or 2 / 4 / 6 s, then one salvo; upgrades 25 / 35; it can fall in the Last
  Stand but never drops below T1. GooGat (the Googatling): its ammo is its garrison, grown at half a vat's rate up to the node cap; it
  fires it, then each unit as made (Daniele, Desk dec-launcher-turret / dec-googatling).
- **0.23.15-proto23** - 2026-11-07 (proto-r, staging/proto/): R-15 Pinwheel 66 and R-16 Pinwheel B 66 = 66 m tries of R-05 / R-11
  (Daniele, Desk R04 "shrunk on top and bottom to be 66 m"): 64 m tall, 2 m centre-rotor spokes, ferry pair just above N / S; N / S
  reachable only through the centre rotor. Both in MapPool.PROTO, camera pitch 58. R04 / R07 waiver texts marked ACCEPTED in the baked
  R maps (text only).
- **0.23.15-proto22** - 2026-11-06 (proto-r, staging/proto/): R-01 Strait review - belts push again on maps with no speed relay (R-01,
  R-05, R-12); neutral machinegoons grey instead of seat A cyan; every ferry 10 s in line / 10 s out (the 3-way hull 10 s per lane); R-01's
  top outer roads raised and bottom ones lowered, the two lifts dock at real levels (map node "level", lowered lift "base": -1, decks ramp
  pier to pier).

- **0.23.15-proto21** - 2026-11-06 (proto-r, staging/proto/): R-14 Catapult Bay: a launcher map - pads throw over the bay, a ferry
  crosses it, guns hold the crowns; the Very Last Stand skips launchers (they never fall). Proto suites now check only the MapPool.PROTO
  maps (Daniele 2026-11-06).

- **0.23.15-proto20** - 2026-11-06 (proto-r, staging/proto/): the cannon launcher 3x bigger ("the tower needs to be bigger"), T2 / T3
  cannons for the coming 3-tier launcher, and only its light strips glow. Includes proto19 (cannon launcher, never published: freeze).

- **0.23.15-proto19** - 2026-11-06 (proto-r, staging/proto/): The launcher is the old cannon: it stands on the node's building slot
  (nothing else is built there), turns and lobs at its target, and is indestructible (never falls in the Last Stand) - a new type of relay
  (Daniele 2026-11-06; sim rule change, noted in OPEN-QUESTIONS).

- **0.23.15-proto18** - 2026-11-06 (proto-r, staging/proto/): The launcher is bigger (1.3x) and stands beside its node's vat, opposite
  its target, lobbing over it (Daniele: "scale it up").

- **0.23.15-proto17** - 2026-11-06 (proto-r, staging/proto/): Launcher, lift and tilt wear their own models: the turret aims and throws,
  the lift platform rises on its base, the tilt top tips and its dial points at the next exit; all fall with their node (🎨).

- **0.23.15-proto16** - 2026-11-06 (proto-r, staging/proto/): Neutral machinegoons on 6 round-R maps (R-01, R-02, R-05, R-11, R-06,
  R-10; symmetric sets); neutral guns and lasers shoot everyone, capture keeps the gun; ferries swing faster (3-way 42 -> 21 s, about
  30 % of a crossing survives; a 1-bridge ferry cycles in 10.5 s). test_ai_curve fails 5 checks on the proto line (same on proto15).

- **0.23.15-proto15** - 2026-11-05 (proto-r, staging/proto/): Conveyors on every bridge shape (speed curves with treads), a slat look
  for plain belts, a new ferry in every length, the new relay node on every relay (🎨 conveyors 4.1 + ferry 4.1); launcher / lift /
  tilt v3 buttons; moving decks tumble on collapse.

- **0.23.15-proto14** - 2026-11-05 (proto-r, staging/proto/): R-13 Gearbox: a second drive under the gearbox, linked to the top one
  (either flips both gears; new conveyor link); R-04 Gate 2 removed from the picker.

- **0.23.15-proto13** - 2026-11-05 (proto-r, staging/proto/): Lift bridges ramp to the raised platform (no more teleporting); lines
  cross OVER the Crossing; speed-deck treads fit every deck length (Daniele's proto12 review).

- **0.23.15-proto12** - 2026-11-05 (proto-r, staging/proto/): Round R wave 2: R-12 Crossfire, R-06 Fort, R-09 Stack, R-10 Crescent,
  R-13 Gearbox on the proto picker; speed lanes / belts carry over a Crossing (Sim._conv_pieces).

- **0.23.15-proto11** - 2026-11-05 (proto-r, staging/proto/): R-02 Gate: the hub's speed bridges mirror left / right (both tops flow
  into the hub, both bottoms out), per Daniele's proto10 check. Map file only.

- **0.23.15-proto10** - 2026-11-05 (proto-r, staging/proto/): R-11 Pinwheel B corrected to Daniele's sketch; speed / slow curves: the
  curve pieces between speed decks now push lines (Sim conveyor reads the curve) and show running chevrons. test_net still skipped on the
  proto line (proto picker vs its legacy roster).

- **0.23.15-proto9** - 2026-11-05 (proto-r, staging/proto/): ferries and belts are drawn on the hazard maps (R-01, R-03, R-04 have no
  prototype relay node, so their ferry / belt decks never got a view while the sim moved them; ProtoRelayView.wanted() now builds it);
  phone_fit LEVELS check (cross-level taps on lift platforms). test_net still fails on the proto line as on proto7 / proto8 (proto picker
  vs test_net's legacy roster); proto rooms are unranked browser hosting. R-02 Gate v2 (Daniele's review): the lower outer corners
  link to their gatehouse; the hub speed relay joins six platforms with alternating fast / slow lanes; camera pitch 50.
  R-01 Strait = Strait 1 + Strait 2 merged (Daniele's review): 3-way ferry + two mirrored laser lifts, camera pitch 54; R-03 Strait 2
  off the proto picker.
  R-05 Pinwheel reworked and new R-11 Pinwheel B on the proto picker (Daniele's review), camera pitch 58 on both.

- **0.23.15-proto8** - 2026-11-05 (proto-r, staging/proto/): round R maps on the proto picker: R-01 Strait, R-02 Gate, R-03 Strait 2,
  R-04 Gate 2, R-05 Pinwheel (MapPool.PROTO, with P-01..P-05); the 3-position ferry hazard (lanes slide, FERRY n / IN n label); EXP piece
  support; tests/test_round_r.gd. Open for Daniele: L05 waiver on R-01 / R-03, the speed-relay reading, R-04 has 2 doors (not 3) and no T-45 / K
  piece. test_net fails (33 lines + timeout) exactly as on the untouched proto base aadf8ef (proto7): pre-existing on the proto line; proto
  rooms are unranked browser hosting.

## 0.23.15 "Alpha 23" - 2026-10-27 (staging: balance pass, catch-up)
## 0.23.27 "Alpha 24 step 3c + step 4" - 2026-11-06 (STAGING only; menus round 4 + node UI / GMN-2 HUD + HOLD, release rel-02327)

Two approved branches together: ui-menus 07fc8c7 (menus round 4 from Daniele's 0.23.26 staging review) and ui-node def2f17
(in-game node UI, the full GMN-2 glass / metal / neon HUD art, and the send-order gesture with HOLD).
- **Step 3c - one lobby for PLAY VS AI and online rooms**: map | seats the same size; MODE / MAP / BACKGROUND and ARMY / COLOUR / RULES
  as tall buttons; foot = status + DEPLOY / READY. vs AI: seat chips (you + AI), a seat sheet per AI seat = faction + AI level.
  Room: seats on one half, room chat on the other (code, SHARE, latest lines, TYPE A MESSAGE); the host sets an open seat to PLAYER or
  AI, and an AI seat's faction (new Net.ai_picks, sent in the lobby message; older clients ignore it).
- **ARMY** = the faction page in both modes; CHOOSE sends the pick and returns to the lobby; ARMIES opened from a lobby shows
  SAVE · BACK TO LOBBY (loadout saved). Settings pager docks beside DONE. Rows tighter so words fit small phones.
- **Step 4 - node UI + GMN-2 HUD** (all 80 pieces from the art director's locked round-07 geometry): SEND as one tank (tap / slide picks
  25-100 %), skill plates with the name in the plate strip, radial ring with words along each slice (short names GOON / HUB), ACTIVE ring
  and goo icy cyan, selection hex, tier chips, armour shields, capture burst, relay ring, target reticle, goo-stream send arrow.
- **Send gesture**: cone snap to the target, live ring, release anywhere; dragged out and back onto the origin = **HOLD** (units still
  queued in the vat stop; units already on the bridge walk on). Numbers in Rules.SEND_*; failed sends logged locally.
- Tools: tools/board_cut.py and tools/board_geo_diff.py (geometry first, style second).
- Online: VERSION_TAG stays ooze20-net-8, server/ unchanged; the room server stays 0.23.21, so staging rooms fall back to browser
  hosting (unranked) until a 🖥️ deploy of 0.23.27.

## 0.23.26 "Alpha 24 step 3b" - 2026-11-05 (STAGING only; menus round 3, Daniele approved: "for now i think we are ready to push to staging", release rel-02326)

Menus round 3 on top of 0.23.25's flows (ui-menus 1646755). Taps and screens only; the art pass comes later.
- **HOME has no PLAY menu**: three tiles PLAY VS AI | ONLINE | CAMPAIGN; CHALLENGES and TRAINING top right (TRAINING hides once all
  5 lessons are done; it stays on GUIDE).
- **Tabs HOME / ARMIES / PROFILE / GUIDE.** No breadcrumbs on any page; no "YOU" on your ARMIES faction tile (the highlight says it).
- **ARMIES splits into SKILLS and CUSTOMIZE.** SKILLS: ultimate strip = name + "~N s CHARGE"; all 14 skill tiles at one icon size and one
  font; the identity panel shows kicker, name, trait and the 5 stats as drawn icons (speed, health, attack, production, garrison).
- **CUSTOMIZE**: a rail of model pictures by category | a half-width stage (name, turning model, tier chips) | every look as a model picture
  (4 x 2) with its line and EQUIP / UNLOCK. Pictures are rendered once and cached (new scripts/look_thumbs.gd) on a slate-grey well.
- **Rules.ARCHIVED_FAMILIES** (empty for now): a family listed there leaves CUSTOMIZE; an archived monster also hides the monster hub
  (Daniele 2026-11-05: "Hide both").
- Known gaps: Settings / Profile / History / Challenges pages still page with ‹ ›; online results lack BACK TO ROOM; 3v3 / 2v2v2 room
  layouts unseen; campaign pages light the HOME tab. Online rooms on staging fall back to browser hosting (room server stays 0.23.21).

## 0.23.25 "Alpha 24 step 3" - 2026-11-04 (STAGING only; new menu flows, Daniele approved the flows, release rel-02325)

New menu flows built from today's parts (Daniele: "this looks good so we can apply and then later on after we test redesign the actual
ui and backgrounds etc"). The look (art, backgrounds) comes later as its own pass; this one changes taps and screens only.
- **Four tabs: HOME / ARMIES / CAMPAIGN / PROFILE.** The PLAY tab and PLAY hub page are gone.
- **1v1 vs AI in 1 tap** (was 6): HOME PLAY starts your last setup at once; CHANGE opens one MATCH SETUP screen with sheets
  (faction, rivals, rules, colour, background) and an explicit CHANGE MAP. Custom setup = 2 taps.
- **Online: host in 2 taps (was 4), join in 3 (was 4).** HOST ROOM on HOME creates the room; JOIN WITH CODE is a code sheet over HOME
  (errors shown in it, the code kept).
- **The room fits one screen**: code, share and chat, map (host: CHANGE MAP), mode and rules on the left; every seat as a card on the right
  (a column per team; FFA in 2 columns) with each player's 3 skills and a big READY tick; MY PICKS (faction / colour / army) open sheets
  over the room. Open seat on another team = SIT HERE (1 tap); the host can move a player in 2.
- **Map picker**: always 2 rows x 5 maps, ‹ n / N › beside CHOOSE for more pages; mode tabs with counts, ★ / RECENT / RANDOM.
- **ARMIES > SKILLS on one page**: the ultimate strip plus every active / map skill as icon + name tiles; tap = equip + description.
- **Results**: two rows of equal length - PLAY AGAIN (wide) + MATCH DETAILS, then HOME / RANDOM MAP / CHANGE SETUP.
- **No scrolling**: menu lists page with a ‹ n / N › strip; no up / down arrows.
- Known gaps: online results have no BACK TO ROOM yet; 3v3 / 2v2v2 room layouts unseen (no pool map seats them). Online rooms on
  staging fall back to browser hosting (room server stays 0.23.21).

## 0.23.24 "Alpha 23" - 2026-11-04 (STAGING only; skill column, Daniele's staging check of 0.23.23, release rel-02322)

- **A charged skill's hexagon is lit neon in its slot colour** ("outline of skill hexagon should be neon lit in the color of the skill
  (white purple orange) when fully charged"): ACTIVE ice-white, MAP violet, ULTIMATE amber; a soft glow, a halo and a bright core
  that breathe with the liquid. Cooling / charging vessels keep the plain rim.
- **Skill icons at one optical size** ("the icons for the skill all seem of different proportions and size"): every pack icon touches
  its 160 px canvas on the long side, so wide ones (Ghost Line, Fog of War) looked smaller than square ones (Surge, Portal); each is now
  drawn from its visible part, scaled by area (at most x1.25). A cooling icon shrinks less (0.36 of the vessel, was 0.32 vs 0.44 ready);
  the seconds sit a little lower and smaller (18 px).

## 0.23.23 "Alpha 23" - 2026-11-04 (STAGING only; HUD fixes from Daniele's staging check of 0.23.22, release rel-02322)

- **Liquid wave artifact fixed** ("the wave texture in the interface has a small artifact"): the waterline strip in the SEND vats and
  skill vessels scrolled with a hard wrap - a mip jump plus the strip's transparent border made a dark notch / bright streak. Now two
  samples half a tile apart are cross-faded, inset from the border, with the unwrapped gradients (`shaders/hud_liquid.gdshader`).
- **CATCH-UP tag placed under your own score pill** ("catch up seems randomly positioned"): it used to hang under the status line's
  empty slot at the bar's left end; now it sits right under your pill, and drops under the Last Stand line only when that line would
  meet it (`Hud._place_catchup`).
- **Last Stand node signs bigger, named and on top** ("way too small and anonymous and should be positioned on top not bottom"): plates
  44 / 34 / 28 pt across (were 30 / 25 / 22), the seconds read "8s", the red one carries a **NEXT DROP** caption, and the sign goes over
  the platform's top rim first (under it only when the top is taken).
- **Last Stand line shorter, no orange box** ("the orange box for the time looks weird, also last stand message is too long"):
  "LAST STAND · NEXT DROP 8 s · 2 LEFT" (was "LAST STAND · RINGS · RING 2 DROPPING · next node in 8 s (2 left)"); the method and how it
  falls show only during the opening pulse; the seconds are amber text, the capsule behind them is gone.

## 0.23.22 "Alpha 23" - 2026-11-04 (STAGING only; release rel-02322 = main 4376374 + ui-hud b083d09 with the menus rolled back; Daniele: "in game ui ready for staging branch")

- **Alpha 24 step 2: the Neon Noir in-game HUD** (the art director's revision 6, cut in by 🧩 ui-hud-cut3; Daniele's "Yes, cut it in"). Top capsule
  with score pills, status pill + amber seconds capsule, CATCH-UP tag, SEND housing with four liquid vats (100 / 75 / 50 / 25, the picked one lit),
  square buttons, the skill column as hex vessels whose liquid shows the charge, no slot labels, seconds inside the ring, two-line names where one
  would cut (EMERGENCY EVAC, CORE MELTDOWN), noir build bar, alert signs, pulse and upgrade chip from the cut sprites.
  - **The HUD is dark-only** (the menus have no LIGHT theme any more, see below), with the **faction accent
    channel** (`HudNoir.ACCENT`, the `ooze` layer tinted per faction).
  - **Rings fixed per slot** and **liquid colour fixed per slot** (Daniele 2026-11-03: fixed for now; one constant `HudNoir.RING`).
  - Board marks, score pills and the node inspector keep the **seat colours** (same colours on every screen); the node inspector is still code-drawn;
    the "attacked" badge is not hooked yet.
- **Menus stay as in 0.23.21** (Daniele 2026-11-04: "i m ok with ingame interface but menu interface i want it roll back and abandon
  light theme and all about round 3 design for now"). ui-hud sits on ui-a24 (Alpha 24 step 1: round-3 menus, DARK / LIGHT switch); its menu
  changes are reverted here: `menu.gd`, `ui_kit.gd`, `top_bar.gd`, `nav_bar.gd`, `reward_strip.gd`, `reward_ticker.gd`, `campaign.gd`,
  `match_screens.gd` are identical to 0.23.21 except the faction name (below), the SETTINGS > THEME row is gone, `tests/lobby_ui_shot` removed. `UiTheme` stays only
  as the HUD's sprite layer (B sheet, round-3 skill / board icons) and is **DARK only** (a saved LIGHT choice is ignored). Kept from step 1:
  the name **BLOOM** everywhere (no VIRIDIAN; Daniele's naming call of 2026-11-02, not a look): `UiKit.NAMES / SUBS / TAGS`, `Menu.NAMES`,
  the vat-wins line and the campaign title, the same text lines ui-a24 18527f6 changed.
- Merge note: one conflict in `scripts/skill_dock.gd` (the old disc drawing vs the HUD's vessel drawing); kept the HUD side, which already uses
  main's Rewire -> Overdrive rename. `scripts/net.gd` and `server/` unchanged: protocol stays ooze20-net-8, no room server deploy.

## 0.23.21 "Alpha 23" - 2026-11-03 (STAGING; release rel-02321 = bal-02321 R1 + c2 + sim-armour + housekeeping-02321; Daniele's Hub Desk answers 2026-11-01..03)

- **Ability balance, set R1** (Desk bal-abilities (a)). The six strongest skills come down, BLOOM loses its production lean and EMBER gets attack back.
  Win rate of a seat that casts it vs one that never does (AI vs AI, 0.23.18 numbers -> R1):
  - **Demolish** cooldown 60 -> **80 s** (+25 -> +16)
  - **Sever** cooldown 70 -> **90 s** (+21 -> +12)
  - **Scorch** cooldown 32 -> **45 s** (+20 -> +13)
  - **Quake** cooldown 90 -> **105 s** (+17 -> +14)
  - **Spore Burst** 1.8x -> **1.5x** for 10 s (+22 -> +17); Superbloom on top of it is now 2 x 1.5 = 3x
  - **Core Meltdown** 3 kills per unit, cap 70 -> **4 per unit, cap 90** (the 0.23.14 numbers)
  - **BLOOM** production 1.06 -> **1.00** (no production lean any more)
  - **EMBER** attack 1.02 -> **1.10**. **This reverses Daniele's 0.23.15 EMBER numbers** (attack 1.10 -> 1.02), accepted with option (a): EMBER carries
    Demolish / Scorch / Sever / Quake, the four skills trimmed here, and fell to ~37-41 % without it.
- **Rewire is now OVERDRIVE** (VEX's ultimate; Desk bal-rewire (a) + the rename): **15 s** (was 12), every own line **2x speed** (was +75 %), doors
  **3x** (was 2x), the 3 relay fires kept, and it **charges in 75 s** (at least 60 s after the last cast; the other ultimates stay 120 / 90 s). AI lift
  +5 -> +17. New icon (a maxed-out gauge), the name and the numbers everywhere they show: skill dock, ARMIES card and its charge line
  ("~75 s CHARGE"), the cast toast, the "OVERDRIVE" relay label. Rules: `SKILLS.overdrive` (`charge` / `charge_min`), `Rules.ult_charge_time()` / `ult_min_time()`.
- **Mire, Anchor and Bypass are archived** (Daniele: "archive Bypass, Anchor and Mire for now"; the AI found no use for them: lift -0.4 / 0 / +0.5).
  They leave the ARMIES picker, the shop, every default loadout and AI build; a saved pick plays as the faction's default. The code, FX, icons and AI
  branches stay behind `Rules.archived_on` (off): moving an id back into `Rules.MAP_SKILLS` restores it. Replacements (conservative picks from skills each
  faction already had in its builds or the pool; OPEN-QUESTIONS): SOLAR's default map skill **Anchor -> Backwash**; AI builds NULL Bypass -> Portal,
  BLOOM Mire -> Portal, SOLAR Anchor -> Backwash and Mire -> Fog of War.
- Faction win rates after the pass (AI vs AI, Expert, 1v1, 28 pooled maps, 1120 non-mirror matches per set, +-4.6):
  0.23.20 VEX 38 / NULL 50 / BLOOM 69 / EMBER 40 / SOLAR 53 -> this branch VEX 40 / NULL 51 / BLOOM 49 / EMBER 52 / SOLAR 58 (median match 5:18).
  VEX and SOLAR sit outside 45-55 on 0.23.20 (the R1 measurement ran on 0.23.18, before two doors: VEX 50, SOLAR 54).
- **Balance set c2** (Daniele's yes, Desk preview-02321; branch `bal-02321-c2`): SOLAR production 0.93 -> **0.915** (SOLAR vats 8.5 % slower, was 7 %);
  VEX garrison 0.90 -> 0.95 in c2, then **0.93** with vat armour below (Daniele 2026-11-03): VEX garrisons take **8 % more damage** (was 11 %).
  Faction win rates (AI vs AI, Expert, 1v1, 6 shards, 1120 non-mirror, +-4.6): c2 VEX 54 / NULL 50 / BLOOM 46 / EMBER 51 / SOLAR 50; with armour
  VEX 56.5 / NULL 49.8 / BLOOM 48.9 / EMBER 49.1 / SOLAR 45.8; with armour + VEX 0.93 **VEX 51.3 / NULL 50.9 / BLOOM 49.1 / EMBER 50.9 / SOLAR 47.8**.
- The Machinegoon is unchanged (Desk bal-machinegoon is open again with the re-check).
- **Vat armour** (Daniele, 2026-11-03; branch `sim-armour`): an owned vat's garrison takes 1.0 / 1.2 / 1.4 / 1.6x less damage at T1 / T2 / T3 / T4.
  A captured vat starts again at 1.0 (a T4 stays T4) and regains 0.01 a second to its tier's value: T2 in 20 s, T4 in 60 s. The node inspector shows
  "Armour x1.30 -> x1.6 in 30 s". Faction win rates with it: the c2 bullet above.
- **Rotor cooldown 10 -> 14 s** (Daniele 2026-11-03: rotation relays only, the same ratio as his "5 -> 7"; the other relays keep 5 s).
- Telemetry: the match event now carries `match_id` (online "<room>-<round>", the server report's prefix; offline a local id) and `relay_types`
  (this seat's relay fires per kind), so relay use per map shows. The telemetry function's field list accepts both (redeploy `supabase/functions/telemetry`).
- Tests (rel-02321, assembled branch, headless, once): test_sim, test_net, test_map_pool, test_maps4 (47,034 checks), test_ai_curve (Training 29 <
  Casual 32 < Standard 49 < Veteran 62 < Expert vs Veteran 63) and 15 more suites passed; test_preempt / rematch / room_limits / dedicated SKIP until the
  room server has 0.23.21. **test_ai_coop fails one band**: Standard teamwork on vs off 52 % (wanted 55-90 %; 0.23.20: 58 %) - Veteran 67 % passes.
  Nobody has played these numbers yet - staging is the check.

## 0.23.20 "Alpha 23" - 2026-11-02 (LIVE 2026-11-02 on Daniele's go after reading the changelog; staged 2026-11-02: two doors, neon HUD marks, Solar v3 + faction look)

- **Two doors in the main game** (Daniele 2026-11-02, after proto3 / proto4: "a success, promote it to the main game"; branch doors-main): every BRAWL
  platform has a second door opposite the front one. An arriving line goes round the ring to whichever door is nearer from the deck it arrives on
  (ties: the front door); a leaving line comes out of the door nearer its bridge (Rules.TWO_DOORS + DOOR_EXITS, both on). Doors in AND out keep the
  half-turn maps exactly even (N-11 / 14 / 20 / 22 / 24 / 28: seat A vs B 0.00 s, tests/door_probe.gd). Readout: a **floor arrow** at each door that lights
  while a line uses it (DoorView) - the floor arrow only, no other door marker. Mirrored maps (maps-mirror) are not shipped: two doors won.
- **Solar v3** (Daniele's Rodin model, Desk review-solar-v3 = keep; branch faction-solar-v3): the Solar unit is the new creature - 4,800 tris (was 5,818),
  1.90 m footprint like the other units, 1024 px textures incl. a new emissive map; the tall egg stays inside its resident tank (residents taller than the
  old tallest sink by the excess). Solar monsters keep the old minion body and its old texture (assets/units/legacy/).
- **Rules.FACTION_LOOK** (looks only, no rule): a per-faction body size and lanes per column; **Bloom 0.75 x 4 lanes** (Daniele 2026-11-02), every other
  faction 1.0 x 3 as before. Lane spacing scales with size, so Bloom's column stays about as wide. Debug: --look=bloom:0.75:4.
- **Neon HUD marks** (branch ui-neon, Daniele on 0.23.18: "upgrade badges not appearing, unit count HUD disappearing, some of the alert signs disappear") - the items below:
- **Counts never vanish in the Last Stand**: a warned node keeps its count badge (0.19.0 hid the whole badge when the falling sign replaced its round badge;
  with a v3 ring a whole ring is warned at once, so 6-12 counts - your own home's included - and their relay !n / build / drop-order tags went with it).
- **Neon alarm signs** (HudOverlay._draw_danger_symbols): the next node to fall RED (30 pt), the one after YELLOW, every other warned node GREY - still
  visible, seconds always >= 12.5 pt (0.23.18's muted sign was a 0.55-alpha dull-red triangle, ~8 pt on a phone: it read as gone). Each sign is a neon hex
  plate with its seconds and a warning beacon on top, glowing tube and inner glow, a slight flicker; the red one breathes; a sign that is new or changes tier
  (grey -> yellow -> red) pulses for 1.5 s (three beats, a hex ring swelling out). Signs sit on the platform's rim clear of every badge.
- **Upgrade chip** bigger and neon: a 34 pt neon hex in your seat colour with a double chevron (was an 18 px card, ~11 pt on a phone, in the faction accent),
  on the platform's upper rim clear of the badges and signs; it pulses for 1.5 s when it lights up.
- A warned node's badge no longer repeats the seconds ("▼n": the sign shows them), so a warned relay keeps its "!n" switch warning and a
  build its timer there (in a tutorial lesson without the signs the "▼n" stays).
- Light on phones: every sign and chip is one rect from one texture baked at match load (~24 ms on desktop; no shader). perf_check PHONE M-39:
  stock draw calls 309 -> 286 (0.75 scale 310 -> 287), objects 572 -> 552; in the Last Stand (`--ff=245 / 250 / 256`, 12 warned) draw calls
  416 / 402 / 395 -> 371 / 376 / 362, objects 667 / 644 / 698 -> 750 / 740 / 787 (budget 800; most of the rise is the 12 restored badges).
- New `tests/hud_marks_check.tscn` (windowed): into the Last Stand on N-08 / N-28 / M-39, fails if any standing node has no count, a warned node has no
  sign or the tiers are wrong (one red, at most one yellow), a sign is under 20 pt or on its badge, a new sign does not pulse, or a ready vat has no chip
  >= 33 pt; `shots=<dir>` saves the Last Stand and a pulse sequence. 0.23.18 fails it (6 / 12 counts missing).

## 0.23.19 "Alpha 23" - 2026-11-02 (LIVE 2026-11-02 on Daniele's go after his phone test; hotfix; staged 2026-11-02)

- **0.23.19 hotfix**: the board stays on screen when a phone turns or goes fullscreen mid-match (0.23.18's scaled 3D view refitted the camera before it
  took the new size; N-28 / E-07 reports) - RenderScale.sync() now runs first in main._on_resized, so the SubViewport has the window's size before the
  safe area, HUD layout and camera fit; PHONE menus back to 30 fps (perf_profile idle_fps 15 -> 30); new tests/board_sweep (all 63 pool maps, portrait ->
  landscape mid-match, four setups). Tested on desktop and in browser emulation only.

## 0.23.18 "Alpha 23" - 2026-11-01 (LIVE 2026-11-01 on Daniele's go; staged 2026-11-01: phone rendering, speed-15 trial, the E maps, UI batch)

- **speed-15** (staging trial, Daniele 2026-11-01): BRAWL unit production and movement 15 % slower - Rules.BRAWL_TRIAL_15 0.85 on BRAWL_SPEED
  (5.7 -> 4.8 m/s) and vat PROD (1.0 / 1.6 / 2.4 / 3.5 -> 0.85 / 1.36 / 2.04 / 2.98 shown /s; neutral regrowth follows); door rate unchanged, so bodies
  walk 0.50 m apart (was 0.59); monster 3.4 -> 2.9 m/s.
- **maps-exp**: experimental maps E-01..E-10 join the pool (group E; MapPool.POOL_GROUPS ["N", "E"]); the N-04 / N-24 consoles start down.
- **Ultimates rework** (Daniele 2026-11-01, Desk: ship all three as proposed): **Superbloom** - every vat produces 2x for 12 s, on top of Spore Burst
  (no cap; together 3.6x); **Relay Aegis** - a node and its neighbours take 2.5x less garrison damage, +50 % production, decks locked, 15 s; **Rewire** -
  12 s: all your lines move 75 % faster and pour through doors twice as fast, fire up to 3 relays anywhere, enemy ones too. Charge unchanged (120 s).
- **Very Last Stand tie-break** (Daniele 2026-11-01, Desk vls-fair): an exact island tie goes against the corner the collapse cycle is aiming at (and a
  stranding drop moves the corner on), no longer always to the lowest node id - seat A had won 92 % on N-24 and 78 % on N-04 (43 % / 48 % with the fix).
  N-24 K-Crossing and N-04 Console are back in 1v1 (MapPool.WITHHELD_MODES emptied).
- **perf-ios**: phones render the 3D at 1.5 pixels per point through a linear-filtered SubViewport (0.75 of native on a dpr-2 iPhone, smooth edges,
  HUD at native); PHONE idles at 15 fps in menus / pause / results; one batching cell per map (M-39 phone: 357 -> 287 draw calls). FULL and LOW RES unchanged.
  (Also on staging alone as 0.23.17.)
- **Bridges easier to tap** (Daniele: "bridges are sometimes hard to click"): the deck skills' tap band (Scorch, Mire, Anchor, Demolish, Backwash, Sever;
  SkillDock._deck_at) is at least 44 pt across on a phone (Rules.DECK_HIT_PT; was ~37 pt at most, 30 px x 1.15), invisible, the deck looks the same; the extra
  reach never takes a tap that sits on a node's platform. Probe `tests/deck_tap_probe.tscn`: median band A-01 37 -> 43 pt, M-39 30 -> 33 pt, M-57 32 -> 35 pt
  (the narrowest decks are capped by a neighbouring deck or platform, unchanged).
- **Last Stand danger signs tiered** (HudOverlay._draw_danger_symbols): with a whole ring warned, only the NEXT node to fall pulses at full size, the one after it
  is medium and steady, every other warned node is muted (small, low alpha, no pulse) until its turn; the "NODE n FALLS IN s" line is unchanged.
- **SETUP > ADVANCED**: the LAST STAND and ABILITIES switches moved out of 03 SETUP's MATCH OPTIONS row into their own page (`show_setup_advanced`, BACK -> SETUP)
  with a line on what each does and RESET TO DEFAULTS while anything is off; SETUP keeps HIDDEN COUNTS and an ADVANCED button with the two switches' readout
  (lit while off-default). Defaults unchanged (both ON), the saved values are the same Rules.last_stand / Rules.abilities_on; the room lobby's switches untouched.
  test_ui_nav / test_ui_sweep walk the new page.

## 0.23.16 "Alpha 23" - 2026-10-28 (LIVE 2026-10-28, straight to live: Daniele's Ooze Desk answers)

- **Forge costs 40** (was 20; Rules.FORGE_COST 200 sim), the build buttons read it from Sim.build_cost.
- **A monster kicks at most 40 defenders** at its end node (Rules.MONSTER_TAKE_MAX 200 sim; garrison + stored allies, each its share): a node holding
  more keeps its owner and the rest of its troops ("MONSTER KICKED 40 - n HOLD" to the owner); the decks on the way are not capped. Missions don't
  count a held take; the AI values a monster target at most 40.
- **Tutorial SCRAP**: the quick start pays 460, each of the four advanced tutorials 200 (Rules.PROGRESSION tutorial_scrap; 1 260 in all, a 3rd skill as before).
- **ARMIES / HOME faction traits** describe the real stat leans, written from FACTION_STATS (Rules.faction_trait: "Swift lines", "Steady vats",
  "Rich vats", "Hard hitters", "Tough shells"); COMING SOON gone from those cards. No new passives.

## 0.23.15 "Alpha 23" - 2026-10-28 (LIVE 2026-10-28 on Daniele's OK; staged 2026-10-28: balance pass, catch-up)

- **0.23.15 - balance pass (Daniele approved 2026-10-27: "for me it's fine to follow its changes")**, measured by `tests/balance_study.gd`
  (Expert 1v1, 1400 games + a 4760-game power swap; write-up `05 Handoff/handoffs/architect-specs/balance-pass-2026-10-27.md`), `Rules` numbers only:
  faction stats Ember attack 1.10 -> 1.02, production Bloom 1.10 -> 1.06 / NULL 1.00 -> 1.03 / Solar 0.90 -> 0.93; Core Meltdown 4 defenders per
  unit, 90 shown at most -> 3 per unit, 70 at most; cooldowns Sinkhole 50 -> 75 s, Sever 45 -> 70 s (deck down 10 -> 6 s), Quake 60 -> 90 s,
  Emergency Evac 40 -> 32 s (share 0.5 -> 0.65, "two thirds"), Ghost Line 32 -> 24 s, Surge 28 -> 22 s, Portal 70 -> 55 s, Backwash 40 -> 32 s.
  test_sim's pins on the old numbers updated.
- **Catch-up** (Daniele 2026-10-27): while a side holds fewer than half the leading side's nodes, its vats produce +15 % (Rules.CATCHUP_PRODUCTION /
  CATCHUP_NODE_RATIO); a CATCH-UP +15 % tag shows under your chips; off in lessons and missions. N-24 K-Crossing and N-04 Console are out of 1v1
  (MapPool.WITHHELD_MODES; seat A won 92 % / 78 %) until 🗺️ moves their spawns. AI Expert re-tuned for the new numbers (margin 1.1 -> 1.2; the
  curve 15 / 31 / 48 / 62 / 79 %). test_ai_coop's "coordinating team wins clearly more" floor 60 -> 55 % (the catch-up narrows team gaps).
- Server: deploy.sh refuses to overwrite a pack a running room uses (🖥️ deploy-guard).

## 0.23.14 "Alpha 23" - 2026-10-27 (LIVE 2026-10-27: iPhone fixes, rotation relay)

- **iPhone / iPad (every model)** (Daniele: "on IOS it shows no background and looks broken"):
  - the 3D board is drawn straight onto the canvas the sky is on (`Scenery.ios_safe`: no glow, no colour adjustment, no MSAA on iOS) - GL
    Compatibility otherwise renders the 3D off screen and copies the sky in every frame, the path WebKit rejects;
  - the canvas is capped at 2x device pixels on iOS (an iPhone 14: 2250 x 1020 -> 1500 x 680; less than half the WebGL memory);
  - the menu fits Safari's short landscape (320-340 pt with the browser bars): a compact layout under 370 pt real height - no overlaps in the
    top bar, HOME, PLAY, ARMIES (the ultimate over the tab bar), CAMPAIGN, FACTION, SETUP, RIVALS, HELP, results, PAUSE > SETTINGS, VERSUS;
    swipeable rows show a fade and a chevron. Checked in real WebKit at 568x320, 750x340, 844x390, 932x430 (not on a real iPhone);
  - the session telemetry carries the GPU name.
- **Rotation relay animation** (Daniele: "on rotation the animation always breaks"): online guests (everyone in a server room) ended the swing on
  the `relay_done` effect, which arrives behind a snapshot still saying "moving" - the turntable got the turn twice (+90 degrees), the leaving deck
  stayed hidden mid-swing. The motion now follows the relay's state, the turn is exact (`Sim.rotation_turn`), a guest's swing runs on its own clock,
  and each deck module eases onto the new bridge (on mirrored pivots it landed 1.1-1.4 m off, then snapped). tests/relay_rot_probe: 19195 desyncs -> 0.
- Server: deploy.sh keeps the newest 4 packs by version (🖥️ deploy-keep-packs).

## 0.23.13 "Alpha 23" - 2026-10-12 (staging: Emergency Evac offensive, camera by map size)

- **EMERGENCY EVAC is an offensive power** (⚡ Powers; Daniele: "emergency evac isn't a defensive power but an offensive one so that the
  defender has his troops force evac"): cast on an ENEMY node, 50 % of its owner's garrison is forced out at once toward that owner's nearest
  safe node (still their line, no immunity); refused when they have nowhere to run. The AI casts it on any attack about to land (the level curve
  stays strictly monotonic). Numbers unchanged (50 %, 40 s) - Daniele: "make sure it's not OP".
- **Daniele's Suno soundtrack** (🎵 Music, Alpha 24 music): MENU = a playlist of his 3 menus; the battle chain BATTLE (calm) -> FIGHT -> LAST
  STAND as one tune, switching on the beat (122.3 BPM) at the same position; FIGHT follows the board (smoothed heat of clashes + lines pouring into
  a hostile platform, with hysteresis, Rules.MUSIC_FIGHT_*). VERY LAST STAND and the VICTORY / DEFEAT stingers stay the pack's until his new ones.
  **MUSIC still starts OFF** (turn it on in SETTINGS); MUSIC_ON_DEFAULT is Daniele's call.
- **Camera pitch by map size** (Daniele: "for big maps the camera is too tilted, adjust the camera default angle based on map size"):
  `Rules.CAM_PITCH_BY_SIZE` XS 41 / S 45 / M 50 / L 62 / XL 66 degrees (was 41, and 58 for L / XL). Phone-fit probe on all 30 N maps: nothing
  off screen or under the HUD; the smallest tap grows on 22 maps, equal on 6 (XS), N-16 27.8 -> 26.9 pt; N-21 / N-29 one more badge overlap.

## 0.23.12 "Alpha 23" - 2026-10-01 (the quick start's relay chapter)

Daniele on 0.23.10: "the relay part still shows these ugly halo and fails if you move the bridge before they get on it which is honestly wrong as its fine anyway".
- **No halo**: the coach rings only a tap target now - ONE small ring on the relay's rim button at the prompt (or on the node when you tap or drag onto it), none while
  you wait or watch. The big outline round the relay, its decks and its button is gone; the Last Stand's explanation cards and the Machinegoon watch have no ring either.
- **Firing early counts**: fire the relay while the rival push is still coming (before it is across) and the relay step completes once the deck has moved - "Early - but
  their deck's gone before they got on it. That works too." A fire with the line on the deck is still the relay kill; the 3-miss fallback is only for a line that crosses
  with no fire at all. The old push line walks on harmlessly.
- A step's "done" line now shows before a GOT IT card (the relay's line was hidden by the Last Stand's first card).

## 0.23.11 "Alpha 23" - 2026-10-01

- Relay pie a bit larger (🧩; Daniele: "for relay vat make them a bit larger as some text gets cut"): pies with 4-5 actions start 18 px further out and run 34 px deeper, so every name and price fits; 1-3 action pies unchanged.

## 0.23.10 "Alpha 23" - 2026-09-30 (the guided quick start)

Daniele, on 0.23.8: "ok the idea is good but you cannot have new players just randomly do things without any guidance, i d still have the scripted
instruction to learn the mechanics once they are shown let them play a bit make them do a scripted rotator relay kill and then explain last stand
mechanic". The quick start (T-11, same engine) is now FOUR CHAPTERS IN ORDER; the goal strip shows the chapter and its progress (BASICS 2/4, YOUR TURN 0:32).

1. **Basics, guided**: one mechanic at a time - Dr. Vesk explains it, the hand and the spotlight show it from the start, the step waits until it is done:
   TAKE (home -> a grey node; its badge count, then the SEND panel), REINFORCE (between your two nodes), UPGRADE (double-tap the home to T2; the step makes sure it
   can pay), MACHINEGOON (take M, tap it, MACHINEGOON; a scripted rival line walks into it and is shot - undimmed). Each mechanic's HUD part appears at its step.
2. **Your turn**: 45 s of free play (`Rules.QUICK_START["free_play"]`), the rival passive, a nudge (and a hand) only when idle.
3. **The relay kill**: take the relay (hand from the start), then the rival's push crosses its deck - 0.25x slow motion, "double-tap now!", the line is flung (3 tries, then it passes).
4. **The Last Stand, explained**: the clock jumps to 4:00, three GOT IT cards (the city collapses ring by ring; the danger marks; the outer ring falls, the centre stays)
   with the countdown held, then "move your units to the centre" (hand) and "hold on" until the first ring has fallen -> LESSON COMPLETE / CONTINUE PLAYING.

- On 0.23.9's pie inspector the hand points at the slice's centre (UPGRADE / MACHINEGOON / SWITCH) and never at the node while the pie is open (its centre is the close hub);
  the card says "tap MACHINEGOON in the menu" then.
- The goal strip moves when the card moves (it no longer ends up under a tall GOT IT card).
- Kept: the single-outline spotlight, the short-send top-up, skipping, rewards, first launch, the TRAINING page. `test_tutorial` rewritten for the order.

## 0.23.9 "Alpha 23" - 2026-09-30 (staging: the new node inspector)

- **Node inspector redone** (🧩 UI; Daniele: "the radial menu is messy", then his reference: a pie of wedges round a centre X, "only on the right side, in our style, hexagonal"): a half-hexagon pie on the node's right, one slice per action (glyph, name, price; SWITCH in relay amber with its ready ring), a hex X hub on the node closes it. It turns up to 90° to stay in the play area and mirrors left only when no turn fits; the info card goes where it covers the pie least; it follows the zoom and closes once its node is zoomed off screen. (A first "fan of cards" version was staged and rejected.)

## 0.23.8 "Alpha 23" - 2026-09-30 (the tutorial rewrite, phase 1: the quick start)

Daniele, on the old tutorial: "saw my friend playing and is waay too long and way too messy, i think we should rewrite it all and its logic."
The tour and nine lessons on nine maps (15-20 minutes, forced on the first launch, a fixed script of ~60 steps that every rule change broke) are gone.

- **QUICK START** (TRAINING 1/5, and the first launch, skippable): one real match on the new map T-11 Proving Ground against the Training AI, ABILITIES OFF, six
  goals done in ANY order - UPGRADE (a vat reaches T2), TAKE (a neutral node), REINFORCE (a send between your nodes lands), MACHINEGOON (build one, it kills rival
  units), RELAY (fire it under a rival line and units drop), LAST STAND (hold a node after the first ring falls). About 4-5 minutes; then LESSON COMPLETE with
  CONTINUE PLAYING (the match goes on to its end) / MAIN MENU / REPLAY.
- **The goal engine** (`scripts/goal_director.gd`, standalone: goals + checks + an event timeline, no Sim / campaign dependency) with the tutorial layer on top
  (`TutorialDirector`: a tutorial is now data in `TUTORIALS`; the old L0..L9 tables are gone). The relay tutorials, structures, skills and team play convert onto it next.
- **Goal strip**: six compact chips under the map's edge (it moves to the spot that covers no badge, node, inspector or card), ticked as goals are done. One
  current hint on Dr. Vesk's card; the hand and the spotlight only after ~8 s idle or a wrong action; Dr. Vesk speaks one line when a goal ticks and when you are stuck.
- **Staged HUD**: stage A from the start (map, badges, SEND panel, inspector with UPGRADE and MACHINEGOON, top bar), stage B when the relay goal opens (after goals 1-4 or 60 s),
  stage C when the Last Stand is announced (status line, danger marks). No skill dock.
- **The relay moment** kept: a scripted rival line walks onto the relay's deck, the game drops to 0.25x from ~2 s before it is on the deck until you fire; a miss sends another
  (3 tries, then "timing takes practice"). The card drops its buttons while the prompt is up so it covers less of the map.
- **Spotlight fix** (Daniele: "see the circles all overlapping? looks horrible"): ONE outline per lit region (the shader draws the ring on the union of the target circles),
  follow points (lines, decks) only light the area with no ring, and a watch moment (the relay push, the Machinegoon probe, the Last Stand) is undimmed with at most one subtle ring.
- **Progress**: `user://tutorial.cfg` v2 (`completed_v2` / `skipped_v2` with the ids quick, relays, structures, skills, team); the old numeric keys are ignored. SCRAP per tutorial
  through `TutorialDirector.scrap_for(n)` (140 each until Daniele decides the split); the Graduate vat only when all five are done (an already owned one is not revoked).
- **TRAINING page**: five rows (QUICK START, RELAYS, STRUCTURES, SKILLS, TEAM PLAY), only the quick start playable (the others say SOON); MAIN shows TRAINING n / 5.
- New maps T-11 Proving Ground and T-12 Team Up (tutorial-only, from the map pipeline; T-12 is for the team-play tutorial, phase 3).
- Tests: `test_tutorial` rewritten around goals (detectors, the relay moment, the Last Stand over several seeds, assists, reveal stages, skip rule, first launch, progress and
  rewards, a scripted player finishing the quick start on T-11); `tests/tutorial_walk.tscn` plays the quick start at phone size and lays one contact sheet.

## 0.23.7 "Alpha 23" - 2026-09-30

- Unit counts on the badges another 10 % bigger (Daniele, after 0.23.6 went live): count 22 -> 24 px, the box 54 x 40 -> 59 x 44.

## 0.23.6 "Alpha 23" - 2026-09-30 (staging test: zoom + bigger unit counts)

- **Zoom** (Daniele: "use 2 fingers to zoom"): pinch in a match to zoom around the fingers (two fingers also pan), the mouse wheel
  on desktop. Never wider than the fitted whole-map view (after a Last Stand wave: the survivors' view), never closer than
  `Rules.CAM_ZOOM_MIN` (35 %) of it; zoomed all the way out it is the fitted view exactly. The pinch never taps, sends or opens the
  inspector. Lessons keep the fixed camera. Check: `tests/zoom_check.tscn` (windowed).
- **Bigger unit counts** (Daniele: "make numbers of units in structure bigger"): the badge count 16 -> 22 px, the box 44 x 33 -> 54 x 40.

## 0.23.5 "Alpha 23" - 2026-09-30 (phone: DEPLOY still froze; sound OFF by default)

- **DEPLOY on the phone** (Daniele on 0.23.4: sound works; "the versus wallpaper fires for a frame, the rest is freeze"): the map build itself
  (`MapBuilder.build3`, every platform, housing, deck and pier) was still one block - fine on a desktop, seconds on a phone. It now draws a frame
  whenever `Rules.STAGED_LOAD_FRAME_MS` of work has piled up (a `pace` callable per node and edge; `main._pace`), so the card keeps animating
  through the whole build. The load trace (DEPLOY -> launch -> reload -> each build step, ms) now rides in the telemetry (`perf` /
  `load_trace`) once the warm-up ends, so a phone's numbers can be read.
- **Sound OFF by default** (Daniele: "default audio to muted even now that it works, both in game and music"): `Rules.SOUND_ON_DEFAULT` false, a
  new settings key so every device starts muted; SETTINGS / MUTE turn it on and remember it. Music was already OFF by default.
- Noted for the sound pass (Alpha 24): the game effects sound distorted on his phone (they will be replaced anyway).

## 0.23.4 "Alpha 23" - 2026-09-30 (phone sound, staged load)

- **Game effects on phones** (Daniele hears the SOUND TEST beeps but never a game effect): the web build played effects through
  Godot's WebAudio *sample* chain, which on his Android Chrome put out a signal 15x over full scale with a DC offset (the 0.23.3
  meters: `Gain 0.00>5.40 dc-0.31`; desktop 0.02) - the phone plays nothing for it. Effects now play as *streams* on the web (mixed
  in wasm, out through the AudioWorklet, which read clean on his phone): `audio/general/default_playback_type.web = Stream`, no
  sample registration in Sfx. The SOUND TEST's AUDIO readout says `playback stream`. The 23 effects are now 16-bit WAV (decoded
  once from the .ogg originals through Godot, tools/ogg2wav.gd), so a stream costs the no-threads web build no Vorbis decoding per
  voice (🎵 Music's caution: that decode is what lagged the 0.22.1 music).
- **DEPLOY no longer freezes** (his phone: ~14 s with no VERSUS card): an online round's world is built a block per frame under the
  VERSUS card - the views built so far are held, each block's meshes revealed a few materials per frame, the warm-up paced the
  same way - and the card shows a thin loading bar. Desktop probe (tests/staged_load_probe): worst frame after DEPLOY 843 ms
  before, 148 ms after (target 250). Offline, lessons, missions and the room server build in one block as before.
- Net.load_marks: a load trace (DEPLOY, launch, reload, build steps) for the probe; additive, no protocol change.

## 0.23.3 "Alpha 23" - 2026-09-30 (sound diagnosis, DEPLOY stall)

- **SOUND TEST measures the effect's path** (Daniele hears the two test beeps but never the game effect, even at SOUND 100 %): TEST now also
  reads the effect's sound data, the signal leaving it and the signal reaching the speakers, with every gain on the way (the "EFFECT 1" line) -
  the stage that reads zero on his phone is where it dies.
- **DEPLOY**: the VERSUS art is decoded while the lobby is open, so pressing DEPLOY no longer stalls a few seconds on it.

## 0.23.2 "Alpha 23" - 2026-09-30 (Daniele's 0.23.1 check)

- **The VERSUS card IS the loading screen now** (Daniele: "when you click deploy that's what players see until the map is ready, not the
  frozen deploy screen"): it goes up the moment DEPLOY is pressed - built from the lobby (both sides, names, map, room) - and stays while the
  room server starts the match (the seconds that looked like a freeze), through the scene reload and the map build, then the match's own card
  takes over, identical. Everyone else in the room gets it the moment the launch arrives.
- **SOUND TEST** (Daniele: effects still silent on his phone, not reproducible elsewhere): SETTINGS > DISPLAY > AUDIO > TEST plays three sounds
  0.6 s apart - (1) a game effect, (2) a raw beep on the game's audio engine, (3) a raw beep on a fresh one - and shows an AUDIO readout;
  which of the three you hear says where the sound stops. The same readout goes into the play data (when shared). PAUSE > SETTINGS has TEST too.

## 0.23.1 "Alpha 23" - 2026-09-30 (Daniele's Alpha 23 check)

- **LARGE maps back to the original camera** (58°; Daniele: "on large maps the tilt makes it very hard to play"); tiny, small and medium
  maps keep the 41° tilt (by each map's size tag).
- **One loading screen from DEPLOY to the battlefield** (Daniele: "the game freezes on the deploy page, shows the vs screen for half a sec
  and then starts"): a room launch reloads the whole scene, and nothing can draw during that reload - a loading card (VS, the factions,
  the map) now goes up the moment you press DEPLOY, stays through the reload and the map build, and hands over to the VERSUS card.
- **Sound effects ON again on every device** (Daniele: "sound effects still not working"): SOUND is read from a new setting, so an OFF
  saved back in 0.22.1 (when SOUND OFF was the only switch that seemed to stop the lagging music) no longer silences the effects.

## 0.23.0 "Alpha 23" - 2026-09-30 (THE NEW MAPS, plus everything of 0.22.4 and Daniele's staging fixes)

- **30 new maps** (🗺️ Map Builder, Daniele: "replace current pool with the new ones"): N-01..N-30 - round 1 mirrored, round 2 point-symmetric
  with curves, round 3 junction-first (Hub6, X, K, T, Y, L, Fork pieces). They are the whole BRAWL pool now (random rematch, online rooms,
  02 BATTLEFIELD); the older maps stay baked for the campaign placeholders and the tutorial. Junctions: a line never stops on a junction
  piece; a rotation / switch relay that keeps 2+ decks in every state holds its node to the map (a "hub") through the Last Stand.
- **Camera 41°** (Daniele: "too low, raise of 20%"; was 34° in 0.22.4, 58° before).
- **Online VERSUS**: the card now goes up the moment you press DEPLOY and the map loads under it (it showed for one frame after the load).
- **Music OFF by default** while the soundtrack is remade (Daniele); MUTE in the top bar or SETTINGS turns it on. The web music has its own
  audio engine now, apart from the game's effects (Daniele: effects still silent on his phone).
- **Upgrade-ready chip** in the UI's style (dark card, faction-accent frame, a double chevron), low on the platform beside the tower
  (Daniele: "not in line with the rest of our UI, too high over the tower").
- **AI re-tuned on the new maps**: Expert attacks with Veteran's safety margin but picks targets and forecasts more sharply (Expert 80 % vs
  Standard, Veteran 71 %, Expert beats Veteran 57 %); older maps are kept only for the modes the new maps lack (FFA 3 / 4 / 5, 3v3, 2v2v2).
- Includes all of 0.22.4 (never promoted on its own): the 7 new powers, the Last Stand wave, the AI fixes, PROFILE tab, music controls, HUD items.

## 0.22.4 "Alpha 22" - 2026-09-30 (the rules release: 7 new powers, the Last Stand wave, a smarter AI, the 34° camera, PROFILE tab, music controls)

- **7 new powers** (⚡ Powers; spec 01 Rules/NEW-POWERS-2026-09-28.md "As built"): QUAKE (every deck of a platform drops 6 s, 1.5 s warning),
  SEVER (cut any deck, relay decks too, 10 s), BACKWASH (enemy lines on a deck shoved back to its start), SINKHOLE (a structure loses a
  tier; spares T4 and a home's last vat), FOG OF WAR (hides everything in a 24 m circle), PORTAL (two-way), EMERGENCY EVAC (empties a node
  at 8x the door rate). Faction defaults (Daniele): VEX Surge + Portal, NULL Ghost Line + Fog, BLOOM Spore Burst + Backwash, EMBER
  Sinkhole + Demolish, SOLAR Fortify + Anchor; AI seats rotate three builds per faction. **Core Meltdown** 4 kills per unit, cap 90, armed
  from the start of the trip; skills castable while a line travels (they fire on arrival). **NULL decoys** look real to everyone but NULL.
  Online protocol ooze20-net-8 (the room server updates in the same step).
- **Last Stand wave** (Daniele): a dropped platform's decks break outward from it, 2 m every 0.5 s (4 m/s - slower than a line), so a line
  already walking away reaches the far side; lines walking in still pour off the lip. The ring drop gap can go down to 6 s, so big maps'
  collapse fits 4:00-6:00. A match is decided at 7:00 or when every other side has no nodes AND no troops.
- **AI**: defends its home without relying on a skill (stops draining a threatened node, reinforces it in time); Veteran / Expert fire
  their own remote / switch / rotation relays to open a route or a faster shortcut (Daniele: "the AI never gets on a remote-controlled
  bridge"); AI seats play their faction's rotating builds.
- **Camera 34°** on every map (Daniele: "34 everywhere for now, I wanna test") - lower and more diagonal; far rows on big maps get smaller
  on phones (the probe lists them; judged again with the Alpha 23 maps).
- **Online VERSUS**: after DEPLOY the VERSUS card covers the map loading and lifts when everyone is in (at least 2.5 s).
- **PROFILE tab** in the bottom bar + a framed level block in the top bar (🧩, Daniele's pick A+B): LEADERBOARD, MATCH HISTORY, ACCOUNT one
  tap away. **Music controls** (🎵 + 🧩): a MUTE button in the top bar and the match HUD mutes all music at once; SETTINGS has MENU MUSIC and
  MATCH MUSIC volumes beside SOUND.
- **HUD** (Daniele's playtest): an arrow on your structures when an upgrade is ready; the ally halo is a clean ring with 1-3 segments; the
  relay button glyph keeps its colour at full brightness; the PAUSE settings card fits a 585 px phone.
- **Campaign**: in Mind the Gap, taking EMBER's last node also wins (🏙️, Daniele "also win").

## 0.22.3 "Alpha 22" - 2026-09-30 (the perf pass; fullscreen fixed; music streams; every button checked; guest net stats)

- **Fullscreen on the phone** (Daniele: "doesn't open any more in full screen ... often shows the navbar"): the page asks for fullscreen on
  the first tap again and again whenever the browser has dropped it (installed app included); the orientation lock can no longer abort
  it; **PAUSE > SETTINGS has a FULLSCREEN button** as the emergency fallback (web, not iOS).
- **Music streams** (🎵): on the web the browser plays the tracks itself (no music.pck, no decoding on the game's thread - the cause of the
  0.22.1 lag); desktop gets the stereo set, phones a lighter mono set; MUSIC still starts OFF; OFF stops it at once. (A top-right mute and
  separate menu / match volumes come later - Daniele.)
- **Every button tapped** (🧩, Daniele: "check all buttons"): 184 taps on a phone-size build and 293 on desktop all answer; fixed: desktop
  TRAINING's BACK, LOCKED / COMING LATER cards no longer flash, and a per-frame error logged for every HUD label in every match.
- **Staging matches report nothing** to the leaderboard (🖥️).
- **Sound effects back on the web** (Daniele, staging check: "effects and sound are not there, only music"): the browser's audio routed the effects through the music channel, which MUSIC OFF muted; that channel now stays neutral on the web.
- **Perf pass** (📐's perf-pass agent, report in 05 Handoff/handoffs/architect-specs/perf-pass-report.md): AI thinks 4-6x cheaper (one
  Dijkstra per source per think, cached trip times / reach; decisions identical - same event-log hashes), UnitView bodies in preallocated
  typed arrays, HUD / badge layer / overlays redraw only on change, Label3D without per-frame mesh rebuilds, MonsterView / HordeView
  BRAWL shortcuts. Busy-frame scripts time -20 %, worst AI think frame 6.8 -> 3.0 ms (phone profile, desktop GPU); Last Stand badge
  redraws 450 -> 203 per 450 frames. The 0.22.0 web crash "p_idx = 7 out of bounds (surfaces.size() = 7)" fixed (MapBatch mixed a
  re-meshed piece's old surfaces; test_map_batch_swap). A rival's cast no longer floats its name over its own callout (the SCORCH overlap).
- **Guest network stats** (🖥️): a guest's round totals (updates/s, longest gap, freezes, RTT, buffer, corrections) go into the match
  telemetry, numbers only, only when telemetry is shared - so lag can be told from frame rate next time.
  The PRIVACY page and privacy.html list "online connection quality" accordingly (🏆; the telemetry function whitelists the key).
- Line endings: a .gitattributes keeps text at LF (the hotfix commit had re-saved 602 files as CRLF from a Windows worktree).
- Tutorial L6 says "1 deck away" (🎓; was "1 decks").
- **Version label**: the screens read **ALPHA 22.3** (Daniele: "shouldn't it be just alpha 22.0x"); the internal number stays 0.22.2.

## 0.22.2 "Alpha 22" - 2026-09-29 (HOTFIX: music off by default)

- Daniele (2026-09-29, on the phone): "audio is super laggy and the mute doesn't work, the game is unplayable due to the music".
  **MUSIC now starts OFF on every device** (a new settings key, so 0.22.1's saved ON is ignored) and the pack is only downloaded when you
  switch it ON; **OFF stops both players at once** (before, the bus was muted but the tracks kept decoding). The lag itself (web Vorbis
  decoding on phones) is being investigated; switch MUSIC ON only on a desktop for now.

## 0.22.1 "Alpha 22" - 2026-09-28 (relay redo, soundtrack, Daniele's playtest balance, audit fixes, UI / tutorial / campaign fixes)

- **RELAY REDO (v2, 🎨 Skin Designer + 📐)**: every relay has a BUTTON platform off the node's rim (the tap target: double-tap the
  button OR the node), a mechanism gate on each controlled bridge (pylons-only on leaned piers), relay decks, ghosts of the closed
  bridges in the relay kind's own hue (rotation blue, switch amber, remote mint, retract coral), the remote's link as a glowing arc.
  Any count composes (a 6-way switch, a rotation turning 3 decks, a remote driving 2 nodes' decks). Fewer draw calls than 0.22.0.
- **MUSIC**: the soundtrack (Cyberpunk Music Pack by SmellyCatCafe) - MENU, a BATTLE playlist, LAST STAND, VERY LAST STAND, a
  VICTORY / DEFEAT stinger, then the MENU music on the results screen; ducking under the big cues. SETTINGS + PAUSE: MUSIC ON / OFF
  + volume (SOUND now drives only the effects). The tracks come as their own music.pck, fetched the first time music plays.
- **Balance (Daniele + cousins' playtest, approved)**: Laser 32 -> 19 kills per burst (-40 %); Machinegoon 2 / 3.5 / 5 -> 1.6 / 2.8 / 4
  kills a second (-20 %); a monster reaches only the next node (was 3 bridges); the **Last Stand starts at 4:00** (was 3:00; the
  Very Last Stand stays 6:00); **ROTATION relays cool down 10 s** (the other kinds 5 s).
- **Rule fixes (code follows the bible, Daniele)**: lasers and Machinegoons hit a line anywhere in range, not only its head; the Very
  Last Stand counts open relay decks; one monster per player - a second captured hub self-destructs on capture. Bible corrected
  where the code was right: Relay Aegis halves laser / Machinegoon kills; a captured forge works at once; Last Stand rings 8-20 s apart.
- **Audit fixes (sim)**: Core Meltdown vs an allied store splits by share and only drops the node at total 0; the split-line eject
  drain; a captured hub can launch; the VLS timing; the balance reset offline.
- **Audit fixes (tutorial / campaign)**: skipping a step or SKIP TUTORIAL unlocks the next lesson but does not complete it (no SCRAP,
  no Graduate vat until played through; the page says "skipped - replay to complete"); campaign progress survives a browser without
  storage; missions and lessons pin their own ABILITIES / LAST STAND / HIDDEN COUNTS; last-run replay and AI level fixes; coach /
  mission overlays rebuilt only on change.
- **Audit fixes (menu / main)**: a room's settings never stay applied offline after LEAVE ROOM; pool maps parsed once; the last
  faction kept.
- **Tutorial (🎓)**: the coach spotlight follows what moves (the monster, lines, moving decks) - nothing to watch is ever under the
  fog; watch steps light the whole action area; L4 no longer names the ghost's colour.
- **Campaign (🏙️)**: the city diorama on the relay v2 pieces (retract gates + ghosts for the missions to come, switch buttons for side
  missions); each district shows its own mission background, crossfading as the camera pans.
- **UI (🧩, Daniele's 0.22.0 test)**: HOME's PLAY opens the PLAY page; three equal PLAY cards (PLAY / PLAY ONLINE / START) + a
  CAMPAIGN link; the CAMPAIGN tab opens the picker of all campaigns, instantly; taps survive a page rebuild (test_ui_nav, 64 taps);
  framed BACK / LEAVE ROOM buttons; BACK from the meta pages, the null is_me crash, lossy map thumbnails, the wardrobe preview in the
  faction colour on its own base (these four were meant for 0.21.12 and had been missed).
- **Online**: a server match everyone left closes after 30 s (client + relay; the relay's fix is live since 0.22.0); the landscape
  lock happens once per fullscreen / installed-app session (a lock can trigger a resize).
- The version label reads "Alpha 22" (0.22.0 still said Alpha 21).
- **Relay state colours** (🧩): every switch / rotation / remote state up to 6 has its own colour (states 4-6 were white), all told
  apart under normal and colour-blind vision. **Online, the ROOM OWNER picks the BACKGROUND for everyone** (a lobby button; guests see
  it greyed; ROTATE moves on each round); offline your own BATTLEFIELD pick still applies.
- **L6 (monster lesson)** launches at the next node, matching the new reach.

## 0.22.0 "Alpha 22" - 2026-09-28 (match feel; backgrounds; landscape; goo loading screen)

Alpha 21 (polishing) is done (Daniele); Alpha 22 = the work in flight, without the new maps (those ship as Alpha 23).
- **Last Stand ring** now subtle (thin, faint, slow breath) and only on the node(s) dropping next; the alert tag and the status
  line carry the warning (Daniele: "too in your face").
- **Under attack**: a red arc flickers on the side of YOUR node an enemy line is pouring into (an ally's node dimmer).
- **Contested ring shows progress**: the attacker's colour sweeps round the ring as they near the capture, shrinking back when
  the defence wins - no numbers (Daniele).
- **No first-use hitch**: faction patches, structure models and effect materials are warmed up behind the VERSUS card (first
  send 87-111 ms -> 22 ms, first capture 80-87 -> 22 ms on the dev PC).
- **Last Stand zoom** no longer slows the game (badge layout only once the camera settles; deck-light and fragment work cut).
- **Softer sound** (Daniele: "obnoxious"): default volume 30 %, frequent sounds rarer and quieter, only for your lines / on
  screen; every sound fades in and out; captures sound by side. SFX and MUSIC buses ready for the soundtrack.
- **No keyboard hints on phones** (the dock's 1 / 2 / 3 key caps hidden on touch).
- **Backgrounds**: each campaign mission has its own backdrop, battle maps one of Daniele's 5 general backgrounds (fixed per
  map); **BATTLEFIELD > BACKGROUND**: AUTO / ROTATE / pick one (your screen only). **The backgrounds are WIP** (Daniele: "BG are
  still WIP") - not final art.
- **Landscape on phones**: in portrait a TURN YOUR PHONE SIDEWAYS screen covers the game; landscape is locked wherever the
  browser allows (installed app / fullscreen).
- **Loading screen**: the logo centred and a goo loading bar.
- Fixes: MATCH HISTORY no longer errors on a missing flag (🏆); the sign-in refresh backs off when offline instead of retrying
  every frame (🏆).

## 0.21.12 "Alpha 21" - 2026-09-28 (oozesyndicate.com; taps answered at once; faster menus; loading screen)

- **The game is at https://oozesyndicate.com** (the github.io link redirects there); online rooms connect to
  rooms.oozesyndicate.com (the old server address still answers older builds).
- **Taps answered at once** (Daniele: "double or triple click any menu item"): the tap was never lost - each page rebuilt and
  decoded its art before showing anything. Now every button / card / tab flashes the moment it's tapped (repeat taps ignored
  meanwhile), menu art is cached and warmed up while idle, BATTLEFIELD's thumbnails fill in over a few frames. Desktop page
  opens 30-150 ms -> 3-14 ms; map thumbnails imported lossy at 480 px (~3x smaller).
- **BACK** on PROFILE / CHALLENGES / LEADERBOARD / HISTORY / ACCOUNT / SETTINGS / PRIVACY goes back instead of reloading the page;
  the leaderboard no longer errors on a row without "is me".
- **Wardrobe previews** in the look's faction colour, each model on a small base fitted to its own plinth.
- **Loading screen**: the Ooze Syndicate logo and a neon progress bar instead of Godot's.

## 0.21.11 "Alpha 21" - 2026-09-28 (player names online; creature-free page art)

- **Other players' names online** (🖥️ Server, protocol ooze20-net-7): each player's ACCOUNT name travels in the room, cleaned
  by the host (printable, <= 16 characters) and made unique ("NAME (2)"); a player without an account shows as "PLAYER <seat>".
  The lobby rows read "NAME · FACTION" after the emblem; VERSUS, the results, MATCH DETAILS, the top-bar chips, chat and the
  rematch list show the names.
- Every page but HOME on Daniele's creature-free wallpapers (the same scene as HOME, one creature per page; +1.2 MB); the
  results no longer read "YOU (YOU)" offline.
- Google sign-in returns to the page the game runs on (github.io now, oozesyndicate.com after the move; 🏆); the phone
  telemetry's menu samples name their page. 01 FACTION: "COMING SOON" no longer drawn over the trait name (🧩).
- The room server can also answer on rooms.oozesyndicate.com (Caddyfile; the game still connects to the sslip.io address
  until that DNS record is live).

## 0.21.10 "Alpha 21" - 2026-09-28 (the race emblems v2 everywhere; the final UI art; colour-blind mode)

- **Race emblems v2** (Daniele's final set, Art/Interface/Final set 2026-09-28/emblems; "make sure they're enforced"): one source
  (UiKit.emblem / emblem_mip / emblem_badge), so every faction mark is the new one - FACTION tiles, SETUP / SEATS / RIVALS,
  ARMIES, the wardrobe, the lobby, chapter cards, HOME, results, MATCH DETAILS, MATCH HISTORY and the in-match badges / chips /
  inspector. The old SVG emblems are gone.
- **Final UI art** (🧩 UI): HOME on Daniele's faction wallpapers; the other faction pages on the empty VERSUS stages (the
  creature shows once); the PLAY cards' art; VERSUS with each side on its own stage. index.pck about +1.6 MB (lossy imports).
- **Lobby READY** restyled in the UI's look (same behaviour); the campaign mission plates no longer overflow their title.
- **COLOUR-BLIND mode** (Daniele: "yes add color blind mode in settings"): SETTINGS > DISPLAY > COLOUR-BLIND ON / OFF - seats take
  palettes that stay apart under all three colour-vision types (your screen only; the room is unchanged); the emblems
  on the count tags read clearer (their neon lifted).

## 0.21.9 "Alpha 21" - 2026-09-28 (sound, messages where they belong, player names, co-op AI)

- **Sound** (first pass; Daniele's pick in the sound demo, Set 4 "Mix 2+3"; CC0 Kenney + OpenGameArt, 23 files, ~0.3 MB):
  sends, fights, hits, captures, upgrades / builds, lasers, Machinegoon, monsters, skills, relays, falls, collapse, Last
  Stand, eliminated, win; menu taps. SETTINGS > DISPLAY > AUDIO and PAUSE > SETTINGS: **SOUND ON / OFF** and **VOLUME**
  25-100 %. Online guests hear the match too. Credits in assets/audio/sfx/CREDITS.txt.
- **No notification box** (Daniele's "option A"): each message where it belongs - a callout at the node / deck (monster
  incoming with an edge arrow when off screen, monster kicked N off, forge online / lost, handed over, troops sent home,
  a refused order), the Last Stand status line pulses and explains the method, skill refusals just above the tapped slot,
  a short match-start banner, the online waiting text centred. Handovers now show at all (they never did).
- **Player names**: a human seat shows the player's name (faction underneath, YOU marked) on VERSUS, the results, MATCH
  DETAILS, the top-bar chips and YOU'RE OUT; AI seats show faction + level. (Online, other humans' names come with a
  later protocol change.)
- **Co-op AI** (Daniele: "take advantage of coop mode and is more strong, but not unbeatable"): AI teammates pick a common
  target (preferring a human), reinforce an ally's node about to fall, back up and time joint attacks, and send rear
  surplus to the front - more at higher levels (Standard wins 65 %, Veteran 72 %, Expert 76 % against the same level
  without teamwork). No economy or combat change.
- **Difficulty order fixed**: Expert now beats Veteran (66 %; vs Standard 80 %, was 67 % - below Veteran's 72 %). Training
  16 / Casual 39 / Standard 50 / Veteran 72 / Expert 80 % vs Standard.
- **Phone dock labels** at least 11 pt; **HUD badges** drawn in one pass (perf_check M-39: ~457 -> ~396 draw calls).

## 0.21.8 "Alpha 21" - 2026-09-28 (telemetry, crash reports, privacy, DELETE ACCOUNT; lobby READY)

- **READY in the online lobby** (Daniele; 🖥️ Server, protocol ooze20-net-6): each guest presses READY, which locks their
  faction / colour / team / skills until they un-ready; the owner's DEPLOY waits ("WAITING FOR N PLAYERS"); an owner's
  settings change un-readies the players it affects ("Settings changed - press READY again"); AI seats and the owner count
  as ready. A READY tag on each ready player's row.
- **Privacy notice** (🏆 Progression; Daniele: opt-in in the EU / EEA / UK / Switzerland, opt-out elsewhere): shown once, in
  SETTINGS > PRIVACY and ACCOUNT > PRIVACY, and on the web at privacy.html. **SHARE PLAY & CRASH DATA** switch.
- **Telemetry to Supabase**: a session record, a record per match (map, mode, faction, result, length, AI level, counters),
  performance numbers per match (PerfProfile.match_stats: frame times, fps, draw calls, long frames), tutorial / campaign
  steps and crash reports (scrubbed); account id + game version, never name / email / chat / location. Kept 60 days
  (crashes 90 days after last seen), then purged nightly. Off = nothing leaves the device.
- **DELETE ACCOUNT**: deletes the account, cloud save, match history, leaderboard entries and shared data at once; the
  device's progress stays.

## 0.21.7 "Alpha 21" - 2026-09-28 (room limits, 3 match slots, PeerJS gone)

- **Idle rooms close** (Daniele: "sit idle make 10 min"): a server room where no round runs (lobby / results) for 10 minutes
  closes and frees its slot; a notice a minute before ("this room closes in 60 s unless a round starts"), then
  "Room closed: nothing was played in it for 10 min."
- **2 rooms per player** (per address); a third is refused with a clear line.
- **3 match slots** on the room server (measured: 3 busy FFA 4 rooms ~650 of 950 MB, 20 Hz, 0 % frozen).
- **PeerJS removed** (the unused peer-to-peer mode): ~90 KB less on every page load.

## 0.21.6 "Alpha 21" - 2026-09-28 (iPhone fit, Daniele's UI answers, first-launch skins)

- **Every screen clear of the notch and home bar** (🧩 UI, from the iPhone size sweep): the menus, VERSUS and the results lay
  out inside the safe-area insets (UiKit.safe_insets(), the HUD's sources), backgrounds still edge to edge; real points on
  the web (UiKit.pt_per_px() from the CSS size, not a 390 pt guess) - taps back to >= 44 pt, text to its intended size;
  top-bar squares 46 pt, SETTINGS chips >= 44 pt wide, framed result links, readable unearned stars, map thumbnails
  without the baked caption strip, the SE's SETUP clip fixed.
- **Daniele's UI answers**: campaign pages in the campaign's own colour; TRAINING BACK -> HOME; wardrobe tiles show the real
  price / way in; "weaker" stats in rose red; PAUSE > SETTINGS (graphics / frame rate / detail); win / loss / draw verdicts as
  syndicate jokes ("HOSTILE TAKEOVER." / "LIQUIDATED." / "HUNG BOARD."; MATCH DETAILS keeps VICTORY / DEFEAT).
- **First-launch skins**: on a fresh first visit the skins / HD packs never downloaded (the request started while the scene
  root was still being built); the fetch now waits a frame.

## 0.21.5 "Alpha 21" - 2026-09-28 (the UI pass)

- **New menus and result screens** (🧩 UI session; Daniele's "Alpha 20 UI Expansion" direction, Mushroom Wars 2-inspired,
  per-faction accents; reviewed and approved by Daniele): an app shell (TOP BAR + HOME / PLAY / ARMIES / CAMPAIGN tabs),
  new HOME, PLAY, ARMIES (skills restyled, a rebuilt wardrobe), ONLINE / LOBBY / PROFILE / CHALLENGES / LEADERBOARD /
  HISTORY / ACCOUNT restyled, SETTINGS with DISPLAY + TESTING tabs, a VERSUS screen before VS AI matches and missions,
  new pause / victory / defeat / match details screens, and a CONNECTION INTERRUPTED overlay with a countdown when a host
  goes silent. The battle HUD itself is unchanged.
- **Flow changes**: VS AI is 01 FACTION -> 02 BATTLEFIELD -> 03 SETUP (map, faction, difficulty, colour, match options:
  Last Stand / Abilities / hidden counts) -> 04 RIVALS (mode, every seat's army, DEPLOY); SETTINGS no longer holds match
  options; pause has no toggles; CAMPAIGN opens on the city map (CARDS / CITY MAP switch, remembered) and BACK goes HOME;
  ONLINE's BACK goes to PLAY; JOIN ROOM types the code in place; CONTINUE after a win opens PLAY, RETRY replays the map.
- New art (character cutouts, environments, VEX mission images) imported lossy: index.pck +3.4 MB. Arrows / stars on
  the web no longer show as boxes (a DejaVu fallback on the UI fonts).

## 0.21.4 "Alpha 21" - 2026-09-28 (online hardening; tutorial card on rotation; per-match perf stats)

- **Online hardening** (server session, from its audit `handoffs/architect-specs/audit-net.md`): per-socket frame caps checked
  on the header (hello 64 KB, guest 8 KB, host 1 MB; was 8 MB for all), 64 sockets per address (carrier NAT), crypto
  reconnect tokens, a booting match host yields the CPU (nice 10 until it connects), deploy.sh --relay refuses while a room
  is open, the Caddyfile in the repo; phones reserve ~3 MB of socket buffers instead of ~11. Protocol unchanged (net-5).
- **Tutorial**: a first-launch tour started in portrait resizes its coach card after rotating to landscape (fonts, buttons,
  handler, card); the card's point scale follows the short side (a portrait card was ~4x too big).
- **`PerfProfile.match_stats()`**: per-match frame time p50 / p95 / max, fps average / worst second, draw calls p95, long
  frames - for Progression's telemetry (0.21.5); tests/perf_check checks it.

## 0.21.3 "Alpha 21" - 2026-09-28 (smaller online updates: net-5)

- **Online uses about a third of the data** (server session, protocol ooze20-net-5): between once-a-second keyframes a
  snapshot carries only what changed, positions are sent as 1/64 m steps, and the match host's frames are binary. Live
  (FFA 4 + 2 AI): ~9.7 KB/s per guest (was ~34), 20 updates/s, 0 % frozen; on simulated mobile data 0.5 % frozen
  (0.21.1: 1.7 %). The room server's relay already understands binary frames (installed with 0.21.2).

## 0.21.2 "Alpha 21" - 2026-09-28 (the monsters in their real colours)

- **Monsters in colour**: the five race monsters and their alternates (Maneater / Titan / Monolith / Eclipse / Skyrig) had
  shown grey since 0.19.0 - their colours live in a texture (the full-colour Alpha 1 minions) that the game's files lacked
  (HD) or dropped at import (light). Both sets now carry Skin Designer's 512 px colour map (`*_tex512` folders; one JPEG,
  no normal / metal maps) and the light import keeps it. Geometry unchanged.

## 0.21.1 "Alpha 21" - 2026-09-28 (optimization, part 2: models; server host; iPhone fullscreen)

- **Light models on phones, full ones on desktop** (Daniele: "Phones only"): index.pck now carries the light kit (base
  kit 331k -> 93k triangles, Skin Designer's phone rebuilds of the Machinegoon, monster hubs, monsters and every skin);
  a desktop fetches the full originals once, on demand: hd.pck (base pieces, ~15 MB) and skins_hd.pck (skins, ~39 MB)
  (`Cosmetics.kit_path`, `PerfProfile.hd()`). index.pck ~55 MB -> ~53 MB.
- **Skins at the default vats' quality** (Skin Designer's quality pass): the five vat skin lines, Graduate, Machinegoon,
  laser, forge and monster hub skins rebuilt with a plinth, lit tank caps and neon rings, in both the phone and HD sets.
  Vat lines and laser skins stand 0.34 m higher, forge skins 0.56 m (tank columns and emitters follow).
- **iPhone home-screen app fills the screen in landscape**: no more black band at the bottom (iOS reported the height
  short by the status bar); the HUD stays inside the safe area (`web/viewport-fix.js`, `main._apply_safe_area`).
- **Server** (server session): the room server's match host builds no world or HUD (host CPU about halved, room for 3
  match slots); an adaptive playout buffer on guests (0.12-0.35 s after a stall, shown in the CONNECTION line);
  deploy.sh checks every pack is in the build folder.

## 0.21.0 "Alpha 21" - 2026-09-28 (optimization, part 1: drawing)

- **Draw far less** (Daniele: phone overheating, "lag still a major problem" with low fps in the PAUSE line): the static map
  (platforms, fixed decks, piers, relay ledges, neon trims) is drawn through MultiMesh batches per mesh + material
  (`MapBatch`, scripts/map_batch.gd); pieces keep their nodes, moving / falling / recoloured ones leave or move batches.
  Phone profile, busy maps at 2:00: A-01 592 -> 256 draw calls, C-05 835 -> 310, M-37 972 -> 318, M-39 1,093 -> ~450;
  primitives roughly halved. Desktop looks identical (mean pixel difference < 1/255).
- **Sharper phones**: the 3D no longer renders at 75 % on phones (the renderer upscaled it without filtering: the blocky
  "minecraft" edges); phones draw at full resolution with a 45 fps cap (30 in menus / paused).
- **OPTIONS > PERFORMANCE**: GRAPHICS AUTO / LOW RES / FULL and FPS AUTO / 30 / 60 (`PerfProfile`, user://settings.cfg).
  LOW RES: 30 fps, no shadows or glow, low detail, lite goo, fewer particles.
- **Perf regression check**: tests/perf_check.tscn plays M-39 AI vs AI and checks draw calls / primitives / objects budgets.

## 0.20.13 "Alpha 20" - 2026-09-28 (online co-op playtest fixes)

- **Last Stand announcement no longer covers the screen** (Daniele: "last stand still fills the whole screen"): the 5 s
  two-line banner in the centre is now a short toast; the status line and the per-node danger symbols carry the warning.
- **Notifications top left** (Daniele: "notification in top right are impossible to see move to top left"): the stack sits
  top left, past the SEND panel, larger (19 pt) and brighter.
- **Ally halo** (Daniele: "i sent troops to her node and except the count going up i couldn't see any other indicator"): one
  ring per contributing ally in that ally's own colour, thicker at every tier, and your "+N" share on her badge in your colour.
- **Leaderboard**: a YOU row when you're not in the top 50 (rank, wins, or "win an online round vs a player").
- **UNRANKED** in the lobby and on the results screen when a room runs in a browser (the fallback when the server's match
  slots are full or on another version) - such rounds never count online (`Net.server_hosted()`).
- **Server** (server session): each version's pack is kept on the server, so a deploy no longer breaks rooms mid-session
  (the rematch after a deploy failed before); test rooms give their slot to real players; the host logs one seat summary per report.

## 0.20.12 "Alpha 20" - 2026-09-27 (fairer Last Stand pacing; install guide; rematch fixed; connection readout)

- **Last Stand pacing** (Daniele: "instead of a platform every 5 seconds, we do every 20 i think it makes it more fair" ->
  "Aim for 20 s, fit the time"): the ring drop gap is fixed per map at the Last Stand start, as slow as the 3:00-6:00 window
  allows, 20 s at most, never under 8 s (`Rules.LAST_STAND_DROP_GAP_MIN / _MAX`, `Sim.last_stand_gap`, `Sim._fit_gap`).
  Across the pool: median 20 s, shortest 11.9 s (M-09); every collapse ends by 5:58. Badge countdowns and the status line
  follow it; the AI leaves a warned node only when its own drop is near (`Rules.AI_EVAC_MARGIN`). Lessons can pin it
  (`sim.ls_drop_gap_override`; L7 keeps 5 s). `Rules.LAST_STAND_DROP_GAP` 5 s stays as the lesson constant.
- **INSTALL THE GAME** on MAIN (Daniele: "a guide on how to [add to home screen] so new users can figure it"): phone
  browsers only, hidden in the installed app and on desktop; iPhone (Safari > Share > Add to Home Screen) or Android
  (Chrome menu > Add to Home screen, or INSTALL NOW when Chrome offers it); DON'T SHOW AGAIN.
- **Rematch** (Daniele: "it just looks like it reloads and says 1 player ready"; server session): a random-map rematch in a
  bigger mode now fills the empty seats with the AI instead of sending everyone back to the lobby; the result panel updates in
  place (no replayed rewards) and names who is ready ("YOU'RE READY - waiting for ...", "... wants a rematch - tap REMATCH").
- **CONNECTION line** in PAUSE during online rounds: fps, updates per second, freezes this match and round trip, so stutter
  can be told apart from the phone's frame rate.

## 0.20.11 "Alpha 20" - 2026-09-27 (the phone keyboard opens for the player name)

- Daniele on 0.20.10: "keyboard still doesn't appear for player name" (Android). 0.20.10's field was focused from
  Godot's input handling, outside the tap's user gesture, so Android kept the keyboard down. Now, in the web build, the
  NAME box on ACCOUNT *is* a native HTML <input> laid over it while the page is open: the player's tap lands on the DOM
  element itself and the phone raises its keyboard. RENAME (or Enter) saves it through the same set_name; the field
  follows the box, never steals focus on a rebuild, and goes away when the page does. Desktop keeps the LineEdit.
- A stored session the server refuses (expired / removed) now falls back to a new guest instead of staying offline
  (found while testing; `test_account --live` covers it).
- Checked in the in-app browser with touch emulation at 740 x 360 on a local export: after a tap the focused element is
  the input itself (document.activeElement), typing + RENAME and typing + Enter renamed the guest, the field is removed
  off ACCOUNT. Not tried on a real phone.

## 0.20.10 "Alpha 20" - 2026-09-27 (rename works on phones)

- Daniele: "rename doesn't allow for chat input" / "fix the rename on my mobile, no keyboard opens to input" - Godot's
  LineEdit doesn't raise a phone keyboard in the web build. On the web, ACCOUNT's NAME and RENAME now open a native
  HTML field (the room code's way: a DOM input, prefilled, upper case, 3-16 letters / digits / space / - / _, Save /
  Cancel), defined at runtime by menu.gd so the export's script list is unchanged; the answer goes through the same
  set_name. Desktop keeps the LineEdit. ACCOUNT also re-reads whether Google is on when it opens with Google off.
- Checked in the in-app browser with touch emulation at 740 x 360 on a local web export: the field opens focused and
  prefilled, typing + Save renamed the guest on Supabase. Not tried on a real phone.

## 0.20.9 "Alpha 20" - 2026-09-27 (the tutorial on the decluttered HUD)

- Checked every lesson step against 0.20.6's HUD at phone size. The "+ CAPTURED" / "LOST" floaters are revealed from L1.
- The coach card is sized to the line's measured wrapped height: some of Dr. Vesk's longer lines wrap to three lines on a
  phone and the card was budgeted for two, so the buttons stay clear.
- L7: the rival stays scripted weak through the Very Last Stand (its nodes capped at 5 shown). A random drop order could
  leave its centre node as the last platform, too big to take in the 15 s gap; test_tutorial now wins L7 on 16 of 16 seeds.

## 0.20.8 "Alpha 20" - 2026-09-27 (ACCOUNT without email)

- Daniele: "if they sign in i'd like them not to have to verify email, its a game why would they want to do that for a
  mobile game, also later auth will be on app game and android game so this step is useless". PROFILE > ACCOUNT is now
  the automatic guest account, ADD GOOGLE / SIGN IN WITH GOOGLE (browser build) and RENAME - no email fields, nothing
  to verify. The email functions are removed from `scripts/account.gd`. Sign in with Apple (iOS) and native Google
  (Android) come with the store builds (PROGRESSION-DESIGN §7).

## 0.20.7 "Alpha 20" - 2026-09-27 (Google sign-in buttons turn on)

- Daniele set up the Google provider in Supabase, but on the live 0.20.5 / 0.20.6 web build ADD GOOGLE / SIGN IN WITH
  GOOGLE stayed greyed: the game's read of Supabase's auth settings failed because Godot's HTTPRequest decompressed a
  reply the browser had already decompressed (stream_peer_gzip error; the same trap as the 0.19.2 skins download).
  `Account._call` now turns Godot's gzip off on the web, so every account call (settings, sign-in, cloud save,
  leaderboard, match history) takes the browser's copy. Checked on a local web export in the in-app browser: both
  Google buttons light up and ADD GOOGLE reaches Google's sign-in page (the sign-in itself not completed here). The
  match host's own requests (net.gd) are native, not web, and unchanged. Email links stay off until confirmed.

## 0.20.6 "Alpha 20" - 2026-09-27 (HUD declutter; Dr. Vesk's voice)

- **HUD declutter** (Daniele: "remove the number on top of units line ... too many notifications and many notifications
  cover the map, all notification should be top right ... remove all notices of things like send and capture, better is in
  game text coming out of the conquer place"): no count over moving lines (node badges keep theirs); toasts in one small
  top-right column under the top bar / PAUSE, at most 2 visible, 1.8 s; no toast for accepted orders, captures, relay
  switches, flings or falls - a capture now shows a short rising "+ CAPTURED" (your colour) / "LOST" (red) at the node
  (`Fx.floater`, reveal key "floaters"); kept: skills against you, a monster launched at YOUR node, forge lost, eject,
  handover, refusals, online events; the Last Stand status stays one compact line under the top bar (its repeating toasts dropped).
- **Dr. Vesk is funnier** (Daniele: "make the text more fun dr dex is a bit flat"): 59 tutorial lines rewritten in the
  campaign's dark-comedy style (instruction first, one short joke at most).

## 0.20.5 "Alpha 20" - 2026-09-27 (accounts: guest, email link / Google, cloud save, leaderboard, match history)

Daniele: Supabase "yes, create it"; web / APK sign-in = guest + an email link + Google; a sign-in onto an account that
already has progress keeps the account's; first leaderboards = weekly challenge points + wins this season; MATCH
HISTORY "Yes, in 0.20.5". Built by the progression session (client + backend) and the server session (host side).

- **Accounts, optional.** Every player gets a silent guest account the first time the game is online (offline play is
  unchanged). PROFILE > ACCOUNT: rename (3-16 letters / digits), add an email (Supabase sends a link; once opened the
  account is permanent), add Google (browser build), or sign in on this device with an account made elsewhere - its
  progress replaces this device's. The session renews itself; `user://account.cfg` holds it.
- **Cloud save.** The device's save files (progress, ARMIES picks, tutorial, campaign via Campaign.to_dict) go up when
  one changes; a sign-in onto another account restores that account's copy (then Campaign.from_dict / pay_pending).
- **Server-written results.** In a server room a player's token rides in the lobby register ("auth"); the match host
  verifies it and, at the end of a round with any account seat, sends a signed report (HMAC) to the `match-result`
  function. Guests without a token still play (no report when no seat has an account). The report carries every
  seat's stats (Progression.seat_stats), place and win.
- **LEADERBOARD:** WINS THIS SEASON (the UTC month) - online wins in server rooms with two or more human seats,
  written by the server only (a room of AI can't farm it). The weekly challenge-points board needs server-checked
  challenges and comes next.
- **MATCH HISTORY:** PROFILE > HISTORY - the device's last 50 matches (offline, AI, and online rounds played here) plus
  the account's server rounds from other devices, newest first, one line per round (ONLINE / OFFLINE, date, map,
  mode, time, every seat's emblem + name or AI level, WIN / LOSS / DRAW), MORE loads older online rounds.
- Fixes: daily REROLL / CLAIM buttons stay inside their card on phones; PROFILE's testing note says TEST SWITCH.
- Backend (`supabase/`, project ooze-syndicate, Singapore, free plan): tables with RLS, `set_name`,
  `leaderboard_season_wins`, `my_matches`, `ingest_match`, the `match-result` edge function (HMAC, idempotent,
  `x-ooze-dry-run`). Client: new `scripts/account.gd`; `progression.gd` history + merge; menu.gd ACCOUNT /
  LEADERBOARD / HISTORY; main.gd starts the account once per run (never on the match host, headless or screenshot
  runs). Host: `net.gd` auth in register + verification, `scripts/match_report.gd`, deploy with `--relay`.
- Tests: new `test_account` (offline; `-- --live` signs real guests in, renames, cloud save up / restore - "account
  wins" - RLS, the board, history; its test users deleted after), `test_match_report`; test_progression gains the
  history log. Live end-to-end on the VPS (a signed report from a real server round) passed. Desktop and phone-size
  renders; the email link and Google were not clicked through yet.

## 0.20.4 "Alpha 20" - 2026-09-27 (campaign preview: VEX, the sinking city, on placeholder maps)

Daniele (CAMPAIGN-DESIGN.md §0): the sinking city is the campaign map (districts = chapters, missions = nodes, the last
chapter descends under the city); dark comedy; linear with optional side nodes; one campaign per faction - VEX free,
the others later / paid - and finishing one unlocks that faction's vat; stars 1-3 are achievement only, 3 stars + the
mission's optional objective **in the same run** pays SCRAP **once per mission**; solo. "continue the part of your
work you can do without the maps"; then "Yes, publish as preview". The full campaign lands with the new maps
(Game map builder, Alpha 22-23); until then every mission plays on a **placeholder map** from the current pool.

- **CAMPAIGN on MAIN** (the ARMIES row splits into CAMPAIGN | ARMIES). The campaign page is a 3D diorama of the
  district built from the game's kit: missions are platforms (locked grey, open pulsing, won with your goo ring, the
  vat growing a tier per star, star pips and a SCRAP mark), main missions joined in order by bridges, side missions
  behind a relay. Faction tabs (VEX open, the others "LATER"), the stars total, CONTINUE, prev / next district (and
  swipe), a mission card (story, rival, objective, optional objective, par, best time, stars, the reward line,
  PLAY). Animations: the new bridge extends after a first win, the relay swings its deck to a side mission, a
  finished district drops ring by ring into the void (tap to skip) and stays as a memorial, the Descent tips the
  camera under the city.
- **VEX campaign**, 4 districts - Dockside, The Exchange, Old Town, The Descent - 10 main + 3 side missions
  (`scripts/campaign.gd`), briefed by Dr. Vesk and rival executives (the Foreman, the Auditor, the Guru, Compliance,
  the Maw; names are placeholders). Playable now: 01 Hostile Takeover, 02 Mind the Gap, s1 Overtime, 03 The Foreman,
  05 Nobody Saw Anything, 06 Aggressive Growth, 07 Last Train Out, 08 Compliance, 09 Going Down, 10 Root Cause.
  **IN DEVELOPMENT** (they need systems the game doesn't have yet - the event deck's tides and supply drops, the
  wandering beast): 04, s2, s3; they never block the chain.
- **In a mission** (`scripts/mission_director.gd`, `scripts/mission_overlay.gd`): a briefing card (the match waits
  for START), an objective line under the clock with live progress, a par clock and the optional objective with a
  live tick / cross; objectives: take every rival node, drop N rival units with your relays, hold until a time, take
  a node with your monster, win the collapse with N+ units (the collapse can start early). The rival is the normal
  AI at the mission's level, with extra units at its home where the mission says.
- **Result screen**: the mission's win / lose line, the three stars one by one with their rules (★ win, ★★ within
  par, ★★★ within par keeping every node you started with), the optional objective, the reward (+150 / 200 / 300
  SCRAP counting up, "already taken" after the first), the VEX vat unlock on the finale, the XP strip (a mission is a
  match for XP and challenges - no per-match SCRAP), NEXT MISSION / RETRY / CAMPAIGN. PAUSE / YOU'RE OUT read CAMPAIGN
  during a mission.
- Progress on the device (`user://campaign.cfg`); rewards and the vat through `Progression.grant("campaign:vex:<id>")`
  / `unlock("vat:faction:vex", "campaign:vex")`. Debug / shots: `--mission=<key>`, `--mission-shot=brief|hud|win|lose`,
  `--campaign-all`, `--campaign-district=`, `--campaign-card=`, `--campaign-cfg=`.
- Built conservatively (OPEN-QUESTIONS, Campaign): a hold mission is won at its time exactly; "lost a node" counts
  captures, not Last Stand drops; Mind the Gap counts only your own relay drops and fails on a conquest short of the
  drops; the collapse runs are "win the collapse with N+ units" until an extraction node exists; rewards 150 / 200 /
  200 / 300 await Daniele's yes.
- T-01 / T-02 are tutorial-only too: never on BATTLEFIELD, in rooms or rematches; the default map is A-01 Orbital
  Nexus (Interactive Tutorial; Daniele: "Hide T-01 / T-02 too"; PLAYTEST-NOTES 198).
- Tests: new test_campaign, test_mission, test_campaign_page (a scene: `res://tests/test_campaign_page.tscn`); all
  12 suites pass headless. Desktop and phone-size renders only - nothing on a real phone.

## 0.20.3 "Alpha 20" - 2026-09-27 (Daniele's first online playtest: smooth server rooms, monster launch, full-size Machinegoon)

- **Smooth online movement** (Daniele: "it lags and this time wasn't graphic related but connection"; jerky movement on
  Wi-Fi + mobile data; server session): the server host runs at 40 fps with 20 Hz snapshots on a carried clock (was ~10 Hz
  at uneven 100 / 133 / 167 ms gaps); server-room guests play out through a 120 ms buffer, extrapolate up to 0.5 s and blend
  corrections over 150 ms. Simulated mobile data (80 ms, 120 ms jitter, a 0.6 s stall every 6 s): frozen 10 % -> 1.2 % of
  the time, jumps > 0.5 m 24 / min -> 0. Browser-hosted fallback rooms unchanged. `tests/net_probe.gd` measures it.
- **Monster launch** (Daniele: "i couldn't figure how to send the monster ... when its ready to launch you click on it, the
  guided send ... you click and it goes"): the cause was that tapping your own ready hub opened the inspector instead of
  arming the launch. Now a tap on a ready hub, its monster or the icon arms the guided send (reach lit), a tap on a lit node
  launches; `Hud.is_ready_hub()`, a first-time hint, a bigger icon (48 px); a charging hub still opens the inspector.
  test_net checks it from a guest's synced state.
- **Machinegoon v2** (Daniele: the 0.65 shrink looked "way too small; make it look as big as the other structures but make
  sense"): Skin Designer's rebuild with LOW barrels shown at full scale (about a T2 vat); Spitter and Pepperbox rebuilt the same
  way on Daniele's yes (`Machinegoon_T{n}_{Spitter,Pepperbox}.glb` in skins.pck; the old GooGun_* skins removed); every
  Pepperbox tier spins its barrel cluster.

## 0.20.2 "Alpha 20" - 2026-09-27 (menu fix on phones; tutorial fixes from Daniele's notes)

- **Menu on phones (emergency, Daniele: "this is what my gf see"):** a menu page built in portrait or mid-rotation /
  fullscreen switch kept giant NEW GAME / CHALLENGES buttons after the phone turned (tap heights and text sizes are
  computed when a page is built; `_fit()` only rescaled). Every page now records the sizing it was built with and
  `_fit()` rebuilds it when that moves by more than 10 %. Reproduced by building at 321x657 and rotating to 657x321.
- **Tutorial (Daniele's notes):** "the focus only highlight the target but obscure the towers that needs to send" - every
  send step now lights its sending nodes too (dim 55 % -> 42 %); "order might be short of a few troops ... can somewhat
  break the tutorial" - a short landing tops up your best sender, freezes the target and says "Not enough units - send
  again, use 100 %." (TRY AGAIN only for real losses); "relay map is too fast" - L4 / L5 / L9 drop to 0.25x about 2 s
  before the rival line reaches the relay deck and hold it until you fire (18 s cap), rival lines in L4 / L5 walk at 0.7x.

- **Graduate vat preview:** TRAINING COMPLETE's turntable now shows the vat in your colour (its tanks were black: the preview never
  got the owner materials), whole (framed to the model's bounds - the crown was cropped) and softly lit (the v2 ivory
  blew out white under the warm ambient). `CoachOverlay.GraduatePanel` only.
- Also in main since 0.20.0 (tutorial hotfix 9d02082): the first coach card no longer hops between corners or shifts
  its buttons while the line types in.

## 0.20.1 "Alpha 20" - 2026-09-27 (progression: SCRAP, SYNDICATE CHIPS, levels, challenges, unlocks)

Daniele: the "Leaderboard, progression, and currency" session builds "currency in parallel". His decisions
(01 Rules/PROGRESSION-DESIGN.md §0): offline first; a free currency **SCRAP** and a premium **SYNDICATE CHIPS**;
SCRAP buys cosmetics and skills ("i d lower skill cost is mobile so i d say skill cost to 1250 scraps"), chips buy
looks only and come in small amounts from weekly challenges and levels; Surge + Demolish free ("the 2 used in the
tutorial"); every tutorial lesson pays SCRAP "so that a 3 skill can be unlocked once done tutorial"; 25 wins with a
faction unlock its vat (online, or vs Veteran / Expert AI); easy AI pays XP only; resets at 00:00 UTC; "all open
until lock switch".

- **Rewards after every match.** A finished match pays XP and SCRAP (finish 20, win +20, first win of the UTC day
  +100; XP 100 / 50 / 200); below Veteran AI it pays XP only. The results screen shows the lines, the SCRAP (and any
  chips) counting up, the XP bar filling with a LEVEL UP flash, a challenge-done or faction-vat note. Each level pays
  100 SCRAP, every 5th also 25 chips (level n needs 800 + 100 (n-1) XP). Online rounds pay on the device until
  accounts exist; the dedicated match host never pays.
- **MAIN:** a profile card top right (level, XP bar, SCRAP, CHIPS -> PROFILE) and CHALLENGES with what's ready to claim.
- **PROFILE:** level and XP, both balances and where they come from, per faction played / won and the faction vat's
  progress (x / 25 wins), "saved on this device".
- **CHALLENGES:** 3 daily (reset 00:00 UTC) and 3 weekly (Monday), the same set for everyone each day; progress from
  any finished match (not tutorial lessons), CLAIM counts the SCRAP up on the card, one daily REROLL a day. Pools in
  `Rules.CHALLENGES` (captures, relay fires, relay drops, monster kicks, skills, wins as a faction / on relay maps /
  without losing your home, 3 factions in a week).
- **Unlocks** (`Progression.is_unlocked`, the one place; `ArmyPresets.is_unlocked` delegates): skills 1 250 SCRAP
  (never chips), faction vats 4 000 SCRAP / 400 chips (or 25 wins, or the faction's campaign), vat skin lines
  3 000 / 300, structure looks 1 500 / 150, monster alts 2 000 / 200. ARMIES shows a locked skill's price and opens an
  UNLOCK sheet; COSMETICS rows get UNLOCK. A locked skill in a saved preset plays as Surge / Demolish (the player only;
  AI seats keep their faction's). **Locks are off** (`Rules.UNLOCK_ALL_TESTING`): OPTIONS > TEST SWITCH · LOCKS
  previews the locked game for the session.
- **Tutorial:** lessons 1-9 pay 140 SCRAP each on their first completion (1 260 = a 3rd skill); the LESSON COMPLETE
  card counts it up; TRAINING COMPLETE adds "Enough SCRAP for a 3rd skill - ARMIES". The tour pays nothing. The
  Graduate vat is recorded in Progression once every lesson is done.
- Code: new `scripts/progression.gd` (`user://progress.cfg`; grant / has_granted / unlock / spend / record_match /
  seat_stats / placements - the last two are what the match host will report with, PROGRESSION-DESIGN §7a),
  `scripts/reward_ticker.gd`, `scripts/reward_strip.gd`; the PROGRESSION block at the end of `rules.gd`; hooks in
  main.gd, hud.gd, menu.gd, army_presets.gd, and `# TUTORIAL + PROGRESSION` hunks in tutorial.gd / coach_overlay.gd
  (reviewed by the tutorial session). Campaign missions will count for XP and challenges only (their own reward pays).
  Screenshot helpers `--progress=<file>` and `--locks=on`. Cosmetics' 3D preview skips a piece that isn't loaded.
- Tests: new `tests/test_progression.gd` (wallet, levels, unlocks, match pay, faction vats, challenges, saving,
  seat_stats / placements, the ticker); `test_tutorial` checks the lesson pay. All suites pass (list in the root
  CHANGELOG). Desktop and phone-size renders only; nothing on a real phone.

## 0.20.0 "Alpha 20" - 2026-09-27 (the room server hosts the matches)

Daniele: "we need to think about a real server also so i can have friends playing ... end goal is put on android
and apple store". Stage 1 (0.19.0) put every room through the room server as a relay; **stage 2 moves the match
itself onto the server**, so no player's device runs it.

- **Server-hosted rooms.** CREATE ROOM asks the room server (Vultr, Singapore) for a room it hosts: it starts this
  same build headless (`--dedicated`) as the room's match host, with no seat of its own, and the creator joins as
  the first player. A phone that locks or switches apps now only drops its own seat (RECONNECT takes it back); the
  match goes on for everyone else.
- **The room owner** (the creator, marked HOST in the lobby) picks players, map, Last Stand, abilities and EMPTY
  SEATS, moves players between teams, DEPLOYs and picks the random rematch map; everyone else sees "the host
  decides". If the owner drops, the next player present runs the room.
- **Fallback:** when the server has no free match host (two at a time for now) or runs another game version, the
  room is hosted in the creator's browser as before (keep that tab in front). An empty server room closes after 90 s.
- ONLINE page texts say where the match runs. Protocol **ooze20-net-4** (the owner's lobby changes, "owner" in the
  lobby packet).
- Server: `server/relay.py` starts and stops the match hosts, `server/ooze-relay.service`, `server/deploy.sh` (every
  publish now also uploads the build to the server, BUILD-LOG sec10), `server/README.md`. Test link
  https://45-32-126-20.sslip.io/ always runs the server's build.
- Tests: new `tests/test_dedicated.gd` (16 checks: owner, second player, owner-only changes, DEPLOY, the server's Sim,
  an order answered, the owner dropping) - passes against a local relay and the live server; `test_relay` also covers
  CREATE ROOM's fallback. A real two-window browser match on the live server: owner has DEPLOY, the other player's
  controls greyed, orders answered. The server's match host uses ~250 MB and a few % CPU in a 1v1. Not tested on real
  phones or separate networks yet.

## 0.19.3 "Alpha 19" - 2026-09-27 (the tutorial reworked after Daniele's 0.19.1 playtest)

Daniele: "tutorial feels veeeeery unpolished and messy, also we need to standardize the language used and start it by
naming what's what, also no trace of the handler just flat text". Script: `01 Rules/TUTORIAL-SCRIPT.md` draft 2.

- **One vocabulary** in every line (node, your home, units, line, deck, badge, SEND panel, inspector, relay, fire, drop,
  the structure names); a test rejects the banned words (platform, crew, bridge, batch, boss, cannon) and long lines.
- **L0 THE CITY**: a new opening tour on T-06 that names every element with the whole HUD shown; the first launch opens it
  (SKIP TUTORIAL kept); TRAINING shows n/10; the Graduate vat still needs lessons 1-9.
- **The handler on screen: Dr. Vesk**, the game's own VEX creature beside the coach card (idle bob, talks while the line
  types in, hops on a pass, droops on TRY AGAIN).
- **VEX for the whole tutorial** (rival EMBER), L9 included (Surge + Demolish); your menu faction comes back afterwards.
- **L7**: the clock reads 3:00 / 6:00 when the Last Stand / Very Last Stand start; Very Last Stand gap 15 s; the 7:00 end
  can't cut a lesson short. **L9**: neutrals 10 / 15 / 25 / 40, no regrowth above (a per-node Sim `regen_cap`).
- 0.19.2 wired in: the monster icon launch in L6, the new top bar in the reveal sets, YOU'RE OUT off in lessons (an
  elimination is TRY AGAIN), skills staged ready in lessons, Machinegoon spelling, the Graduate vat v2 on the final screen.
- Review of every step at phone size: L8 pointed at the wrong slot; the card sat on its target; inspectors lingered;
  steps passed before their line showed; the L1 label step; stray relay toasts; lesson 0 read as "no lesson"; L7's clock.
- Tests: test_tutorial extended (vocabulary, L0, L7 on 8 seeds, reveal keys); `tests/tutorial_walk.tscn` shoots every step.

## 0.19.2 "Alpha 19" - 2026-09-27 (Daniele's 0.19.1 playtest)

Daniele's first playtest of the interactive tutorial and 0.19.1's HUD (quotes in PLAYTEST-NOTES,
GAME-BIBLE §17). Spelling fixed everywhere: **Machingoon -> Machinegoon** (Daniele: "its machinegoon
correct and tell other session"); old spellings still accepted for one release (build kind,
`Hud.action_rect`, reveal key, saved picks).

- **Skills**: active + map skills now start a match on full cooldown (`Rules.SKILLS_START_ON_COOLDOWN`),
  ultimates still charge from 0; **Demolish**'s fall delay 3 s -> **1.5 s** ("destroy skill cooldown is
  too long switch to 1.5s"); **Surge** now +75 % speed *and* double door rate (`Sim.door_mult(h)`,
  pour-in included) instead of +50 % speed alone ("surge ... needs to increase the speed of troops
  moving and entering a structure more").
- **Per-seat rival factions** (`Sim.resolve_factions`): SETUP now picks a rival per seat (default
  RANDOM, no duplicates while factions remain) instead of one picker for the whole match ("simply
  remove the option or allow to pick the enemy for each slot" - chosen: per seat).
- **Monster hub**: a pulsing icon appears over a ready hub; tap it to light the **reach area** (every
  node within 3 decks), then tap a node to launch - the reach also lights when the hub is selected;
  LAUNCH in the inspector still works ("monster hub doesn't show area of attack ... i suggest when
  monster ready ... an icon that appears on top of it and now you can select destination"). Look: a
  ready hub's monster stands up and flexes, its pool glows and a ring rises; a charging hub's monster
  stays crouched and dim.
- **Machinegoon look**: scaled to 0.65 (Spitter x1.45, Pepperbox x1.3), muzzle raised to ~1.15 m above
  the deck so its stream arcs onto the line instead of firing up from below it ("too big and when they
  shoot it looks weird as the enemies are under them").
- **Skins fixed on the web**: GitHub Pages serves `skins.pck` gzip-encoded and Godot was un-gzipping it
  a second time (result code 8); `accept_gzip` off fixes it; a failed download now retries next match.
  **ARMIES**: cosmetic picks show a turning 3D preview instead of a flat icon ("skins don't look
  implemented"); BACK on COSMETICS works again; a new **CORE · ALL FACTIONS** row holds **TERRITORY
  NEON / GOO**, moved out of OPTIONS since it's a look choice like any other skin ("goo/neon should be
  in the choice of cosmetic"). **Graduate vat v2** (Skin Designer session): ivory body, brass bands, a
  bigger crown, star-and-laurel crest - replaces the first pass's plain grey-lilac look.
- **HUD**: the top bar is now fixed and centred (clock in the middle, one chip per seat with emblem +
  strength, you first, out seats greyed, teammates grouped, monospace digits - "not fixed it keeps
  moving also i think should be centered ... for multiplayer you'd want to see what each player is
  doing"); a **YOU'RE OUT** panel (SPECTATE / MAIN MENU, online LEAVE ROOM) replaces dropping a beaten
  player straight out of the match ("the enemies destroyed me and i'm still able to see the match ...
  if you lose you can go back to menu or keep spectating"); the skill dock's three slots are now
  bordered and labelled by skill type (Okabe-Ito sky blue / green / orange), no 1/2/3 shortcut badge on
  phones; SETUP's DIFFICULTY row is evenly spaced; the FACTION colour chip shows the faction's emblem
  and a caption while picked ("your color the faction one is not clear what it represent").
- **Maps**: six debug size-test maps **D-11..D-16** (one shape at 94 / 121 / 148 / 175 / 202 m wide,
  121 m tall; 1v1, no Last Stand, no relays) so Daniele can report the largest map that still plays
  well on his phone (taps at pitch 58: 54.5 / 51.3 / 44.7 / 39.5 / 35.4 / 39.1 pt).
- Tutorial: new reveal keys for the rebuilt HUD (`topbar`, `strength`, `monster_icon`, `out_panel`);
  `main.show_out_panel`, `Hud.monster_icon_rect(hub_id)`.
- All suites pass. Verified headless, desktop renders and a local gzip web run only - not on a real
  phone.

## 0.19.1 "Alpha 19" - 2026-09-27 (the interactive tutorial)

ROADMAP item 1, designed with Daniele in `Docs/Game Design/Ooze Syndicate 2.0/01 Rules/TUTORIAL-DESIGN.md` (draft 3)
and `TUTORIAL-SCRIPT.md` (every line), built once 0.19.0's rules were live ("Wait for all of it"). Completes Alpha 19.

- **8 lessons + a first match**, each on the real game with the real HUD: L1 SEND, L2 VATS & MACHINEGOON, L3 THE ENEMY,
  L4 RELAYS (double-tap to fire, preview, the fling at half speed, the waterfall), L5 RELAY KINDS (retract, switch,
  remote), L6 RELAY WORKS (Laser tower, Forge, Monster hub), L7 LAST STAND (+ the Very Last Stand), L8 SKILLS (fixed
  Surge + Demolish + the faction ultimate), L9 FIRST MATCH on T-02 vs the Training AI that **ends with a scripted
  relay kill** (the rival's big push across the relay deck, half speed, "FIRE THE RELAY!").
- **TutorialDirector** (`scripts/tutorial.gd`): lesson table, staging, steps, scripted rival (no SeatAI but L9),
  TRY AGAIN, half speed, progress in `user://tutorial.cfg`; one neutral Syndicate **handler** voice.
- **Coach overlay** (`scripts/coach_overlay.gd`): coach card in the free corner, SVG pointing hand
  (`assets/ui/tutorial/hand.svg`), spotlight, SKIP STEP / RESTART / EXIT, lesson and TRAINING COMPLETE screens.
- **Reveal as you go** (Daniele's gating): HUD parts and actions stay hidden until their lesson (`Hud.reveal`).
- **Menu**: TUTORIAL is live (`TUTORIAL n/9`), the TRAINING page (`scripts/tutorial_page.gd`); **first launch opens
  straight into L1** with SKIP TUTORIAL (never on a map / test / online launch).
- **Reward**: the **Graduate vat** unlocks in ARMIES' cosmetics once all nine are done (`ArmyPresets.is_unlocked`).
- **Eight new lesson maps T-03..T-10**: a derived pack (`References/Ooze Syndicate maps 4.2 - tutorial`,
  `generator/tutorials.py`) baked by `export_maps_4_2_game.py` (new `TUTORIAL_DIR` block and `--out`); camera 58
  degrees (taps 62-74 pt); tutorial-only (`MapPool.TUTORIAL_ONLY` / `battlefield()`: never in BATTLEFIELD, rematch,
  rooms or the AI pools). T-07 is the first map with a remote driving a deck pair (m1 / m2).
- Sim: `start_last_stand_now()`, `start_very_last_stand_now(gap)`, `vls_enabled` (lessons only; no rule changes).
- Tests: new `test_tutorial` (every lesson's steps reachable and detected, negatives, reveal, progress, first launch).

## 0.19.0 "Alpha 19" - 2026-09-27 (Structures 2.1: Machinegoon / Laser / Forge / Monster hub, team rules built, room relay server, cosmetics)

Daniele's open-questions session (quotes in OPEN-QUESTIONS.md, summary in GAME-BIBLE §17) answered and built
in the same pass; the tutorial waits for this to be live first.

- **Vat caps 30/60/120/200 shown** (150/300/600/1000, production unchanged); **homes start T1 with 1 unit**
  (Alpha 11's start); **neutrals at half their tier's cap** (15/30/60/100), regrowing to that. `legacy` preset
  keeps the old numbers (Debug) for comparison.
- **Owned vats stop at T3** (no T3 → T4 upgrade); **special nodes are always T4** from the start; conquest
  never downgrades a T4; a vat or Machinegoon still loses a tier on conquest (min 1).
- **Structures 2.1** (Daniele: "there's something big coming"; models from the "Lane fight fun" session,
  `Models/2.0/structures_2_1/`) replaces the old normal / relay / strategic build rules with **node kinds**:
  common nodes build a **vat T1-T3 or a Machinegoon T1-T3** in its place (swap keeps the tier); relay nodes
  build one of **Laser tower / Forge / Monster hub** (single tier, no upgrades); special nodes only a T4 vat.
  - **Machinegoon**: a goo machine gun, build 15, upgrades 20/30, a continuous stream at the nearest enemy line
    on its decks (2 / 3.5 / 5 kills/s, range 10 m); the node produces nothing while it holds one; back to a
    vat costs 15 and keeps the tier.
  - **Laser tower** replaces the three cannon tiers (Daniele: "give or take half way between current t2 and
    t3"): one tier, cost 40, 2 s burst killing up to 32, 2 s recharge (~8 kills/s, below the 9.6/s door rate -
    the old T3 was unbeatable).
  - **Forge** now protects too: +50 % attack (unchanged) plus (Daniele: "yes forge protects") **20 % less
    damage** on every one of the owner's garrisons (`FORGE_DEFENCE` 1.25); a captured forge node restarts its
    charge ("start again on conquer" - a captured relay node is a fresh start, not a free bonus).
  - **Monster hub**: cost 30, one per player; a monster costs 20 from the hub, **40 s** charge (Daniele
    shortened it from 90 s: "change charge to 40 seconds"), moves at 60 % of unit speed, reaches 3 bridges
    (plaza links don't count), kicks every line on its decks and every line crossing the platforms it passes
    (friend or foe, garrisons and stored troops safe), takes the end node empty or drops a friendly one a
    tier; only a fall kills it.
  - **Minions**: the full-colour Alpha 1 models replace today's, slimmed to today's vertex counts.
  - Fortify's **Anchor halves both** a Laser tower's and a Machinegoon's kills; an Echo Split jam stops either.
- **Team rules built** (GAME-RULES §11, Daniele: "Build §11"): an allied node's garrison is shared and counts
  toward the cap; an attacker fights the whole shared garrison, losses split by ratio; ownership passes to the
  ally with the largest garrison when the owner's troops hit zero (tie: first to arrive) via a `handover`
  event that keeps the node's tier and structure but cancels the old owner's build; only the owner's **EJECT**
  sends stored allied troops out, each to that ally's nearest node; allied **halo tiers** by share of the
  node's cap (< 25 % / 25-75 % / > 75 %).
- **Elimination**: "lines keep you alive" - a seat is out only with no nodes, no lines, no monster and no
  stored troops left; the collapse no longer eliminates a seat outright.
- **7:00 follows the Very Last Stand** (Daniele: "team who owns last vat wins"): the owner of the last standing
  platform wins (team modes: the team); a still-neutral last platform is a **DRAW** with a seeded call-out
  line; the Very Last Stand still runs at 6:00 even with LAST STAND OFF. A remote console that falls in the
  collapse now freezes its decks in their last state instead of snapping to the first.
- **Alpha 11 classics get relay retrofits and T3 centres**: Orbital's hub keeps no relay of its own (a special
  node is never a relay) so its two short polar spokes get mirrored 1-way retracts; Switchback's node 4 gets a
  1-way retract; Aurora's middle pair each get a remote toggling one local diagonal (mirrored) - Aurora also
  gains outward and chaos; Trident's home lobes retract their own inner spine edge, its hub lobe keeps no
  relay and loses chaos. All four strategic centres now play as T4 (special nodes are always T4).
- **AI**: Veteran and Expert now count a defender's forge (attack and the new defence) and faction stats; the
  fixed 6-unit relay garrison is gone - relay nodes are valued and built on like any other; the AI builds
  Machinegoons on raided frontline vats, Laser towers on relays, one Monster hub early, and launches monsters
  by value (Veteran / Expert), never through its own lines. `test_ai_curve` widened to every B/C/S + M duel
  map.
- **Room relay server** (Alpha 20 stage 1, merged from the server session): rooms default to the room server
  (`server/relay.py`, Vultr Singapore) via `RelayBridge` instead of PeerJS (`?relay=peerjs` still works); no
  TURN-style connection limit any more; the host's own Sim still runs the match - stage 2 (a headless host on
  the server) is next. `test_relay` (exit 2 = SKIP when the relay is unreachable).
- **HUD**: inspector actions renamed per node kind (UPGRADE, MACHINEGOON, VAT, LASER, FORGE, MONSTER HUB,
  LAUNCH, EJECT, SWITCH); `hud_overlay.gd` adds a Monster hub reach ring, allied halos, and a **relay-outcome
  preview** (vanishing decks dashed red, appearing decks ghosted, a turn arrow) while SWITCH is hovered/held or
  during any relay warning (Daniele: "impossible right now to know in advance what a lot of the buttons do");
  Last Stand's fall warning moves off the badge onto a **danger triangle** over the platform's rim instead
  (Daniele: "a symbol of danger ... doesn't cover what's going on"); the Last Stand camera zoom loses its 2.5x
  cap (Daniele: "no hard limit ... all eyes on winner"); team badges show total + each ally's share; new toasts
  for monster launch, kick, forge lost (red, bonus fades) and handover.
- **Relays are easier to use** (Daniele: "add some visibility to the buttons / models of the relays"):
  **double-tapping an owned relay now fires its SWITCH** directly (no upgrade there needs the double-tap);
  the SWITCH button carries an accent colour, the relay's kind symbol and a ready ring; relay badges show a
  ready cue; relay towers glow when ready, dim while cooling down, and flash during the warning.
- **Menus**: MAIN MENU remembers the last map played; REMATCH offers **a random other map** that covers at
  least the human seat count; the DRAW results screen shows its call-out line; map filter TYPE relabelled
  FAST / FORTRESS / STANDARD (was the pack group names BRAWL / SIEGE / CORE); **YOUR COLOUR** is now solid
  hexagon chips with no text (`hex_chip.gd`), FACTION a 5-colour wedge, the pick ringed and scaled, the colour
  name as tooltip; **ARMIES > COSMETICS** adds a look per structure family per faction.
- **Views**: new models for Machinegoon T1-3, Laser, Monster hub and monster per faction; 69 cosmetic skins
  (`assets/kit/skins`) across vat, Machinegoon, Laser, Forge and Monster hub families plus an alternate monster
  per faction, all picked in ARMIES > COSMETICS; skins load lazily on a thread and, on web, from a separate
  `skins.pck` downloaded the first time one is needed (confirm once it lands); `monster_view.gd` animates the
  hub charge/launch, the kick and the fall; Machinegoon turrets track and stream goo; a lost forge's surge
  plays in reverse in ash (not rendered yet).
- Tests: test_sim, test_net, test_map_pool, test_maps4, test_ai_curve, test_relay - all pass. Everything
  checked headless and in desktop renders only; nothing on a real phone or across separate networks.

## 0.18.9 "Alpha 18" - 2026-09-26 (Very Last Stand, balance numbers, neutral regen, mobile UI pass)

- **Very Last Stand** (Daniele's stalemate breaker): at 6:00 the surviving platforms fall one at a time - each pick
  a random platform with 1-2 open connections, never leaving an island - spaced evenly so the last drop lands at
  7:00 with one platform left ("the time between falls is due to the number of nodes"). Every map, tutorials
  included. Status line "VERY LAST STAND · a platform falls every N s", toast at 6:00, badge countdowns.
  Alternative A (three new nodes at 6:00) is parked in FUTURE-IDEAS §5.
- **Balance** (Daniele): neutral garrisons 12/16/32/64 shown (was 6/12/24/40), Ember attack 1.10 and Bloom
  production 1.10 (were 1.15), Vex and Solar unchanged. The old numbers stay as Debug > Balance LEGACY.
- **Neutral villages regenerate** at their tier's vat production, up to their starting garrison (Daniele).
- **Mobile UI pass** (Daniele: "consistent, functional, cool, properly sized ... modern"): every menu button and
  chip grows to 44 pt on a phone through one size rule, text to >= 12.5 pt, tall pages scroll, the Debug panel
  scrolls, dock slots ~49 pt, bottom buttons stay on screen.
- `--ff=<seconds>` flag: fast-forward a windowed run to a match time (late-match checks without replaying).
- Tests: all five suites pass (test_maps4 11,109 checks). Desktop and phone emulation only.

## 0.18.8 "Alpha 18" - 2026-09-26 (skills effects, look upgrade with the abyss fog, balance preset)

- **Every skill draws its effect** (`scripts/skill_fx.gd`, from Sim state and fx events, so guests see them): hex
  shield, deck fire with smouldering bodies, sludge, bolted rails and clamps, Demolish's glowing cracks / falling
  pieces / rebuild, Bypass holograms, Relay Hack glitch and jam clamp, Rewire streaks, Echo Split's OFFLINE
  static, Superbloom's +N / 40 counter, Core Meltdown's blast and CAPTURED, Relay Aegis domes; ultimates tint the
  screen edge; ghost lines are translucent for their owner only.
- **Look upgrade** (Daniele: "vats are hard to see ... feel different from the theme ... push the graphic further"):
  vats on an owner-lit plinth ring with glass tanks tinted by owner, neon cap rings that count the tanks (T1 -> T4),
  cannons / forge / relay housings in the same family; **the abyss** (Daniele: "pillars come from the void ... add
  a fog"): height fog below the decks, a hazed backdrop and drifting mist, so pillars, falling bodies, deck
  fragments and collapsing platforms fade out instead of ending mid-air. Vat models carry `Spout_*` markers for
  the unit drops. Phone-fit: 74 maps, min tap 41 pt, no overflow. Frame cost within budget on desktop; not
  measured on a real phone.
- **Balance study** (Daniele: "vat power up cost, production speed etc"): the economy numbers are overridable
  (`Rules.apply_balance`); preset `b187` proposes neutral garrisons 12/16/32/64, Ember attack 1.07, Bloom
  production 1.05, Vex garrison 0.95 - OFF by default (Debug: Balance DEFAULT / B187); the harness is
  `tests/balance_probe.gd`. Findings: PLAYTEST-NOTES 129; decisions: OPEN-QUESTIONS.
- Tests: all five suites pass (BRAWL only). Desktop and phone emulation only.

## 0.18.7 "Alpha 18" - 2026-09-26 (BRAWL only, relay fall rule, skills, lobby teams, maps 4.6, look and AI passes)

Published live as a playable alpha before the pass was complete (Daniele: "push what is safe to push to a playable
alpha now"); the look upgrade with the depth fog, the release docs and the mobile UI pass follow in 0.18.8.

- **BRAWL is the game; SIEGE is deactivated** (Daniele: "brawl is our game ... completely deactivate it"). The mode
  selector is gone from OPTIONS, SETUP, the lobby, the pause menu and Debug; rooms start in BRAWL (they defaulted
  to SIEGE before); `Rules.bridge_combat` cannot be set true. The SIEGE code stays dormant and untested; the
  tests run BRAWL only (test_map_pool and test_ai_curve take half the time).
- **Relay fall rule** (Daniele: "no bridge = bridge down ... units on the bridge have 1 sec to clear the bridge then
  bye bye, this applies to all types including the retract"): during the 1 s warning every deck is still walkable;
  the moment its motion starts, everything on a deck that goes away falls - retract no longer carries anyone in,
  rotation still flings. The rest of the order pours off the lip (waterfall). A line straddling a gone deck splits:
  the part past it walks on as its own line. Toast "N units fell with the retracting / switched / switched-off deck".
- **Last Stand drops rotate round the players' corners** (Daniele: "start randomly from one of the starting corners
  then move to the opposite, then another ... until all nodes that are supposed to fall are gone"): the first corner
  is seeded; then the opposite one, then the others, then back; the cycle carries across rings; never an island.
- **Lobby: teams and colours** (Daniele saw both players as blue; "no way to change a player team"): every player
  picks a room colour shown identically on every screen (team modes: one family per team, cool vs warm); JOIN TEAM
  per team, the host can MOVE players; AI fills free seats. Protocol tag `ooze20-net-2`.
- **Skills 2.0 shipped** (SKILLS-2.0-DRAFT approved): 5 active + 5 map skills shared by every faction, one ultimate
  per faction (Rewire, Echo Split, Superbloom, Core Meltdown, Relay Aegis), the §5.2 rebalance; Superbloom = 1.5x for
  12 s, capped at +40 (Daniele's pick); Demolish waterfalls in BRAWL; everything unlocked; ABILITIES ON/OFF in
  SETUP and the lobby. **ARMIES** menu item: a saved preset per faction (active + map skill; the ultimate is fixed);
  the faction page shows it. In-match **dock** (ACTIVE / MAP / ULTIMATE): tap a slot, valid targets light up, tap
  one; keys 1/2/3; cooldown sweeps, ultimate charge ring; enemy-cast toasts. Every skill has its in-world effect
  (hex shield, deck fire, sludge, clamps, Demolish crack / fall / rebuild, Aegis dome, Meltdown blast, ghost lines
  only their owner sees translucent). The AI casts every skill; online casts are host-validated; ghost lines stay
  private to their caster's client.
- **Forge online surge** (Daniele: "when a forge is created all units and structures of that player should get a
  2 sec animation"): a wave from the forge hits every owned structure and unit by distance; toast
  "FORGE ONLINE: +50% attack"; the inspector shows the bonus.
- **Cannons kill where the laser hits** (Daniele: "towers kill enemies blobs from the bottom instead of from the
  top"): the front of an incoming line dies under the beam; the burst keeps its full kill, so the beam can reach up
  to ~12 m past its range (Daniele: "fine for it to extend its line of sight").
- **Waterfall pour is seamless** (Daniele: "the animation should be seamless and exaggerated ... +20%"): bodies walk
  off the lip at marching pace and arc into the void; at most 1.2x the real losses are drawn.
- **Units drop out of the vats** (Daniele: "goo monsters being dropped from the vats"): each unit spills over a tank
  rim as a blob, splats, forms into its creature and runs to the door, in time with the real stream.
- **TERRITORY: NEON / GOO** option (Daniele: "goo instead of neons ... add it as a toggle"): GOO covers owned
  platforms and deck halves with goo in the player colour (meniscus, drips, bubbles), units in their race colour
  with a player-colour rim; spreads on capture, recedes on loss, falls with the platform. NEON is unchanged.
- **AI uses relays** (Daniele: "the AI tends to avoid relay bridges and almost never builds on relays"): routes judge
  whether a rival relay can cut a deck in time, the AI never fires onto its own pending orders, re-opens its own
  shortcuts, values relay nodes (keeps 6 units on them) and builds cannons / forges on relay slots. Relay-shortcut
  use 42 -> 69 % (Standard), hazardous crossings 3 % -> 0.1 %. BRAWL curve vs Standard: 0 / 5 / 50 / 100 / 100 %.
- **Maps 4.6 relay** (References/Ooze Syndicate maps 4.6 relay): M-51..M-60, relay-packed fields (5-6 relays), 74 maps.
  All bake clean; phone taps 44-54 pt. **Pillars** under relay and strategic (all-structure) nodes (Daniele).
- **Map thumbnails uncropped** (Daniele: "thumbnails often overflow"), in the grid, the preview and setup.
- **Taps open the ring only on your own nodes** (Daniele: "an empty radial menu appears" on enemy vats).
- **Debug tools hidden** behind OPTIONS > DEBUG TOOLS (Daniele: "we are past debug tools").
- **Balance study** (Daniele: "vat power up cost, production speed etc we need to balance better"): the economy
  numbers are now overridable; preset `b187` (OFF by default, Debug toggle) proposes neutral garrisons 12/16/32/64,
  Ember attack 1.07, Bloom production 1.05, Vex garrison 0.95. Findings and the proposal: PLAYTEST-NOTES 129 and
  `tests/balance_probe.gd`. Waiting for Daniele's decision.
- Tests: test_sim, test_net, test_maps4 (11,038 checks), test_map_pool, test_ai_curve - all pass, BRAWL only.
  Everything was checked on desktop and in phone emulation; the online lobby in two browsers on one PC; nothing on
  a real phone or across networks.

## 0.18.6 "Alpha 18" - 2026-09-26 (waterfall, Last Stand at 3:00, neon connectors, fixed badges, fight / tier-down / laser, maps 4.4 classic, map filters)

- **Waterfall** (Daniele: "if someone retract a bridge and your troops had order to go on said bridge they should
  go even if the bridge is no longer there hence....waterfall"): an order across a deck that a relay takes away
  (retract, switch, remote, rotation) or that is already gone is still obeyed - the vat keeps sending and every
  unit behind the missing deck marches off its lip into the void (fall losses). Retract riders are still carried
  into the relay node. Before, the order was cut and what was left re-routed.
- **Last Stand starts at 3:00** (was 2:00) and the **relay warning is 1 s** (was 3 s) (Daniele: "last stand reset
  to be starting at 3 m, bridge alert cooldown just 1 sec"). Every map's collapse still ends by 4:25.
- **Remote fixed on Neon Delta** (Daniele: "the relay remote does nothing"): a remote or switch whose decks all
  share one state now toggles them off and back on.
- **Dark connectors fixed, neon on connectors and platform edges** (Daniele: "a few dark socket connectors, also
  sockets miss the neon stripe on top like normal bridge ... same neon stripe at the edge of nodes"): mirrored
  angled piers are real mirrored meshes (a negative-scale instance lit its top faces from below); every pier
  carries the deck's two neon strips, and every platform a neon rim in the owner's colour that opens where the
  strips arrive and falls with the platform.
- **Badges: one fixed size, translucent, content always inside** (Daniele: "a bit transparent ... the word final
  isn't necessary ... fixed size ... never get out of the box"): 44 x 33 (51 x 38 on phones), see-through fill,
  text shrinks to fit and clips; sub line at most two tags (T2 / CN3 / FRG / relay state, then one timer: fall
  countdown, relay warning, build or cooldown seconds, or the drop ring). FINAL is gone.
- **Fight for a tower** (new): a contest ring round the platform (the attacker's arc from the side they came,
  sized by strength), a hot glow where they clash, sparks, splats and flashes by the kill rate; BRAWL and SIEGE.
- **Capture that lowers the tier** (new): the old model sinks and fades with a debris burst, the new tier rises,
  and a "T3 -> T2" label with a falling chevron in the new owner's colour.
- **Cannon laser** (Daniele: "laser needs to be made looking good"): a glowing ribbon beam with a white core,
  owner-colour glow, pulses and tapered ends, muzzle flash, impact flare, sparks and scorch; muzzles at the real
  dome heights.
- **Camera lower as the map shrinks** (Daniele: "a bit too vertical when less nodes are present"): the Last Stand
  zoom also lowers the pitch, down to 14 degrees below the map's (never under 44) as platforms fall.
- **Maps 4.4 classic** (References/Ooze Syndicate maps 4.4 classic): M-21..M-40, 20 more Mushroom Wars style
  maps (five relay-heavy), added to the M group - 64 maps. All bake clean; camera 58 degrees; phone taps 44-54 pt.
- **Map filters** (Daniele: "add in game filters for maps like 1v1 2v2 ffa etc"): 02 BATTLEFIELD has a players
  row (ALL, 1V1, 2V2, FFA 3, FFA 4 - the modes the pool has) and a TYPE button (ALL, BRAWL, SIEGE, CORE,
  ALPHA 11, TRAINING), with an "N OF 64 MAPS" count; a players filter also sets up that mode.
- Tests: test_sim, test_net, test_maps4 (8,854 checks), test_map_pool, test_ai_curve - all pass; phone-fit probe
  on all 64 maps: nothing off screen, under the HUD or colliding. Checked on desktop and in phone emulation
  only; not on a real phone.

## 0.18.5 "Alpha 18" - 2026-09-26 (maps 4.3 classic: 20 Mushroom Wars style maps added)

- **Maps 4.3 classic added** (References/Ooze Syndicate maps 4.3 classic): M-01..M-20, open fields of scattered
  platforms with every neighbour linked, homes at the screen edges and one or two relays each - the original
  Mushroom Wars feel - at the kit's sizes (decks 4 / 8 / 12 m). 8 x 1v1, 3 x 2v2, 5 x FFA 4 (three also 2v2),
  4 x FFA 3; brawl, siege and core groups. Listed after the Alpha 11 classics as the "M" group; maps 4.2 and
  the classics stay.
- Baked by `Models/2.0/export_maps_4_2_game.py`, which now also reads the 4.3 classic folder: all 44 maps
  clean (no clashes, every deck within 1.5 m of its tier's length). Camera 58 degrees; phone tap targets
  45-54 pt, nothing overflows.
- Tests: test_sim, test_net, test_maps4 (5,846 checks), test_map_pool, test_ai_curve - all pass. Curve vs
  Standard over the larger pool: Training 0 %, Casual 20 %, Standard 50 %, Veteran 85 %, Expert 95 %;
  FFA 4 seat A draws 29 % of attacks (even 33 %). Not tried on a real phone.

## 0.18.4 "Alpha 18" - 2026-09-26 (rotating decks fling, ring by ring falls, camera closes in, emblems)

- **A rotating deck shakes its lines into the void** (Daniele: "when a rotating bridge turns all units that
  are on it are shaken down into the void as if the fall due to centrifugal power"). Every line on a
  turning deck - any owner, the relay owner's own included - is flung outward and sideways off the deck
  and tumbles down (SIEGE goo, BRAWL Alpha 11 creature bodies); counted as fall losses; toast "N units
  flung off the turning deck". Retract, switch and remote relays are unchanged. The AI fires a rotation
  when it kills more enemy than it costs, never with its own or allied lines on the deck. BRAWL plain
  falls now drop creature bodies too, instead of goo.
- **A Last Stand ring falls platform by platform** (Daniele: "don't make all outward rings fall at the same
  time but one after the other, 5 s distance from each, following the rule we set for falling bridges").
  After the ring's 10 s warning its platforms drop one every 5 s, in an order that never leaves another
  platform cut off (relays last, the far side first); each badge counts down to its own drop; the next
  ring waits for the last drop. test_maps4 checks the map stays connected after every single drop.
- **The camera closes in as the Last Stand eats the map** (Daniele: "if the borders are gone have the camera
  zoom in to make it more epic"): 1 s after a platform falls the view eases (1.5 s) onto what is left,
  never wider than the start and at most 2.5x closer; guests zoom too.
- **Owner emblems instead of seat letters** (Daniele: "don't use A B and C but use emblems in the color of the
  owner"): badges that hide a count show the owner's faction emblem in the owner's colour; the inspector
  header, and toasts that name a player, show the emblem and faction name in that colour.
- **BRAWL 20 % slower again** (Daniele: "deck speed on brawl should be a bit slower ... reduce by 20% brawl
  unit movement speed"): 5.7 m/s on decks and platforms (Alpha 11's speed less 20 % twice); spacing
  follows.
- **BRAWL door entry is orderly** (Daniele: "units entering the building ... as if violently shaking toward
  the door"): every body keeps its place, lane and step for the whole trip, walks on at the marching pace
  into the door and turns smoothly round corners (measured: 0 frame-to-frame jumps, was 316; 0 heading
  snaps, was 100).
- Tests: test_sim, test_net, test_maps4 (2,796 checks), test_map_pool, test_ai_curve - all pass (curve on
  maps 4.2 + the classics: 8 / 33 / 50 / 92 / 83 %). Not tried on a real phone or in a live online room.

## 0.18.3 "Alpha 18" - 2026-09-26 (the four main Alpha 11 maps, at the kit's sizes)

**Alpha 11's four main arenas are back** (Daniele: "pick up the main 4 map of the alpha 11, aurora trident
and the other 2"): A-01 Orbital Nexus, A-02 Switchback Foundry, A-03 Aurora Concourse, A-04 Trident
Exchange - Alpha 11's own layouts (same nodes, same bridges, same arrangement; maps 4.2 only reuses the
names), listed right after the tutorials as the "Alpha 11" group.
- Redrawn at the kit's sizes in the maps 4.2 format (`References/Ooze Syndicate maps 4.2 - Alpha 11
  classics`, a derived pack: `generator/classics.py`, positions fitted by `generator/embed.py`): every bridge
  an honest S / M / L deck, symmetric where Alpha 11 was (Orbital and Aurora four ways, Trident left/right),
  no relays or plazas (Alpha 11 had none). Footprints 54 x 38, 56 x 31, 54 x 27 and 84 x 51 m.
- Modes (seats fair by travel time): Orbital Nexus 1v1 (left vs right, Alpha 11's own duel seats) / 2v2 /
  FFA 4 (the diagonals); Switchback Foundry 1v1 (not symmetric, as in Alpha 11: tiers give both seats the same
  distance to every node); Aurora Concourse 1v1 (opposite corners) / 2v2 / FFA 4; Trident Exchange 1v1 (outer
  corners) / 2v2 (left island vs right island). Combat: SIEGE and BRAWL.
- 4.2 rules where Alpha 11 had none: neutral tiers by distance (almost all T1, as in Alpha 11), a strategic
  centre on each map (Orbital's hub was Alpha 11's central objective), Last Stand rings with safe orders
  only (Aurora: inward only - its rows meet only through the middle pair).
- Baked by `Models/2.0/export_maps_4_2_game.py`, which now also reads the classics folder (`-- --only=A-`
  bakes just these): all four clean - no clashes, no decks over platforms, decks 4.0-4.6 / 8.0 /
  11.6-12.1 m, piers within 27 degrees; Orbital's hub keeps its eight bridges. Menu thumbnails in the 4.2
  schematic style. Camera 58 degrees (phone taps 56-88 pt, nothing overflows, no badge collides).
- Tests: test_sim, test_net, test_maps4 (2,761 checks, 24 maps), test_map_pool (24 maps; the classics in
  SIEGE and BRAWL), test_ai_curve (8 / 33 / 50 / 92 / 75 % - its maps are unchanged) - all pass; every
  classic mode (1v1, 2v2, FFA 4) also played AI vs AI to the end in both combat modes. Not tried on a
  real phone.

## 0.18.2 "Alpha 18" - 2026-09-26 (maps 4.2: 20 compact maps at the kit's sizes)

**Maps 4.2 replace maps 4.1** (References/Ooze Syndicate maps 4.2): 20 compact maps drawn in metres at
the kit's sizes, sized like the Alpha 11 arenas (Orbital Nexus, Aurora Concourse, Switchback Foundry,
Trident Exchange), **no plazas** - a pocket is home + two neutrals, each one short deck away.
- Baked at 1 m per unit (`Models/2.0/build_maps_4_2_review.py`, `export_maps_4_2_game.py`): all 20 clean -
  no clashes, no decks over platforms, every deck within 1.5 m of its tier's honest 4 / 8 / 12 m.
- Maps: T-01, T-02; brawl B-01..B-05; siege S-01..S-05; core C-01..C-05; debug D-01..D-03. Modes 1v1,
  FFA 3 (B-03, S-03, C-03), FFA 4 (B-04, S-04, C-04) and 2v2 (B-04, S-04, B-05, S-05, C-05). No 5- or
  6-seat maps (they do not fit 160 x 80 at real size), so FFA 5, 3v3 and 2v2v2 have no maps for now.
- Camera 58 degrees on every map: every node's tap target 45-66 pt on an 844 pt phone, nothing overflows,
  no badge collides (phone-fit probe).
- Tests: test_sim, test_net, test_maps4 (2,378 checks), test_map_pool, test_ai_curve - all pass. Curve vs
  Standard on these 6 duel maps: Training 8 %, Casual 33 %, Standard 50 %, Veteran 92 %, Expert 75 %
  (Expert below Veteran on this small set - watch in play); FFA 4 seat A draws 25 % of attacks (even 33 %).
  Not tried on a real phone.

## 0.18.1 "Alpha 18" - 2026-09-25 (maps 4.1 at the kit's sizes, partial pack)

**Maps 4.1 replace maps 4.0** (Daniele, after the phone check: "the bridge should be like 1/3 of now";
decks on 4.0 were 3.6x the kit's honest length). The new pack (References/Ooze Syndicate maps 4.1
(partial)) is drawn in metres at the kit's own sizes: platform radius 6, pier 1.6, deck module 4, honest
centre distances 19.2 / 23.2 / 27.2, at least 15 m between node centres.
- Baked at **1 m per map unit** - nothing stretched (`Models/2.0/build_maps_4_1_review.py`,
  `export_maps_4_1_game.py`; plaza templates read off the maps). Decks now measure 4.1 / 8.3 / 12.4 m
  (S / M / L median; honest 4 / 8 / 12; 4.0 had 6.9 / 28.8 / 44.2). Maps span ~130 x 55 m.
- **18 maps so far**: T-01..T-05, B-01..B-05, B-07, X-01, X-03, X-04 and debug D-01, D-02, D-05, D-07 (the
  pack's generator failed B-06 and B-08; the core and siege groups are still to come). Only X-01 offers
  FFA 4 / 2v2 for now; every other map is 1v1.
- All 18 bake clean (no clashes, no decks over platforms, no docks needed). `test_maps4` now also checks
  that every ground deck keeps its tier's honest length (fails past 2.5 m; D-07 and T-05 each have one
  short deck off by 2.8 / 1.6 m - reported).
- **Camera**: each map from 58 degrees (most) to 66: every node's tap target is now 44-67 pt on an 844 pt
  phone (Apple's 44 pt guideline met on every map; 4.0 reached 33), nothing overflows, no badge collides.
- `tests/test_net.gd` no longer depends on the shipped pack (it points the pool at the legacy roster,
  which offers every mode).
- Tests: test_sim, test_net, test_maps4 (2,477 checks), test_map_pool, test_ai_curve (Training 0 %,
  Casual 25 %, Standard 50 %, Veteran 50 %, Expert 92 % vs Standard; FFA 4 seat A 19 % of attacks) - all
  pass. Not tried on a real phone yet.

## 0.18.0 "Alpha 18" - 2026-09-25 (maps 4.0 for phones, per-map camera, optimization pass)

**Maps 4.0 replace maps 3.0** (Daniele: "the maps are waaaay too big for mobile"; References/Ooze
Syndicate maps 4.0: 100 maps + 9 debug maps on a 160 x 80 landscape frame, average 19.9 nodes).
- Baked through the same pipeline: `Models/2.0/build_maps_4_0_review.py` (the approved 3.0 builder with
  only the pack path, the 160 x 80 frame, the gen4 plaza templates and K changed) and
  `Models/2.0/export_maps_4_0_game.py` -> `maps4/*.json` + `assets/maps4/<code>.glb`.
- **1.7 m per map unit** (3.0: 3 m): the smallest scale the planner leaves clean on 106 of 109 maps
  (sweep 1.4-3.0). A platform now spans 5.2 % of the screen width on the median map (Alpha 17: 2.9 %),
  4.8-11 % across the pool, before the steeper camera adds to the depth axis.
- **Docks**: a node set right in front of a home plaza left no room for two piers (the 3.0 planner bent
  the piers back and lines zigzagged out into space and back). The hop is now a straight connector from
  the plaza rim to the node's rim, or plain contact where the platform reaches the plaza - no stray pier
  stubs (424 hops).
- Withheld from the pool: **B-30** (24 deck clashes at every scale) and **D-08** (41 nodes, not
  phone-fit: 27 pt tap targets at best). Piers steeper than the kit's 80 degrees on 7 ring maps are
  clamped (reported by the test, invisible in renders).
- **On phones** the 3v3 / 2v2v2 maps are not offered (the pack's "tablet recommended"; 31 nodes on a
  round board use a third of a phone's width). Tablets and desktop keep them.
- `tests/test_maps4.gd` (renamed from test_maps3) checks docks, steep piers, the withheld maps and two
  map invariants (node ids, one edge per pair).

**Camera: more from the top, per map** (Daniele: "a bit more from the top so there's more bird's-eye
view ... different maps might want different camera angle ... make sure all nodes and their functions
are clickable on mobile and that nothing overflows").
- `scripts/map_camera.gd` gives every map its own pitch (50-74 degrees, most 62-70; was 42 for all):
  the lowest angle at which its smallest tap target reaches 33 pt on an 844 x 390 pt phone with no badge
  colliding or overflowing. Measured by the new phone-fit probe `tests/phone_fit.tscn` (run it again
  after a map pack changes; `--pitch=N` overrides the table for tests).
- Badges now treat the top bar, bottom strip, send panel and right-hand buttons as off-limits and slide
  clear of them: 0 overflowing badges on 107 maps (was 1-4 on most maps).
- The inspector's X is no longer hidden under its info panel (it sits at the ring's top right).
- Relay symbols (↻ ⇤ ⇄ ⌁) drew as empty boxes in the browser: the HUD font now falls back to DejaVu
  Sans Mono (bundled with its licence).

**Optimization pass** (read-only audit of every script: 112 findings, 110 confirmed by a second
reviewer, 95 judged safe; all safe ones applied, each reviewed again against its diff).
- Frame cost at the same view (desktop): C-05 SIEGE 1,875 -> 1,125 draw calls and 1.31 M -> 0.78 M
  primitives; D-09 3v3 3,525 -> 1,147 draw calls (815 at its own pitch). Godot's process-time monitor
  swings 6-18 ms between identical runs here, so no CPU figure is claimed. SIEGE river rings are one
  MultiMesh per platform and skip quiet platforms; BRAWL trims, relay arcs, goo corridors, vat liquids
  and badges no longer rebuild every frame; surface-detail textures are shared.
- Dead code removed: the shield mechanic (never read since Alpha 14: sim keys, badge bar, dome effect,
  constants), unused Rules constants, legacy menu tables (STARTER_MAPS, PROVES), unused API and signals.
  Stale comments and headers rewritten.
- Bugs fixed: 2v2v2 gave two teams the same colour family (now three families); in team modes the 7:00
  forced end goes to the **stronger team** (was the strongest single seat); a relay collapsing mid-motion
  froze its riders; Last Stand collapse goo was always seat A's colour; recall on a plaza socket could
  crash a collapse and a guest's path rebuild; drag released over the HUD stuck; a quick drag counted as
  the first tap of a double-tap upgrade; the Last Stand countdown ran negative with Last Stand off;
  'Relay fired' showed as a warning; CANNON / FORGE looked available during the swap cooldown; on six
  maps a retract relay with two gates lit only one gate's symbol; BRAWL could silently drop bodies past
  1,024 per seat.
- AI: no longer cancels its own sends within one think, stops investing in nodes the Last Stand is
  about to drop, keeps trying other recalls when one is refused, never builds on a relay slot under
  attack. Curve vs Standard: Training 0 %, Casual 25 %, Standard 50 %, Veteran 60 %, Expert 90 %.
- Online: a signalling blip no longer closes the host's room; a publish no longer reloads a tab in the
  middle of a match or room (the new build waits for the menu); chat marks your messages by player,
  not seat letter; a refused join says why; guests get a fresh lobby after a rematch with a missing
  player; the host stops re-sending the end state 10 times a second and builds no snapshots with no
  guest connected; the export no longer packs build/web.
- Tests: test_sim, test_net, test_maps4 (17,441 checks), test_map_pool (every pooled map played to the
  end by the AI), test_ai_curve - all pass. The online and auto-update changes are covered by test_net
  and review only: not tried in a live two-player room, on a phone or across networks.

## 0.17.1 - 2026-09-25

- **Units keep one constant speed everywhere** (Daniele: "units accelerate on long bridges - speed is
  always constant"). 0.17.0 sped lines up on decks drawn longer than their tier so every deck kept its
  tier's time; that factor is gone. A longer bridge now simply takes longer to cross.

## 0.17.0 "Alpha 17" - 2026-09-25 (maps 3.0, ring Last Stand, five-level AI)

**Maps 3.0 replace the 2.0 roster** (References/Ooze Syndicate maps 3.0, 100 maps: tutorial, core,
brawl, siege, crazy) plus the **nine debug maps** D-01..D-09 (References/Ooze Syndicate debug maps),
listed last in the map list for testing.
- The approved Blender layout (Models/2.0/build_maps_3_0_review.py) is baked, not re-planned:
  `Models/2.0/export_maps_3_0_game.py` runs the builder's own planner headless in Blender and writes
  `maps3/<map>.json` (the pack's map + node / plaza positions, each bridge's rim exits, pier leans and
  lengths, deck heights 0 / +4 / -4 / +8 and ramps, relay mounts, verification) and
  `assets/maps3/<code>.glb` (the map's plazas and exact-cut plaza piers). 3 m per map unit.
- The game places the kit from that: platforms, angled piers (Pier_Angled_00..80, mirrored for
  negative leans, _Switch where a switch fires), ground decks tiled from near-true 4 m modules, high
  overpasses and underpasses with their ramps, relay towers on the clearest rim ledge or on the socket
  (12 relays; their structure slot then stands in front of the tower), retract gates, remote conduits.
- **Plazas**: every socket of a plaza reaches every other across the plate (free movement, travel by
  distance); a plaza's plate falls with its last socket.
- **Lines only meet on the same height** (decks at 0 / +4 / -4 / +8; paths climb the ramps).
- (0.17.1: the deck-time factor this release shipped was removed - one constant speed everywhere.)
- Nodes use the pack's neutral tiers and structures (T1 pocket nodes, T2-T4 farther out, strategic T4
  nodes and centres that may start with a cannon or forge); new modes 3v3 and 2v2v2 (offline and in
  online rooms, up to six players).
- Test `tests/test_maps3.gd` (11,599 checks) re-checks the baked layout in game coordinates: deck
  edges at least 0.3 m apart wherever two decks share a height, no deck over a foreign platform or
  plaza unless raised, no bridge too short, piers within 80 degrees, the builder's verification clean,
  every plaza plate and pier present; seats per mode and team; the Last Stand rules; the heights.
  D-04 keeps one deck clash the approved planner leaves (a raised L deck over a retracting half-deck
  with no room for its ramps); the test reports it and requires the game to see exactly that one.

**Last Stand - ring logic** (Daniele): no designated first and last node any more. Each wave drops a
whole ring, in the order of the revealed method (inward / outward from the map, chaos = one of the
map's connected orders); the order's last ring never falls and conquest decides there. A relay only
falls once every ring it connects to has fallen. The collapse NEVER leaves a platform unconnected:
anything a wave would cut off from the surviving map (over fixed decks and plaza links only) falls
with that wave. Badges show the wave (R1, R2...), the inspector "falls in wave N" / "THE LAST RING",
the status line "RING N FALLS IN 10 s (k nodes)". Tutorials T-01..T-04 have no Last Stand (the pack
gives them no method).

**AI - Alpha 11's five levels** (Training, Casual, Standard, Veteran, Expert) with its decision loop:
defend threatened nodes first, invest once per level interval, one offensive per attack gap planned
from up to 1 / 1 / 2 / 2 / 3 nodes against a garrison it estimates (error 40 % .. 12 %, refreshed
10 s .. 3 s, growth forecast 0 .. 75 %), a grace before it attacks players (75 s .. 12 s), and a pick
among its best 4 .. 2 plans. **No ganging up on the human**: Alpha 11's rival adjustment (its own
border first, answer whoever attacks it, contain the strongest, avoid a node someone else is already
attacking). **Relays used properly**: never fired onto its own lines; Standard reacts to enemies on
a deck it can drop or pull in (a retract only if its garrison can take them); Veteran and Expert fire
ahead, for the lines that will be on the deck when it moves; Expert also opens a shorter route to its
target. Measured (`tests/test_ai_curve.gd`, each level vs a fixed Standard on 10 maps x 2 seats):
Training 10 %, Casual 15 %, Standard 50 %, Veteran 90 %, Expert 95 %; in FFA 4 seat A draws 30 % of
the attacks on players (even share 33 %).

**BRAWL**: units 20 % slower (7.1 m/s; still the same speed on decks and platforms, exit and entrance
at Alpha 11's rate, so columns are a little denser). Bodies now shrink and dip into the door over
their last 1.6 m, and grow out of it when they leave, instead of clipping in.

## 0.16.4 - 2026-09-25 (visual pass, while the new maps are modelled)

Daniele: "a background (what we had in Alpha 1 is a good start), better notifications in the same
style as the rest of the UI, better lighting, better textures; the vats were supposed to fill their
liquids based on how many units are inside, and the liquids in Alpha 11 contained small creatures
with a small animation."
- **Sky**: the cloud city with its planet (`assets/art/city-background.png`, Alpha 1's palette without
  its baked-in arena) behind every match, drifting slowly, darker at the edges and behind the board so
  the map still reads first (`shaders/backdrop.gdshader`, `scripts/scenery.gd`).
- **Lighting**: violet ambient from that sky, a warm key light, a cool violet fill and a back rim
  light that lifts the platform edges off the background.
- **Vat liquid is the unit gauge**: every tank's liquid fills to garrison / cap, easing up and down;
  a wobbling, glowing surface, sparse rising bubbles, and it churns while the node builds or is under
  attack. Translucent, in the owner's colour (grey when neutral) (`shaders/vat_liquid.gdshader`).
- **Residents**: small creatures of the owner's faction float in each tank (Alpha 11's tank
  residents) - one or two per tank as it fills (one on phones / low detail), bobbing, circling and
  breathing under the surface; they change on capture.
- **Surface detail**: the kit's flat colours get world-space detail - soft cell seams and wear on
  plates, a brushed grain on dark metal and steel (phones skip the normal maps).
- **Notifications** in the UI's own frame: a panel with a colour bar (info cyan, good news in your
  colour, builds gold, warnings red), up to three stacked under the top bar, popping in and fading
  out; a repeated line refreshes instead of stacking. The Last Stand banner is framed the same way.

Tested: rules / net / map-pool suites pass; desktop renders (Strait, Two Piers close-ups, Brawl) and
the web build in the browser. Not measured: frame rate on a real phone with the transparent liquids.

## 0.16.3 - 2026-09-25

- The self-update also catches a new build that finished installing before the page started listening
  (checked every 2 s for 30 s after load). Verified in the browser: an old copy swapped itself for the
  new one and reloaded.

## 0.16.2 - 2026-09-25

- **Brawl enters and exits like Alpha 11** (Daniele: "the same exact feeling, also entering and
  exiting"). Alpha 11's route: out of the vat's front (the side facing the camera), round the platform
  on its route ring to the bridge, and at the target round the ring back to the front and in; waypoints
  are rounded on the same ring. Alpha 11's column: one body every 0.93 m (its 12 px), lane = body
  index % 3, single file near both ends of the route and spreading to three across over 6.6 m (its
  85 px), every body facing its own way; arriving bodies keep walking in at their spacing. Every body
  is drawn (up to 200 per send, was 60).
- **Badges much smaller and always in the void beside their node** (Daniele: "UI way too big and keeps
  covering the bases"): about half the size, and each is placed on screen at its real size in the spot
  round its platform that covers no platform, deck or other badge.
- **HIDE ENEMY COUNTS** toggle in OPTIONS and Debug: no unit numbers on enemy nodes in either mode.
  Off, BRAWL shows every count as Alpha 11 did; SIEGE always hides them. Online the host's setting
  applies to everyone.
- **New builds arrive by themselves** (Daniele: "cache in browser still reads Alpha 14"). Godot's
  service worker serves the cached game first and a new build waited until every tab of the game was
  closed. `web/update.js` now checks for a new build on every load (and every 10 minutes) and makes it
  take over and reload the page. One last time, an old copy must be cleared by hand (close every tab of
  the game, or clear the site's data); after that every publish shows up on the next load.

## 0.16.1 - 2026-09-25 (Daniele's Alpha 16 feedback)

**Online**
- **EMPTY SEATS** lobby setting (host): PLAYERS ONLY, or AI CASUAL / STANDARD / VETERAN. With AI on,
  DEPLOY opens with any number of players and the AI plays the empty seats (the host runs it).
- **RECONNECT**: a player who drops mid-match keeps their seat - the match goes on, everyone is told,
  and with EMPTY SEATS on the AI plays that seat meanwhile. Their ONLINE page shows RECONNECT <code>
  (also after reloading the tab); it puts them back into the same seat in the running match, with a
  secret per-player token so nobody else can take it. Guests now wait **10 s** for a silent host.
- **REMATCH** on the results screen (online: needs every connected player; offline: renamed from
  PLAY AGAIN). A player still missing at the rematch is replaced by the AI, or - without AI - the room
  goes back to the lobby.

**BRAWL feels like Alpha 11**
- Units move at Alpha 11's speed, the same on decks and platforms: 115 px/s -> **8.9 m/s** (Alpha 11's
  mean hop is 284 px, 2.0's 21.9 m, so the same ~2.5 s per hop). They leave one every 12 px (9.6 shown
  units/s) and **enter at that same rate**, in columns as long as the send (no length cap). SIEGE keeps
  its own speeds.
- Alpha 11's troop animation: 8 rad/s hop with a phase per body (only upward), a +-0.07 roll,
  11 % squash-and-stretch (Ember and Solar softer), bodies turned three-quarters to the camera toward
  where they're going instead of along the path.
- **No RECALL in Brawl** (tap, AI and the hint); it stays in SIEGE.

**SIEGE**: the goo covers the whole platform again - a second ring out to the rim, and a low vat only
thins it slightly (it was shrinking to 40 %).

**Colours**: FFA seats take far-apart hues (red, green, blue, gold, purple, cyan, rose) with at least
0.12 of hue between any two; team modes give each team a family - cyan + green (+ blue) against
red + gold (+ rose) - so every player is still a different hue. **Emblems take the player's colour**
(badges and the top bar) instead of their faction colour.

**Phones**: the fullscreen gate is now a native page overlay (`web/fullscreen-gate.js`): PLAY
FULLSCREEN asks inside the real tap, a page already covering the screen counts as fullscreen, and
CLOSE / "continue in the browser" dismiss it for the tab (Alpha 15's stayed up after going
fullscreen and could not be closed). **Map selection scrolls with a finger swipe** (Alpha 11's touch
scroll; a swipe never picks a map, and picking keeps your place in the list).

Tested: test_sim 210 checks (new: Brawl speed / exit = entrance rate / no recall, FFA and 2v2 hue
separation), test_net 93 (new: EMPTY SEATS, a drop holds the seat, wrong token refused, reconnect
into the running round, rematch with AI or back to the lobby), every map to the end; browser (two
instances): EMPTY SEATS lobby -> FFA 3 with an AI seat, a guest dropping (AI takes over) and
RECONNECT into the same seat; phone emulation: the gate overlay and CLOSE. Not tested: the swipe
(browser emulation sends mouse, not touch) and a real phone.

## 0.16.0 "Alpha 16" - 2026-09-25 (online rooms)

**Peer-to-peer multiplayer** (Daniele: "let's start using Alpha 11 peer to peer"). Alpha 11's PeerJS
rooms, ported to 2.0 (`scripts/net.gd`, autoload `Net`, from `Game/Alpha 11/scripts/network.gd`).
- **MAIN -> ONLINE**: pick your faction, CREATE ROOM (you host) or JOIN ROOM (the host's
  four-character code, typed in a native browser field so phone keyboards paste and copy).
- **Lobby**: seats A-E in join order (host-assigned), each player's faction, open seats; the host picks
  PLAYERS (FFA 2 / 3 / 4 / 5 or 2 V 2), the map (only maps that offer that mode), SIEGE / BRAWL and
  LAST STAND; everyone picks their own view colour. SHARE CODE, CHAT, LEAVE ROOM; DEPLOY opens for the
  host when every seat is filled.
- **The host's game is the match.** Guests send their orders (send, recall, upgrade, cannon, forge,
  restore, relay switch); the host checks the seat owns the node or line, the numbers are sane, the
  round is current and the rate is under 20 a second, runs it, and answers with the same line the
  offline game toasts ("Sending 16 units to node 2", "Upgrade needs 30 units"). The host sends the
  state ~10 times a second (paths only when they change, a full keyframe every second) plus the
  one-off effects (bursts, falls, relay ticks, collapses); guests keep lines moving between updates.
- **Alpha 11 room rules**: version check (a stale cached build is refused), everyone loads before
  the clock starts, round numbers keep old orders out, REMATCH on the results screen (needs every
  player, fresh match, same room and chat), a guest leaving mid-match returns everyone to the lobby,
  the host leaving closes the room, 8 s without the host ends it. The pause menu online does not
  pause (RESUME / LEAVE ROOM); Debug is hidden online.
- **Chat**: CHAT button in the lobby and under PAUSE (with an unread count); 256 characters, 50
  messages, 5 per 10 s, sender stamped by the host as seat + faction, shown as plain text; kept
  between rounds, cleared on leaving; never pauses.
- Fixed while here: in team modes the results screen said DEFEAT to the winner's team-mate.

Tested: `tests/test_net.gd` (76 checks: every mode fills, seats, version and full-room refusals,
the loading barrier, host validation, snapshots and paths, captures, effects, chat limits, rematch,
departures) and two game instances side by side in the in-app browser (create, join, lobby, chat,
deploy, guest orders, captures, a guest leaving). Not tested: separate networks, phones, 3-5 real
players, a full match to the rematch in the browser.

Known limits (as Alpha 11): no relay server (some networks cannot connect directly), no host
migration, and a host tab in the background freezes the match for everyone.

## 0.15.0 "Alpha 15" - 2026-09-25 (Brawl and Siege)

**Two named modes** (Daniele: "new name for the mode selector is Brawl and Siege"). SIEGE = the goo
hordes that fight on bridges (tug-of-war, recall, corridors). BRAWL = Alpha 11's core rules. The
switch is on 03 SETUP (MODE / SIEGE or BRAWL), on OPTIONS, in the pause menu and in Debug. The
player-count row on setup is now called PLAYERS.

**Brawl = Alpha 11, exactly** (Daniele: "I want exactly the core rule of Alpha 11 in the no bridge
fight mode")
- Each arriving unit is resolved the moment it reaches the node, as Alpha 11's `land()`: it trades
  blows with the garrison (attack / health / garrison stats, one-for-one at baseline) and the
  survivors take the node. No siege, nobody waiting outside; waypoints are free; lines pass each
  other on bridges.
- Units walk straight in through the door and vanish (they no longer stand queued at the entrance).
- Alpha 11's half-bridge neon: each half of a bridge glows in the colour of the node it touches,
  neutral halves amber.
- Alpha 11 badges: a round badge with the count and the owner's faction emblem, counts on every node
  (as Alpha 11 did). Kit buttons for SEND and PAUSE.

**Both modes**
- **Conquest costs a tier**: a conquered vat or cannon drops one tier (minimum 1). Neutral captures
  and forges are unaffected.
- **LAST STAND ON / OFF** toggle on setup, OPTIONS and the pause menu (off: no collapse; the 7:00
  safety net still ends a stalled match).
- **HUD never covers the map**: the camera now projects every platform rim and badge and fits them
  inside the area the HUD leaves free. Badges sit just outside each platform in the gap furthest from
  its bridges. The empty ability dock is hidden until abilities exist; Debug sits under PAUSE.

**Multiplayer groundwork**: PeerJS 1.5.5 and Alpha 11's transport shim are in `web/` and loaded by
the page (room prefix `ooze20-`, up to 5 guests). The Godot side (lobby, host authority, snapshots)
is NOT built yet - next session.

## 0.14.5 - 2026-09-25

- **Overpasses where decks cross.** The roster leaves many crossings unmarked (24 maps, including
  Trident Exchange and the other maps Daniele flagged). On load, every pair of crossing decks now gets
  one raised as an overpass - a fixed deck in preference to a relay deck, the longer if both. No
  crossing on any of the 99 maps is left flat. The roster files are not edited.
- **Last Stand varies**: inward and outward orders shuffle the nodes that sit on the same ring, so the
  first node to fall changes from match to match (seeded, still never cutting the map).
- **Send controls on the left**, Alpha 11 style; Debug moved bottom-right; the camera frames the
  map in the space right of the panel with more margin.
- **Menu: one background**, full screen; the page no longer draws a second copy of the art.

## 0.14.4 - 2026-09-25

- The menu's full-screen backdrop uses the clean part of the art: on wide phone screens the old
  Alpha 11 buttons baked into the art's left edge were peeking out beside the page.

## 0.14.3 - 2026-09-25

- Fixed: the inspector's UPGRADE / CANNON / FORGE buttons printed the raw internal price (150 for a
  T3 vat) instead of the Alpha 11-scale one (30) everything else shows. The SWITCH button now says
  the real 5 s relay cooldown instead of a stale 15 s. (Daniele: "the info for upgrades of vat are
  wrong, still say 150".)

## 0.14.2 - 2026-09-25 (Daniele's mobile and readability fixes)

- **Phones play fullscreen.** In a phone browser a gate covers the game until it is fullscreen:
  Android gets a PLAY FULLSCREEN button (browsers only grant it from a tap) and landscape lock;
  iPhone/iPad Safari shows the Add to Home Screen steps, and the home-screen app now opens
  fullscreen and landscape. The gate comes back if you leave fullscreen; a small "continue in the
  browser" link is the escape hatch if detection is wrong.
- **The menu fits any screen shape**: it scales and centres instead of sitting at 1280x720 on the
  left of a wider phone screen; the backdrop fills the whole screen. Ability text wraps in its box.
- **Fixed camera**: no zoom or pan (pinch, wheel, trackpad, drag), lower angle (42 degrees, was
  55). **Every vat, cannon, forge and socket faces the viewer** on every map.
- **Relays and falls**: every deck a line overlaps is checked, not only the one under its head -
  a tail still on a deck that dissolved, retracted or collapsed falls, and a line that walked onto
  a deck mid-motion falls when the motion ends.
- **Double-tap no longer flashes the inspector**: a single tap inspects only after the double-tap
  window passes, and the release that ends a double tap is swallowed.
- **Counts easier to read**: badges hang from each platform's near rim with a bigger outlined count;
  horde labels are smaller.
- **Classic mode**: unit models take their owner's colour (three players on one faction no longer
  look alike); no garrison loitering round the vat, the platform neon shows the owner; badges carry
  Alpha 11's numbers (production per second, upgrade price) and the inspector has Alpha 11's status
  line (production, "Double-tap: N units" / MAX TIER, plus garrison / attack / speed).

## 0.14.1 - 2026-09-25 (merged maps-overpass: the whole roster, overpasses, multiplayer map prep)

- **Merged the `maps-overpass` branch** (another session's commit bd1f527) into Alpha 14. Its
  "Unreleased" notes are kept below. Combined where both changed the same code: goo corridors are
  segmented and follow overpass ramps (branch) and are always on, pour in and drain out (Alpha 14);
  the contact scan keeps Alpha 14's tug-of-war and recall and the branch's overpass rule (a line on
  an overpass only meets lines on the same deck). The battlefield page lists every map and shows
  its modes.
- **All 100 roster maps**, not only the 1v1 ones: the 17 the branch left out are in, since team and
  FFA seats exist now. 3v3 joins the mode list. 15 of them had 1v1 seats after all (the branch
  filtered on the roster's `modes` field, the seats say otherwise). Maps without a preview SVG got a
  rendered 3D thumbnail.
- **One map held back:** 030 Aurelia Siding. The roster gives its centre node no decks, so it can't
  be reached; logged in OPEN-QUESTIONS rather than hand-edited. The pool plays 99 maps.
- `tests/test_map_pool.gd` plays each map in its own mode (1v1, else its first team/FFA mode) with
  one AI per seat.

## 0.14.0 "Alpha 14" - 2026-09-25 (two modes that look and feel different, teams and FFA)

**Bridge-fight mode (BRIDGE COMBAT ON)**
- **Tug-of-war fronts.** The front no longer stands still while both lines shrink: it slides
  toward the weaker side at up to 35 % of deck speed, set by the gap in fighting weight (units x
  attack x health). 2:1 odds move it at a third of that. Rear attacks push both lines the same way.
  Pushing a fight onto a relay deck and then firing the relay is now the big play.
- **Recall.** Tap one of your own lines to turn it round: it flows back the way it came to the node
  it left, and anything still in the vat stays there. It keeps moving while an enemy is on it, so a
  pursuer still trades losses with its tail: a retreat under pressure costs, but it gets out. The AI
  recalls lines it is losing badly.
- **Goo corridors are always on** between any two adjacent nodes one player owns. Enemies on your
  goo move at 70 % speed and push at 67 % of their weight in a tug-of-war: a built-in home
  advantage. Capture either end and the corridor drains back toward the end still held.
- **No hidden shield pool.** Passing through an enemy node fights its garrison, the number on the
  badge; only an arrival captures. A near-empty garrison is a weak toll: its flat base damage fades
  in over its first 20 units. The goo ring round the tower stays and now just means "mine". The
  shield ring, badge bar and inspector line are gone.

**Classic mode (BRIDGE COMBAT OFF)**
- No goo. Sends are columns of the approved faction creature models (Alpha 11's own meshes), three
  across, one model per unit as the player counts them, each on a disc in its owner's colour.
  Garrisons stand in a ring round the tower. Lines pass each other and fight only at nodes.

**Modes and colours**
- **2v2 and FFA 3 / 4 / 5.** MODE row on the setup page, offering only the modes the map supports.
  Allies never fight each other, sending to an ally reinforces its node, and a team wins together;
  you and your team see each other's counts. Added four roster maps: 012 Ladder and 016 Concourse
  (1v1 / 2v2 / FFA4), 036 Khepri Carousel and 037 Aurelia Orbital (FFA5); Trident Exchange offers
  2v2 and FFA4, Switchback Foundry FFA3. Extra AI seats get the factions not yet taken.
- **Colour selection.** YOUR COLOUR row: cyan, green, purple, red, gold, rose, or FACTION (every
  seat in its own faction colour, Alpha 11 style; a clash falls back to the palette). Team modes
  give each team one hue, light and dark shades.

**Fixes**
- The door rate is pinned at 48 units/s. Unifying deck and platform speed in 0.13.2 had dropped it
  to 20 as a side effect, so sends trickled out and arrived too thin to take anything.
- Tests: 180 checks, including tug-of-war, recall mid-fight, corridors and drain, home advantage,
  2v2 reinforcement and AI matches in 2v2 and on both FFA5 maps.
### From the maps-overpass branch (was "Unreleased")

- **83 maps in the pool** (was the starter seven): every map in the 100-map roster whose modes list
  1v1, split from `Docs/.../02 Maps/roster/maps-100.json` into `maps/NNN-name.json` with a preview
  SVG in `assets/maps/` in the starter seven's style. `scripts/map_pool.gd` lists them (starter
  seven first, then by code); the battlefield page scrolls through all of them and describes
  roster maps by tier, layout family and overpass count. Left out until 2.0 has team/FFA seats: the
  17 maps without 1v1 in their modes (001-003, 025-030, 036, 037, 062, 092, 094-097). New maps
  show the SVG, not a 3D thumbnail (`--thumb=` renders can follow).
- **Overpass bridges are real** (GAME-RULES sec 7: "cross at different heights without joining"):
  an overpass deck is laid from the kit's `Deck_Overpass_Ramp` + `Deck_Overpass_Span` (on pylons) +
  ramp down, rising `Rules.OVERPASS_H` = 2.6 m (the kit's OVER_H). Hordes climb the ramp and run
  raised (`Sim.deck_points`); a line on an overpass only meets lines on that same deck, so the
  horde passing under it no longer fights or queues through the bridge above. The shield-bond goo
  follows the ramps. 16 pool maps have overpasses (044, 045, 049, 054, 055, 065, 066, 073, 074,
  076, 079, 081-083, 086, 100).
- `tests/test_map_pool.gd`: every pool map lays out fully and finishes an AI vs AI match with
  captures; on Oberon Keep a horde over and an enemy horde under pass the same spot without engaging.

## 0.13.2 - 2026-09-25 (Daniele's numbers)

- Deck speed 5 m/s (was 2), platform speed = deck speed (was x6), relay cooldown 5 s (was 15).
  The door rate follows the speed (20 units/s). The Debug panel's Reset to rules uses the new
  defaults. (Daniele: "relay cooldown 5 s, deck speed 5 m/s... deck and platform speed need to
  match, no point in it being different".)
- Noted for the next pass: the blob model needs a readability redo - enemy attacks are harder to
  scan than in Alpha 11 (PLAYTEST-NOTES 49).

## 0.13.1 - 2026-09-25 (Daniele: "I want the damn menu as for Alpha 11")

- **The front menu is Alpha 11's, page for page**: its backdrop art, neon-cut frames, per-faction
  kit buttons, stepper strip, wordmark and Russo One headings, at Alpha 11's own coordinates
  (scaled from its 1672x941 canvas). MAIN (NEW GAME / OPTIONS / FULLSCREEN or QUIT; TUTORIAL and
  ONLINE greyed out - not in 2.0 yet) -> 01 FACTION -> 02 BATTLEFIELD with real 3D thumbnails of
  the starter seven (`assets/map-thumbnails`, rendered by `--thumb=`) -> 03 SETUP (your faction,
  rival, difficulty, BRIDGE COMBAT where Alpha 11 had ABILITIES ON/OFF) -> DEPLOY.
- **OPTIONS page** with the match switches: bridge combat (also in the pause menu and Debug) and
  DETAIL full/low.
- **Performance**: the frame rate is capped at 60 everywhere (the menu used to spin uncapped);
  the shield is a flat ring instead of a translucent dome (13 large alpha spheres were pure
  fill-rate); DETAIL: LOW halves horde and river patches and hides the shield rings; the Debug
  FPS line now also prints draw calls and triangles for the browser console. Measured on the dev
  PC: 60 fps, ~1,900 draw calls / ~1.9 M triangles per frame on Switchback Foundry at full
  detail - the hordes and rivers, not the interface. If a machine still "runs like crazy",
  OPTIONS -> DETAIL: LOW is the test.
- `--perf` prints frame timing every 3 s; `--menu-page=` opens a menu page for screenshots.

## 0.13.0 "Alpha 13" - 2026-09-25 (Daniele: "fix and implement all the above, this will be alpha 13")

- **Factions now play differently.** Alpha 11's stat profiles are in the 2.0 sim (`Rules.FACTION_STATS`,
  GAME-RULES sec3 leans): VEX travels 15 % faster with a 10 % weaker garrison; Viridian Bloom
  produces 15 % more and moves 10 % slower; Ember Maw hits 15 % harder and produces 10 % less;
  Solar Shells take 10 % less damage, hold a 5 % stronger garrison, move and produce 10 % slower;
  NULL is baseline. Ownership colour stays the seat's (A cyan, B green) per GAME-RULES sec2 -
  faction is shape, stats and accent. (Daniele: "why have we not introduced all the factions?")
- **Alpha 11's front menu, ported**: MAIN (logo, NEW GAME, QUICK MATCH, FULLSCREEN/QUIT) ->
  01 FACTION (illustrated portrait left, stats + persistent trait middle, the three Ooze Factory
  ability slots right with the faction's ultimate from the rules, illustrated faction tabs below)
  -> 02 BATTLEFIELD (the starter seven with previews, relay kinds, what each proves, Last Stand
  methods) -> 03 SETUP (your faction card, the rival's faction - random or chosen - and the AI
  level) -> DEPLOY. Play again / main menu keep your choices. (Daniele: "why didn't we introduce
  the rest of the UX/UI, main menu, race selection?")
- **Numbers on screen are Alpha 11's again.** The sim keeps Alpha 12's army scale (hordes stay
  long) but every number the player sees is divided by 5: caps read 30 / 40 / 80 / 160, upgrades
  10 / 20 / 30, cannon 15 / 25 / 35, forge 20, production 1.0 / 1.6 / 2.4 / 3.5 per second.
  (Daniele: "big numbers don't look good".)
- **A missing deck is the void.** Units ordered across a deck that has been retracted, switched
  away or dropped since the order was given now walk off the pier and fall, pouring off at deck
  speed, instead of re-routing (v0.12.1's reading) or crossing thin air (v0.12.0). (Daniele: "even
  if a bridge got retracted, enemy units with the order to cross it still crossed it instead of
  falling in the void".)
- **Bridge combat toggle** on the setup page and in the Debug panel: ON = Alpha 12 (hordes fight
  wherever they meet, queue behind friends), OFF = Alpha 11 (hordes pass each other, fights only
  at nodes). (Daniele: "not sure combat on bridges is fun, I wanna try with and without".)
- Fixed: a fallen platform's goo river stayed floating in the void (Trident Exchange screenshot).
  Note: a relay node reading 0 is alive but empty - it has no vat, so a spent garrison stays at 0
  until fed; a retracted deck is gone by design, not fallen.
- Badges moved further out: below the rim and under the deck plane, never over a tower.
- Tests: 158 checks.

## 0.12.1 - 2026-09-25 (Daniele's first Alpha 12 playtest)

- **No horde crosses a deck that is gone.** A route is computed when the order is given; if a deck
  on it has closed (relay) or fallen (Last Stand) by the time the horde reaches that pier, it now
  re-routes from the node it stands on, or stops there (reinforce / siege) when no route is left.
  Anything already out on the missing deck falls. (Daniele: "the enemy crossed a bridge even if
  there was no bridge".)
- **The Last Stand never cuts the map into islands.** Every drop order (inward, outward, chaos) is
  built so each surviving node keeps a physical path to the final. Chaos keeps home nodes as late
  as connectivity allows and is only offered where no home would have to fall in the first half
  of the order; otherwise it falls back to inward (so it never activates on Two Piers). (Daniele:
  "the map got cut on chaos... we can't leave isolated nodes".)
- **Badges moved below the platform rim** and shrunk; the inspector ring is a ring only - the vat
  and its river stay visible. (Daniele: "the UX covers the whole vat".)
- Tests: 150 checks.

## 0.12.0 "Alpha 12" - 2026-09-25

The "bring it back to something we can call an alpha" pass (Daniele: "implement all mechanics, all
controls, all UX/UI... otherwise we don't know if our game choices are bad or not"). Everything
designed so far is now in the build; textures and better models are the only thing deliberately
left for later.

### Mechanics
- **The shield bond is the goo trail, not the bridge** (Daniele's correction of v0.6's reading):
  two adjacent nodes of one player are bonded while BOTH shields are up - the deck between them is
  covered in goo. Breaking a shield drops the bond until the shield regenerates to full; passage
  through that node is free meanwhile. No bridge is ever destroyed by a shield break any more
  (that was what left nodes isolated by the time Last Stand started).
- **Relays for real** (GAME-RULES sec8). Firing a relay starts a 3 s warning (the tower's symbol
  and the deck's lights blink to the next state's colour, a ghost of the next deck appears, the
  ring on the platform fills), then the tick moves the deck over 1.4 s and applies the per-kind
  troop fate, then 15 s cooldown. Rotation: the turntable and its deck pivot to the next pier pair
  and every horde on the deck RIDES it, re-routed from where it now points. Retract: the deck
  slides into its gate and everything on it is carried into the relay's node (own troops come home,
  enemies land as an early assault on the platform). Switch and remote: the deck dissolves and
  everything on it FALLS (a fall loss, no combat credit); the next state's deck assembles. Remote's
  console at the centre controls the diagonal decks elsewhere (lit conduits show which). Capturing a
  relay during its warning cancels the pending switch. Only NEW routes see a relay's state; a deck
  mid-motion is closed to routing.
- **Real Last Stand** (GAME-RULES sec10). Starts at 2:00 (kept, per Daniele). The method is
  hidden until then and picked from the map's eligible list (inward / outward / chaos, seeded),
  then the whole drop order is revealed on the badges (#1, #2... and FINAL). Every node gets a 10 s
  warning (red ring, threatened decks flash, countdown on its badge and in the status line), then
  it falls: the platform tumbles, its decks break into the kit's fragment pieces, goo pours over
  the rim, and everything on the node or its decks dies - garrison, siege and every horde portion
  there (they tumble into the void). The final node never drops. A seat whose last node falls is
  eliminated on the spot. Wave interval is per map (12-30 s) so the collapse ends well before the
  7:00 safety net.
- **Combat: contact anywhere, to the death** (Daniele: "whenever an enemy crosses the hitbox of a
  unit they fight... units crossing each other on a platform without a fight"). Contact detection
  is now geometric via a spatial hash over every patch of every line, on decks, piers and platform
  arcs alike: a head within one deck-width of any enemy patch engages it (frontline if the heads
  face each other, rear otherwise) and the fight lasts until one side is gone. Friendly queueing
  works the same way. A horde crossing an enemy platform whose shield is up slows to deck speed
  while it pays the shield toll, so the fight at the platform is visible.
- **Alpha 11 costs and logic for every structure** (Daniele: "start from the logic of Alpha 11...
  upgrades seem free"). Vat upgrades cost 50/100/150 units paid from the vat (Alpha 11's 10/20/30
  x5), cannon 75 to build then 125/175 per tier (15/25/35 x5), forge 100 (20 x5). Caps 150/200/
  400/800 and production 5/8/12/17.5 per second are Alpha 11's x5. A cannon bursts for 2 s killing
  up to 50/125/200 bodies (10/25/40 x5), then recharges 4/2.4/1.6 s AFTER the burst, with a beam
  and impact flash. A forge gives +50 % attack to everything its owner's troops deal (Alpha 11's
  +50 on the 100 scale); mixed garrisons weight it by population. Relay nodes have no vat and
  produce nothing (GAME-RULES sec6) - their garrison must be fed. Attachment swaps (cannon <->
  forge, vat -> cannon/forge on a final) are a 10 s rebuild with a 10 s cooldown; RESTORE VAT is
  free. Construction is visible: the new structure grows out of the socket under a turning build
  ring, with a progress bar on the badge and in the inspector.
- **AI**: three levels (Casual / Standard / Veteran) picked on the title screen - only thinking
  rate, attack margin and relay use differ, no cheats. Relays are fired to drop or redirect enemy
  hordes on the decks they control, to pull them in only when the garrison can take them, or to
  open routes - never on a blind timer. It evacuates a node under Last Stand warning and pays the
  same build costs.

### Interface (Alpha 11's, in full)
- Title screen: logo, faction picker with emblem and blurb, opponent level, the starter seven as
  cards with their map preview, node count, relay kind and what each one proves.
- Top bar with emblem, your total, timer, rivals and the strength bar; PAUSE with resume / restart /
  main menu; Last Stand countdown and status line.
- Side command panel (100/75/50/25, slide to pick) with the selected vat's send count.
- Node badges: count (never on an enemy node - seat letter only), tier or attachment, relay kind +
  state + cooldown, build countdown, shield bar (turns red while down), build bar, Last Stand drop
  order. Badges are tap targets.
- Tap any node for the ring inspector: owner, structure, units/cap, production, shield, relay
  state -> next state and readiness, cannon status, build progress, swap cooldown - with costed
  actions (UPGRADE T{n}, CANNON, FORGE, RESTORE VAT, SWITCH) that disable when unaffordable, on
  cooldown or under construction. Double-tap your own node still upgrades (Alpha 11 convention).
- Drag preview follows the real route along the decks with an arrowhead and a label (TAKE /
  ATTACK / REINFORCE · units · seconds); "NO ROUTE" in red when there is none. Every action toasts
  what happened or why it couldn't.
- Ability dock with the three Ooze Factory slots present but disabled ("coming soon") until the
  2.0 skill pools are approved. Results panel with captures, combat and fall losses, Last Stand
  method; play again / main menu. Debug panel gains a forge-bonus slider and prints FPS to the
  console every 5 s while open.

### In-world animation
- Selection ring, capture pulse, shield dome over the river (height = shield strength, flashes
  when hit, red pulse when broken, pulse when back up), exit puddle at the tank bottoms while an
  order drains out, owner-coloured deck lights on held corridors, state-coloured lights on relay
  decks and towers, relay towers on their rim ledge in the widest free gap (retract gate straddles
  the rim where its deck enters), switch piers on switched decks, remote conduits.

### Tests
- 139 headless checks (was 55): costs, swaps, restore, relay warning/tick/fates per kind, remote
  control, the shield bond, contact on a neutral platform, Last Stand method/order/warning/drop/
  elimination, AI vs AI on all seven maps with relay fires and falls.

## 0.8.0 - 2026-09-25

- **Relays are player-fired, not automatic** (Daniele: "there are no touch controls for relays...
  how do I switch them?" - GAME-RULES sec8: "on relays - fire the switch"). Owning a relay lets you
  tap it and press Switch to advance it to its next state, 15 s cooldown between fires; an
  unclaimed relay sits at its first authored state. The AI fires its own relays too.
- **Relay/attachment alignment fixed** (Daniele: "the structures on the relays are all fucked up").
  The relay housing is now centred on the node instead of guessed at a rim-ledge offset that didn't
  come across from the Blender kit's authoring; a built cannon or forge now REPLACES the centre
  slot (vat or socket) at the exact same spot instead of floating beside it.
- **Last Stand destruction animation.** A collapsed node's platform and every bridge it still has
  now fall away (sink and tumble) instead of silently vanishing - a rudimentary stand-in for the
  design's waterfall-of-ooze fall.
- **Alpha 11 look and a player/faction selector** (Daniele: "add all the part of interface that
  alpha 11 had... take away this ugly one"). Reused Alpha 11's actual panel/button recipe and font
  (Rajdhani-SemiBold) across the title screen and HUD's buttons and panels. Added a faction picker
  to the title screen (previously hardcoded to "null").

Versioned from **2026-09-25** (Daniele: "start versioning and have it in the interface and a
changelog"). The version shows bottom-right in the HUD and on the title screen. Numbering is
retroactive for the same-day passes before this file existed - each one bumps the minor number.
See `docs/BUILD-LOG.md` for the full narrative record and design rationale behind every change.

## 0.7.0 - 2026-09-25

- **Relay housings, for real.** Relay nodes now show their actual modelled tower per kind
  (`Relay_Rotation_Tower`, `Relay_Retract`, `Relay_Switch_Hub`, `Relay_Remote`) on a rim-mounted
  ledge (`Relay_Mount`), with `Socket_Attachment` in the middle instead of a vat (GAME-RULES sec6:
  a relay node has no vat). Rotation hubs also use `Platform_Rotation` instead of the standard
  platform. `retracts` and remote-state (`m1`/`m2`) decks use their own `Deck_Retract`/`Deck_Remote`
  models instead of the generic deck module.
- **Toast feedback on every tap** (Alpha 11 convention): tapping an owned node always says
  something instead of silently doing nothing.
- The build popup is styled as a ring closer to Alpha 11's circular inspector.
- Versioning: this file, plus the version number in the HUD and the title screen.

## 0.6.0 - 2026-09-25

- Transit fighting (an order passing through a node that isn't its target) now only triggers at an
  ENEMY-owned node - a neutral one is a free glide-through.
- The shield: every owned node has a shield worth 20% of its current garrison, regenerating from
  "excess minions" over time. A transiting force fights the shield, never the real garrison -
  only an actual arrival ever touches that. (The "bond breaks" reading of this version - a deck
  destroyed - was wrong; corrected in 0.12.0.)

## 0.5.0 - 2026-09-25

- A relay-controlled or retracting deck now visibly disappears while closed and reappears while
  open - relay cycling is something you can see, not just a routing change.
- Replaced the unreliable engine double-click with a manual tap timer and the Alpha 11 convention:
  single-tap an empty attachment slot to choose Cannon or Forge; double-tap upgrades whatever's
  already there (vat, or a cannon's tier).
- A transiting fight at an intermediate node gets the same goo meniscus/splash as an arrival siege,
  anchored to the platform's rim, so it reads as combat AT the platform.
- A deck between two of your own adjacent nodes is covered in your goo.
- Last Stand moved to 2:00 (was 3:00).

## 0.4.0 - 2026-09-25

- All seven starter maps playable from a title screen; every map verified fully connected with
  AI vs AI finishing.
- Rudimentary relay cycling (every relay's states cycle together every 18 s; retract decks toggle
  open/closed the same way) and rudimentary Last Stand (starts 3:00, always inward, one rim node
  every 14 s, centre never dropped; a 7:00 safety net decides by strength if still undecided) - so
  no map turtles forever.
- Fixed a stalemate bug: a node whose garrison fell under simultaneous arrival sieges from both
  seats used to stay captureless forever; now the stronger side takes it.
- Implemented the modelled structures: vat upgrade (T1-T4), a single-tier cannon (bursts enemy
  hordes in range, bypassing fight math) and forge (owner takes less damage everywhere).
- Debug panel ranges widened a lot; platform speed can go below deck speed.

## 0.3.0 - 2026-09-25

- "The whole platform is the node": arriving hordes spread onto the platform from whichever pier
  they came by; a besieged platform splits into a goo river per attacker, seamed at the fight.
- "An order passing through a node always counts as passing through that node": every waypoint on
  a route fights whoever's transiting it, at siege rates; only an arrival can capture, though.
- Units leave the vat only as the door reveals them; a new send re-spends the vat's current total.

## 0.2.0 - 2026-09-25

- Blob fight pass: the drawn line recedes smoothly with its losses; a goo meniscus with a hot seam
  merges two lines where they meet; the contact patch squashes and the front shoves and ripples;
  goo splashes off the seam with the loss rate.

## 0.1.0 - 2026-09-24

- First playable slice: Two Piers. Drag-to-send, long hordes, capture, frontline combat, a simple
  AI opponent, phone profile and web export.
