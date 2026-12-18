extends SceneTree
## D1170: a thief sent: the highlighted notice in the middle of the screen, and the note kept in the bell's list.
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
	var play = pl.play
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		play.places.switch_to(&"market")
	if frame == 160:
		for b in play.places.places[&"market"].layout.buildings:
			if b.in_menu:
				play.game.stock[String(b.id)] = {"daikon": 10}
		play.game.level = maxi(play.game.level, 5)
		print("SEND ", play.get_node(^"ThiefEvent").send_now("pickpocket"))
		# (the test copy's town has no stall to steal from: the notice as _steal gives it)
		var words: String = play.tr("A thief is stealing from %s! Catch them!") % "Sạp rau"
		play.notify("thief", words, null)
		play.hud.toast(words, Color(1.0, 0.45, 0.35), "guard", true)
		play.hud.toast("a plain notice after it")  # (must not cover it)
	if frame > 170 and frame % 30 == 0 and play.hud._toast_pill.visible and play.hud._toast_icon.visible:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1170_thief_toast.png")
		print("TOAST ", play.hud._toast.text, " | in the bell: ", play.notes.list.filter(func(n): return n.type == "thief").size())
		return true
	if frame == 3000:
		print("NO TOAST")
		return true
	return false
