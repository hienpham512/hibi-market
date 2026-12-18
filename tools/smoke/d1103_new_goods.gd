extends SceneTree
var frame: int = 0
const NEW: Array = ["akashiyaki","ebi_gyoza","ebi_tempura","furofuki_daikon","hamaya","harumaki","higasa","hiroshimayaki","ichigo_kakigori","ikayaki","izakaya_yuzushu","kakiage","maneki_neko","mochi_kinchaku","monjayaki","oni_mask","sensu","tokkuri","toro_nagashi","uji_kintoki","yoyo_balloon","yuzushu"]
func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")
func _process(_d: float) -> bool:
	frame += 1
	var pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame == 60:
		var g = pl.play.game
		print("LEVEL ", g.level, " recipes loaded new: ", NEW.filter(func(i): return g.recipes.has(StringName(i))).size(), "/", NEW.size())
		for lot in g.lots.keys() if "lots" in g else []:
			pass
		var seen := {}
		for store in g.setups.keys():
			var t = g.lot_type(String(store))
			if t == null: continue
			var rs = load("res://src/features/market/stall_kitchen.gd").recipes_for(g, t.id)
			if rs.is_empty(): continue
			var news = rs.filter(func(r): return NEW.has(String(r.id))).map(func(r): return "%s(L%d)" % [r.id, r.unlock_level])
			if news.is_empty(): continue
			print("STORE ", store, " type=", t.id, " menu=", g.setups[store].get("order", []), " new=", news)
			seen[String(t.id)] = true
		print("TYPES WITH NEW GOODS BUILT: ", seen.keys())
		var all := {}
		for p in g.market_pieces:
			var t2 = g.lot_type(String(p.uid))
			if t2 != null:
				all[String(t2.id)] = int(all.get(String(t2.id), 0)) + 1
		print("ALL SHOPS: ", all)
		var m = pl.places[&"market"]
		for slot in m.layout.buildings:
			var t3 = g.lot_type(String(slot.id))
			if t3 != null and String(t3.id) in ["oden", "fans_kites"]:
				set_meta("slots", (get_meta("slots", []) as Array) + [slot])
		pl.play.open_store(m, get_meta("slots")[0])
	if frame == 160:
		root.get_texture().get_image().save_png("res://docs/screenshots/d1103_shop_a.png")
		pl.play.close_window()
		var sl: Array = get_meta("slots")
		if sl.size() > 1:
			pl.play.open_store(pl.places[&"market"], sl[1])
	if frame == 260:
		root.get_texture().get_image().save_png("res://docs/screenshots/d1103_shop_b.png")
		return true
	return false
