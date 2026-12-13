extends SceneTree
## D426: a window opened from another (Staff → Details) has Back; closing it shows the Staff window again.
## On a COPY of the owner's save (user://perf_saves/).
##   Godot --path <copy> --resolution 1600x900 -s tools/smoke/window_back_probe.gd -- --keep-speed --out=<folder>

var frame: int = 0
var out: String = ""
var staff_w: CatalogWindow = null


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _button(n: Node, text: String) -> Button:
	for b in n.find_children("*", "Button", true, false):
		if (b as Button).text == text and (b as Button).is_visible_in_tree():
			return b
	return null


func _process(_delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 120:
		pl.play.open_staff()
	if frame == 160:
		staff_w = pl.play._window
		var d: Button = _button(staff_w, pl.play.tr("Details"))
		Input.warp_mouse(d.get_global_rect().get_center())
	if frame == 166:
		staff_w.clicked_at = Time.get_ticks_msec()  # (a click on it: synthetic clicks don't reach the UI in a script)
		_button(staff_w, pl.play.tr("Details")).pressed.emit()
	if frame == 200:
		if not is_instance_valid(staff_w):
			print("BACK staff window gone")
			return true
		var child: CatalogWindow = pl.play._window
		print("BACK child=", child.title, " staff_hidden=", not staff_w.visible, " back_button=", _button(child, "‹  " + pl.play.tr("Back")) != null)
		root.get_viewport().get_texture().get_image().save_jpg(out.path_join("window_back.jpg"), 0.88)
		_button(child, "‹  " + pl.play.tr("Back")).pressed.emit()
	if frame == 230:
		print("BACK after: staff shown=", is_instance_valid(staff_w) and staff_w.visible, " current is staff=", pl.play._window == staff_w)
		pl.play.close_window()
	if frame == 250:
		print("BACK closed all=", not is_instance_valid(staff_w) or staff_w.is_queued_for_deletion())
		return true
	return false
