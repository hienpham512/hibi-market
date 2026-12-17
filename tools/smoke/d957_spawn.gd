extends SceneTree
## D957: what a customer's arrival costs, on a COPY of the owner's save: the whole spawn, and its parts timed alone
## (the model made, its toon look, its textures fitted, the character node added and ready).
var frame: int = 0
var pl


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _med(a: Array) -> float:
	a.sort()
	return a[a.size() / 2]


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame != 400:
		return frame > 420
	var m = pl.places[&"market"]
	var profs: Array = m.visitors.profiles
	var t_spawn: Array = []
	var t_inst: Array = []
	var t_toon: Array = []
	var t_tex: Array = []
	var t_char: Array = []
	for i in 12:
		var prof = profs[i % profs.size()]
		var scene: PackedScene = prof.character.model
		var t0: int = Time.get_ticks_usec()
		var n: Node3D = scene.instantiate()
		t_inst.append((Time.get_ticks_usec() - t0) / 1000.0)
		m.add_child(n)
		t0 = Time.get_ticks_usec()
		ToonMaterials.apply(n, false)
		t_toon.append((Time.get_ticks_usec() - t0) / 1000.0)
		t0 = Time.get_ticks_usec()
		TextureBudget.fit_node(n)
		t_tex.append((Time.get_ticks_usec() - t0) / 1000.0)
		n.queue_free()
		t0 = Time.get_ticks_usec()
		var c = load("res://src/world/characters/market_character.gd").new()
		c.model_scene = scene
		c.lighting = m.lighting
		m.add_child(c)
		t_char.append((Time.get_ticks_usec() - t0) / 1000.0)
		c.queue_free()
		t0 = Time.get_ticks_usec()
		var s = m.visitors.spawn(prof)
		t_spawn.append((Time.get_ticks_usec() - t0) / 1000.0)
	print("SPAWN whole %.2f ms   character node %.2f   model instantiate %.2f   toon look %.2f   textures %.2f" % [_med(t_spawn),
		_med(t_char), _med(t_inst), _med(t_toon), _med(t_tex)])
	return false
