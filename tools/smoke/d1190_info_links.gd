extends SceneTree
## D1190 (run with -- --no-save): every clickable line of an item's card: which window, tab and blinking card it opens.
var frame: int = 0
var pl
var jobs: Array = []  # [item id, line index, words]
var at: int = -1
var wait: int = 0


func _initialize() -> void:
	change_scene_to_file("res://src/features/places/places.tscn")


func _report(job: Array) -> void:
	var w = pl.play._window
	var t: String = "-"
	var tab_name: String = "-"
	var blink: String = ""
	if w != null and is_instance_valid(w):
		t = String(w.title)
		if int(w.tab) < w.tabs.size():
			tab_name = String(w.tabs[int(w.tab)][1])
		blink = String(w.highlight)
	var others: Array = []
	for n in pl.play.get_tree().get_nodes_in_group(&"modal"):
		if n != w and n.get_script() != null:
			others.append(String(n.get_script().resource_path).get_file())
	print("LINK %s | %s || at=%s win='%s' tab='%s' blink='%s' other=%s" % [job[0], String(job[2]).left(60), pl.play.places.current, t, tab_name, blink, others])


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
		return false
	if frame == 200:
		var ids: Array = OS.get_environment("ITEMS").split(",") if OS.get_environment("ITEMS") != "" else ["daikon", "rice", "mochi", "persimmon", "ayu", "wood", "stone", "silk", "egg", "land_deed", "plank", "bamboo", "banana", "miso"]
		for id in ids:
			var it = pl.play.game.items.get(StringName(id))
			if it == null:
				continue
			var lines: Array = pl.play._item_story(it)
			for i in lines.size():
				if lines[i].size() > 3 and (lines[i][3] as Callable).is_valid():
					jobs.append([id, i, String(lines[i][1])])
		print("JOBS ", jobs.size())
	if frame > 200 and wait > 0:
		wait -= 1
		if wait == 0:
			_report(jobs[at])
			pl.play.close_all_modals()
		return false
	if frame > 200:
		at += 1
		if at >= jobs.size():
			quit()
			return false
		var job: Array = jobs[at]
		var it = pl.play.game.items.get(StringName(job[0]))
		var lines: Array = pl.play._item_story(it)
		pl.play.close_all_modals()
		(lines[int(job[1])][3] as Callable).call()
		wait = 240
	return false
