extends SceneTree
## D1099: chapter 12 done while chapter 13 waits for Town level 10: its pack row on the card at once (owner's save).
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
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 200:
		pl.hud.show_view("chapters")
	if frame == 320:
		var g = pl.play.game
		print("CHAPTER ", g.chapter, " level ", g.level, " pack12=", g.chapter_packs.get("12", "-"))
		for n in root.find_children("*", "Label", true, false):
			if n.is_visible_in_tree() and (n.text.contains("Chương 12") or n.text.contains("gói") or n.text.contains("Chapter 12")):
				print("CARD ", n.text)
		root.get_texture().get_image().save_png("res://docs/screenshots/d1099_chapter_pack.png")
		return true
	return false
