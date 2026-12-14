extends SceneTree
## D567: every market building at every level against its footprint: how far it spills over and how far its middle is
## from the footprint's middle (the TEST COPY's dev account: all the shops and the town's homes).
var frame: int = 0
var pl
var jobs: Array = []  # [slot, level]
var at: int = 0
var worst: Dictionary = {}


func _initialize() -> void:
	load("res://src/features/places/dev_account.gd").active = true  # (its own save folder: all the shops)
	change_scene_to_file("res://src/features/places/places.tscn")


func _measure(m, slot) -> Array:
	var node: Node3D = m.building_nodes.get(slot.id)
	var d = slot.get_meta(&"piece")
	var box := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var top: Node = mi
		while top.get_parent() != node and top.get_parent() != null:
			top = top.get_parent()
		if String(top.name).begins_with("Contact") or String(top.name).begins_with("Emblem"):
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var turned: bool = absf(sin(deg_to_rad(slot.yaw_degrees))) > 0.5
	var fw: float = float(d.size.y if turned else d.size.x) * 2.0
	var fd: float = float(d.size.x if turned else d.size.y) * 2.0
	var over: float = maxf(box.size.x - fw, box.size.z - fd)
	var mid := Vector2(box.position.x + box.size.x * 0.5, box.position.z + box.size.z * 0.5)
	var off: float = mid.distance_to(Vector2(slot.position.x, slot.position.z))
	return [String(d.id), over, off, box.size.x, box.size.z, fw, fd]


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
	if frame == 200 and m.layout.buildings.filter(func(sl): return sl.has_meta(&"piece")).is_empty():
		frame = 199  # (wait: the market is still being built)
		return false
	if frame == 200:
		for slot in m.layout.buildings:
			if slot.has_meta(&"piece"):
				for lv in range(1, slot.levels.size() + 1):
					jobs.append([slot, lv])
		print("FOOT jobs ", jobs.size())
	if frame > 200 and at < jobs.size() and (frame - 200) % 45 == 1:
		m.set_building_level(jobs[at][0].id, jobs[at][1])
	if frame > 200 and at < jobs.size() and (frame - 200) % 45 == 40:
		var r: Array = _measure(m, jobs[at][0])
		var key: String = "%s lv%d" % [r[0], jobs[at][1]]
		worst[key] = r
		at += 1
	if frame > 200 and at >= jobs.size() and not jobs.is_empty():
		var bad: int = 0
		for k in worst:
			var r: Array = worst[k]
			if r[1] > 0.05 or r[2] > 0.15:
				bad += 1
				print("FOOT BAD %-28s over %.2f m  off-centre %.2f m  (model %.1fx%.1f on %.0fx%.0f)" % [k, r[1], r[2], r[3], r[4], r[5], r[6]])
		print("FOOT checked ", worst.size(), " building-levels; outside or off-centre: ", bad)
		return true
	return false
