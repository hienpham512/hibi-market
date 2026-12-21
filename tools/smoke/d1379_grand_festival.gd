extends SceneTree
## D1379 probe (run with -- --no-save): every project restored, ★4 renown: the Hoshimi Grand Festival from the rules
## to its show; the chapter step done. Pictures: docs/screenshots/d1379/.
var frame: int = 0
var pl
const OUT: String = "res://docs/screenshots/d1379/"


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
			all.append(String(p.id))
		g.island["restored"] = all
		IT.town(g)["visitors"] = 320
		pl.play.places.switch_to(&"island")
	if frame == 420:
		pl.play.hud.close_popups()
		for n in root.find_children("*", "", true, false):
			if n.get_script() != null and String(n.get_script().resource_path).contains("gift_card"):
				n.queue_free()
		print("READY ", IT.festival_ready(g), " renown ", IT.renown(g))
		pl.play.island_ui.open_town(0)
	if frame == 470:
		_shot("01_town_tab")
		pl.play.close_window()
		pl.play.grand_festival()
	if frame == 560:
		_shot("02_show_day")
		var isl = pl.play.places.places[&"island"]
		isl.set_hour(20.0)
	if frame == 700:
		_shot("03_show_night")
	if frame == 760:
		_shot("04_show_night")
		print("DONE ", IT.festival_done(g), " lifetime ", g.lifetime.get("island_festival", 0))
		quit()
	return false
