extends SceneTree
## D1356 (windowed, -- --no-save): a forest tree chopped stays standing while the tool works, and goes only after.
var frame: int = 0
var pl
var fo
var tree_i: int = -1
var t0: int = 0
var seen: Array = []


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	pl.play.game.saving = false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	var mr = load("res://src/features/economy/market_rules.gd")
	if frame == 100:
		pl.play.game.farm_items["tool_saw"] = 40
		pl.play.places.switch_to(&"forest")
	if frame == 400:
		fo = pl.play.places.places[&"forest"]
		for i in fo.layout.pieces.size():
			var key: String = pl.play.gather_key(i, &"forest")
			if mr.forest_group(i, "forest") == "tree" and mr.gather_left(pl.play.game, key) <= 0 and fo.piece_nodes[i] != null and fo.piece_nodes[i].visible:
				tree_i = i
				break
		t0 = Time.get_ticks_msec()
		pl.play._gather(fo, tree_i)
	if frame > 400 and tree_i >= 0 and not has_meta(&"done"):
		var n: Node3D = fo.piece_nodes[tree_i]
		var working: bool = pl.play._working
		seen.append([snappedf((Time.get_ticks_msec() - t0) / 1000.0, 0.1), n.visible, working])
		if not working and not n.visible:
			set_meta(&"done", true)
			var hidden_while_working: int = seen.filter(func(x): return x[2] and not x[1]).size()
			print("TREE: frames while the tool worked ", seen.filter(func(x): return x[2]).size(), ", hidden during it ", hidden_while_working, "; gone after ", seen[-1][0], " s")
			return true
	if frame > 2000:
		print("TREE: not gone ", seen.slice(-3))
		return true
	return false
