extends SceneTree
## D1143: Settings › Developer in the game menu: a giant released from there comes to the market. Nothing saved.
var frame: int = 0
var pl
var menu


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _find_button(n: Node, text: String) -> Button:
	if n is Button and (n as Button).text == text:
		return n
	for c in n.get_children():
		var b := _find_button(c, text)
		if b != null:
			return b
	return null


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	pl.play.game.saving = false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 120:
		pl._open_menu()
		menu = pl._menu
	if frame == 150:
		_find_button(menu, tr("Settings")).pressed.emit()
	if frame == 180:
		_find_button(menu, "Developer").pressed.emit()
	if frame == 210:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1143_dev_section.png")
		var b := _find_button(menu, "Ōgama")
		print("BUTTON ", b != null)
		if b != null:
			b.pressed.emit()
	if frame == 300:
		pl.play.get_node(^"EventTest").giant_goods()
	if frame == 360:
		var ev0 = pl.play.get_node(^"GiantEvent")
		if ev0.bar != null:
			var liked: Array = load("res://src/features/events/giant_rules.gd").liked_now(pl.play.game, ev0.data).keys()
			ev0.bar.picked.emit(String(liked[0]))
	if frame == 500:
		var ev = pl.play.get_node(^"GiantEvent")
		print("GIANT ", ev.giant != null, " at ", pl.play.places.current, " menu ", is_instance_valid(menu), " state ", pl.play.game.giant.get("giant", "-"))
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1143_released.png")
		return true
	return false
