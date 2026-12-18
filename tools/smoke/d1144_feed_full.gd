extends SceneTree
## A giant fed full in time through Feed (its confirmation accepted): it eats good by good, the meter fills, the grand
## (pink) pack opens. Nothing saved.
var frame: int = 0
var pl
var card_seen: String = ""


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _find(n: Node, cls: String) -> Node:
	if n.get_script() != null and (n.get_script() as Script).get_global_name() == cls:
		return n
	for c in n.get_children():
		var f := _find(c, cls)
		if f != null:
			return f
	return null


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	var play = pl.play
	play.game.saving = false
	var ev = play.get_node(^"GiantEvent")
	var tester = play.get_node(^"EventTest")
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 100:
		tester.release_giant("daidarabotchi", 1)
	if frame == 400:
		tester.giant_goods()
	if frame == 460:
		ev._feed_all()
	if frame == 480:
		var tc = _find(play, "TradeCard")
		print("CONFIRM ", tc != null)
		if tc != null:
			root.get_texture().get_image().save_png("res://docs/screenshots/events/d1144_feed_confirm.png")
			tc.decided.emit(true)
			tc.queue_free()
	if frame in [700, 1200]:
		print("METER ", ev._meter, " / ", play.game.giant.get("need", "-"), " queue ", ev._queue.size(), " phase ", ev.phase)
	if frame == 1200:
		var m = play.places.places[&"market"]
		if ev.giant != null:
			m.camera.target_position = Vector3(ev.giant.global_position.x, m.camera.target_position.y, ev.giant.global_position.z)
		root.get_texture().get_image().save_png("res://docs/screenshots/events/d1144_eating.png")
	if frame > 1200 and card_seen.is_empty():
		var pc = _find(play, "PackCard")
		if pc != null:
			card_seen = String(pc.pack)
			print("PACK ", card_seen, " coins ", pc.coins, " kokoro ", pc.kokoro, " items ", pc.items)
			root.get_texture().get_image().save_png("res://docs/screenshots/events/d1144_pack.png")
	if frame == 4000 or not card_seen.is_empty() and frame > 1300:
		print("END phase ", ev.phase, " pack ", card_seen)
		return true
	return false
