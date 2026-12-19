extends SceneTree
## D1230 (run with -- --no-save): a thief in town, then a giant arrives: the thief drops its goods and runs off.
var frame: int = 0
var pl
const OUT := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/"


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
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	var g = pl.play.game
	var te = pl.play.get_node("ThiefEvent")
	var ge = pl.play.get_node("GiantEvent")
	if frame == 300:
		if not g.giant.is_empty():
			g.giant = {}
			ge._clear()
		print("SEND ", te.send_now("pickpocket"))
	if frame == 700:
		print("THIEF before: record ", not g.thief.is_empty(), " node ", te.thief != null)
		var gr = load("res://src/features/events/giant_rules.gd")
		var plan: Dictionary = gr.tonight(g)
		if plan.is_empty():
			print("no giant tonight in this save")
			quit()
			return false
		plan["from"] = g.now() - 5
		plan["to"] = g.now() + 600
		plan["came"] = false
		g.giant_night = plan
		ge._arrive(pl.play.places.places[&"market"], gr.giant_of(String(plan.giant)))
	if frame == 760:
		print("THIEF after: record ", not g.thief.is_empty(), " phase ", te.phase, " giant ", not g.giant.is_empty())
		root.get_viewport().get_texture().get_image().save_png(OUT + "thief_flees_giant.png")
		var last = pl.play.notes.all()[0] if pl.play.notes.has_method("all") else null
		print("NOTE ", last.text if last else "")
		quit()
	return false
