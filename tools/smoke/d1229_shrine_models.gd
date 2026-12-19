extends SceneTree
## D1229 (run with -- --no-save): every placed shrine, Jizo and the temple at levels 1, 2, 3 (their level models), each
## framed by the market camera.
var frame: int = 0
var pl
var guards: Array = []
var at: int = 0
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 240:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	var m = pl.places[&"market"]
	var g = pl.play.game
	if frame == 300:
		var gr = load("res://src/features/events/giant_rules.gd")
		var seen: Dictionary = {}
		for e in gr.placed_defences(g):
			if e.def.guardian and not seen.has(String(e.def.id)):
				seen[String(e.def.id)] = true
				guards.append(String(e.uid))
		print("GUARDS ", guards)
	if frame > 300 and at < guards.size() * 3:
		var k: int = (frame - 301) % 90
		var uid: String = guards[at / 3]
		var lv: int = at % 3 + 1
		if k == 0:
			if pl.play._window != null and is_instance_valid(pl.play._window):
				pl.play._window.queue_free()
			g.shrine_levels[uid] = lv
			pl.play._dress_guardians()
			m.focus_upgrade(m.world.nodes[uid])
		if k == 80:
			var node = m.world.nodes[uid]
			print(uid, " lv", lv, " model ", node.scene_file_path.get_file(), " level model ", node.get_node_or_null("LevelModel") != null)
			root.get_viewport().get_texture().get_image().save_png(OUT + "guard_%s_lv%d.png" % [uid, lv])
			at += 1
	if guards.size() > 0 and at >= guards.size() * 3:
		quit()
	return false
