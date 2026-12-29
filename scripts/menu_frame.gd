class_name MenuFrame
extends Control
## WHAT STANDS while menu pages change (Daniele 2026-12-28: "the others should just show different bars"): the pipes at the sides, the header, the
## bottom bar with PLAY. A page asks for its parts while it is built (PageI5.bar / top / sides); a part that is already there exactly like that is
## left alone, one that differs (another lit key, a new title) is drawn anew in the same frame, one nobody asks for fades out with the old page.
## Menu keeps it between the room and the page, laid out like the page (Menu._lay).

const ORDER := ["side", "top", "bar"]
var parts := {}                                       # name -> {sig, node}
var asked := {}                                       # name -> true: what the page being built uses
var calls := []                                       # its requests, to repeat them when a kept page comes back


func _init() -> void:
	name = "MenuFrame"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func begin() -> void:
	asked = {}
	calls = []


func part(which: String, p: PageI5, sig: String, draw: Callable) -> void:
	var o := p.o
	calls.append(func():
		var keep := p.o
		p.o = o
		draw.call(p)
		p.o = keep)
	asked[which] = true
	sig = "%s|%s|%s|%.4f|%s|%s" % [sig, p.o, p.size, p.u, p.page, p.full]
	if parts.has(which):
		if parts[which]["sig"] == sig:
			(parts[which]["node"] as Control).modulate.a = 1.0
			return
		_drop(which)
	var node := Control.new()
	node.name = "Frame_" + which
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size = p.size
	add_child(node)
	var q := PageI5.new()
	for v in ["m", "u", "o", "size", "page", "full", "tight"]:
		q.set(v, p.get(v))
	q.st = MenuBits.stage(p.m, node, p.size)
	q.over()
	parts[which] = {"sig": sig, "node": node, "page": q, "fresh": true}
	for n in ORDER:
		if parts.has(n):
			move_child(parts[n]["node"], -1)


func page_of(which: String) -> PageI5:
	## Where part `which` is drawn (null: it stands already).
	var d: Dictionary = parts.get(which, {})
	if not bool(d.get("fresh", false)):
		return null
	d["fresh"] = false
	return d["page"]


func step(x: float) -> void:
	## The change of pages, 0..1: parts of the old page alone go, parts the last page had not come.
	for n in parts.keys():
		var node: Control = parts[n]["node"]
		if not asked.has(n):
			if x >= 1.0:
				_drop(n)
			else:
				node.modulate.a = 1.0 - x
				node.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		elif parts[n].get("new", false):
			node.modulate.a = x
			if x >= 1.0:
				parts[n]["new"] = false


func enter(had: Dictionary) -> void:
	## A new page starts: had = the parts the page before it stood in.
	for n in parts:
		parts[n]["new"] = asked.has(n) and not had.has(n)


func _drop(n: String) -> void:
	remove_child(parts[n]["node"])
	parts[n]["node"].queue_free()
	parts.erase(n)
