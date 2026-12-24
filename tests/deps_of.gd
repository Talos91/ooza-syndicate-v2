extends SceneTree
## WHO USES A FILE (for the clean-up list): every scene / resource under res://assets and its dependencies -> json. --script res://tests/deps_of.gd -- out=<json>
func _initialize() -> void:
	var out := {}
	var st := ["res://assets"]
	while not st.is_empty():
		var d: String = st.pop_back()
		for s in DirAccess.get_directories_at(d):
			st.append(d.path_join(s))
		for f in DirAccess.get_files_at(d):
			f = f.trim_suffix(".import")
			if f.get_extension() in ["glb", "tscn", "tres", "material", "res"] and not out.has(d.path_join(f)):
				var l := []
				for x in ResourceLoader.get_dependencies(d.path_join(f)):
					l.append(str(x).get_slice("::", 2) if "::" in str(x) else str(x))
				out[d.path_join(f)] = l
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			FileAccess.open(a.substr(4), FileAccess.WRITE).store_string(JSON.stringify(out))
	print("DEPS ", out.size())
	quit()
