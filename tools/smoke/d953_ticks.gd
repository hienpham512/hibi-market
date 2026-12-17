extends SceneTree
## D953: what GamePlay's periodic work costs, on a COPY of the owner's save: each function of its ticks (the second's,
## the staff round's, the view's) called alone a few times, its median time. -- --place=farm
var frame: int = 0
var pl
var place: StringName = &"market"
const NAMES: Array = ["_record", "_notify", "_sell", "_spawn", "_spawn_char", "_wilds_tick", "_water_signs_tick", "_menu_waiting", "_ready_notes", "_show_day_orders", "_orders_short",
	"_check_expired", "_temple_markers", "_sync_island_ship", "_island_tick", "_notify_tick", "_plate_ready",
	"_services_tick", "_ships_tick", "_show_market", "_watch_lines", "_check_day", "_extras_tick", "_season_swap",
	"_weather_tips", "_refill_orders", "_helpers_restock", "_move_in", "_refill_requests", "_shop_ask_tick", "_show_goals",
	"_boat_sign", "_show_rest_tags", "_session_light", "_wrap_tooltip", "_update_hover_0", "_follow_held", "_rock_luxury_ship",
	"_view", "_staff_work", "_helpers_round"]


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--place="):
			place = StringName(a.trim_prefix("--place="))
	change_scene_to_file("res://src/features/places/places.tscn")


func _time(p, name: String) -> float:
	var t0: int = Time.get_ticks_usec()
	match name:
		"_update_hover_0":
			p._update_hover(0.016)
		"_orders_short":
			for o in p.game.taken:
				p.order_short_reason(o)
				p._order_coming(o)
				p._first_fix(o)
		"_spawn":
			var m = pl.places[&"market"]
			var prof = m.visitors.profiles[randi() % m.visitors.profiles.size()]
			var c = m.visitors.spawn(prof)
		"_spawn_char":
			var m2 = pl.places[&"market"]
			var prof2 = m2.visitors.profiles[randi() % m2.visitors.profiles.size()]
			var c2 = MarketCharacter.new() if false else null
			var mc = load("res://src/world/characters/market_character.gd").new()
			mc.model_scene = prof2.character.model
			mc.lighting = m2.lighting
			m2.add_child(mc)
		"_record":
			p.game.record(&"sell", 1)
		"_notify":
			p.game.notify()
		"_sell":
			var m4 = pl.places[&"market"]
			for slot in m4.layout.buildings:
				var st: Dictionary = p.game.stock.get(String(slot.id), {})
				for item in st:
					if int(st[item]) > 0:
						root.get_node("Backend").submit(load("res://src/core/backend/backend_request.gd").new(&"sell", {"store": String(slot.id), "item": String(item), "night": false, "level": slot.level}))
						return (Time.get_ticks_usec() - t0) / 1000.0
		"_view":
			p._view_in = 0.0
			p._process(0.0001)
		_:
			p.call(name)
	return (Time.get_ticks_usec() - t0) / 1000.0


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60 and pl.current != place:
		pl.switch_to(place)
	for n in root.find_children("*", "", true, false):
		var s = n.get_script()
		if s != null and (String(s.resource_path).ends_with("story_scene.gd") or String(s.resource_path).ends_with("day_over_card.gd")):
			n.queue_free()
	if frame != 500:
		return frame > 520
	var p = pl.play
	var rows: Array = []
	for name: String in NAMES:
		if not name in ["_update_hover_0", "_view", "_orders_short", "_spawn", "_spawn_char", "_record", "_notify", "_sell"] and not p.has_method(name):
			continue
		var ts: Array = []
		for i in 5:
			ts.append(_time(p, name))
		ts.sort()
		rows.append([ts[2], name])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows:
		print("TICK %-22s %.2f ms" % [r[1], r[0]])
	return false
