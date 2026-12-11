extends SceneTree
## Polish-01 item 42: every tier's name plate with the longest customer name of each language, in rows, photographed
## (tools/smoke/plate_sheet.gd -- --out=<file>). Untyped (a -s script).

var frame: int = 0
var out: String = "/tmp/plates.png"
var stage: Node3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	stage = Node3D.new()
	get_root().add_child(stage)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.25, 0.3, 0.25)
	env.environment = e
	stage.add_child(env)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.0, 2.6)
	stage.add_child(cam)
	cam.current = true
	var names: Array = []
	var profiles: Array = []
	for f in ResourceLoader.list_directory("res://data/customers"):
		var pr = load("res://data/customers/" + f.trim_suffix(".remap"))
		if pr != null and "character" in pr and pr.character != null:
			profiles.append(pr)
	var tiers: Array = []
	for t in ["common", "uncommon", "rare", "epic", "legendary", "mythic"]:
		tiers.append(load("res://data/rarity/%s.tres" % t))
	var i: int = 0
	for loc in ["en", "ja", "zh_CN", "ko", "fr", "de", "es", "it", "ru", "vi"]:
		TranslationServer.set_locale(loc)
		var best: String = ""
		for pr in profiles:
			var n: String = tr(pr.character.display_name)
			if n.length() > best.length():
				best = n
		names.append([loc, best])
	TranslationServer.set_locale("en")
	# real customers, their plates added the way the market adds them (CustomerRarity.present)
	profiles.sort_custom(func(a, b): return tr(a.character.display_name).length() > tr(b.character.display_name).length())
	var MC = load("res://src/world/characters/market_character.gd")
	var CR = load("res://src/features/customers/rarity/customer_rarity.gd")
	for k in 4:
		var c = MC.new()
		c.model_scene = profiles[k].character.model
		c.position = Vector3(-1.5 + k * 1.0, -1.2, -0.5)
		stage.add_child(c)
		CR.present(profiles[k], c)
		print("CHAR ", profiles[k].character.display_name, " tier ", profiles[k].tier.tier)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-50, 30, 0)
	stage.add_child(light)
	for row in names.size():
		var plate = load("res://src/features/customers/rarity/rarity_plate.gd").make(tiers[row % tiers.size()], names[row][1], 1.35)
		var holder := Node3D.new()
		holder.position = Vector3(-0.8 if row % 2 == 0 else 0.8, 1.95 - (row / 2) * 0.36, 0) - Vector3(0, 1.58, 0)
		stage.add_child(holder)
		holder.add_child(plate)
		print("PLATE ", names[row][0], " ", names[row][1])


func _process(_d: float) -> bool:
	frame += 1
	if frame == 20:
		get_root().get_texture().get_image().save_png(out)
		print("SAVED ", out)
		return true
	return false
