extends SceneTree
## D1376 (run with -- --no-save): a giant released at the market: it walks up to a building's wall and smashes (its
## smash clip, the blows); the bell (forced near) throws it back and its countdown resets; fed into the blue it strolls.
## Pictures: docs/screenshots/d1376/.
var frame: int = 0
var pl
var ev
var fed_at: int = -1
var bell_at: int = -1
var shots: int = 0
var last_pos := Vector3.ZERO
var moved: float = 0.0
const OUT: String = "res://docs/screenshots/d1376/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(name: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("GIANT shot ", name)


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	pl.play.game.saving = false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 200:
		pl.play.game.damaged.clear()
		pl.play.get_node(^"EventTest").release_giant("daidarabotchi")
		ev = pl.play.get_node(^"GiantEvent")
	if ev == null or frame < 260:
		return false
	var g = ev.giant
	var m = pl.play.places.places[&"market"]
	if g != null and is_instance_valid(g):
		m.camera.target_position = Vector3(g.global_position.x, 0, g.global_position.z)
		m.camera.target_zoom = 0.32
	if frame % 60 == 0 and g != null and is_instance_valid(g):
		var d: float = -1.0
		for sp: Array in ev._targets(m):
			if String(sp[0]) == ev._target:
				d = Vector2((sp[1] as Vector3).x, (sp[1] as Vector3).z).distance_to(Vector2(g.position.x, g.position.z)) - float(sp[3])
		if last_pos != Vector3.ZERO:
			moved += last_pos.distance_to(g.position)
		last_pos = g.position
		print("T%d phase=%d target=%s wall_dist=%.1f cd=%s action=%s state=%s meter=%.2f moved=%.1f" % [frame / 60, ev.phase, ev._target, d,
			ev._cd_store, g.action, g.state, ev._meter / maxf(float(pl.play.game.giant.get("need", 1.0)), 0.001), moved])
	if not ev._cd_store.is_empty() and shots == 0:
		shots = 1
		bell_at = frame + 150
	if shots == 1 and frame == bell_at - 100:
		_shot("01_wind_up")
	if shots == 1 and frame == bell_at - 82:
		_shot("02_slam")
	if shots == 1 and frame == bell_at:
		shots = 2
		var cd: String = ev._cd_store
		# (the bell, as if near a shrine: the push and the countdown reset)
		var r = pl.play.game.giant
		r["smashing"] = {}
		ev._end_countdown()
		var away: Vector3 = (g.position - ev._centre)
		g.walk(PackedVector3Array())
		g.create_tween().tween_property(g, "position", g.position + Vector3(6, 0, 6), 0.6)
		g.play_action(&"stagger")
		ev.phase = 1  # (as the bell does: WALK)
		ev._stunned_until = ev._time + 4.6
		print("GIANT bell rung at ", cd, " cd now '", ev._cd_store, "' smashing ", r.get("smashing"))
	if shots == 2 and frame == bell_at + 20:
		_shot("03_stagger")
	if shots == 2 and not ev._cd_store.is_empty() and fed_at < 0:
		print("GIANT walked back and started again at ", ev._cd_store)
		_shot("04_back_again")
		ev._meter = float(pl.play.game.giant.get("need", 1.0)) * 0.7  # (into the blue)
		fed_at = frame
		moved = 0.0
	if fed_at > 0 and frame == fed_at + 60 * 25:
		print("GIANT fed: moved %.1f m in 25 s, target '%s' cd '%s'" % [moved, ev._target, ev._cd_store])
		_shot("05_strolling")
		quit()
	if frame > 260 + 60 * 150:
		print("GIANT probe timed out")
		quit()
	return false
