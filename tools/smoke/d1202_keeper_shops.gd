extends SceneTree
## D1202 (run with -- --no-save): the owner: "the order helpers are stuck in one place doing nothing": the order keepers
## at the farm, every 5 s: busy, shift, rest, where they stand, the work they logged, what the orders need.
var frame: int = 0
var pl
const WHO: Array = ["f01_hiro", "f04_nana"]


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
	if frame == 190:
		pl.play.game.coins += 100000
		print("SHIFT ", (pl.play.ask(&"shift_time", {"to_hour": 10.0, "forward": true})))
	if frame == 260:
		var g0 = pl.play.game
		g0.taken = []
		g0.requests = {}
		g0.orders = []
		for slot in pl.play.places.places.market.layout.buildings:
			if not g0.sellers_at(String(slot.id)).is_empty() and g0.stock_total(slot.id) > 0:
				g0.stock[String(slot.id)] = {}
				print("EMPTIED ", slot.id, " ", g0.lot_type(slot.id).id)
				break
		print("AUTO ", pl.play._auto_first())
	if frame == 200 and pl.play.places.current != &"farm":
		pl.play.places.switch_to(&"farm")
	if frame > 300 and frame % 300 == 0:
		var g = pl.play.game
		var MR = load("res://src/features/economy/market_rules.gd")
		var farm = pl.play.places.places.farm
		var needs = MR.keeper_needs(g, true)
		print("T%d at=%s clock=%.2f hour_of=%.2f light=%.2f taken=%d" % [frame / 60, pl.play.places.current, GameClockProbe.h(root), MR.hour_of(g.now()), farm.lighting.hour(), g.taken.size()])
		for w in WHO:
			var c = farm.life.helpers.get(w) if farm.life != null else null
			var s: Dictionary = g.staff.get(w, {})
			print("   %s busy=%s shift=%s rest=%d pos=%s log=%s" % [w, pl.play._helper_busy.has(w), g.on_shift(w), MR.resting_left(g, w),
				str(c.global_position.round()) + " vis=" + str(c.visible) if c != null and is_instance_valid(c) else "-", (s.get("log", []) as Array).slice(-2) if s.has("log") else s.get("last", "")])
	if frame == 300 + 60 * 60:
		quit()
	return false


class GameClockProbe:
	static func h(r: Node) -> float:
		return float(r.get_node(^"/root/GameClock").call(&"hour"))
