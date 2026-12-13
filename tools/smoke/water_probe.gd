extends SceneTree
## The owner (11 Dec: "the NPCs still walk under the water at the market"): runs the market fast and prints everyone
## standing where the ground is under water (no bridge or deck), with what they are doing. Untyped (a -s script).

var frame: int = 0
var pl
var seen: Dictionary = {}


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://test_saves_probe/"  # (polish-03: never the player's own save)
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:  # (D461: the loading screen first)
		frame = 0
		return false
	if frame == 30:
		if pl.title != null:
			pl.title.queue_free()
		pl.game.tutorial_active = false
		pl.game.story_seen.append(pl.game.chapter)
		pl._start()
	if frame == 60:
		pl.switch_to(&"market")
		Engine.time_scale = 6.0
	if frame < 200 or (frame % 5 != 0 and frame != 400):
		return frame > 4200
	var m = pl.places.get(&"market")
	if m == null:
		return false
	for c in m.find_children("*", "MarketCharacter", true, false):
		if not c.is_visible_in_tree():
			continue
		var h: float = m.walk_height(c.position.x, c.position.z)
		if h < -0.2 + 0.0:
			pass
		if h < 0.02 + _water():
			var who: String = String(c.get_parent().name) + "/" + String(c.name)
			var what: String = ""
			if m.visitors != null and m.visitors.walking.has(c):
				var v: Dictionary = m.visitors.walking[c]
				var plan: Array = v.plan
				what = "visitor step %d/%d %s" % [v.step, plan.size(), str(plan[mini(int(v.step), plan.size() - 1)]).left(120)]
			if m.town_folk != null and m.town_folk.folk.has(c):
				what = "folk " + str(m.town_folk.folk[c]).left(200)
			var key: String = who.get_slice("_", 0) + what.left(30)
			if not seen.has(key):
				seen[key] = true
				print("WET ", who, " at ", c.position, " ground ", h, " ", what)
	if frame == 400:
		_near_report(m)
	if frame == 4200:
		print("PROBE done ", seen.size())
	return frame > 4200


func _water() -> float:
	return -0.75


func _near_report(m) -> void:
	var pts = m.layout.walk_points
	for i in pts.size():
		if m.walk_height(pts[i].x, pts[i].y) < -0.73:
			print("WETPOINT ", i, " ", pts[i], " h ", m.walk_height(pts[i].x, pts[i].y), " cell ", m.world.grid.cell_of(Vector3(pts[i].x, 0, pts[i].y)),)
	var ln = m.layout.walk_links
	for k in range(0, ln.size(), 2):
		if m.crosses_water(pts[ln[k]], pts[ln[k + 1]]):
			print("WETLINK ", pts[ln[k]], " - ", pts[ln[k + 1]])
	for slot in m.layout.buildings:
		for spot in [Vector2(-25, 10.85), Vector2(-32.3, 5.5), Vector2(-1.7, -37.7), Vector2(-39, -27)]:
			if Vector2(slot.position.x, slot.position.z).distance_to(spot) < 6.0:
				print("NEAR ", spot, " ", slot.id, " at ", slot.position, " front ", slot.front(), " meta ", slot.get_meta_list())
