class_name Kit3Relay
extends Node3D
## KIT3 RELAY MECHANISMS (0.30.4, relays r1 by the designer, Models/2.0/export-relays-r1/CONTRACT_Relay*_r1.json): the painted
## retract / switch / rotation pieces on the game's relay bridges. VIEW ONLY: the game's own motions (Fx._relay_motion: the retract
## slides its decks home, the switch lifts its drawbridge, the rotation swings its deck) stay as they are; this node reads the decks
## every frame and moves the mechanism's pivots with them (contract: retract stages slide by dx and hide, rams shorten; the switch
## honeycomb dissolves; the rotor's ROTOR_turn turns with the swing deck, ROTOR_jaws at the far end). Their neon is OS_State: the
## relay's state colour (Fx._relay_look), as the old gates' symbols.
## Fit: the designer built them on the demo spans (retract decks from 7.66 m out, 13.95 m; switch collars 13.61..26.39 m); the art is
## stretched along the bridge so those spans cover this bridge's deck (Daniele's open question on lengths stays: report).

const RETRACT := {"x0": 7.66, "len": 13.95}
const SWITCH := {"x0": 13.61, "len": 12.78}
const RETRACT_MOVE := {             # contract extended_to_retracted: pivot -> [dx, hide, len_ext, len_ret]
	"RETRACT_stage0": [-3.402, true, 0.0, 0.0], "RETRACT_stage1": [-7.402, true, 0.0, 0.0],
	"RETRACT_stage2": [-11.402, true, 0.0, 0.0],
	"RETRACT_ram_s0": [0.0, false, 4.05, 0.167], "RETRACT_ram_s1": [-3.883, false, 4.05, 0.167],
	"RETRACT_ram_s2": [-7.767, false, 4.05, 0.167]}
const ROTOR_JAWS_X := 31.963

var kind := ""
var art: Node3D
var decks: Array = []               # retract / switch: this bridge's deck nodes; rotation: [[decks, far_len]] per controlled bridge
var bases: Array = []               # their build transforms (vis edge_base)
var slide_len := 1.0                # retract: the slide Fx plays (sim modules x S), metres
var toward := Vector3.ZERO          # retract: world direction of the slide (toward the relay)
var _piv := {}                      # pivot name -> [Node3D, base position, base scale]
var _last := -1.0


static func bridge(kind_: String, at: Vector3, dir: Vector3, gap: float, decks_: Array, bases_: Array) -> Kit3Relay:
	## A retract / switch mechanism on one relay bridge: origin = the deck start at the relay end, +X along the bridge to the far end.
	var r := Kit3Relay.new()
	r.kind = kind_
	r.name = "Kit3Relay_%s" % kind_
	r.position = at
	r.rotation.y = Rules.heading(dir)
	var fit: Dictionary = RETRACT if kind_ == "retract" else SWITCH
	r.art = Slots3.kit3_art("RelayRetract" if kind_ == "retract" else "RelaySwitch", true)
	var sx := maxf(gap, 1.0) / float(fit["len"])
	r.art.scale = Vector3(sx, 1.0, 1.0)
	r.art.position.x = -float(fit["x0"]) * sx
	r.add_child(r.art)
	r.decks = decks_
	r.bases = bases_
	r.toward = -dir
	r._grab()
	return r


static func rotor(at: Vector3, swings: Array) -> Kit3Relay:
	## The rotation relay's rotor at its node centre; swings = [[decks, far_len]] of the bridges it turns.
	var r := Kit3Relay.new()
	r.kind = "rotation"
	r.name = "Kit3Relay_rotation"
	r.position = at
	r.art = Slots3.kit3_art("RelayRotor", true)
	r.art.scale = Vector3.ONE * Slots3.k(true)
	r.add_child(r.art)
	r.decks = swings
	r._grab()
	return r


func _grab() -> void:
	for nm in RETRACT_MOVE.keys() + ["SWITCH_honeycomb", "ROTOR_turn", "ROTOR_jaws"]:
		var nd := Slots3._find(art, nm)
		if nd:
			_piv[nm] = [nd, nd.position, nd.scale]


func _process(_dt: float) -> void:
	match kind:
		"retract":
			_retract()
		"switch":
			_switch()
		"rotation":
			_rotation()


func _first_deck() -> Node3D:
	for d in decks:
		if is_instance_valid(d):
			return d
	return null


func _retract() -> void:
	## s: 0 = extended (decks home), 1 = retracted (slid in, or hidden at rest)
	var d := _first_deck()
	var s := 1.0
	if d != null and d.visible and not bases.is_empty():
		s = clampf((d.position - (bases[0] as Transform3D).origin).dot(toward) / maxf(slide_len, 0.01), 0.0, 1.0)
	if absf(s - _last) < 0.002:
		return
	_last = s
	for nm in RETRACT_MOVE:
		if not _piv.has(nm):
			continue
		var p: Array = _piv[nm]
		var nd: Node3D = p[0]
		var mv: Array = RETRACT_MOVE[nm]
		nd.position = (p[1] as Vector3) + Vector3(float(mv[0]) * s, 0, 0)
		if bool(mv[1]):
			nd.visible = s < 0.97
		elif float(mv[2]) > 0.0:
			nd.scale = Vector3((p[2] as Vector3).x * lerpf(1.0, float(mv[3]) / float(mv[2]), s), (p[2] as Vector3).y, (p[2] as Vector3).z)


func _switch() -> void:
	## lift: 0 = the bridge is down (honeycomb assembled), 1 = raised / gone (honeycomb dissolved)
	var d := _first_deck()
	var lift := 1.0
	if d != null and d.visible and not bases.is_empty():
		var a := (bases[0] as Transform3D).basis.x.normalized()
		var b := d.transform.basis.x.normalized()
		lift = clampf(a.angle_to(b) / deg_to_rad(40.0), 0.0, 1.0)
	if absf(lift - _last) < 0.002 or not _piv.has("SWITCH_honeycomb"):
		return
	_last = lift
	var p: Array = _piv["SWITCH_honeycomb"]
	var nd: Node3D = p[0]
	var k := 1.0 - lift
	nd.visible = k > 0.02
	nd.scale = (p[2] as Vector3) * Vector3(maxf(k, 0.02), maxf(k, 0.02), maxf(k, 0.02))


func _rotation() -> void:
	## ROTOR_turn points where the swing deck points now; ROTOR_jaws sit at that bridge's far end.
	if not _piv.has("ROTOR_turn"):
		return
	for sw in decks:
		var list: Array = sw[0]
		for d in list:
			if is_instance_valid(d) and (d as Node3D).visible:
				var bx: Vector3 = (d as Node3D).global_transform.basis.x
				var yaw := Rules.heading(Vector3(bx.x, 0, bx.z).normalized())
				var turn: Node3D = _piv["ROTOR_turn"][0]
				turn.global_rotation.y = yaw
				if _piv.has("ROTOR_jaws"):
					var jw: Node3D = _piv["ROTOR_jaws"][0]
					jw.position.x = float(sw[1]) / Slots3.k(true)
				return
