# The viewport rule (foldables and every other screen)

📱 Foldables worker, 2026-12-14. Daniele, 12-14: "you need to implement a fix for new foldable phones so its playable especially
samsung one of the last 2 generations and in general some kind of rule that scales interface and map so its at least playable".

Numbers: `scripts/rules.gd` "VIEWPORT RULE". Logic: `scripts/view_fit.gd` (`ViewFit`). Web overlay: `web/fullscreen-gate.js`.
Test: `tests/test_viewports.gd` (headless, `-s`).

## The rule

The screen's size in CSS px (= pt) as it is held decides everything. No brand detection.

1. **Upright phone** (height / width > `VIEW_PORTRAIT_MAX` 1.30): the TURN YOUR PHONE SIDEWAYS card, as before. A book foldable's
   near-square inner screen (Fold6 / Fold7 about 1.1 : 1) is not upright: it plays either way up. Before this rule anything over
   1.05 : 1 was blocked, which included the Fold held as a book.
2. **Too small** (width < `VIEW_MIN_W_PT` 600 or height < `VIEW_MIN_H_PT` 300): a SCREEN TOO SMALL card ("Unfold your phone, use its
   main screen or go full screen"). This catches the Flip cover screens (about 316 x 349 and 360 x 374). Below these sizes the HUD
   cannot stand at its smallest factor, or node taps fall under the 33 pt phone-fit floor.
3. **Everything else plays**:
   - **HUD (style P1)**: one factor `k` for every piece, so the look stays the same and only the size changes. `k` comes from the
     screen's short side (`UiKit.hud_k_for`): 1.0 on phones 375 to 500 pt tall, smaller below 375 pt, larger above 500 pt up to 1.6.
     It is capped by the room the HUD needs: the top bar plus the two keys across half the width, and the three-plate skill rail
     down the height. It never goes under 0.8. On big screens the HUD stops growing where
     302 pt either side of the middle still clear the keys (Fold7 inner 1.37, Fold6 inner 1.35). The unit portraits on the bar's ends
     (81 pt wide, 2026-12-25; the AI screens left the bar) get narrower, down to 57 pt, near a key (HudP1.face_over). Before this rule the P1
     HUD ignored the factor: the third skill plate ran off a 323 pt cover screen, and an AI screen sat on PAUSE at 728 pt wide.
   - **Map**: the 3.0 start camera (Board3) keeps lab4's locked distance (74.5) and moves back only when the start view (rims and
     tower tops) would overflow the pit. It is then centred in the pit by the existing lens shift. When it backs off, the painted
     pit widens across the ground (x, z only) just enough to reach every screen edge (Pit3D.cover_scale), so no black shows past
     the floor bed. Before this rule the distance was
     fixed, so a near-square inner screen cut about 40 % of every map off at the sides.
   - **The in-match hint** (hud.gd rotate_hint) follows the same rule: no "Rotate your phone" on a near-square screen.
   - **Menus**: unchanged. The 1280 x 720 page still fits by its smaller side (Menu._fit).
4. **Resizing** (fold, unfold, rotate) re-applies everything: `main._on_resized` rebuilds the HUD when its px per pt moves and re-fits
   the camera. The web page re-checks the cards on resize and orientationchange.

The reference phones (812 x 375 and 844 x 390) are unchanged: HUD factor 1.0, portraits at full width, camera 74.5 on every POOL3 map.
`test_viewports` checks this.

## Screens checked (CSS px; emulation and arithmetic only, never a real device)

| Screen | CSS as held | Source / DPR | State |
|---|---|---|---|
| Galaxy Z Fold7 inner | 1092 x 984 and 984 x 1092 | 1968 x 2184 @ 2.0 (yesviz, unverified) | play |
| Fold7 inner at DPR 3 (larger display-size setting) | 728 x 656 and 656 x 728 | INFERRED | play |
| Galaxy Z Fold6 inner | 1080 x 928 and 928 x 1080 | 1856 x 2160 @ 2.0, INFERRED | play |
| Fold7 cover | 840 x 360 (360 x 840 upright) | 1080 x 2520 @ 3.0, INFERRED | play (upright: turn) |
| Fold6 cover | 792 x 323 | 968 x 2376 @ 3.0, INFERRED | play |
| Galaxy Z Flip7 main | 840 x 360 | 1080 x 2520 @ 3.0 (yesviz 360 x 840) | play |
| Galaxy Z Flip6 main | 880 x 360 | 1080 x 2640 @ 3.0, INFERRED | play |
| Flip7 cover | 316 x 349 | 948 x 1048 @ 3.0 (Samsung developer forum) | too small |
| Flip6 cover | 360 x 374 | 720 x 748 @ 2.0, INFERRED | too small |
| Control phone (19.5:9) | 844 x 390 | iPhone 13/14 class | play, unchanged |

The sweep also checks aspects from 1:1 to 2.6:1 at short sides from 320 to 1000 (and near-square screens upright). Every size
that plays keeps the HUD on screen with nothing overlapping, keys at least 33 pt, every POOL3 map's start view inside the pit, and
node taps at least 33 pt.

Samsung's display-size setting changes the DPR, and with it the CSS size. The game reads the size at run time, so the rule follows
whatever the device reports.
