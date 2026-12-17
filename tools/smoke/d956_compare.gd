extends SceneTree
## D956: a street of shops and the farm's buildings, with the colour join on and off (-- --off), on a COPY of the
## owner's save, the clock held at noon: docs/screenshots/d956_<on|off>_<view>.png (local only), to compare.
var frame: int = 0
var pl
var tag: String = "on"
var steps: Array = ["street", "farm", "forest"]
var at: int = 0
var wait: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	if OS.get_cmdline_user_args().has("--off"):
		load("res://src/world/mesh_merge.gd").colour_join = false
		tag = "off"
	change_scene_to_file("res://src/features/places/places.tscn")


func _do(name: String) -> void:
	match name:
		"street":
			var m = pl.places[&"market"]
			var slot = m.layout.buildings[mini(3, m.layout.buildings.size() - 1)]
			m.camera.target_position = slot.position
			m.camera.target_zoom = 0.18
		"forest":
			pl.switch_to(&"forest")
			var fo = pl.places[&"forest"]
			if fo.camera != null:
				fo.camera.target_zoom = 0.25
		"farm":
			pl.switch_to(&"farm")
			var f = pl.places[&"farm"]
			for slot in f.layout.buildings:
				if String(slot.id).begins_with("cow_barn"):
					f.camera.target_position = slot.position
					f.camera.target_zoom = 0.2


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 40:
		root.get_node("GameClock").set_dev_hour(12.0)
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame < 300:
		return false
	if at >= steps.size():
		return true
	if wait == 0:
		_do(String(steps[at]))
	wait += 1
	if wait == 200:
		root.get_texture().get_image().save_png("res://docs/screenshots/d956_%s_%s.png" % [tag, steps[at]])
		print("SHOT ", tag, " ", steps[at], "  draw calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"  triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, "k")
		at += 1
		wait = 0
	return false
