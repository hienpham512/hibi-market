extends SceneTree
## What draws the triangles: a new game, the farm with every pen built (or the market), the camera as the FPS probe's
## "farm pens"; every visible mesh and multimesh counted (triangles x instances), grouped by where it comes from.
##   Godot --path <copy> -s tools/smoke/triangle_census.gd -- --keep-speed [--market]

var frame: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://test_saves_smoke/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _tris(mesh: Mesh) -> int:
	if mesh == null:
		return 0
	var n: int = 0
	for s: int in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(s)
		var idx = arr[Mesh.ARRAY_INDEX]
		n += (idx.size() if idx != null else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n


func _source(n: Node) -> String:
	var p: Node = n
	while p != null:
		if p.scene_file_path != "":
			return p.scene_file_path.get_file()
		p = p.get_parent()
	return String(n.name)


func _process(_delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	var market: bool = Array(OS.get_cmdline_user_args()).has("--market")
	if frame == 30:
		if pl.title != null:
			pl.title.queue_free()
		pl.game.tutorial_active = false
		if market:
			pl.switch_to(&"market")
		else:
			for id in ["chicken_coop", "cow_barn", "duck_house", "goat_shed", "sheep_fold", "rabbit_hutch"]:
				pl.game.farm_built[id] = true
			pl.switch_to(&"farm")
			var fb = pl.places[&"farm"]
			if "life" in fb and fb.life != null:
				fb.life.refresh_animals()
	if frame == 60:
		var m = pl.places[&"market" if market else &"farm"]
		m.camera.target_zoom = 0.15 if market else 0.2
		if not market:
			m.camera.target_position = Vector3(22, 0, -6)
	if frame < 360:
		return false
	var groups: Dictionary = {}
	var total: int = 0
	var cam: Camera3D = root.get_viewport().get_camera_3d()
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var t: int = 0
		var kind: String = ""
		if g is MeshInstance3D:
			t = _tris((g as MeshInstance3D).mesh)
			kind = "mesh"
		elif g is MultiMeshInstance3D:
			var mm: MultiMesh = (g as MultiMeshInstance3D).multimesh
			if mm != null:
				var count: int = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
				t = _tris(mm.mesh) * count
				kind = "multimesh x%d" % count
		if t == 0:
			continue
		var key: String = _source(g) + "  [" + kind.split(" ")[0] + "]"
		var e: Array = groups.get(key, [0, 0, 0])
		e[0] += t
		e[1] += 1
		e[2] += 1 if g.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
		groups[key] = e
		total += t
	var keys: Array = groups.keys()
	keys.sort_custom(func(a, b) -> bool: return groups[a][0] > groups[b][0])
	print("CENSUS %s: %dk triangles in the scene (all visible, before culling)" % ["market" if market else "farm", total / 1000])
	for k in keys.slice(0, 25):
		print("CENSUS %7dk  %4d nodes  %4d cast shadows  %s" % [groups[k][0] / 1000, groups[k][1], groups[k][2], k])
	print("CENSUS monitor: %.0fk triangles drawn, %.0f draw calls" % [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	return true
