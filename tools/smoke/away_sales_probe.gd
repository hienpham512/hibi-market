extends SceneTree
## D405: while the player is on the farm the market sells on and the coins move. On a COPY of the owner's save
## (user://perf_saves/): continue, the farm shown, 60 s; the coins and the stocked goods before and after.

var frame: int = 0
var coins0: int = 0
var goods0: int = 0
var t: float = 0.0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _goods(game) -> int:
	var n: int = 0
	for s in game.stock.values():
		for v in (s as Dictionary).values():
			n += int(v)
	return n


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
		coins0 = pl.game.coins
		goods0 = _goods(pl.game)
		print("AWAY on ", pl.current, ": coins ", coins0, ", goods on the shelves ", goods0)
	if frame > 360:
		t += delta
		if t > 60.0:
			var sold: int = goods0 - _goods(pl.game)
			print("AWAY after 60 s on ", pl.current, ": coins ", pl.game.coins, " (+", pl.game.coins - coins0, "), goods sold ", sold)
			print("AWAY ", "PASS" if sold > 0 and pl.game.coins > coins0 else "FAIL", " the market sells while the player is on the farm")
			return true
	return false
