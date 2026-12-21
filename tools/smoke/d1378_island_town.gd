extends SceneTree
## D1378 probe (run with -- --no-save): Hoshimi-jima's town windows: the Town, Wishes, Helpers and Workshop tabs, a
## shop with stock; the tourists' tick; the night's fireworks. Pictures: docs/screenshots/d1378/.
var frame: int = 0
var pl
var step: int = 0
const OUT: String = "res://docs/screenshots/d1378/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	var img: Image = root.get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("SHOT ", name)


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
	var IT = load("res://src/features/island/island_town.gd")
	var IR = load("res://src/features/island/island_rules.gd")
	if frame == 150:
		g.sea["mothership"] = true
		g.sea["crew"] = {"captain": {}, "sailors": {}}
		g.sea["on_island"] = true
		var all: Array = []
		for p in IR.places():
			if String(p.id) != "sea_cave":
				all.append(String(p.id))
		g.island["restored"] = all
		for it in ["shell_charm", "star_sand", "driftwood_owl", "kokuto_candy", "pineapple_jam", "coconut_mochi", "spices", "kokuto"]:
			g.add_item(StringName(it), 12)
		for it in ["sazae", "rope", "sea_glass", "ukidama", "wood", "kombu", "nori", "bamboo", "shikwasa"]:
			g.add_item(StringName(it), 20)
		pl.play.places.switch_to(&"island")
	if frame == 400:
		pl.play.hud.close_popups()
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).contains("gift_card"):
				n.queue_free()
		var b = pl.play.game_backend if "game_backend" in pl.play else null
		pl.play.ask(&"island_stock", {"shop": "souvenir_shop", "item": "shell_charm", "n": 10})
		pl.play.ask(&"island_stock", {"shop": "souvenir_shop", "item": "star_sand", "n": 10})
		pl.play.ask(&"island_stock", {"shop": "tea_house", "item": "pineapple_jam", "n": 10})
		pl.play.ask(&"island_helper", {"who": "i01_isamu", "job": "workshop"})
		pl.play.ask(&"island_helper", {"who": "i02_shio", "job": "gather"})
		pl.play.ask(&"island_helper", {"who": "i03_ami", "job": "shop:souvenir_shop"})
		pl.play.ask(&"island_craft", {"recipe": "shell_charm"})
		pl.play.ask(&"island_tick", {})
		IT.town(g)["last"] = g.now() - 3 * 3600
		var r = IT.tick(g)
		print("TICK ", r, " renown ", IT.renown(g), " rate ", IT.rate(g))
		print("TILL souvenir ", IT.till(g, "souvenir_shop"), " tea ", IT.till(g, "tea_house"))
		pl.play.island_ui.open_town(0)
	if frame == 460:
		_shot("01_town")
		pl.play.close_window()
		pl.play.island_ui.open_town(1)
	if frame == 520:
		_shot("02_wishes")
		pl.play.close_window()
		pl.play.island_ui.open_town(2)
	if frame == 580:
		_shot("03_helpers")
		pl.play.close_window()
		pl.play.island_ui.open_town(3)
	if frame == 640:
		_shot("04_workshop")
		pl.play.close_window()
		pl.play.island_ui.open_shop("souvenir_shop")
	if frame == 700:
		_shot("05_souvenir_shop")
		pl.play.close_window()
		var isl = pl.play.places.places[&"island"]
		print("HIT shop ", isl.view.hit(Vector3(8, 0, 20.5)), " board ", isl.view.hit(Vector3(-8, 0, 46)))
		isl.set_hour(20.5)
		isl.view.town.grand_show = 999.0
		isl.view.town.sync()
		isl.camera.target_position = Vector3(0, 0, 50)
		isl.camera.target_zoom = 0.6
		isl.camera.yaw_offset = 0.0
	if frame == 800:
		_shot("06_fireworks")
	if frame == 830:
		_shot("07_fireworks")
		quit()
	return false
