extends SceneTree
## D414: the factory keeper keeps the farm's factories, the first ones too. On a COPY of the owner's save
## (user://perf_saves/): continue, the farm shown, 60 s; what each factory is making and has queued, before and after.

var frame: int = 0
var t: float = 0.0
var before: Dictionary = {}


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _state(pl) -> Dictionary:
	var out: Dictionary = {}
	var fb = pl.places[&"farm"]
	for ws in pl.play._farm_factories(fb):
		out[ws] = "%s+%d" % [str(pl.game.crafting.get(ws, {}).get("recipe", "-")), pl.game.queues.get(ws, []).size() if "queues" in pl.game else 0]
	return out


func _process(delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 300:
		pl.switch_to(&"farm")
	if frame == 360:
		print("KEEPER factories kept: ", ", ".join(pl.play._farm_factories(pl.places[&"farm"])))
		before = _state(pl)
		print("KEEPER before ", before)
	if frame > 360:
		t += delta
		if t > 60.0:
			var after: Dictionary = _state(pl)
			print("KEEPER after  ", after)
			for ws in pl.play.game.queues:  # (D441: one of each recipe in line)
				print("KEEPER line ", ws, " ", (pl.play.game.queues[ws] as Array).map(func(j): return String(j.recipe)), " cooking ", String(pl.play.game.crafting.get(ws, {}).get("recipe", "")))
			var changed: int = 0
			for ws in after:
				if str(after[ws]) != str(before.get(ws, "")):
					changed += 1
			print("KEEPER ", "PASS" if changed > 0 else "FAIL", " factories worked: ", changed)
			return true
	return false
