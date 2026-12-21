extends SceneTree
## D1332 (run windowed with -- --no-save): level 7's festival by day (kites and flags) and by night (goldfish lanterns
## and lantern strings), and the setting that turns them off.
var frame: int = 0
var pl
var mk
var view
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1332/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	print("SHOT ", n, " ", root.get_viewport().get_texture().get_image().save_png(OUT + n))


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 260:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	mk = pl.play.places.places.get(&"market")
	if frame == 300:
		pl.play.game.coins = maxi(pl.play.game.coins, 200000)
		root.get_node(^"/root/Backend").submit(BackendRequest.new(&"shift_time", {"to_hour": 12.0, "forward": true}))
	if frame == 420:
		view = mk.get_node_or_null(^"MarketTouches")
		print("VIEW ", view != null)
		mk.camera.target_position = view._centre + Vector3(0, 0, -5)
		mk.camera.target_zoom = 0.5
	if frame == 540:
		_shot("1_day_kites_and_flags.png")
		mk.camera.target_zoom = 1.0
	if frame == 600:
		_shot("1b_day_whole_market.png")
		mk.camera.target_zoom = 0.38
		root.get_node(^"/root/Backend").submit(BackendRequest.new(&"shift_time", {"to_hour": 21.0, "forward": true}))
	if frame == 800:
		mk.camera.target_zoom = 0.38
	if frame == 900:
		_shot("2_night_goldfish_and_lantern_strings.png")
		mk.camera.target_zoom = 1.0
	if frame == 950:
		_shot("2b_night_whole_market.png")
		pl._open_menu()
	if frame == 1000:
		for b in root.find_children("*", "Button", true, false):
			if b.text == tr("Settings") and b.is_visible_in_tree():
				b.pressed.emit()
				break
	if frame == 1040:
		for b in root.find_children("*", "Button", true, false):
			if b.text == tr("Graphics") and b.is_visible_in_tree():
				b.pressed.emit()
				break
	if frame == 1080:
		_shot("3_setting_festival_decorations.png")
		quit()
	return false
