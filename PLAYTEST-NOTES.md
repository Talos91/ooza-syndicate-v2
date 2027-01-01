# Playtest notes

## 2026-12-30 - Daniele's item answered in 0.36.3 (staging)
- "Yes, PIVOT too" -> the vat PIVOT turns keeps producing, as HALO's do. Cast in the exported game; no phone check recorded yet.

## 2026-12-29 - Daniele's item answered in 0.36.2 (staging)
- "actaully production should continue in aegis ulti shouldn t stopp" -> HALO's vats keep producing; PIVOT unchanged in 0.36.2; No phone check recorded yet for 0.36.1 / 0.36.2.

## 2026-11-02 - Daniele's items answered in 0.23.20 (live)
- "upgrade badges not appearing, unit count HUD disappearing, some of the alert signs disappear" (0.23.18) -> ui-neon: counts always shown in the Last Stand, neon alarm signs by drop order, 34 pt upgrade chip (tests/hud_marks_check).
- Two doors "a success, promote it to the main game" (proto3 / proto4) -> doors-main; Solar v3 kept (Desk review-solar-v3) + Bloom 0.75 x 4 lanes (his pick).

## 2026-11-02 - Daniele's item answered in 0.23.19 (live hotfix)
- "the board is gone" online on N-28 / E-07 (0.23.18, after the phone turned / went fullscreen mid-match) -> the camera refits after the scaled 3D view takes the new size; PHONE menus back to 30 fps; tests/board_sweep. Daniele tested staging on his phone before the promote.

## 2026-11-01 - Daniele's items answered in 0.23.18 (live)
- "bridges are sometimes hard to click" -> deck tap band >= 44 pt; desktop shots soft -> perf-ios phone scale 0.75; 15 % slower trial (speed-15); Desk answers: ultimates rework, Very Last Stand tie-break, E maps in the pool.

## 2026-10-27 / 28 - Daniele's items answered in 0.23.14 + 0.23.15 (live)
- "on IOS it shows no background and looks broken" -> 0.23.14: the board draws on the sky's canvas on iOS, canvas capped 2x, compact menu for Safari's
  short landscape (checked in WebKit at 568x320 .. 932x430, not on a real iPhone).
- "on rotation the animation always breaks" -> 0.23.14: the swing follows the relay's state online (relay_rot_probe 0 desyncs).
- Balance (his yes to the measured table) -> 0.23.15: faction stats, power cooldowns, the +15 % catch-up, N-24 / N-04 out of 1v1, Expert retuned.

## 2026-09-25 - Daniele, first Two Piers demo (to do next)

1. **Fight losses must show on the blob.** When hordes fight, the blob shrinks in step with the
   losses - not just numbers on screen.
   *Done (2026-09-25, blob fight pass):* the drawn count trails the real one by a fraction of a
   second, so the line recedes smoothly from the contact (head stays put, tail comes forward) and
   thins as it empties; goo splashes off the seam in proportion to each side's loss rate.
2. **Structures need entrances on every side** (all four cardinal sides, or at least top and bottom),
   so hordes don't all detour to one door.
3. **Blobs that reach each other merge**, at least visually: e.g. a bumper / meniscus of goo at the
   contact so two chains read as one mass, even if the sim keeps them separate.
   *Done (2026-09-25):* every contact gets a goo meniscus - two lobes in the two owners' goo joined
   by a hot white seam, pulsing with the shoves; a friendly queue gets a single-colour bumper so the
   two lines read as one. The sim still keeps the hordes separate.
4. **The blob must be longer** - it is a blob fight, not a small unit.
   *Done (2026-09-25):* sends stream out of the vat as one long line, length = size (0.25 m per unit,
   40 m cap, then thicker), pour in over time on arrival, shrink with losses (also covers note 1's
   "shrink with losses" in a first form), thicken where they pile up, taper at the tail. Two head
   patches full detail, the body light. Design pillar written into GAME-RULES §5: length is the count,
   no Mushroom Wars endgame chaos, and a long line on its way tells you to split the next send.
5. **Platform speed is too fast compared with bridge speed.** (Today nodes are crossed at 6x deck
   speed so travel time counts decks only - needs another way to keep the timing honest, e.g. a
   shorter visual path across the node, or a lower multiplier with deck speeds re-tuned.)
   *Tooling (2026-09-25):* the in-game Debug panel (bottom-left) has live sliders for deck speed and
   platform speed, so the right ratio can be found in play; tell me the values and they go into
   `rules.gd`. Note the sim's travel-time promise (1 module = 2 s) only holds at the defaults.
6. **A proper frontline animation** for bridge fights - the current stop-and-count looks bad.
   *First pass (2026-09-25):* the patch in contact is squashed (0.7 along, 1.35 up, 1.12 across, as
   on the Blender board), the front four patches rock back and lunge into the contact in shoves
   (~2 per second, travelling up from behind), a pressure ripple runs down the whole line and the
   front jostles sideways. Numbers in `scripts/horde_view.gd`. Stage a fight to look at it:
   `--scenario=fight --zoom=13` (also `rear`, `queue`; see BUILD-LOG §10). Still to do: creature
   poses (leaping, biting) and a death effect for creatures, not only goo.
7. **Attack from behind, not only frontal** - a horde on a bridge is a blob that blocks it.
   *Done in the sim (2026-09-25):* contact from any direction on a deck - frontline (enemy coming
   toward), rear attack (enemy catching up from behind), friendly queue (no passing through a friend
   going the same way; friends going opposite ways squeeze past). A horde can fight front and rear at
   once. Still to do: the same blocking on platforms.
   *Rear-contact visual done (2026-09-25):* the caught horde's tail is squashed and shoved forward,
   the meniscus and splash sit between the pursuer's head and that tail.

## 2026-09-25 - Daniele, second pass: door timing and the platform as the node

8. **Units leave the vat only as they become blob.** Sending doesn't instantly move a whole order
   out - it stays queued at the door, revealed at a rate, and units not yet emitted are still the
   vat's and still orderable: a new send re-counts the vat's current total (streamed part cut away
   from the old order) rather than double-spending.
   *Done (2026-09-25):* a node's `streaming` field holds the one order the door is emitting
   (`Rules.door_rate` units/s, default 48 = the old fixed door speed so nothing regresses at
   defaults); `send()` cuts a live order down to what already left and starts a fresh one from the
   vat's current count. Your own horde's label shows `out +still-inside` while it streams.
9. **Structures need entrances on every side, and the platform is the node.** Instead of a single
   door, treat the whole platform as the node: an arriving horde lands from whichever pier it
   travelled and spreads onto the platform up to the tower - contact happens there, not at one
   point. If contested, the platform fills in the fight's ratio, the attacker's share centred on
   the side it arrived from; the "hit box" for anyone attacking is the tower itself, with the ring
   between tower and rim being where the fight actually happens (this also gives you a natural
   place for a defence-vs-attack order concept later). Sends leaving a tower start their animation
   at the tower and flow out through this ring on whichever side leads to the target.
   *Done (2026-09-25):* replaces the old goo-emitting door entirely (note 2 was expanded into this,
   note 7's blocking-on-platforms is now this too - closes the previous "still to do"). Every
   platform draws a ring of goo patches around its tower (`Rules.RIVER_R`/`RIVER_SLOTS`), coloured
   by owner and scaled by how full the vat/siege total is; a besieged platform splits the ring by
   each side's share, seamed with the same meniscus/splash as a deck fight; when the garrison falls
   the node flips and the survivors become the new garrison. Sim: `node.siege` (seat -> units
   fighting there), `node.siege_dir` (the side each attacker landed from), `node.node_loss` (view
   hook). Not yet done: a distinct defend/attack order at a node (today arrival = automatic siege).

**Debug panel additions:** Door rate (units/s) and Platform fight (x combat rate) sliders, next to
the existing deck/platform speed ones - open `Debug` bottom-left. Reset to rules restores all four.

## 2026-09-25 - Daniele, third pass: no free glide through a node

10. **An order passing through a node always counts as passing through that node.** A route from
    A to C via waypoint B should not glide past B for free regardless of who holds it - B's
    garrison (or whoever else is passing through at the same time) gets to fight it.
    *Done (2026-09-25):* every node on a route - not just the final target - now has an arc window
    (`node_spans`) where the passing horde's CURRENT units count as an attacking force at that
    node, fought with the same rate math as a real siege (`Rules.node_fight_mult` applies here
    too). A weak waypoint just grinds down some of the passing force (real losses, real risk); a
    strong one can wipe the passing force out entirely before it reaches its destination.
    **Design call, open for correction:** transit does NOT capture the node - only an actual
    arrival (an order whose target that node is) can flip it, even if transit combat alone grinds
    the garrison to zero (it sits at 0, still owned, open to whoever arrives next). I chose this
    after the alternative (transit captures too) hijacked unrelated orders - e.g. a rear-attack
    pursuer ending up conquering a waypoint instead of ever reaching its target - which felt like
    a surprising, un-asked-for side effect. Friendly waypoints (owned by the horde's own seat) are
    a pure pass-through, no fight, matching GAME-RULES §6 ("troops passing through don't count").
    Two new rules tests cover both outcomes (grind-and-continue, wiped-out-en-route).

## 2026-09-25 - Daniele, fourth pass: all seven maps, rudimentary relay/Last Stand, structures

11. **All seven starter maps, playable.** *Done:* a title screen (shown unless a map is named on
    the command line, or this is an automated run) lists the starter seven in build order; picking
    one loads it exactly like Two Piers did. Every map lays out fully connected and an AI vs AI
    match on each one finishes (headless rules tests). Relay-controlled decks and retract decks are
    drawn and simulated as ordinary FIXED open decks for now - the true relay ART/behaviour per map
    (a rotation tower, a switch hub, a lit remote conduit) is not built; every node just gets the
    ordinary platform + vat placeholder.
12. **"Without rotation/Last Stand the game is eternal - test with the real maps even if
    rudimentary" (Daniele).** Confirmed on Strait (the shared central node became a permanent 0-unit
    stalemate neither side could ever capture) before this pass.
    *Done:* two RUDIMENTARY systems so every map actually resolves:
    - **Relay cycling.** Every distinct relay state prefix on a map (rotation r/switch s/remote m)
      cycles through its states together every `Rules.RELAY_PERIOD` (18 s: GAME-RULES sec8's 3 s
      warning + 15 s cooldown, no warning phase modelled); a `retracts` deck toggles open/closed on
      the same period. Only NEW pathfinding respects this; a horde already committed to a route
      keeps moving even if its deck later "closes" - no warning, no fall, no carry.
    - **Last Stand.** Starts at 3:00 (GAME-RULES sec10), always the "inward" method regardless of
      what the map lists (rim collapses first, one node every 14 s, the centre is never dropped).
      A dropped node's units/siege/attachments/build vanish and it's excluded from all future
      routing - it just goes away, it doesn't take troops on it down too (a real per-map method
      choice, the hidden reveal and "everything on a falling node/deck dies" are a later pass).
    - **Safety net.** If a match is still undecided at 7:00, the stronger seat (by total strength)
      wins outright - conquest should always decide it before then; this exists for automated
      testing and to guarantee no match is truly eternal.
    - Also fixed a real bug the Strait stalemate exposed: a node whose garrison falls while BOTH
      seats have simultaneous arrival sieges on it (both cheaply grinding a shared hub) used to stay
      captureless forever (my "transit can't capture" rule from the previous pass only checked for
      exactly one attacker present); now the side holding more ground there right now takes it.
13. **Structures now do something** (Daniele: "implement all we have already model wise... all
    structures and their functions"). Vat_T1-4, Cannon_T1-3 and Forge were modelled but inert.
    *Done, rudimentary (real costs/tiers/swap rules wait on the army-scale decision):*
    - **Vat upgrade** (T1->T4, GAME-RULES sec6's 10 s build, no unit cost yet).
    - **Cannon** (single tier only so far): every 4 s bursts up to 10 units off any enemy horde
      within 10 m, a direct kill bypassing normal fight math (matches Alpha 11's "cannon body kills
      bypass HP").
    - **Forge** (single tier): its owner takes 15 % less damage everywhere (deck fights, node
      sieges, transit fights) - the "attack" half of GAME-RULES sec6's bonus is folded into this one
      defensive multiplier for now rather than implemented as a separate knob.
    - Double-tap one of your own nodes to act on it: the new Upgrade/Cannon/Forge buttons (top of
      the side HUD) pick what a double-tap does; it silently does nothing where the map's roster
      JSON doesn't allow that structure there. The AI has the same options (no cheats): it upgrades
      a flush vat, builds one forge, then cannons wherever it can.
    - The 3D model swaps live (vat tier, cannon/forge appearing) - seen working via the sim
      (headless tests) and the vat-tier swap in play; a longer session is needed to see the AI
      actually place a cannon/forge model on screen, not yet specifically watched for.
14. **Debug panel: wider ranges, platform speed can go below deck speed** (Daniele: "increase the
    limits... by a lot... platform filling speed lower than deck speed"). Deck speed 0.2-30 m/s,
    platform speed 0.1-30x deck (was floored at 1x - now testable as SLOWER than the deck, the
    actual open question in note 5), door rate 1-500 units/s, platform fight 0.05-20x.

## 2026-09-25 - Daniele, fifth pass: switch feedback, Alpha 11 tap convention, corridor goo

15. **"I don't see switch implemented yet" / cannon-forge doesn't work.** Two real gaps: relay
    cycling had no visual feedback (a deck's open/closed state never showed - a "switch" changing
    nothing you could see isn't implemented as far as the player can tell), and the double-tap
    build/upgrade gesture relied on the engine's `double_click`, which proved unreliable (at least
    on the Web export).
    *Done:* a relay-controlled or `retracts` deck now actually **disappears while closed and
    reappears while open** - the switch/rotation/retract is now something you SEE, not just a
    routing change (`vis["edge_decks"]`, synced every frame against `Sim.is_edge_open`). Replaced
    engine double-click with a manual tap timer, and switched the whole interaction to the **Alpha
    11 convention**: single-tap an owned node with an empty attachment slot to open a small popup
    and choose Cannon or Forge; double-tap upgrades whatever's already there - the vat, or a built
    cannon's tier (T1->T2->T3, GAME-RULES sec6). A forge is single-tier, nothing to upgrade. AI has
    the same options via `Sim.upgrade_structure`.
16. **"Not fun that on corridors they fight while not on the platform."** The fight itself was
    always happening at the right place (an intermediate node's platform, per PLAYTEST-NOTES 10),
    but a passing-through fight got none of the visual treatment an arrival siege gets, so it read
    as generic attrition somewhere along the corridor instead of combat AT the platform.
    *Done:* a transiting engagement now gets the same goo meniscus/splash as everything else,
    anchored to the platform's rim (not wherever the horde's long tail happens to be).
17. **"If two platforms owned by a player are adjacent, the corridor should be covered in goo."**
    *Done:* a deck between two of your own nodes now shows a strip of your goo along its whole
    length - a held corridor reads as safely yours, the same way a held platform's river does.
18. **Blobs always fight when they cross, including the base's surrounding blob.** Confirmed this
    is already how it works: deck contact detection fights any overlapping enemy segment (no gap),
    a platform's goo river IS a blob for this purpose (arrival siege and transit both engage it),
    and several attacking hordes can be engaged with the same enemy force at once (a shared
    platform's `siege`/`transit` totals combine per seat; a deck horde can be fighting front and
    rear simultaneously) - see `sim.gd _node_fights`/`_detect_contacts`. No change needed there.
19. **Last Stand moved to 2:00** (was 3:00) to keep matches shorter for this rudimentary pass.
20. **"Make sure enemies can't pass a platform without automatically attacking the tower if
    occupied - neutral don't count."** *Done:* transit fighting (note 10) now only triggers at an
    ENEMY-owned node; a neutral one is a free glide-through (it has no shield either - see note 21).
21. **The shield idea: allow passing through, but the goo ring is a toll, not a wall.** Daniele:
    "we allow passing through the tower, but the outside goo (the ring) counts as a percentage of
    what is inside (20%) - to pass through the attacker needs to clear that, then can go on. Think
    of it like a shield that regenerates with excess minions; if broken, the bond with the other
    node disappears."
    *Done, with one reading I chose where the request was ambiguous:* every owned node has a
    **shield** worth `Rules.SHIELD_FRACTION` (20%) of its CURRENT garrison, regenerating at
    `Rules.SHIELD_REGEN` units/s whenever below that cap. A transiting force now fights the shield,
    never the real garrison directly - only an actual ARRIVAL still touches the garrison itself
    (note 10's "only an arrival captures" still holds, now for an even stronger reason: transit
    can't even dent the garrison any more). The garrison still fires back at the transiting force
    exactly as before, so a strong node is still lethal to weak passers-through. If the shield hits
    zero, the bond breaks: **my reading of "the bond with the other node"** is the ONE deck the
    attacking force is using right now to approach - not every connection the node has - and that
    deck is destroyed outright (`Sim.broken_edges`, excluded from all future routing, and the deck
    model itself disappears in play, same visual as a closed relay deck but permanent). An
    already-moving horde isn't stopped by its own bond-breaking; it continues on its precomputed
    path. **Flag for Daniele:** if "the bond" was meant to mean something else - every edge the
    node has, the edge toward its OWN home, or a repairable state rather than permanent - say so
    and I'll adjust; this is the most literal reading of "the bond with the OTHER node" I could
    make without more specifics.

## 2026-09-25 - Daniele, sixth pass: relays are player-fired, alignment, Alpha 11 look

22. **"There are no touch controls for relays... how do I switch them?"** Relays cycled on a blind
    timer with no player input at all - a real miss (GAME-RULES sec8 explicitly lists "fire the
    switch" as part of a node's control surface). *Done:* owning a relay lets you tap it and press
    Switch to advance it, 15 s cooldown, added to the same popup Cannon/Forge already use. AI does
    the same. `Sim.fire_relay(node_id)`.
23. **"The structures on the relays are all fucked up and not aligned properly... why not using
    their tower models?"** Two related bugs from the previous pass's rushed relay-housing work:
    the tower was offset toward a guessed rim-ledge position/rotation that didn't match the
    Blender kit's authoring, and a built cannon/forge floated beside the vat slot instead of
    replacing it. *Done:* housing centred on the node (simpler, guaranteed not to float); a built
    attachment now replaces the centre slot exactly, matching GAME-RULES sec6 (one slot: vat, or
    cannon, or forge - never more than one at once, now actually enforced in `upgrade_vat` too).
24. **"Last Stand works but the platform and connected bridges need to disappear using the
    destruction animation."** A collapsed node just sat there unchanged before - the Last Stand
    mechanic worked in the sim but was invisible. *Done:* a rudimentary fall (sink + tumble, ~1.3s)
    for the platform and every bridge still attached to it.
25. **"Add all the part of interface that Alpha 11 had... take away this ugly one" + a player
    selector.** *Done, scoped:* reused Alpha 11's actual panel/button styling (dark translucent
    panel, coloured border, angular corner radius) and its Rajdhani-SemiBold font across the title
    screen and the HUD's buttons/panels, replacing default Godot chrome. Added a faction picker to
    the title screen (previously hardcoded). **Not done:** a full port of Alpha 11's whole
    interface (its inspector layout, badges, toast styling already have their own 2.0-shaped
    versions from earlier passes) - flagging this as a deliberate scope call given everything else
    in this session, not an oversight.

## 2026-09-25 - Daniele, seventh pass: "bring us back to something we can call an alpha" (Alpha 12)

Daniele's answers to the v0.8.0 open items, and the brief: "full implementation of everything we
already created... the complete lack of animation, HUD, UX/UI makes it unplayable and hard to
decide if mechanics are good or not... only thing I can save on is textures or better models".

26. **The bond is the goo trail, not the bridge.** "2 vats form a bond when both have the shield
    active; when active the road becomes covered in goo; if one of the two loses a shield the path
    is gone." *Done:* `Sim.bonded(edge)` - both ends one owner AND both shields up - drives the
    corridor goo; a broken shield (`shield_up = false`) drops the bond until the shield regenerates
    to full, and passage through that node is free meanwhile. `broken_edges` and the deck
    destruction are gone entirely (they were what left nodes isolated by the Last Stand).
27. **Last Stand at 2:00 "seems ok".** Kept at 2:00 (`Rules.LAST_STAND_TIME`); GAME-RULES sec10's
    3:00 stays the design value until Daniele locks one.
28. **Relays "almost all broken... isolated nodes... no falling animation".** *Done:* the real
    per-kind behaviour (GAME-RULES sec8) with a 3 s warning, visible deck motion and the troop
    fate: rotation pivots the turntable + deck and hordes ride it (re-routed from the new pier),
    retract slides the deck into its gate and carries everything on it into the node, switch and
    remote dissolve the deck and drop everything on it (fall losses, patches tumbling, droplets).
    Remote's console controls its far-away decks via lit conduits. Capture during the warning
    cancels the switch. AI fires relays only when it gains from it.
29. **Last Stand "units don't fall, nodes don't fall, nothing happens".** *Done:* per-map method
    (inward / outward / chaos from the JSON's `methods`, seeded, hidden until 2:00), the order
    revealed on badges (#n / FINAL), a 10 s warning ring with flashing decks and a countdown,
    then the platform tumbles, decks break into `Deck_S_Frag_*` pieces, goo pours over the rim,
    and garrison + siege + every horde portion on the node or its decks die. Losing your last
    node = elimination.
30. **Costs "seem random, upgrades are free" - start from Alpha 11.** *Done:* Alpha 11's logic x5
    (`Rules.SCALE`): vat 50/100/150 paid from the vat, cannon 75 then 125/175, forge 100, caps
    150/200/400/800, production 5/8/12/17.5, cannon 2 s bursts of 50/125/200 bodies with recharge
    after (4/2.4/1.6 s), forge +50 % attack (Alpha 11's +50 on the 100 scale; the "defense" half
    of GAME-RULES sec6 is NOT applied - flagged in OPEN-QUESTIONS). Swaps: 10 s rebuild + 10 s
    cooldown; RESTORE VAT free. Relay nodes produce nothing (no vat).
31. **Mobile touch / on-phone performance: "do it".** *Partly:* the web build was exercised in
    the desktop app's browser at a phone-shaped viewport (see BUILD-LOG §6) and the Debug panel
    now prints FPS to the console. **Not done, cannot be done from here:** touch on a real phone
    and a real-device frame rate - the built-in browser delivers mouse events even in phone
    emulation. Daniele's own phone test remains the only real measurement.
32. **"Movement and combat still crooked... enemy units crossing each other on a platform without
    a fight... a unit crossing an enemy should always start a combat to death."** *Done:* contact
    is geometric (spatial hash over every patch of every line, anywhere on the board); a head
    within `Rules.CONTACT_R` of any enemy patch engages, and the pair fights until one is gone.
    A horde crossing a shielded enemy platform slows to deck speed so the toll fight is visible.
33. **"No building animations for construction nor anything."** *Done:* the new structure grows
    out of the socket under a turning yellow build ring (Alpha 11's scale-up), badge + inspector
    progress bars, a pulse when done; capture pulses; shield dome with hit flash / break / return;
    cannon beam + impact flash; relay warning blink + next-deck ghost + cooldown ring; exit puddle
    while an order drains; falls for nodes, decks and hordes.
34. **"All menus are missing... all past interface."** *Done:* Alpha 11's interface in full - see
    CHANGELOG 0.12.0 "Interface". Still open by design: the ability dock is present but disabled
    (skill pools unapproved), no multiplayer/team UI (2v2/3v3/FFA modes not built).
35. **"Nothing is finalized regarding speed on the board or exit of units from towers."** Left as
    Debug-panel sliders with the same defaults (deck 2 m/s, platform x6, door 48/s) - the numbers
    to bake into `rules.gd` are still Daniele's call from play.

## 2026-09-25 - Daniele, first Alpha 12 playtest (v0.12.1)

36. **"Enemy managed to cross a bridge even if there was no bridge."** Routes were fixed at order
    time; a deck that fell or closed afterwards was still walked. *Done:* `Sim._check_missing_decks`
    - reaching the pier of a missing deck re-routes from that node (or stops there), anything
    already on it falls.
37. **"The map got cut on chaos; chaos cannot activate on maps like Two Piers; we can't leave
    isolated nodes."** *Done:* every drop order keeps the remaining map connected to the final;
    chaos keeps homes as late as connectivity allows and is refused (inward instead) where a home
    would have to fall in the first half - which is Two Piers and the other line/tree maps.
    Design note in OPEN-QUESTIONS: rules §10's "home nodes never before the end" cannot hold
    literally where homes are leaves.
38. **"The UX covers the whole vat and can't see what's going on."** *Done:* badges sit below the
    platform's near rim, smaller; the inspector ring has no fill.

39. **"Why have we not introduced all the factions and different colours? Why not the rest of the
    UX/UI like main menu, race selection?"** (Alpha 13) Both were my scope cuts, not blockers. *Done:*
    Alpha 11's faction stat profiles now drive speed, health, attack, production and garrison in
    the 2.0 sim; the rival's faction is chosen (or random) on the setup page; Alpha 11's full
    front menu is ported with its portraits, stats/trait/abilities composition and faction tabs.
    Colours: ownership stays seat colour by the 2.0 rules (A cyan, B green); the faction shows in
    creature shape, accent and stats. Say so if you want faction colour back as ownership.
40. **"Chaos should NEVER leave nodes alone."** Rule since v0.12.1: no drop may leave a surviving
    node without a physical path to the final, for every method. The screenshot showing it was the
    cached v0.12.0 build (badges still on the towers give it away) - reload twice.

41. **"Big numbers don't look good - back to what Alpha 11 had, with Alpha 12's amount of
    troops."** *Done:* `Rules.shown()` divides every displayed count by `SCALE` (5); the sim and
    the horde length are unchanged.
42. **"Even if a bridge got retracted, enemy units with the order to cross it still crossed it
    instead of falling in the void."** *Done:* a horde reaching the pier of a missing deck
    (retracted, switched away, fallen) walks off and falls, pouring off at deck speed. Replaces
    v0.12.1's re-route reading.

43. **"Add a toggle: combat like Alpha 11 or like Alpha 12 (combat on bridges) - I wanna try with and
    without."** *Done:* `Rules.bridge_combat`, on the setup page and in the Debug panel. OFF = hordes
    pass each other on decks and fight only at nodes (Alpha 11); ON = Alpha 12.
44. **Trident Exchange: "platform not fully falling, relays showing as if they fell but not
    falling."** The floating goo rings were the rivers of collapsed nodes - fixed. The relay nodes
    reading 0 are alive but empty (no vat, garrison spent) and a retracted deck is gone by design;
    say so if you want relay nodes to read differently.

45. **"I want the damn menu as for Alpha 11."** (v0.13.1) *Done:* Alpha 11's `front_menu.gd`
    ported with its art, kit, frames and coordinates - see CHANGELOG 0.13.1. The battlefield page
    shows rendered 3D thumbnails of the seven maps.
46. **"Where is the toggle for the mode?"** It is on 03 SETUP (BRIDGE COMBAT / ON-OFF, where Alpha
    11 had ABILITIES), on the OPTIONS page, in the pause menu and in the Debug panel.
47. **"The latest version is making my PC run like crazy - is it that or something else?"**
    Measured: 60 fps capped, ~1,900 draw calls and ~1.9 M triangles per frame on the 13-node map
    at full detail; the load is the horde and river patches, not the interface. Two Alpha 12
    additions were pure cost and are fixed in v0.13.1: the menu ran uncapped (now 60 fps
    everywhere) and the shield domes were 13 big translucent spheres (now flat rings). If it still
    runs hot, OPTIONS -> DETAIL: LOW (half the patches) tells us whether it is the build; the
    Debug FPS line prints draw calls to the browser console for a report.

48. **"Deck speed at default 5 m/s, relay cooldown 5 s, deck speed and platform speed need to
    match."** (v0.13.2) *Done:* `DECK_SPEED_DEFAULT` 5.0, `NODE_SPEED_MULT_DEFAULT` 1.0,
    `RELAY_COOLDOWN` 5.0 (the door rate follows: 20 units/s keeps the tail at the door). Note for
    the design package: at 5 m/s one 4 m module is 0.8 s, not the rules' 2 s - PARAMETERS still
    says 2 s per module; Daniele to lock the new value.
49. **"We need to redo the blob model... it is hard now to scan enemy units attacking vs
    before."** Open - next pass. The horde patches (`Models/2.0/build_horde_patches_2_0.py`) need
    a readability redo: enemy lines must be scannable at a glance (which line is attacking what).
    Candidates: a clearer head, a direction cue along the line, stronger seat colour on the goo
    and less on the creatures, a contact marker on the target's badge.

## 2026-09-25 - Daniele, Alpha 14 brief: two modes, teams, colours

50. **Bridge-fight mode as a tug-of-war, plus a recall order.** *Done:* `Sim._tug_of_war`, `Sim.recall`
    (tap your own line), AI `_retreats`. See CHANGELOG 0.14.0.
51. **Bridge-fight mode rules:** always-on goo corridors, enemies on your goo slower and weaker in
    the tug, transit fights the real garrison (no hidden shield), capture drains the corridor, the
    tower ring means "mine". *Done* - the shield pool is removed from sim, effects and HUD.
52. **Classic mode (bridge combat off) with Alpha 11 unit models instead of goo.** *Done:*
    `scripts/unit_view.gd`.
53. **2v2 and FFA up to 5, faction colour selection.** *Done:* MODE and YOUR COLOUR rows on setup,
    `Sim.teams` / `allied()`, `Rules.assign_colors`, four roster maps added.
54. **"Add a server for multiplayer via Vercel."** *Not done - needs Daniele's decision.* Vercel
    functions are short-lived HTTP handlers and cannot hold the long-lived WebSocket connections a
    realtime match needs. See OPEN-QUESTIONS for the options.

## 2026-09-25 - Daniele, mobile and readability pass (v0.14.2 - v0.14.4)

55. **Phones: interface shrunk to the left, mandate fullscreen.** *Done:* the menu scales and
    centres on any screen shape; `scripts/fullscreen_gate.gd` requires fullscreen (Android button,
    iPhone Add to Home Screen; the PWA opens fullscreen). Verified in the browser at a 2.17:1
    viewport; real-phone test still Daniele's.
56. **Classic: same-faction players share a colour.** *Done:* units take the owner's colour.
57. **Unit counts hard to read.** *Done:* badges hang from each platform's near rim, bigger count.
58. **Relay decks: units still don't consistently fall.** *Done:* every deck a line overlaps is
    checked, including tails and lines that walked on mid-motion.
59. **Double-tap upgrade still shows the upgrade interface.** *Done:* the inspector opens only after
    the double-tap window, and the second release is swallowed.
60. **Classic: Alpha 11 stats; no units loitering round the vat.** *Done.*
61. **Fixed map size, no zoom, less vertical camera.** *Done:* no zoom or pan, pitch 42 degrees.
62. **Vats and buildings face the viewer on every map.** *Done.*
63. **Vat upgrade info said 150.** *Done (0.14.3):* the inspector buttons now use the display scale.

## 2026-09-25 - Daniele, Alpha 15 pass (v0.14.5 - v0.15.0)

64. **Home screen: background on top of a background.** *Done:* one full-screen backdrop.
65. **Trident Exchange and other maps: crossings with no overpass.** *Done:* every crossing pair
    gets one deck raised on load (24 roster maps had unmarked crossings; roster files untouched).
66. **Inward Last Stand always drops the same node first.** *Done:* same-ring nodes shuffle (seeded).
67. **Send controls on the left.** *Done* (Alpha 11 layout); Debug under PAUSE.
68. **No-bridge mode = exactly Alpha 11's core rules; units just go in; half-bridge neon; Alpha 11
    HUD.** *Done:* Brawl landing (`Sim._land_classic`), walking-in columns, half-bridge trims, round
    badges with emblems and counts on every node, kit buttons.
69. **Last Stand on/off toggle; conquest downgrades a vat or tower one tier (min 1).** *Done.*
70. **HUD must never overlap corridors or platforms; mode names Brawl and Siege.** *Done:* projection
    camera fit, badges outside platforms, empty dock hidden; MODE / SIEGE or BRAWL.
71. **Multiplayer: start with Alpha 11's peer-to-peer, Neon/Vercel later.** *Done (0.16.0):* ONLINE rooms,
    lobby, host-authoritative play, rematch, chat (`scripts/net.gd`). Neon/Vercel still later. Only
    tested with two browser instances on one PC - separate networks and phones are Daniele's test.

## Known gaps after Alpha 13 (not playtest findings)

- Abilities / Ooze Factory (pending SKILLS-2.0-DRAFT approval), team modes and multiplayer,
  overpasses, Big Drop and Production Halt variants, the rotation "into the void" fall case (none
  of the starter seven has one), textures and the model detail pass.
- Army numbers are Alpha 11 x5 and provisional; the T4 role and the 1x baseline remain open.
- Real-phone touch feel and frame rate are unmeasured.

## 2026-09-25 - Daniele, Alpha 16 feedback (v0.16.1)

72. **Empty seats filled by AI, as a setting.** *Done:* lobby EMPTY SEATS (players only / AI level).
73. **10 s grace; a reconnect button; a rematch button after victory/loss.** *Done:* 10 s host
    grace, dropped players keep their seat and RECONNECT from the ONLINE page, REMATCH on results.
74. **Brawl: Alpha 11's exit, entrance, deck and platform speed - the feel exactly the same.**
    *Done:* 8.9 m/s everywhere (Alpha 11's 115 px/s at 2.0's map scale), 9.6 units/s out and in.
75. **Recall only in Siege.** *Done.*
76. **Siege: the goo round a base shrank and looks worse; it was nice covering the platform.** *Done:*
    two rings to the rim, near full size at any count.
77. **Brawl animations matching Alpha 11.** *Done:* Alpha 11's hop, roll, squash and three-quarter facing.
78. **2v2 / FFA: everyone looks the same; teams need distinct hues, FFA very different colours; emblems
    in the player's colour.** *Done:* new FFA hue order and team families, tinted emblems.
79. **Android: fullscreen prompt stays after going fullscreen and can't be left.** *Done:* native
    overlay gate with CLOSE (needs Daniele's phone to confirm).
80. **Map selection doesn't scroll with the finger on mobile.** *Done:* swipe scroll (needs the phone).
81. **Next alpha: redo all maps and change the Last Stand mechanic.** *Open* - waiting for the brief.
82. **Browser cache still shows Alpha 14.** *Done (0.16.2):* `web/update.js` swaps in new builds.
83. **Badges way too big, covering bases; they must float in the void next to a node, much smaller.** *Done.*
84. **Toggle to hide enemy node unit counts, in options and Debug.** *Done.*
85. **Brawl still doesn't feel like Alpha 11, entering and exiting.** *Done:* Alpha 11's front-door
    route round the platform ring and its single-file-to-three-across column. Needs Daniele's feel check.

## 2026-09-25 - Daniele, visual pass brief (v0.16.4)

86. **Background like Alpha 1.** *Done:* the cloud-city sky, drifting, vignetted.
87. **Better notifications in the UI style.** *Done:* framed, colour-coded, stacked, animated.
88. **Better lighting and textures.** *Done:* violet ambient, warm key, rim light; surface detail.
89. **Vats fill by units; Alpha 11's creatures in the liquid, animated.** *Done:* liquid gauge + residents.

## 2026-09-25 - Daniele, Alpha 17 brief (v0.17.0)

90. **Integrate maps 3.0 (100 maps) in the approved Blender layout.** *Done:* baked by
    `Models/2.0/export_maps_3_0_game.py`, placed by `MapBuilder.build3`, verified by `tests/test_maps3.gd`.
91. **Debug maps D-01..D-09 for testing.** *Done:* same pipeline, last in the map list.
92. **Last Stand: ring logic, relays fall only after their rings, never unconnected platforms.** *Done.*
93. **Brawl units 20 % slower.** *Done* (7.1 m/s).
94. **Brawl: units entering a building clip.** *Done:* bodies shrink and dip into the door, and grow out.
95. **AI: use switches properly; the curve is brutal and all AIs gang up on the human; Alpha 11's five
    levels with scaling aggressiveness.** *Done:* Alpha 11's loop and profiles, rival adjustment, relay
    rules; measured curve 10 / 15 / 50 / 90 / 95 % vs Standard, seat A 30 % of FFA attacks.
96. **Units accelerate on long bridges - speed is always constant.** *Done (0.17.1):* no deck pace factor.

## 2026-09-25 - Daniele, Alpha 18 brief (v0.18.0)

97. **"The maps are waaaay too big for mobile."** *Done:* maps 4.0 (Daniele's new landscape pack, 160 x 80
    frame, max ~21 nodes for 2v2) baked at 1.7 m per unit; a platform spans 5.2 % of the screen width on
    the median map (was 2.9 %). Pocket hops too short for piers are docks.
98. **"Make it a bit more from the top so there's more bird's-eye view, run some test."** *Done:* renders
    at 42 / 50 / 58 / 66 degrees compared; the camera is now 50-74 degrees (most 62-70).
99. **"Different maps might want different camera angle; make sure all nodes and their functions are
    clickable on mobile and that nothing overflows; if some map is not good for mobile flag and remove
    it."** *Done:* the phone-fit probe (`tests/phone_fit.tscn`) measured every map at seven angles on an
    844 x 390 pt phone; each map got its own pitch (`scripts/map_camera.gd`): smallest tap target >= 33 pt,
    no node or badge off screen or under the HUD, no badge collisions. Badges now avoid the HUD; the
    inspector's X is no longer covered. Flagged and removed: D-08 (27 pt at best) and B-30 (deck clashes)
    everywhere; the 3v3 / 2v2v2 maps on phones (crowded; the pack says tablet). Relay symbols fixed on web.
100. **Optimization pass: no stray code, nothing that makes no sense, no errors, smooth, same look.**
     *Done:* audit of every script (112 findings, 110 confirmed, 95 safe - all applied and reviewed);
     draw calls -40 % on 1v1 maps and -67 % on the six-seat stress map at the same view; shield leftovers
     and other dead code removed; bugs fixed (see CHANGELOG 0.18.0). Before / after renders identical.

## 2026-09-25 - Daniele, Alpha 18 phone check (v0.18.0 live)

101. **"All maps are still waaay too big ... the bridge should be like 1/3 of now, game is unplayable."**
     Measured: baked decks were 6.9 / 28.8 / 44.2 m (median, S / M / L) against the kit's honest 4 / 8 /
     12 m - M and L about 3.6x too long. Cause: maps 4.0 draw a deck module as 12 units but nodes only
     ~9 units apart, so no uniform scale fits both the 12 m platforms and short decks; the scale was
     chosen for clearance only and deck length was never checked against the kit (my miss). **Decided
     (Daniele): regenerate the pack at the kit's sizes** ("maps 4.1": 1 unit = 1 m, platform R 6, pier
     1.6, module 4, S / M / L centre-to-centre 19.2 / 23.2 / 27.2, >= 15 between node centres, 160 x 80
     frame); the game bakes it at 1 m per unit with no stretching. Next bake adds a deck-length check.
102. **Maps 4.1 (partial): "remove old ones and start implement these".** *Done (0.18.1):* maps 4.0 removed from the
     game; the 18 maps of 4.1 baked at 1 m per unit with honest decks (4.1 / 8.3 / 12.4 m); tap targets 44-67 pt
     at 58-66 degrees; deck-length check added to test_maps4.
103. **Maps 4.2: "implement them and replace the old ones, then push to live".** *Done (0.18.2):* 20 compact
     maps at the kit's sizes, no plazas, Alpha 11 arena scale; all bake clean; camera 58 degrees, taps 45-66 pt.
104. **"Pick up the main 4 map of the alpha 11, aurora trident and the other 2".** *Done (0.18.3):* A-01 Orbital
     Nexus, A-02 Switchback Foundry, A-03 Aurora Concourse, A-04 Trident Exchange - Alpha 11's own layouts (the
     4.2 maps of those names are new layouts), redrawn at the kit's sizes with honest decks, fair seats, no
     relays; all bake clean, taps 56-88 pt at 58 degrees. Open: relays from the design guide's retrofit plan,
     the duplicate names, Alpha 11's any-vat cannons (OPEN-QUESTIONS 2026-09-26).

## 2026-09-26 - Daniele, 0.18.4 brief

105. **"When a rotating bridge turns all units that are on it are shaken down into the void (centrifugal)."**
     *Done:* rotation flings every line on its turning decks off into the void; animation, toast, AI.
106. **"Deck speed on brawl a bit slower ... reduce by 20% brawl unit movement speed."** *Done:* 5.7 m/s.
107. **"If the borders are gone have the camera zoom in to make it more epic."** *Done:* the view eases onto
     the survivors after each Last Stand drop.
108. **"On brawl units entering the building ... violently shaking toward the door instead of orderly
     entering."** *Done:* stable body identities, continuous pour-in, smooth corners.
109. **"Don't use A B and C but use emblems in the color of the owner; the emblem identifies their race."**
     *Done:* badges, inspector and toasts.
110. **"Don't make all outward rings fall at the same time but one after the other, 5 s apart, following the
     rule for falling bridges."** *Done:* platforms drop one by one, 5 s apart, never leaving an island.
111. **Maps 4.3 classic (20 Mushroom Wars style maps).** *Done (0.18.5):* added as the M group, all clean,
     camera 58 degrees, taps 45-54 pt.

## 2026-09-26 - Daniele, 0.18.6 brief

112. **"A few dark socket connectors; sockets miss the neon stripe on top like normal bridge; same stripe at the
     edge of nodes."** *Done:* mirrored piers lit correctly; neon on every pier and a rim on every platform.
113. **"HUD a bit transparent ... the word final isn't necessary ... fixed size ... never out of the box."**
     *Done:* fixed translucent badges, text fitted and clipped, FINAL gone.
114. **"Camera axis a bit lower when less nodes are present."** *Done:* the Last Stand zoom lowers the pitch.
115. **"An animation for when 2 teams are fighting for a tower and when a tower is conquered and its tier is
     lowered by 1."** *Done:* contest ring and sparks; tier-down sink / rise with a "T3 -> T2" label.
116. **"Laser needs to be made looking good."** *Done:* ribbon laser with core, glow, muzzle flash and impact.
117. **"Last stand reset to be starting at 3 m, bridge alert just 1 sec."** *Done:* 3:00, 1 s warning.
118. **"Neon Delta: the relay remote does nothing."** *Done:* one-state remotes toggle their decks.
119. **"If someone retract a bridge ... they should go even if the bridge is no longer there hence....waterfall."**
     *Done:* the order stands, the vat keeps sending, the line pours off the lip.
120. **"More classic maps to add" (maps 4.4 classic).** *Done:* M-21..M-40, 64 maps.
121. **"Add in game filters for maps like 1v1 2v2 ffa etc."** *Done:* players and type filters on 02 BATTLEFIELD.
122. **"The siege mode instead keeps being... boring and messy."** *Open:* to discuss after 0.18.6.

## 2026-09-26 - Daniele, 0.18.7 brief (after playing 0.18.6 with his girlfriend)

123. **"My gf saw herself blue and me too."** *Done:* room colours, the same on every screen.
124. **"No way to change a player team."** *Done:* JOIN TEAM / host MOVE in the lobby.
125. **"Towers kill enemy blobs from the bottom instead of from the top."** *Done:* kills at the beam's end.
126. **"Time to add armies presets and skills."** *Done:* Skills 2.0, ARMIES menu, dock, effects.
127. **"Goo instead of neons ... add it as a toggle."** *Done:* TERRITORY: NEON / GOO.
128. **"Last Stand always starts from the same node ... start randomly from one of the corners, then the opposite."**
     *Done:* the corner cycle.
129. **"Balancing ... vat power up cost, production speed etc."** *Studied:* neutrals nearly free (payback 6-11 s vs
     27-37 s for upgrades), Ember 68 % / Bloom 54-63 % / Vex 46 % vs NULL, 26 % of Standard matches reach 7:00.
     Preset `b187` built, off; Daniele to decide (and Solar, and the stalemates).
130. **"When a forge is created all units and structures get a 2 sec animation."** *Done.*
131. **"The AI avoids relay bridges and never builds on relays."** *Done:* see the changelog numbers.
132. **"Units stop near a collapsing bridge before jumping; make it seamless, +20 %."** *Done.*
133. **"Vats hard to see, feel different from the map's theme; push the graphics further."** *In progress (0.18.8):*
     vats, structures and environment, plus the depth fog.
134. **"Units should drop down from the vats and join the horde."** *Done.*
135. **"I shouldn't be able to click enemy vault - an empty radial menu appears."** *Done.*
136. **"Relay nodes and special nodes need the pillar."** *Done.*
137. **"Map thumbnails overflow."** *Done.*
138. **"Pillars come from the void ... add a fog or another trick."** *In progress (0.18.8).*
139. **"Brawl is our game; deactivate SIEGE, remove the mode selector."** *Done.*
140. **"Hide the debug tools (options to reactivate)."** *Done.*
141. **"Switch: no delay, units on the bridge have 1 s to clear it then bye bye; retract takes the ground away."**
     *Done:* the relay fall rule.
142. **"UI a bit small on mobile in certain parts; make it consistent, functional, cool, properly sized, modern."**
     *Open (0.18.8).*
143. **"Too many tokens for those few things."** *Noted:* fewer agents, tests once, one contact sheet (memory).
144. **"b187: ok on garrison, Ember at 1.10, Bloom at 1.10, keep Vex; Solar as is."** *Done (0.18.9).*
145. **"Give NULL a power like 1 unit per village for each relay use (or put it in the idea file)."** *Parked:*
     FUTURE-IDEAS §5.
146. **Stalemates: "Very Last Stand: at 6 every ... a node with 2 or 1 connection falls randomly until only 1 node
     is left" - "they drop one by one in the same time span until one is left at 7".** *Done (0.18.9).* The
     three-new-nodes alternative is parked (FUTURE-IDEAS §5).
147. **"Make neutral villages regenerate at the speed of their vat."** *Done (0.18.9).*
148. **"We spent a lot of tokens running simulations ... just start at 6 min."** *Noted:* stage the moment
     directly (`--ff`), never replay whole matches.

## 2026-09-27 - Daniele, open-questions session (0.19.0)

149. **"For now has been shelved so 30 40 80 160 is good but i'd change them slightly: 30/60/120/200."**
     *Done (0.19.0):* new owned vat caps 30/60/120/200 shown; homes start T1 with 1 unit ("they start at
     1"); neutrals start at half their tier's cap and refill up to that ("neutral start at half their
     tier cap and refill up to that").
150. **"Map-placed only"** (T4 upgrade or map-placed?); captured T4s **"Keeps T4."** *Done (0.19.0):*
     owned vats stop at T3 (no T3 -> T4 upgrade); conquest never downgrades a T4.
151. **"Attack + defence"** (forge); the defence half, **"All garrisons −20%."** *Done (0.19.0):* a
     completed forge now also gives its owner's garrisons 20 % less damage, multiplying with Fortify /
     Relay Aegis; cost and the +50 % attack unchanged.
152. **"Build §11"** (team rules); halo tiers, **"Cap share; first to arrive."** *Done (0.19.0):*
     GAME-RULES §11 built - shared garrisons, ownership passes to the ally with the largest garrison on
     the owner hitting zero (tie: first to arrive), EJECT, halo tiers by share of the cap.
153. **"Delay"** (does a relay lock cancel or only delay a pending switch?). *Confirmed as already
     built (0.19.0):* Anchor / Relay Aegis delay a pending switch - the deck moves when the lock ends,
     its riders fall.
154. **"Freeze in last state"** (a remote console falling in the Last Stand). *Done (0.19.0):* its decks
     freeze in their last state instead of snapping back to the first.
155. **"Lines keep you alive."** *Done (0.19.0):* a seat is out only with no nodes, no lines, no monster
     and no stored troops left - the collapse no longer eliminates a seat outright.
156. **"Simply should follow the very last stand rule, team who owns last vat wins" ... "I'd say DRAW
     and we say something funny ... for no one to have it means they didn't even tried ... we can kinda
     call them out" ... "Very Last Stand anyway."** *Done (0.19.0):* 7:00 follows the Very Last Stand -
     the owner of the last platform wins (team modes: the team); a still-neutral last platform is a
     DRAW with a seeded call-out line; the Very Last Stand still runs at 6:00 with LAST STAND OFF.
157. **"Relay retrofits, T3 centres"** (Alpha 11 classics). *Done (0.19.0):* Orbital, Switchback, Aurora
     and Trident each get a relay fitted to their own graph (retracts and a remote); every strategic
     centre now plays as T4 (special nodes are always T4).
158. **"Why would they keep only 6? ... they can build tower or forge or other buildings on it ... it
     is important to hold it ... they don't produce so ... next to be account"** (AI and relay nodes);
     forge/faction accounting, **"Veteran + Expert only."** *Done (0.19.0):* the AI's fixed 6-unit relay
     garrison is gone - relay nodes are valued and built on like any other; Veteran and Expert count a
     defender's forge and faction stats in their garrison estimate.
159. Structures 2.1 numbers: **"Instead of having 3 levels of laser tower we have only this one, we need
     to adjust its power ... give or take half way between current t2 and t3"** (Laser tower);
     **"Yes, as proposed"** (Machinegoon); **"One per player"** (Monster hub); **"Agree as proposed"**
     (monster); **"Up to 3 bridges"**; **"Only falls; node left empty"**; **"Swap, slimmed down"**
     (minions). *Done (0.19.0):* Structures 2.1 built to spec - Machinegoon, Laser tower, Monster hub +
     monster, full-colour slimmed minions (GAME-BIBLE §4, §15).
160. **"Cost price of a tier 1 vat which we never set ... maybe 15"** (Machinegoon <-> vat swap cost);
     **"Yes they can't move only eject"** (allied stored troops); **"Yes forge protects"**;
     **"Yes start again on conquer, this make relay a keep"** (a captured hub restarts its charge);
     **"Change charge to 40 seconds"** (was 90 s); **"Always T4"** (special nodes); **"Cancel it"** (a
     handover cancels the old owner's build); **"Halves both"** (Anchor halves Laser and Machinegoon
     kills alike); **"Everyone, like on bridges"** (the monster kicks friend and foe on the platforms it
     crosses too). *Done (0.19.0):* every one of these 0.19.0 rules-pass answers is built.
161. **"Configurable per faction or global (this is another question i have no answer now)"**
     (cosmetics); rejected recoloured skins - **"Just same skin with different texture, I want
     completely different"** - and alt faction vats - **"No need for alt faction vat skins."**
     *Done (0.19.0):* cosmetics built per faction for now, all unlocked while testing; 69 distinct-model
     skins across the vat, Machinegoon, Laser, Forge and Monster hub families plus one alternate monster
     per faction - no recolours, no alt faction vats.
162. **"The relays switch is clicked by double tapping relays, since we have no upgradable buildings
     there that need that touch command."** *Done (0.19.0):* double-tapping an owned relay now fires
     its SWITCH directly; double-tap on a common node is still UPGRADE.
163. **"Add some visibility to the buttons / models of the relays."** *Done (0.19.0):* the SWITCH button
     carries an accent colour, the relay's own kind symbol and a ready ring; relay badges show a ready
     cue; relay towers glow when ready, dim while cooling down and flash during the warning.


## 2026-09-27 - Daniele, the interactive tutorial (0.19.1)

164. **Lessons: "8 + final match"**, **forced on first launch, skippable**, a **Syndicate handler** ("maybe a neutral one
     would be better then if we want we do per faction later"), the first match **ends with a scripted relay kill**,
     **new tutorial maps, one per lesson**, **half speed** at the relay prompt, a **fixed Surge + Demolish** loadout.
     *Done (0.19.1):* TUTORIAL-DESIGN.md §3 / §10.
165. **Gating: "certain actions/options are hidden until tutorial reach them ... skill appear only when the tutorial
     reach there same goes for all parts and actions".** *Done (0.19.1):* `Hud.reveal` per lesson.
166. **Reward: "unlock a cosmetic for completion of all tutorials and later when we will have it gates ranked online
     play"**, then the **Graduate vat**. *Done (0.19.1):* the Graduate vat unlocks in ARMIES; the ranked gate waits for ranked.
167. **"machinegoon go on vat lessons ... while monster laser (no more called cannon) and forge go with relays".**
     *Done (0.19.1):* L2 and L6.
168. **Keep the lesson maps numbered T-03..T-10** (T-01 / T-02 stay as they are).

## 2026-09-27 - Daniele, 0.19.1 playtest (0.19.2)

169. **"tutorial veeeeery unpolished and messy".** *-> tutorial session (0.19.3).*
170. **"monster hub doesn't show area of attack ... sending of monster is not clear, i suggest when
     monster ready ... an icon that appears on top of it and now you can select destination".**
     *Done (0.19.2):* a pulsing icon over a ready hub; tap it to light the reach area (nodes within 3
     decks), tap a lit node to launch; the reach also lights when the hub is selected; LAUNCH in the
     inspector still works.
171. **"machinegoon are i think too big and when they shoot it looks weird as the enemies are under
     them".** *Done (0.19.2):* Machinegoon scaled to 0.65 (Spitter x1.45, Pepperbox x1.3), muzzle
     raised to ~1.15 m above the deck so the stream arcs onto the line.
172. **Last Stand lesson clock / one faction in the tutorial / last tutorial map eternal.**
     *-> tutorial session (0.19.3).*
173. **"your color the faction one is not clear what it represent".** *Done (0.19.2):* the FACTION
     colour chip now shows the faction's emblem and a caption while picked.
174. **"rivals ... I suggest to simply remove the option or allow to pick the enemy for each slot".**
     *Done (0.19.2):* chosen - per-seat rival faction chips (default RANDOM, no duplicate factions
     while any remain), replacing the single rival-faction picker (`Sim.resolve_factions`).
175. **"difficulty buttons aren't spaced properly".** *Done (0.19.2):* the DIFFICULTY row is now
     evenly spaced.
176. **"skills needs to have their cooldown as if they just got used on game start".** *Done (0.19.2):*
     every active and map skill starts a match on full cooldown (`Rules.SKILLS_START_ON_COOLDOWN`);
     ultimates still charge from 0.
177. **"destroy skill cooldown is too long switch to 1.5s".** *Done (0.19.2):* chosen - the reading is
     Demolish's fall delay, not the skill's own cooldown: a Demolished deck now falls 1.5 s after the
     cast (was 3 s).
178. **"surge i think needs to increase the speed of troops moving and entering a structure more".**
     *Done (0.19.2):* chosen - +75 % speed (was +50 %) and double door rate (`Sim.door_mult(h)`,
     pour-in included).
179. **"on mobile the shortcut in the top right of the skill shouldn't appear".** *Done (0.19.2):* the
     1/2/3 keyboard-shortcut badge no longer shows on phones.
180. **"the 3 skills should have their border in different color based on the type".** *Done (0.19.2):*
     the dock's three slots are bordered and labelled by skill type (Okabe-Ito sky blue / green /
     orange).
181. **"top left HUD ... is not fixed it keeps moving also i think should be centered ... for
     multiplayer you'd want to see what each player is doing, rethink it".** *Done (0.19.2):* the top
     bar is rebuilt fixed and centred: the clock in the middle, one chip per seat with emblem +
     strength (monospace digits), you first, out seats greyed, teammates grouped.
182. **"the enemies destroyed me and i'm still able to see the match ... if you lose you can go back to
     menu or keep spectating".** *Done (0.19.2):* a YOU'RE OUT panel offers SPECTATE / MAIN MENU
     (online: LEAVE ROOM) instead of dropping a beaten player out of the match.
183. **"skins don't look implemented and goo/neon should be in the choice of cosmetic (as general core
     one maybe)".** *Done (0.19.2):* ARMIES cosmetic picks show a turning 3D preview; a new CORE · ALL
     FACTIONS row holds TERRITORY NEON / GOO, moved out of OPTIONS.
184. **Relay-free spelling: "its machinegoon correct and tell other session".** *Done (0.19.2):*
     Machingoon -> Machinegoon replaced everywhere (ids, action names, Rules keys, kit files); old
     spellings accepted for one release.
185. **Tutorial vocabulary request (node, deck, units, line, drop).** *Done (0.19.2):* player-facing
     text now says node / deck / Laser tower / Machinegoon consistently ("a node drops every N s",
     "RING N DROPPING · next node in N s", "off the deck", "Out of reach - up to N decks", skill
     texts).

## 2026-09-27 - Daniele, 0.19.1 tutorial playtest (0.19.3)

186. **"tutorial feels veeeeery unpolished and messy, also we need to standardize the language used and start it by naming
     what's what, also no trace of the handler just flat text".** *Done (0.19.3):* one vocabulary, L0 THE CITY, Dr. Vesk on
     screen, every step reviewed at phone size.
187. **The Last Stand lesson says 3:00 / 6:00 but the clock doesn't jump.** *Done (0.19.3):* the clock is set when each starts.
188. **One faction for the whole tutorial ("I suggest using vex or bloom") - VEX.** *Done (0.19.3):* rival EMBER, L9 too.
189. **The last map's neutrals were all at max (endless) and it switched faction.** *Done (0.19.3):* 10 / 15 / 25 / 40, capped; VEX.
190. **Handler "Dr. Vesk"; L7 gap 15 s; L9 neutrals as proposed; the Graduate vat remodelled if not pleasing.** *Done (0.19.3):*
     v2 by the Skin Designer (ivory, brass, crown, laurel crest).

## 2026-09-27 - Daniele, a real server for friends (0.20.0)

- "for this game ... we need to think about a real server also so i can have freinds playing.... end goal is put on
  android and apple store soooo... something that works for that" - *Done in two stages:* 0.19.0 routes every room
  through a room server (Vultr, Singapore: "my friends are in asia"); 0.20.0 moves the match onto that server
  (a headless copy of the game per room, the creator is the room owner), so no phone hosts. Accounts, leaderboards and
  currency: the "Leaderboard, progression, and currency" session (Supabase), with results written only by the server.
- "will we be able to improve game performance having now a server? as i noticed before some slowing" - *Answered:*
  mostly no; the stutter on camera moves and falling nodes is the device drawing the scene. A measured graphics pass
  (kit meshes, batching, cheaper fall effects, dynamic resolution on phones) is its own item (NEXT-SESSION).
- Domain: waits for the game name (Daniele: "i need to decide game name before moving forward"); until then the
  server answers at 45-32-126-20.sslip.io.

## 2026-09-27 - Daniele, progression and currency (0.20.1)

- "Scrap and Syndicate Chips are my choices" - *Done:* SCRAP (free) and SYNDICATE CHIPS (premium), both shown from
  day one (MAIN card, PROFILE, results).
- "i like the reward you mentioned but i d lower skill cost is mobile so i d say skill cost to 1250 scraps" - *Done:*
  a skill costs 1 250 SCRAP; the match rewards stay as proposed (PROGRESSION-DESIGN §9).
- "premium currency we can award for weekly and progression but in small amounts" - *Done:* 10 chips per weekly
  challenge, 25 every 5th level.
- "agree on the all open until lock switch" - *Done:* `Rules.UNLOCK_ALL_TESTING` keeps everything open; OPTIONS > TEST
  SWITCH · LOCKS previews the locked game for a session.
- "start with 2 free skills and as a bonus for each tutorial map we give some scrap so that a 3 skill can be unlocked
  once done tutorial" / "the 2 used in the tutorial surge and destroy bridge" - *Done:* Surge + Demolish free; lessons
  1-9 pay 140 SCRAP each (1 260).
- Faction vat by play: online + Veteran / Expert AI wins; easy AI pays XP only; resets 00:00 UTC - *Done* as chosen.
- Sign-in: "their google play account or apple game account and maybe leave an option for those downloading via apk
  or other way to connect with a personal account" - *Planned* (PROGRESSION-DESIGN §7): accounts come next, after this
  offline-first release.

## 2026-09-27 - Daniele, tutorial notes and a phone emergency (0.20.2)

191. **"oftent the focus only highlight the target but obscure the towers that needs to send".** *Done (0.20.2):* send
     steps light their sending nodes; dim 42 %.
192. **"since sometimes order might be short of a few troops or the user might be mistake amount sent it can somewhat break
     the tutorial".** *Done (0.20.2):* the director tops up and asks for a 100 % retry; TRY AGAIN only for real losses.
193. **"relay map is too fast make the time slow when the user needs to activate the relay".** *Done (0.20.2):* 0.25x from
     ~2 s before the deck, held until the fire; slower rival lines in L4 / L5.
194. **"emergency this is what my gf see" (giant menu buttons on her phone).** *Done (0.20.2):* menu pages rebuild when a
     resize changes the phone sizing (built in portrait / mid-rotation). Not yet confirmed on her phone.


## 2026-09-27 - Daniele, first online playtest of 0.20.0 (0.20.3)

195. **"it lags and this time wasn't graphic related but connection....how come?"** (jerky movement, Wi-Fi + mobile data).
     *Done (0.20.3):* 20 Hz snapshots on an even clock, a 120 ms playout buffer, extrapolation and blended corrections in
     server rooms (freezes 10 % -> 1.2 %, jumps -> 0 on simulated mobile data).
196. **"i couldn't figure how to send the monster... when its ready to launch you click on it, the guided send (where you see
     all targets lights up) and you click and it goes... done".** *Done (0.20.3):* tapping a ready hub / its monster / the icon
     arms the guided send (it used to open the inspector).
197. **Machinegoon "look way too small; make it look as big as the other structures but make sense"** (via Skin Designer), then
     "Yes, rebuild both" (Spitter, Pepperbox). *Done (0.20.3):* v2 models with low barrels at full scale.
198. **A server room defaulted to T-01 "First Steps" - Daniele: "Hide T-01 / T-02 too".** *Done (0.20.4):* every T- map is
     tutorial-only (`MapPool.TUTORIAL_ONLY`): never on 02 BATTLEFIELD, in rooms, rematches or the AI test pools; the menu /
     room default is now A-01 Orbital Nexus; the tutorial's first match still loads T-02 by path.

## 2026-09-27 - Daniele, the campaign (0.20.4 preview)

199. **"I like A + C"** (the city from above as the campaign map + the Descent under it), **"dark comedy"**, **"linear with
     optional side nodes"**, **"for now no coop campaign"**. *Done (0.20.4 preview):* CAMPAIGN-DESIGN §0; the VEX campaign
     on a 3D district map, 10 main + 3 side missions.
200. **"one campaign per faction (with unlock of faction vats as bonus so we already have it)"** / **"second way to get them
     either pay, play pvp or do the campaign"**. *Done (0.20.4):* finishing VEX unlocks the VEX vat through Progression,
     beside the price and the 25 wins; the other factions show LATER.
201. **"1 to 3 stars just for achievement but, if 3 stars + optional objective you get an amount of ingame currency"** /
     **"yes same run"** / **"yes currency reward is one off per mission"**. *Done (0.20.4):* stars kept per mission; 150 /
     200 / 300 SCRAP once, only for 3 stars + the objective in one run (sizes await his yes).
202. **The finale twist (the vats have been eating the city's supports) - "actually sound cool"**. *Done (0.20.4):* 10 Root
     Cause.
203. **"try continuing the part of your work you can do without the maps"**. *Done (0.20.4):* everything but the mission maps,
     which play on placeholder maps until the Game map builder builds them from `02 Maps/campaign-vex-briefs/` (Alpha 22-23).
204. **Star rules: "yes but gotta see if make sense"**. *To test* on the phone (TO-TEST, 0.20.4).

## 2026-09-27 - Daniele, accounts and match history (0.20.5)

- Supabase: "Yes, create it (Recommended)" - *Done:* project ooze-syndicate (free, Singapore).
- Sign-in: guest + email link + Google on web / APK - *Done* (Google waits for the dashboard provider).
- "Keep the account's" when signing in on a device with its own progress - *Done* (tested live: account wins).
- First leaderboards: weekly challenge points + wins this season - *Done:* WINS THIS SEASON; weekly challenge points
  next (needs server-checked challenges).
- MATCH HISTORY: "Yes, in 0.20.5" (via the Architect) - *Done:* PROFILE > HISTORY.
205. **"the current structure node by node doesn t allow for much dynamic its likely you tend to go node by node and last stand often cuts relays usage making them always kinda useless end game if not for structure... we need to tackle that in the map maker but i love the map for the campaign looks cool".** *Decided (map rules N10 two lanes, N11 short corridors, N12 relays on the main routes, L05 a relay in the survivor ring; OPEN-QUESTIONS "Map dynamics"); applied at the map rebuild, Alpha 22-23.*

206. **"make the text more fun dr dex is a bit flat".** *Done (0.20.6):* Dr. Vesk speaks in the campaign's dark-comedy house style
     (CAMPAIGN-DESIGN §1): the instruction first, then one short joke at most; 59 lines (TUTORIAL-SCRIPT draft 3).
207. **"remove the number on top of units line - is not readable and makes noise; also too many notifications and many
     notifications cover the map; all notifications should be top right and last stand notification shouldn't cover the
     screen while player plays; also remove all notices of things like send and capture - better is in game text coming
     out of the conquer place or smt like that - right now they distract too much and cover a lot of screen real
     estate".** *Done (0.20.6, "HUD declutter"):* the moving Label3D over a horde's line is gone (node badges still show
     counts); toasts moved to a small top-right column under the top bar and PAUSE, never over the map centre, capped at
     2 and holding 1.8 s instead of 3; dropped the routine toasts for your own accepted orders, captures, VERY LAST
     STAND / node-falls-in-Ns / relay-switches (the status line and the node's own danger symbols already show these),
     and battle noise (fling/fall) - kept skill casts against you, a monster launched at you, forge lost, eject, a
     silent handover, refusals and online events; captures/losses now play as a short rising "+ CAPTURED" / "LOST" label
     at the node instead (tier-down's "T2 -> T1" already worked this way).

## 2026-09-27 - Daniele, Google sign-in set up (0.20.7)

- Daniele (via the Architect): the Google OAuth consent screen, a Web client and the Supabase Google provider are done -
  *Done:* 0.20.7 fixes the web build's gzip bug that kept the Google buttons greyed; a full Google sign-in waits for
  Daniele (his account must be a Test user while the Google app is in Testing).

## 2026-09-27 - Daniele, no email sign-in (0.20.8)

- "if they sign in i'd like them not to have to verify email, its a game why would they want to do that for a mobile game,
  also later auth will be on app game and android game so this step is useless" - *Done:* ACCOUNT = guest + Google + rename.

## 2026-09-27 - Daniele, rename on the phone (0.20.10)

- "rename doesn't allow for chat input" / "fix the rename on my mobile, no keyboard opens to input" - *Done:* on the web
  NAME / RENAME open a native text field that raises the phone keyboard (checked in touch emulation, not on a real phone).

## 2026-09-27 - Daniele, the name keyboard on Android (0.20.11)

- "keyboard still doesn't appear for player name" - *Done:* the NAME box is a real HTML field the tap lands on (checked
  in touch emulation, not on a real phone).

## 2026-09-27 - Daniele, 0.20.10 / 0.20.11 notes (0.20.12)

208. **"instead of a platform every 5 seconds, we do every 20 i think it makes it more fair"** -> "Aim for 20 s, fit the time".
     *Done (0.20.12):* adaptive drop gap, 8-20 s, median 20 s across the pool.
209. **"on the main screen a guide on how to do this [add to home screen] so new users can figure it"**. *Done (0.20.12):* INSTALL THE GAME.
210. **Rematch "either wasn't working or interface is crooked as it just look like it reloads and say 1 player ready"**.
     *Done (0.20.12):* AI fills a bigger rematch mode; the ready state names who is ready.
211. **"some stutter here and there seems but manageable"**. *0.20.12:* a CONNECTION line in PAUSE to tell network stalls
     from phone frame rate.

## 2026-09-28 - Daniele, online co-op playtest of 0.20.11 / 0.20.12 (0.20.13)

212. **"rematch works we tested"** - confirmed live (0.20.12).
213. **"in coop play the halo of the building in the color of the ally wasn't working"** / "i sent troops to her node and except the
     count going up i couldn't see any other indicator". *Done (0.20.13):* per-ally coloured rings, your share coloured on the badge.
214. **"last stand still fills the whole screen"**. *Done (0.20.13):* the centre banner became a toast.
215. **"notification in top right are impossible to see move to top left"**. *Done (0.20.13).*
216. **"in our match last stand was still 5 sec"**. *Explained:* that room ran 0.20.11 (created before 0.20.12 reached the server).
217. **"in leaderboard my gf doesn't appear even if we won a match playing online together"**. *Explained:* the co-op round ran in a
     browser-hosted fallback room (both server slots were held by test rooms), unranked by design; now shown as UNRANKED, and test
     rooms give way to real players.
218. **"in coop play the ai sucks"** (the AI enemies are too easy). *Open:* waiting on Daniele's choice of approach.
219. **"lag still a major problem"** - the PAUSE line showed low fps. *Alpha 21 optimization started.*

## 2026-09-28 - Daniele, Alpha 21 (0.21.0)

220. **"i see the graphic has become like minecraft ... i hope you are not reducing the graphic of the game"** (watching a test
     window). *Done (0.21.0):* the default look is unchanged on desktop and sharper on phones (the old 75 % phone render scale was
     the blocky cause); savings come from batching, not resolution. "Full resolution, check the heat".
221. **Light models "Phones only"** - coming in the next Alpha 21 build (light set on phones, today's full models on desktop).

## 2026-09-28 - Daniele + cousins, 0.22.0 (answered in 0.22.1)

222. **"laser tower is waaaay too powerful"**, Machinegoon too. *Done (0.22.1):* Laser 32 -> 19 per burst, Machinegoon 2 / 3.5 / 5 -> 1.6 / 2.8 / 4.
223. **"attack radius limited to 1 node"** (the monster). *Done:* MONSTER_REACH 1; the monster lesson launches at the next node.
224. **"last stand starts too early push it to 4 minutes"**. *Done:* 4:00 (Very Last Stand stays 6:00). Note: on the biggest maps the ring
     collapse now runs ~20 s past 6:00 at the 8 s minimum gap - open question for Daniele (OPEN-QUESTIONS).
225. Rotors used as "meat grinders". *Done:* rotation relays cool down 10 s (others 5 s).
226. Rooms not closing when players leave; LEAVE ROOM invisible; co-op AI capturing allies; NULL decoys visible to all. *Done:* rooms close
     30 s after the last player, LEAVE ROOM is a framed button. *Open (0.22.2):* co-op AI vs allies, NULL decoys (⚡ Powers), upgrade-ready arrow, ally halo.
227. **"when you go in leaderboard on mobile buttons to go back don't work, check all buttons"** (2026-09-29, on 0.22.0). *Done (0.22.1):* the
     meta pages' BACK (01d3731, missed by 0.21.12). *Open:* 🧩 UI sweeps every button on a phone build after 0.22.1 is live.
