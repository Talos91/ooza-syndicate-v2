class_name GooTone
extends RefCounted
## GOO = BODY, NEON = SIGNAL (Daniele 2026-11-12 on the calm pass: "at the very least should tone down goo color as per the new
## models"; with UI designer 4: "the goo is the body, the neon is the signal"). Every place goo shows - transport tubes, pits,
## the conquest hologram's fill, vat liquid and ooze, swarms / rivers / falling bodies, the SEND tank, the skill vessels - takes the
## owner's FACTION body tone sampled from the approved unit line-up (R1G-lineup-APPROVED), not the bright neon / seat hue.
## Neon (platform rims, HUD neon, selection rings, badges, score pills, unit accents) is unchanged.
## Dev: --goo-neon = 0.24.1's goo (the before shot).

const TONE := {   # unit art goo (was: current neon)
	"vex": Color("#267193"),     # was #00E5FF
	"ember": Color("#E76414"),   # was #FF742B
	"solar": Color("#E4B14E"),   # was #FFD35A
	"bloom": Color("#7DAF2E"),   # was #9CFF18
	"null": Color("#A91A56"),    # was #FF2BC2
}
const LIQUID_LIFT := 0.12        # vat / tank liquids: the median samples are shadowed, lift the mid-tone (designer: ~10-15 %)
# NEUTRAL VAT GOO (Daniele 2026-12-02 on the 0.30.6 light + material shots: neutral vats' goo too dark, "neutral goo must be the
# LIGHT GREY"): an unowned vat's liquid (Scenery) and its other goo surfaces (Mats.ooze_neutral) take this light grey, not the
# near-black ooze_neutral / the pits' darker NATIVE_GRAY (pits and tubes keep NATIVE_GRAY).
const NEUTRAL_LIQUID := Color(0.74, 0.76, 0.8)

static var on := not ("--goo-neon" in OS.get_cmdline_user_args())
static var factions: Dictionary = {}   # seat -> faction (main sets it once the Sim is set up)
static var human := "A"


static func of_faction(f: String, fallback: Color) -> Color:
	if not on or not TONE.has(f):
		return fallback
	return TONE[f]


static func of_seat(seat: String, fallback: Color) -> Color:
	## ONE MAIN COLOUR (Daniele 2026-12-02 on 0.30.6: "goo/units/ai/troop count/halo etc all one main color, whatever the player
	## pick, default is the race color"): a seat's goo IS its seat colour (Rules.seat_color: the colour choice, default the
	## faction colour, the colour-blind palette, the room hue). Supersedes the 11-15 rule "goo = faction body tone (TONE)".
	## `fallback` for no seat or --goo-neon (the dev before-shot switch).
	if seat == "" or not on:
		return fallback
	return Rules.seat_color(seat)


static func liquid(seat: String, fallback: Color) -> Color:
	## A vat's / tank's liquid: the seat colour itself (0.30.7: no LIQUID_LIFT, the same colour as the neon, digits, units).
	return of_seat(seat, fallback)


static func mine(fallback: Color) -> Color:
	## The local player's goo (HUD: SEND tank, skill vessels), lifted like a liquid.
	return liquid(human, fallback)
