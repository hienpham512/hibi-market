extends "res://tests/test_case.gd"
## Icons in two levels (D76, docs/ui-localization.md): every item, town building and shop entry has its simple line
## icon (assets/ui/icons/line/<id>.svg: white strokes, outline only) and its full art (assets/ui/art/items/<id>.png).


func _ids() -> Array[String]:
	var ids: Array[String] = []
	for f: String in DirAccess.get_files_at("res://data/items"):
		if f.ends_with(".tres"):
			ids.append(f.get_basename())
	for f: String in DirAccess.get_files_at("res://data/town"):
		if f.ends_with(".tres"):
			ids.append("town_" + f.get_basename())
	var catalog := load("res://data/catalog/catalog.tres") as DecorCatalog
	for e: Dictionary in catalog.entries:
		ids.append("catalog_" + String(e.id))
	return ids


func test_every_id_has_both_levels() -> void:
	var missing_line: Array[String] = []
	var missing_art: Array[String] = []
	for id: String in _ids():
		var own: String = String(Icons.SAME_PICTURE.get(id, id))  # (D772: shown with another's picture for now)
		if not FileAccess.file_exists("res://assets/ui/icons/line/%s.svg" % own):
			missing_line.append(id)
		if not FileAccess.file_exists("res://assets/ui/art/items/%s.png" % own):
			missing_art.append(id)
	assert_eq(missing_line, [] as Array[String], "every id has a line icon")
	assert_eq(missing_art, [] as Array[String], "every id has its full art")


func test_line_icons_are_white_strokes_on_the_64_grid() -> void:
	for f: String in DirAccess.get_files_at("res://assets/ui/icons/line"):
		if not f.ends_with(".svg"):
			continue
		var text: String = FileAccess.get_file_as_string("res://assets/ui/icons/line/" + f)
		assert_true(text.contains('viewBox="0 0 64 64"') and text.contains('fill="none"') and text.contains('stroke="#ffffff"'),
			"%s: outline only, white strokes, 64 px grid" % f)


func test_the_interface_icons_exist() -> void:
	for id: String in ["coin", "kitsunebi", "star", "clock", "day", "moon", "rain", "storehouse", "orders", "book", "shop",
			"build", "settings", "goals", "heart", "person", "home", "lantern", "sickle", "seed_bag", "fish", "close", "check",
			"tier_common", "tier_uncommon", "tier_rare", "tier_epic", "tier_mythic", "tier_legendary"]:
		assert_true(FileAccess.file_exists("res://assets/ui/icons/line/%s.svg" % id), "the %s line icon" % id)
