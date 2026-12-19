extends SceneTree
## D1186 (run with -- --no-save): the owner: "the notice says a thief is stealing, I click it and don't see him (I was
## at the market)": every second, the thief's record, its node, its phase, the notice.
var frame: int = 0
var pl
var ev


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 200:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200:
		ev = pl.play.get_node(^"ThiefEvent")
		if pl.play.places.current != &"market":
			pl.play.places.switch_to(&"market")
	if frame > 200 and frame % 60 == 0 and ev != null:
		var g = pl.play.game
		var t: Dictionary = g.thief
		var hud = pl.play.hud
		print("T%d at=%s phase=%d node=%s rec=%s now=%d until=%d since=%d sess=%d busy=%s toast='%s' vis=%s" % [frame / 60, pl.play.places.current, ev.phase,
			ev.thief != null and is_instance_valid(ev.thief), t.keys(), g.now(), int(t.get("until", 0)), int(t.get("since", -1)), ev._session_since, ev._busy,
			hud._toast.text.left(40), hud._toast_pill.visible])
		if ev.thief != null and is_instance_valid(ev.thief):
			print("   thief at ", ev.thief.global_position, " visible ", ev.thief.is_visible_in_tree())
	if frame == 200 + 60 * 90:
		quit()
	return false
