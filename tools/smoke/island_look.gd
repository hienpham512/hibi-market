extends SceneTree
## The island as it looks (run with -- --no-save; optional ISLAND_RESTORED=all): daylight views from several angles.
## Pictures: docs/screenshots/island/<tag>_*.png (ISLAND_TAG, default "now").
var frame: int = 0
var pl
var views: Array = [[Vector3(0, 0, 10), 0.85, 0.0], [Vector3(0, 0, 30), 0.45, 0.0], [Vector3(-15, 0, 10), 0.3, 0.8],
	[Vector3(20, 0, -20), 0.35, -0.8], [Vector3(0, 0, 50), 0.3, 3.1], [Vector3(-20, 0, 25), 0.22, 2.0]]
var at: int = 0
var _top: bool = OS.get_environment("ISLAND_VIEWS") == "top"
var tag: String = OS.get_environment("ISLAND_TAG") if OS.get_environment("ISLAND_TAG") != "" else "now"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var g = pl.play.game if pl.play != null else null
	if g != null:
		g.saving = false
	if frame == 31 and OS.get_environment("ISLAND_VIEWS") == "village":
		views = [[Vector3(0, 0, 30), 0.5, 0.0], [Vector3(6, 0, 24), 0.22, 0.0], [Vector3(0, 0, 48), 0.3, 0.0],
			[Vector3(0, 0, 4), 0.35, 0.7], [Vector3(-14, 0, 28), 0.3, -0.6], [Vector3(14, 0, -22), 0.35, 1.2]]
	if frame == 31 and OS.get_environment("ISLAND_VIEWS") == "night":
		views = [[Vector3(0, 0, 46), 0.45, 0.0], [Vector3(0, 0, 50), 0.5, 3.1], [Vector3(0, 0, 30), 0.3, 0.3]]
	if frame == 31 and _top:
		views = [[Vector3(0, 0, 10), 1.0, 0.0], [Vector3(-5, 0, 30), 0.6, 0.0], [Vector3(10, 0, -10), 0.6, 0.0]]
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 150:
		g.sea["mothership"] = true
		g.sea["crew"] = {"captain": {}, "sailors": {}}
		g.sea["on_island"] = true
		if OS.get_environment("ISLAND_RESTORED") == "all":
			var all: Array = []
			for p in load("res://src/features/island/island_rules.gd").places():
				all.append(String(p.id))
			g.island["restored"] = all
		pl.play.places.switch_to(&"island")
	if frame == 400:
		var isl = pl.play.places.places[&"island"]
		isl.set_hour(float(OS.get_environment("ISLAND_HOUR")) if OS.get_environment("ISLAND_HOUR") != "" else 10.5)
		if OS.get_environment("ISLAND_RESTORED") == "all":
			load("res://src/features/island/island_town.gd").town(g)["visitors"] = 400
			if isl.view != null and isl.view.town != null:
				if OS.get_environment("ISLAND_FEST") == "1":
					isl.view.town.grand_show = 999.0
				isl.view.town.sync()
	if frame >= 380 and (frame - 380) % 30 == 0:
		pl.play.hud.close_popups()
		pl.play.close_window()
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).contains("gift_card"):
				n.queue_free()
	if frame >= 420 and (frame - 420) % 90 == 0:
		var isl = pl.play.places.places[&"island"]
		if at > 0:
			var img: Image = root.get_viewport().get_texture().get_image()
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/screenshots/island/"))
			img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/island/%s_%d.png" % [tag, at - 1]))
		if at >= views.size():
			quit()
			return false
		var v: Array = views[at]
		isl.camera.target_position = v[0]
		isl.camera.target_zoom = v[1]
		isl.camera.yaw_offset = v[2]
		at += 1
	return false
