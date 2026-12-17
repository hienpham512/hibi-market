extends SceneTree
## D955: where a place's draw calls come from, on a COPY of the owner's save: for each group under the place (its first
## two levels), the visible mesh instances, their surfaces (≈ draw calls, before culling), multimeshes, and how many
## different materials they use; the biggest first. -- --place=farm
var frame: int = 0
var pl
var place: StringName = &"market"


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			place = StringName(a.trim_prefix("--place="))
	change_scene_to_file("res://src/features/places/places.tscn")


func _group_of(n: Node, top: Node) -> String:
	var path: Array = []
	var up: Node = n
	while up != null and up != top:
		path.push_front(up)
		up = up.get_parent()
	if path.is_empty():
		return "?"
	var g: String = String(path[0].name).rstrip("0123456789").trim_suffix("_").trim_suffix("@")
	if path.size() > 1 and g in ["MarketWorld", "RiverLife", "Buildings", "Pieces"]:
		g += "/" + String(path[1].name).rstrip("0123456789@").trim_suffix("_")
	var s = n.get_script()
	return g


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60 and pl.current != place:
		pl.switch_to(place)
	if frame != 500:
		return frame > 510
	var p = pl.places[place]
	var rows: Dictionary = {}
	var total: int = 0
	for n in p.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var surfaces: int = 0
		var mats: Array = []
		if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
			var mi := gi as MeshInstance3D
			surfaces = mi.mesh.get_surface_count()
			for si in surfaces:
				mats.append(mi.get_active_material(si))
		elif gi is MultiMeshInstance3D:
			surfaces = 1
		else:
			continue
		var g: String = _group_of(gi, p)
		if not rows.has(g):
			rows[g] = {"nodes": 0, "surf": 0, "mats": {}}
		rows[g].nodes += 1
		rows[g].surf += surfaces
		for m in mats:
			rows[g].mats[m] = true
		total += surfaces
	var list: Array = []
	for g in rows:
		list.append([rows[g].surf, g, rows[g].nodes, (rows[g].mats as Dictionary).size()])
	list.sort_custom(func(a, b): return a[0] > b[0])
	print("CENSUS %s: %d surfaces in all" % [place, total])
	var all_c: Array = p.find_children("*", "MarketCharacter", true, false)
	var vis: int = 0
	var by_id: Dictionary = {}
	for c in all_c:
		if c.is_visible_in_tree():
			vis += 1
			var idn: String = String(c.name).rstrip("0123456789").trim_suffix("_")
			by_id[idn] = int(by_id.get(idn, 0)) + 1
	print("CHARS all %d visible %d walking %d present %d  by id %s" % [all_c.size(), vis, (p.visitors.walking.size() if "visitors" in p else 0), (p.present_ids.size() if "present_ids" in p else 0), str(by_id)])
	for cc in all_c:
		var ms: Array = cc.find_children("*", "MeshInstance3D", true, false)
		if ms.size() > 20:
			var names3: Dictionary = {}
			for m in ms:
				var key3: String = String(cc.get_path_to(m)).get_slice("/", 0) + "/" + String(m.name).rstrip("0123456789_")
				names3[key3] = int(names3.get(key3, 0)) + 1
			print("BIG ", cc.name, " ", ms.size(), " ", str(names3).left(400))
	var anon: Dictionary = {}
	for top in p.get_children():
		if String(top.name).begins_with("@"):
			var ms2: Array = top.find_children("*", "MeshInstance3D", true, false)
			if ms2.size() > 0:
				var key4: String = String(top.scene_file_path).get_file() + " " + (String(top.get_script().resource_path).get_file() if top.get_script() else "")
				anon[key4] = int(anon.get(key4, 0)) + ms2.size()
	print("ANON ", anon)
	for top in p.get_children():
		if String(top.name).begins_with("@") and String(top.scene_file_path).ends_with("tree_pine_a.glb"):
			print("PINE name=", top.name, " metas=", top.get_meta_list(), " idx=", top.get_index(), " kids=", top.get_children().map(func(c): return "%s(%s,%d)" % [c.name, c.get_class(), c.get_child_count()]))
			break
	for top in []:
		if false:
			var names2: Dictionary = {}
			for m in top.find_children("*", "MeshInstance3D", true, false):
				var path2: String = String(top.get_path_to(m))
				var key2: String = path2.get_slice("/", 0) + "/" + String(m.name).rstrip("0123456789_")
				names2[key2] = int(names2.get(key2, 0)) + 1
			print("TOP ", top.name, " ", top.get_class(), " ", top.get_script().resource_path if top.get_script() else "", " ", names2)
			break
	for c in p.find_children("*", "MarketCharacter", true, false):
		var names: Dictionary = {}
		for m in c.find_children("*", "MeshInstance3D", true, false):
			var path: String = String(c.get_path_to(m))
			var key: String = path.get_slice("/", 0) + "/" + path.get_slice("/", 1) + "/" + String(m.name).rstrip("0123456789")
			names[key] = int(names.get(key, 0)) + 1
		print("CHAR ", c.name, " ", names)
		break
	for r in list.slice(0, 25):
		print("CENSUS %-34s surfaces %5d  nodes %5d  materials %4d" % [r[1], r[0], r[2], r[3]])
	return false
