extends SceneTree
## D1375 (run with -- --no-save): the mothership flow on the owner's save (changes in memory only): the ship moored at
## the port, its window (locked, crew, ready), the Port's tabs without the big ships, the instant trip to the island.
## Pictures: docs/screenshots/d1375/.
var frame: int = 0
var pl
const OUT: String = "res://docs/screenshots/d1375/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("D1375 shot ", name)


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
			print("D1375 pieces left: ", g.market_pieces.filter(func(p): return String(p.id) in ["ship_ticket_office", "imported_goods"]).size(),
				" sea: ", g.sea, " coins ", g.coins)
			g.sea.erase("crew")
			g.sea["on_island"] = false
			if pl.play.places.current != &"market":
				pl.play.places.switch_to(&"market")
		400:
			pl.play._show_mothership()
		520:
			_shot("01_mothership_at_port")
			var ship = pl.play._island_ship
			print("D1375 ship ", ship, " at ", ship.global_position if ship != null else null)
			var cam: Camera3D = root.get_viewport().get_camera_3d()
			if ship != null:
				pl.play._pick_screen = cam.unproject_position(ship.global_position + Vector3(0, 2, 0))
				print("D1375 under mouse: ", pl.play._ship_at(Vector3.ZERO))
			pl.play.sea_ui.open_mothership()
		580:
			_shot("02_window_crew")
			pl.play._window.show_tab(0)
		620:
			_shot("03_window_needs_crew")
			g.coins += 20000
			g.add_item(&"rope", 60)
			g.add_item(&"plank", 40)
			g.add_item(&"onigiri", 20)
			pl.play._window.show_tab(1)
		660:
			_shot("04_crew_affordable")
			g.sea["crew"] = {"captain": {}, "sailors": {}}
			pl.play._window.show_tab(0)
		700:
			_shot("05_ready_to_sail")
			pl.play.close_window()
			pl.play.open_port(0)
		760:
			_shot("06_port_import")
			pl.play._window.show_tab(3)
		800:
			_shot("07_port_harbour")
			pl.play.close_window()
			pl.play.sea_ui.sail(true)
		1000:
			_shot("08_on_island")
			print("D1375 place ", pl.play.places.current, " on_island ", g.sea.get("on_island"))
		1020:
			quit()
	return false
