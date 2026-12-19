extends SceneTree
## D1195 (run with -- --no-save): the owner: "the giant's coming-soon notice, I go to the market and don't see it":
## tonight's plan, the clock, and every second what the giant event does at the market.
var frame: int = 0
var pl
var ge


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
	if frame == 200:
		ge = pl.play.get_node(^"GiantEvent")
		var g = pl.play.game
		var GR = load("res://src/features/events/giant_rules.gd")
		var day: int = load("res://src/features/economy/market_rules.gd").game_day(g.now())
		print("NOW ", g.now(), " hour ", load("res://src/features/economy/market_rules.gd").hour_of(g.now()), " day ", day, " level ", g.level)
		print("NIGHT ", g.giant_night)
		print("PLAN today ", GR.plan_for(g, day))
		print("PLAN next ", GR.plan_for(g, day + 1))
		print("GIANT rec ", g.giant)
		if pl.play.places.current != &"market":
			pl.play.places.switch_to(&"market")
	if frame > 200 and frame % 60 == 0 and ge != null and frame < 200 + 60 * 120:
		var g = pl.play.game
		var n: Dictionary = g.giant_night
		print("T%d at=%s hour=%.2f now=%d from=%d to=%d came=%s giant=%s rec=%s node=%s phase=%d busy=%s" % [frame / 60, pl.play.places.current,
			load("res://src/features/economy/market_rules.gd").hour_of(g.now()), g.now(), int(n.get("from", 0)), int(n.get("to", 0)), n.get("came", false),
			n.get("giant", "?"), g.giant.keys(), ge.giant != null, ge.phase, ge._busy])
	if frame == 200 + 60 * 120:
		quit()
	return false
