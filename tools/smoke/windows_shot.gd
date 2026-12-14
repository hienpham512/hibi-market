extends SceneTree
## The redesign's audit: each main window in turn on a COPY of the owner's save (user://perf_saves/), its first tab:
## docs/screenshots/win_<name>.png (local only). -- --only=orders,shop
var frame: int = 0
var pl
var list: Array = ["orders", "shop", "storehouse", "staff", "achievements", "books", "notifications", "town", "farm_store",
	"news", "sets", "my_places"]
var at: int = 0


func _initialize() -> void:
	root.get_node("SaveSystem").save_dir = "user://perf_saves/"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			list = Array(a.trim_prefix("--only=").split(","))
	change_scene_to_file("res://src/features/places/places.tscn")


func _open(name: String) -> void:
	var p = pl.play
	match name:
		"orders": p.open_orders()
		"shop": p.open_shop()
		"storehouse": p.open_storehouse()
		"staff": p.open_staff()
		"job_picker":  # (D559: the job field opened: the game's own picker of cards)
			p.open_staff()
			create_timer(0.4).timeout.connect(func() -> void:
				for b in root.find_children("*", "Button", true, false):
					if String(b.text).ends_with("▾") and b.is_visible_in_tree():
						b.pressed.emit()
						break)
		"umbrella_setup":  # (D529: the umbrella shop sells umbrellas now)
			pl.switch_to(&"market")
			var m2 = pl.places[&"market"]
			pl.game.add_item(&"wagasa", 6)
			pl.game.add_item(&"janome", 3)
			for slot in m2.layout.buildings:
				var t = pl.game.lot_type(slot.id)
				if t != null and String(t.id) == "umbrella":
					p.open_store(m2, slot, 0)
					break
		"craft_table":  # (D529: the craft table's new goods)
			pl.switch_to(&"farm")
			var f = pl.places[&"farm"]
			for slot in f.layout.buildings:
				if String(slot.id) == "craft_table":
					p.open_workshop(f, slot)
		"business":  # (the upgrade bubble of a place built in the market: its name, not its uid)
			pl.switch_to(&"market")
			var m = pl.places[&"market"]
			for slot in m.layout.buildings:
				if String(slot.id) == "p229":
					p.open_business(m, slot)
		"job_pick":  # (D524: the job card after hiring)
			var who: String = String(pl.game.staff.keys()[0])
			p._pick_job(who, pl.game.staff_type(who))
		"build_bar":  # (D525: the build bar without its cards)
			pl.switch_to(&"market")
			p.builder.toggle()
		"staff_night":  # (D530: Sellers, by night: the tsukumo)
			p._staff_night = true
			p.open_staff()
			p._window.show_tab(1)
		"staff_hire":  # (D500: the Sellers to hire, their start level)
			p.open_staff()
			p._window.show_tab(1)
		"offer":  # (D588: a customer's order bubble)
			pl.switch_to(&"market")
			var mo = pl.places[&"market"]
			for who in pl.game.offers:
				if mo.present_ids.has(StringName(who)):
					mo.camera.target_position = mo.present_ids[StringName(who)].position
					create_timer(0.5).timeout.connect(func() -> void: p.open_offer(mo, String(who)))
					break
		"day_over":  # (D589: the card when a market day closes)
			var card = load("res://src/ui/game/day_over_card.gd").new()
			card.day = 89
			card.earned = Money.t("5347銭 + 10心付")
			card.sold = 11
			card.wages = Money.t("570銭")
			p.add_child(card)
		"achievements": p.open_achievements()
		"books": p.open_books()
		"notifications": p.open_notifications()
		"town": p.open_town()
		"farm_store": p.open_farm_store()
		"temple": p.open_temple()  # (D517: wishes)
		"home":  # (D555: a home's residents: the hearts and likes on their cards)
			pl.switch_to(&"market")
			var mh = pl.places[&"market"]
			for slot in mh.layout.buildings:
				var th = pl.game.lot_type(slot.id)
				if th != null and int(th.kind) == 1 and not p._home_residents(slot).is_empty():
					p.open_home_info(slot, mh)
					break
		"stall_staff":  # (D524: a stall's Staff tab: its staff listed right there)
			pl.switch_to(&"market")
			var m = pl.places[&"market"]
			for slot in m.layout.buildings:
				var t = pl.game.lot_type(slot.id)
				if t != null and int(t.kind) == 0 and slot.in_menu:
					p.open_store(m, slot, 1)
					break
		"keeper":  # (D519: the order keeper's card: rushing allowed, a typed amount a day)
			var who: String = ""
			for id in pl.game.staff:
				if String(pl.game.staff[id].get("job", "")) == "orders":
					who = String(id)
			if who.is_empty():
				for id in pl.game.staff:
					var d = pl.game.staff_type(String(id))
					if d != null and int(d.role) == 0:
						who = String(id)
						pl.game.staff[id]["job"] = "orders"
						break
			pl.game.staff[who]["rush"] = true
			p.open_helper_info(who)
		"farm_store_trees": p.open_farm_store(1)
		"farm_store_decor": p.open_farm_store(4)
		"info_tree": p.open_info("tree_peach_tree")
		"farm_store_fac": p.open_farm_store(5)
		"farm_build_fac", "farm_build_pens":  # (D510c: the farm's build mode shop: factories, pens)
			pl.switch_to(&"farm")
			p.build._place_tab = 2 if name == "farm_build_fac" else 3
			p.build.open_place()  # (D505: factory cards show the building)
		"farm_store_pens": p.open_farm_store(6)
		"storehouse_creatures":  # (D505: the woods' creatures on their own)
			p.open_storehouse()
			p._window.show_tab(7)
		"skills_zoom":  # (D505: zoomed in, the tree's wedges and lines stay)
			p.open_town()
			p.open_skill_tree()
			for i in 6:
				p._skill_screen.view().zoom_step(1)
		"news": p.open_news()
		"sets": p.open_sets()
		"my_places": p.open_my_places()
		"map": pl.open_world_map()
		"info_iburigakko": p.open_info("iburigakko")  # (D504: where it is made)
		"build_services", "build_decor":  # (D520: the Attraction tags)
			pl.switch_to(&"market")
			p.builder._place_tab = 9 if name == "build_services" else 10
			p.builder.open_catalogue()
		"build_shop":  # (D498: the market's build shop on its stalls)
			pl.switch_to(&"market")
			p.builder._place_tab = 4
			p.builder.open_catalogue()
		"book", "book2":  # (D497: the first resident with a story; book2 its first chapter)
			for who in pl.game.residents:
				if not StoryPage.pages_for(StringName(who)).is_empty():
					p.open_story_book(String(who), 1 if name == "book2" else 0)
					break


func _process(_delta: float) -> bool:
	frame += 1
	pl = current_scene
	if pl == null or not ("places" in pl) or not pl.loaded:
		frame = 0
		return false
	if frame == 30 and pl.title != null:
		pl.title.continue_pressed.emit()
	if frame > 60:
		for n in root.find_children("*", "CanvasLayer", true, false):  # (the story's scenes closed)
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("story_scene.gd"):
				n.finished.emit()
				n.queue_free()
	if frame < 200:
		return false
	var k: int = (frame - 200) % 60
	if k == 0:
		if at >= list.size():
			return true
		pl.play.close_window()
		pl.hud.close_popups()
		for n in root.get_children():  # (D559: an open picker closed too)
			if n.get_script() != null and String(n.get_script().resource_path).ends_with("card_picker.gd"):
				n.queue_free()
		if pl.place_list != null and is_instance_valid(pl.place_list):
			pl.place_list.queue_free()
		for n in pl.play.get_children():
			if n.get_script() != null and (String(n.get_script().resource_path).ends_with("story_book.gd") or String(n.get_script().resource_path).ends_with("info_card.gd")):
				n.queue_free()
		_open(String(list[at]))
	elif k == 50:
		var w = pl.play._window
		if w != null and is_instance_valid(w) and w._sheet != null:  # (D590: every window the same size)
			print("SHEET %-22s %s" % [String(list[at]), w._sheet.size])
		root.get_texture().get_image().save_png("res://docs/screenshots/win_%s.png" % String(list[at]))
		at += 1
	return false
