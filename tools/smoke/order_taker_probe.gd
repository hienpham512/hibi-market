extends SceneTree
## D421: an order taker takes the customers' orders in the market. On a COPY of the owner's save (user://perf_saves/):
## the free seller made an order taker; the market shown 120 s by day; orders taken by them.

var frame: int = 0
var t: float = 0.0
var who: String = ""


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(delta: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	var g = pl.game
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		pl.switch_to(&"market")
	if frame == 200:
		for k in g.staff:
			if String(g.staff[k].job) == "" and g.staff_type(String(k)).role == 0:
				who = String(k)
		g.staff[who]["job"] = "take_orders"
		g.taken.clear()
		g.order_slots = maxi(g.order_slots, 4)
		pl.places[&"market"].set_hour(10.0)
		print("TAKER ", who, " is an order taker; offers now ", g.offers.size())
	if frame > 200:
		t += delta
		if t > 120.0:
			var mine: int = g.taken.filter(func(o) -> bool: return String(o.get("taken_by", "")) == who).size()
			print("TAKER after 120 s: orders taken by ", who, ": ", mine, ", offers left ", g.offers.size(), ", taker drawn: ", pl.play._taker_nodes.has(who))
			print("TAKER ", "PASS" if mine > 0 else "FAIL", " the order taker took orders")
			return true
	return false
