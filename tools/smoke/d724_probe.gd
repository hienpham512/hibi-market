extends SceneTree
var frame: int = 0
var pl
var who: String = ""
var seller: String = ""
var was: Vector3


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
	var play = pl.play if frame > 40 else null
	match frame:
		150:
			pl.game.coins += 100000
			var d = load("res://data/staff/f01_hiro.tres") if ResourceLoader.exists("res://data/staff/f01_hiro.tres") else null
			if d == null:
				for f in DirAccess.get_files_at("res://data/staff"):
					var dd = load("res://data/staff/" + f.trim_suffix(".remap"))
					if dd != null and dd.role == 0 and dd.fixed_job.is_empty():
						d = dd
						break
			print("HIRE ", d.id if d != null else "none", " role ", d.role if d != null else -1)
			_hire_now(d)
		156:
			print("HIRED ", who, " on farm after 6 frames: ", pl.places[&"farm"].life.helpers.has(who))
		200:
			var farm = pl.places[&"farm"]
			print("HIRED ", who, " on farm now: ", farm.life.helpers.has(who))
			for w in pl.game.staff:
				if String(pl.game.staff[w].job).begins_with("store:"):
					seller = String(w)
					break
			pl.switch_to(&"market")
		350:
			var m = pl.places[&"market"]
			var c = play._seller_nodes.get(seller)
			was = c.position if c != null else Vector3.ZERO
			var slot = m.layout.building(StringName(String(pl.game.staff[seller].job).trim_prefix("store:")))
			slot.position += Vector3(4, 0, 0)
			play.staff_refresh_now()
		360:
			var c2 = play._seller_nodes.get(seller)
			print("SELLER ", seller, " moved by ", (c2.position - was) if c2 != null else "none")
			return true
	return false


func await_hire(before: Array) -> void:
	for f in 20:
		await process_frame
		for k in pl.game.staff:
			if not before.has(k):
				who = String(k)
				return


func _hire_now(d) -> void:
	var r = await pl.play.ask(&"hire_staff", {"who": String(d.id), "confirmed": true})
	who = String(r.data.get("who", d.id)) if r.accepted else ""
	print("HIRE accepted ", r.accepted, " ", r.error)
	await pl.play.ask(&"assign_staff", {"who": who, "job": "fields"})
