extends SceneTree
## A character's animations in the game: its current model and its backup side by side, idling, then walking
## (TEST COPY: the backup copied in as hitotsume_before_probe.glb): docs/screenshots/anim_probe.png (local only).
var frame: int = 0
var pl
var cs: Array = []


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"market")
	var m = pl.places.get(&"market")
	if frame == 200:
		var at: Vector3 = m.camera.target_position
		var i: int = 0
		for path in ["res://assets/models/characters/y19_hitotsume/char_spirit_y19_hitotsume.glb", "res://assets/models/characters/y19_hitotsume/hitotsume_before_probe.glb"]:
			var c = load("res://src/world/characters/market_character.gd").new()
			c.model_scene = load(path)
			c.lighting = m.lighting
			c.position = at + Vector3(i * 1.6, m.walk_height(at.x, at.z), 0)
			m.add_child(c)
			cs.append(c)
			i += 1
		m.camera.target_position = at + Vector3(0.8, 0, 0)
		m.camera.target_zoom = 0.0
		m.set_hour(12.0)
	if frame == 320:
		for c in cs:
			var ap: AnimationPlayer = null
			for n in c.find_children("*", "AnimationPlayer", true, false):
				ap = n
			var at: AnimationTree = null
			for n in c.find_children("*", "AnimationTree", true, false):
				at = n
			print("ANIM %s player %s playing '%s'  tree %s active %s  list %s" % [String(c.model_scene.resource_path).get_file(), ap != null,
				ap.current_animation if ap != null else "", at != null, at.active if at != null else false, ap.get_animation_list() if ap != null else []])
		root.get_texture().get_image().save_png("res://docs/screenshots/anim_probe.png")
		return true
	return false
