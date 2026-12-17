extends SceneTree
## D993: the grass ground's colour, before (the old values set back at runtime) and after, at one camera, in the market
## and on the farm. On a COPY of the owner's save. docs/screenshots/d993_grass_*.png (local only).
var frame: int = 0
var pl
var steps: Array = [["market", true], ["market", false], ["farm", true], ["farm", false]]
var i: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _grass(place, old: bool) -> void:
	var gm = place.ground_material
	if gm != null:
		gm.set_shader_parameter(&"lawn_gain", 0.74 if old else 1.3)
		gm.set_shader_parameter(&"lawn_tint", Vector3(1, 1, 1) if old else Vector3(1.0, 1.12, 0.84))
	for n in place.find_children("*", "MultiMeshInstance3D", true, false):
		var mm = n.multimesh
		if mm == null or mm.mesh == null:
			continue
		var m = mm.mesh.surface_get_material(0)
		if m is ShaderMaterial and m.shader != null and m.shader.resource_path.ends_with("grass_blades.gdshader"):
			m.set_shader_parameter(&"tint_a", Color(0.66, 0.74, 0.52) if old else Color(0.98, 1.1, 0.7))
			m.set_shader_parameter(&"tint_b", Color(0.5, 0.62, 0.42) if old else Color(0.8, 0.96, 0.58))


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd") or String(s.resource_path).ends_with("need_card.gd")):
			n.queue_free()
	if frame < 250:
		return false
	var f: int = frame - 250
	if f % 200 == 0:
		if i >= steps.size():
			print("SHOT done")
			return true
		var where: StringName = StringName(steps[i][0])
		if pl.current != where:
			pl.switch_to(where)
		pl.play.hud.visible = false
		var clock = root.get_node("GameClock")  # (1 pm, as the owner sees the grass by day)
		var h: float = clock.hour()
		clock.set(&"player_offset_minutes", float(clock.get(&"player_offset_minutes")) + (13.0 - h) * 60.0)
		for p2 in pl.places.values():
			if p2.lighting != null:
				p2.lighting.apply_now()
	if f % 200 == 150:
		_grass(pl.places[StringName(steps[i][0])], bool(steps[i][1]))
	if f % 200 == 190:
		root.get_texture().get_image().save_png("res://docs/screenshots/d993_grass_%s_%s.png" % [steps[i][0], "before" if steps[i][1] else "after"])
		print("SHOT ", steps[i])
		i += 1
	return false
