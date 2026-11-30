extends Node3D
## STRUCTURE SLOT (Slots3, plan sec 2.5). Contract of the root: origin = deck centre; Marker3D ScreenMount over the model (the
## count screen mounts there); pivots inside the art keep their names (turret_yaw > head_pivot > spinner for the Googatlings).
## Structures are not scaled in this build. kind / tier / category say which node category the slot serves.

@export var kind := ""
@export var tier := 1
@export var category := ""            # normal | special | relay | relay_special | legacy
var key := ""


func mount(k: String) -> void:
	key = k
	var piece := Slots3.kit3_piece(Slots3.slot_of(k), k)
	var art := Slots3.kit3_art(piece) if piece != "" else MapBuilder.piece(k)
	art.name = "Art"
	add_child(art)
	var mount_pt := get_node_or_null("ScreenMount") as Marker3D
	var face: Node3D = Slots3._find(art, "screen_face") if piece != "" else null
	if mount_pt != null and face != null:             # KIT3: the count screen stands on the model's own screen (its lower edge)
		var b := Slots3._box(face, self)
		mount_pt.position = Vector3(b.get_center().x, b.position.y, b.end.z + 0.05)
	elif mount_pt != null:                              # over the model's top (the art's own height)
		var top := 0.0
		for mi in art.find_children("*", "MeshInstance3D", true, false):
			var xf := Transform3D.IDENTITY
			var c: Node = mi
			while c != self and c != null:
				xf = (c as Node3D).transform * xf
				c = c.get_parent()
			top = maxf(top, (xf * (mi as MeshInstance3D).get_aabb()).end.y)
		mount_pt.position = Vector3(0, top + 0.4, 0)
