extends SceneTree
## D1258 (run with -- --no-save): the sea's windows on the owner's save, its state changed in memory only (level 10,
## the sea, the port, an Import shop, the mothership): screenshots of the Port's Trade and Import requests tabs, the
## ticket office's three tabs, the mood's Why? and a voyage with pirates. Pictures: docs/screenshots/polish05/.
var frame: int = 0
var pl
var shots: Array = []
const OUT: String = "res://docs/screenshots/polish05/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("SEA shot ", name)


func _find(cls: String) -> String:
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if String(c["class"]) == cls:
			return String(c["path"])
	return ""


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var g = pl.play.game if pl.play != null else null
	match frame:
		30:
			if pl.title != null:
				pl.title.continue_pressed.emit()
		200:
			if pl.play.places.current != &"market":
				pl.play.places.switch_to(&"market")
		400:
			g.level = 10
			if not g.waters_open.has("sea"):
				g.waters_open.append("sea")
			g.lots["probe_import"] = "imported_goods"
			g.coins = 120000
			g.fox = 900
			pl.play.close_window()
			pl.play.open_port(5)
		460:
			_shot("01_port_trade_ruin")
			g.sea["port"] = true
			pl.play._refresh_window()
		500:
			_shot("02_port_trade")
			var IR = load("res://src/features/sea/import_requests.gd")
			IR.make_one(g, true)
			IR.make_one(g, true)
			pl.play.close_window()
			pl.play.open_port(6)
		560:
			_shot("03_import_requests")
			pl.play.close_window()
			pl.play.open_ticket_office()
		620:
			_shot("04_mothership_locked")
			g.sea["mothership"] = true
			g.island["ship"] = true
			g.sea["waiting"] = 9
			pl.play._refresh_window()
		680:
			_shot("05_mothership")
			pl.play._window.show_tab(1)
		720:
			_shot("06_ticket_office")
			pl.play._window.show_tab(2)
		760:
			_shot("07_crew")
			pl.play.close_window()
			g.record(&"thief_escaped")
			g.record(&"festival")
			pl.play.sea_ui.open_mood()
		820:
			_shot("08_mood_why")
			pl.play.close_window()
			g.sea["trips"] = 3
			var BR = load("res://src/core/backend/backend_request.gd") if ResourceLoader.exists("res://src/core/backend/backend_request.gd") else null
			var be = root.get_node("Backend").call("local")
			var req_script = load(_find("BackendRequest"))
			be.submit(req_script.new(&"set_sail", {"ride": false}))
			be.submit(req_script.new(&"voyage_debug", {"event": "pirates"}))
			var card = load("res://src/ui/game/voyage_card.gd").new()
			card.play = pl.play
			card.voyage = g.sea.voyage
			card.can_skip = true
			pl.play.add_child(card)
		880:
			_shot("09_voyage_pirates")
		900:
			quit()
	return false
