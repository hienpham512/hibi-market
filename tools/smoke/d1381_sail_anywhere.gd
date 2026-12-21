extends SceneTree
## D1381 probe (run with -- --no-save): to the island from the farm (not the market), and back to the farm.
var frame: int = 0
var pl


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
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 120:
		g.sea["mothership"] = true
		g.sea["crew"] = {"captain": {}, "sailors": {}}
		g.sea["on_island"] = false
		g.sea["been"] = true
		pl.play.places.switch_to(&"farm")
	if frame == 300:
		print("AT ", pl.play.places.current, " on_island ", g.sea.get("on_island"))
		pl.play.places.open_world_map()  # (the way a player goes: the Map, the island's pin)
		pl.play.places.place_list.on_travel.call(&"island")
	if frame == 380 or frame == 750:
		var img: Image = root.get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/screenshots/d1381/"))
		img.save_png(ProjectSettings.globalize_path("res://docs/screenshots/d1381/crossing_%d.png" % frame))
	if frame == 600:
		print("AFTER SAIL: AT ", pl.play.places.current, " on_island ", g.sea.get("on_island"), " sailing ", pl.play.sea_ui._sailing, " switching ", pl.play.places._switching)
		pl.play.places.open_world_map()
		pl.play.places.place_list.on_travel.call(&"farm")
	if frame == 640:
		print("MAP closed: ", pl.play.places.place_list == null)
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("ask_card.gd"):
				print("ASK found")
				n.decided.emit(true)
	if frame == 950:
		print("AFTER BACK: AT ", pl.play.places.current, " on_island ", g.sea.get("on_island"), " sailing ", pl.play.sea_ui._sailing)
		quit()
	return false
