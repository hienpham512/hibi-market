extends SceneTree
## D557: the dev account from the title: "Fresh" pressed, built, reloaded; what it has; the market and the farm
## (run on the TEST COPY: its own data folder): docs/screenshots/dev_market.png, dev_farm.png (local only).
var frame: int = 0
var stage: int = 0
var pl


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		return false
	if stage == 0 and pl.title != null and frame > 30:
		pl.title.dev_account_pressed.emit(true)
		stage = 1
		frame = 0
		return false
	if stage == 1 and pl.title == null and frame > 120 and pl.hud.visible:
		var g = pl.game
		var shops: int = 0
		for lot in g.lots:
			var t = g.lot_type(StringName(String(lot)))
			if t != null and int(t.kind) == 0:
				shops += 1
		print("DEVACC level ", g.level, " coins ", g.coins, " night ", g.fox, " farm buildings ", g.farm_built.size(),
			" shops ", shops, " staff ", g.staff.size(), " save dir ", root.get_node("SaveSystem").save_dir)
		for s in root.find_children("*", "CanvasLayer", true, false):
			if s.get_script() != null and String(s.get_script().resource_path).ends_with("story_scene.gd"):
				s.finished.emit()
				s.queue_free()
		pl.switch_to(&"market")
		stage = 2
		frame = 0
	if stage == 2 and frame == 90:
		pl.places[&"market"].set_hour(11.0)
		pl.places[&"market"].camera.target_zoom = 0.32
	if stage == 2 and frame == 220:
		root.get_texture().get_image().save_png("res://docs/screenshots/dev_market.png")
		pl.switch_to(&"farm")
	if stage == 2 and frame == 320:
		pl.places[&"farm"].set_hour(11.0)
		pl.places[&"farm"].camera.target_zoom = 0.9
	if stage == 2 and frame == 450:
		root.get_texture().get_image().save_png("res://docs/screenshots/dev_farm.png")
		return true
	return false
