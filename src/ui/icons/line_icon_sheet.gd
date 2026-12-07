extends Node
## The line icons' review sheet (D76: "a sheet of all icons is reviewed before shipping"): every icon at 64, 32 and
## 24 px, by day (warm paper, ink lines) and by night (the night panel, cream lines), with the real IconGlow shader.
## A dev tool, windowed, from a synced copy:  godot --path <copy> res://src/ui/icons/line_icon_sheet.tscn -- --sheet-out=<dir>

const COLUMNS: int = 15


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out: String = ProjectSettings.globalize_path("res://docs/screenshots/icons")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--sheet-out="):
			out = arg.trim_prefix("--sheet-out=")
	DirAccess.make_dir_recursive_absolute(out)
	var ids: Array[String] = []
	for f: String in ResourceLoader.list_directory(Icons.LINE_DIR):
		if f.ends_with(".svg"):
			ids.append(f.get_basename())
	ids.sort()
	for mode: Array in [["day", Color("f6efe0"), &"ink", Color("4a382e")], ["night", Color(0.07, 0.08, 0.16), &"default", Color("f4ecda")]]:
		for size: int in [64, 32, 24]:
			var image: Image = await _sheet(ids, size, mode[1], mode[2], mode[3])
			image.save_png(out.path_join("line_icons_%s_%d.png" % [mode[0], size]))
			print("SHEET ", mode[0], " ", size)
	# the states, on the night panel
	var states: Image = await _states(["coin", "kitsunebi", "lantern", "fish", "build", "heart"])
	states.save_png(out.path_join("line_icons_states.png"))
	get_tree().quit()


func _sheet(ids: Array[String], size: int, back: Color, state: StringName, text: Color) -> Image:
	var cell := Vector2(maxf(size + 34.0, 92.0), size + 30.0)
	var rows: int = int(ceil(ids.size() / float(COLUMNS)))
	var vp := SubViewport.new()
	vp.size = Vector2i(int(cell.x * COLUMNS) + 20, int(cell.y * rows) + 20)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := ColorRect.new()
	bg.color = back
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	for i: int in ids.size():
		var pos := Vector2(10 + (i % COLUMNS) * cell.x, 10 + (i / COLUMNS) * cell.y)
		var pic: TextureRect = Icons.line(ids[i], size, state)
		pic.position = pos + Vector2((cell.x - size) / 2.0, 2)
		pic.size = Vector2(size, size)
		vp.add_child(pic)
		var name_label: Label = UiStyle.label(ids[i].trim_prefix("catalog_").trim_prefix("town_"), 7, text)
		name_label.position = pos + Vector2(0, size + 6)
		name_label.size = Vector2(cell.x, 12)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.clip_text = true
		vp.add_child(name_label)
	for f: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = vp.get_texture().get_image()
	vp.queue_free()
	return image


func _states(ids: Array) -> Image:
	var names: Array[StringName] = [&"default", &"hover", &"active", &"disabled", &"alert", &"common", &"uncommon", &"rare", &"epic",
		&"mythic", &"legendary"]
	var vp := SubViewport.new()
	vp.size = Vector2i(names.size() * 92 + 20, ids.size() * 84 + 40)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.07, 0.08, 0.16)
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	for c: int in names.size():
		var head: Label = UiStyle.label(String(names[c]), 8, Color("f4ecda"))
		head.position = Vector2(10 + c * 92, 6)
		head.size = Vector2(92, 12)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vp.add_child(head)
		for r: int in ids.size():
			var pic: TextureRect = Icons.line(String(ids[r]), 64, names[c])
			pic.position = Vector2(10 + c * 92 + 14, 28 + r * 84)
			pic.size = Vector2(64, 64)
			vp.add_child(pic)
	for f: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = vp.get_texture().get_image()
	vp.queue_free()
	return image
