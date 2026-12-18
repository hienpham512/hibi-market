extends SceneTree
## D1103: golden rice in Helpers first, no seeds: the crop keeper buys a rare packet (kokorozuke) and sows a paddy
## (owner's save).
var frame: int = 0
var pl
var t0: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _report(tag: String) -> void:
	var g = pl.play.game
	var growing: int = 0
	for k in g.fields:
		if String((g.fields[k] as Dictionary).get("crop", "")) == "golden_rice":
			growing += 1
	var free_paddies: int = 0
	var farm = pl.places[&"farm"]
	for i in farm.layout.pieces.size():
		if farm.layout.pieces[i].kind == PlacePiece.Kind.PADDY and load("res://src/features/economy/market_rules.gd").growth(g, pl.play.field_key(i)) < 0.0 and not pl.play._plot_locked(farm, i):
			free_paddies += 1
	print("%s first=%s seeds=%d growing=%d kokoro=%d free_paddies=%d keepers=%s" % [tag, g.helpers_first, int(g.seeds.get("golden_rice", 0)),
		growing, g.kokorozuke, free_paddies, g.staff.keys().filter(func(w): return String(g.staff[w].job) == "fields")])


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 90:
		pl.switch_to(&"farm")
		_report("START")
		t0 = Time.get_ticks_msec()
	if frame > 90 and frame % 600 == 0:
		_report("T+%ds" % ((Time.get_ticks_msec() - t0) / 1000))
	if frame > 90 and Time.get_ticks_msec() - t0 > 100000:
		_report("END")
		return true
	return false
