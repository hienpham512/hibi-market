extends SceneTree
## D1220 (run with -- --no-save): talk icons over never-talked customers; a talk ticks Talked (an islander too); the
## Customers window; Orders' Customers' orders and Taken orders' pause; a full heart's gift card.
var frame: int = 0
var pl
const SHOTS := "/Users/thihienpham/Documents/GitHub/games/hibi-market/docs/screenshots/d1195/"


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _shot(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(SHOTS + n + ".png")


func _process(_d: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame < 250:
		for n in root.find_children("*", "", true, false):
			var sc = n.get_script()
			if sc != null and String(sc.resource_path).get_file() in ["info_card.gd", "guide_card.gd", "story_scene.gd", "need_card.gd", "day_over_card.gd", "level_up_card.gd", "pack_pick.gd"]:
				n.queue_free()
	if frame == 200 and pl.play.places.current != &"market":
		pl.play.places.switch_to(&"market")
	var g = pl.play.game
	var mk = pl.play.places.places.get(&"market")
	if frame == 600:
		var talk_n: int = 0
		var never: int = 0
		for cid in mk.present_ids:
			var s = pl.play._labels.get(mk.present_ids[cid])
			if pl.play._is_customer(String(cid)) and int(g.lifetime.get("talked_" + String(cid), 0)) == 0:
				never += 1
			if s != null and is_instance_valid(s) and s.visible and s.texture != null and String(s.texture.resource_path).get_file() == "talk.svg":
				talk_n += 1
		print("NEVER TALKED HERE ", never, "  TALK ICONS ", talk_n)
		_shot("talk_icons")
		pl.play.open_chat("i03_ami")
	if frame == 660:
		print("AMI talked=", int(g.lifetime.get("talked_i03_ami", 0)))
		for l in pl.play._chat.find_children("*", "Label", true, false):
			if l.text.contains("Talked") or l.text.contains(tr("Talked")):
				print("  chat mark: ", l.text)
		_shot("chat_ami")
		pl.play._chat.close()
	if frame == 700:
		pl.play.open_customers_met()
	if frame == 760:
		_shot("customers_met")
		pl.play.close_window()
		# a talked customer's order, for the Orders section
		var who: String = ""
		for cid in mk.present_ids:
			if pl.play._is_customer(String(cid)) and not g.offers.has(String(cid)) and not g.requests.has(String(cid)):
				who = String(cid)
				break
		g.lifetime["talked_" + who] = 1
		g.offers[who] = {"who": who, "items": {"daikon": 2, "green_tea": 1}, "coins": 120, "xp": 4, "fox": 3, "seconds": 900, "tier": 2, "told": true}
		pl.play.open_orders(1)
	if frame == 820:
		_shot("orders_customers")
		pl.play.close_window()
		pl.play.open_orders(0)
	if frame == 880:
		_shot("orders_taken")
		pl.play.close_window()
		pl.play._heart_gift_told("c01_hana", {"kind": "keepsake", "id": "keepsake_c01_hana", "items": {"green_tea": 4, "matcha": 4}, "coins": 500, "kokoro": 30})
	if frame == 1000:
		_shot("heart_gift")
		quit()
	return false
