extends SceneTree
## D457: what each shader costs in a place: its meshes hidden a moment, the frame time saved (3D at full scale, no
## vsync). A COPY of the owner's save. --place=farm|market
var frame: int = 0
var pl
var place: StringName = &"farm"
var groups: Array = []
var gi: int = -1
var phase: int = 0
var acc: Array = []
var base: float = 0.0
var last: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			place = StringName(a.trim_prefix("--place="))


func _med(a: Array) -> float:
	var s: Array = a.duplicate()
	s.sort()
	return s[s.size() / 2]


func _process(_d: float) -> bool:
	frame += 1
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.get_viewport().scaling_3d_scale = 1.0
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60 and pl.current != place:
		pl.switch_to(place)
	var now: int = Time.get_ticks_usec()
	var d: float = (now - last) / 1000.0
	last = now
	if frame == 400:
		var tri: float = 0.0
		var by: Dictionary = {}
		for n in pl.places[place].find_children("*", "GeometryInstance3D", true, false):
			var g := n as GeometryInstance3D
			if not g.is_visible_in_tree():
				continue
			var key: String = g.get_class()
			if g is MeshInstance3D and (g as MeshInstance3D).mesh != null and (g as MeshInstance3D).mesh.get_surface_count() > 0:
				var m: Material = (g as MeshInstance3D).get_active_material(0)
				if m is ShaderMaterial and (m as ShaderMaterial).shader != null:
					key = (m as ShaderMaterial).shader.resource_path.get_file()
					if key == "toon.gdshader":  # (by whose: an animal, a person, the world)
						var owner_kind: String = "world"
						var q: Node = g.get_parent()
						while q != null and q != pl.places[place]:
							var qs = q.get_script()
							if qs != null:
								owner_kind = qs.resource_path.get_file()
								break
							q = q.get_parent()
						key += " / " + owner_kind
						if owner_kind == "world":
							key += " crops" if String(g.get_path()).contains("Plants3D") else (" trees" if String(g.get_path()).contains("FreeTrees") else " other")
					if key.is_empty():
						key = "inline:" + String((m as ShaderMaterial).shader.code.substr(0, 40)).replace("\n", " ")
				elif m != null:
					key = m.get_class()
			elif g is MultiMeshInstance3D:
				key = "multimesh"
			if not by.has(key):
				by[key] = []
			by[key].append(g)
		for k in by:
			groups.append([k, by[k]])
		groups.sort_custom(func(a, b): return a[1].size() > b[1].size())
		groups = groups.slice(0, 6)
		var lamps: Array = pl.places[place].find_children("*", "OmniLight3D", true, false).filter(func(l): return l.is_visible_in_tree())
		print("SHADER lights on: ", lamps.size(), " energy of the first: ", (lamps[0] as Light3D).light_energy if not lamps.is_empty() else -1.0)
		groups.append(["[omni lights]", lamps])
		for g2 in groups.duplicate():
			if String(g2[0]).ends_with("world other"):
				groups.append(["[no shadow] " + String(g2[0]), g2[1]])
		acc = []
	if frame > 400 and frame <= 520:
		acc.append(d)
	if frame == 520:
		base = _med(acc)
		print("SHADER %s base %.2f ms" % [place, base])
		gi = 0
	if gi >= 0 and gi < groups.size() and frame > 520:
		var g = groups[gi]
		if phase == 0:
			for n in g[1]:
				if is_instance_valid(n):
					if String(g[0]).begins_with("[no shadow]"):
						(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					else:
						n.visible = false
			acc = []
		elif phase > 20 and phase <= 100:
			acc.append(d)
		elif phase > 100:
			print("SHADER %-44s x%-5d saves %.2f ms" % [g[0], g[1].size(), base - _med(acc)])
			for n in g[1]:
				if is_instance_valid(n):
					if String(g[0]).begins_with("[no shadow]"):
						(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					else:
						n.visible = true
			gi += 1
			phase = -1
		phase += 1
	return gi >= groups.size()
