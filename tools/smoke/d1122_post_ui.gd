extends SceneTree
## D1122: the guard post windows on the owner's save: a built post's Guards tab, the bansho's Guards tab, in build mode
## the posts' rings. Screenshots in docs/screenshots/events/.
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
	if frame == 120:
		pl.play.places.switch_to(&"market")
	var TR = load("res://src/features/events/thief_rules.gd")
	if frame == 400:
		var built: String = ""
		for p in TR.posts(pl.play.game):
			if String(p.id) == "guard_post":
				built = String(p.uid)
		print("POSTS ", TR.posts(pl.play.game).map(func(p): return [p.id, p.uid]))
		pl.play.open_guard_post(built)
	if frame == 470:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1122_post_window.png")
		pl.play._window.queue_free()
	if frame == 500:
		pl.play.open_bansho()
	if frame == 530:
		var w = pl.play._window
		if w != null:
			w.show_tab(1)
	if frame == 590:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1122_bansho_guards.png")
		pl.play._window.queue_free()
	if frame == 620:
		pl.play.builder.toggle()
	if frame == 720:
		var m = pl.play.places.places[&"market"]
		m.camera.target_zoom = 0.75
	if frame == 800:
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1122_build_rings.png")
		return true
	return false
