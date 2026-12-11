class_name LandSigns
extends Node3D
## D216 (the owner: "in the market, how do I rent new land?"): renting was only in Build > Land. Now each plot of land
## the player doesn't own has a tatefuda notice board standing on it, at its side nearest the town and facing it, with
## 貸地 ("land for rent") and its price brushed on the board (or the level it opens at). Clicking the board opens a
## small window to rent it (GamePlay.open_rent). The boards go when the land is the player's.

const MODEL: String = "res://assets/models/world/tatefuda_rent_a.glb"
const NAMES: Dictionary = {"east_town": "East town", "lakeside_north": "Lakeside, north", "far_bank": "The far bank",
	"east_hill": "East hill", "temple_hill": "Temple hill", "port": "The port",
	"west_fields": "West fields", "west_wood": "West wood", "southwest_shore": "South-west shore", "north_ridge": "North ridge",
	"northeast_terraces": "North-east terraces", "east_terraces": "East terraces", "east_meadows": "East meadows"}  # (polish-03 #25)
const _WORDS_P3: Array = ["West fields", "West wood", "South-west shore", "North ridge", "North-east terraces", "East terraces",  # i18n
	"East meadows"]  # i18n
const _WORDS: Array = ["East town", "Lakeside, north", "The far bank", "East hill", "Temple hill", "The port",  # i18n
	"Land for rent"]  # i18n
const REACH: float = 1.6

var market: MarketBase
var game: GameState
var signs: Dictionary = {}  # plot id -> its board (Node3D)


func refresh() -> void:
	for id: String in signs.keys():
		if game.land_plots.has(id):
			(signs[id] as Node3D).queue_free()
			signs.erase(id)
		else:
			_write(signs[id] as Node3D, id)
	for id: String in MarketGrid.PLOTS:
		if game.land_plots.has(id) or signs.has(id):
			continue
		var at: Vector3 = _spot(id)
		if at == Vector3.INF:
			continue
		var scene := load(MODEL) as PackedScene
		if scene == null:
			return
		var board: Node3D = scene.instantiate()
		board.name = "LandSign_%s" % id
		add_child(board)
		var town: Vector2 = _town_centre()
		board.position = at
		board.rotation.y = atan2(town.x - at.x, town.y - at.z)  # (its face (+Z) toward the town)
		ToonMaterials.apply(board)
		_write(board, id)
		board.set_meta(&"tooltip", tr("Land for sale"))
		signs[id] = board


## The plot whose board is at the point, "" for none.
func sign_at(point: Vector3) -> String:
	for id: String in signs:
		var b := signs[id] as Node3D
		if Vector2(point.x - b.global_position.x, point.z - b.global_position.z).length() < REACH:
			return id
	return ""


func _write(board: Node3D, id: String) -> void:
	for old: Node in board.find_children("Words*", "Label3D", false, false):
		old.queue_free()
	var spec: Array = MarketGrid.PLOTS[id]
	var open: bool = game.level >= int(spec[2])
	var font: Font = PlaceBase._sign_font()
	for line: Array in [["貸地", 1.38, 64], [(Money.t("%d銭") % int(spec[1])) if open else (tr("Level %d") % int(spec[2])), 1.12, 40]]:
		var l := Label3D.new()
		l.name = "Words%d" % int(line[2])
		l.text = String(line[0])
		l.font = font
		l.font_size = int(line[2])
		l.pixel_size = 0.0042
		l.modulate = Color(0.16, 0.1, 0.08)
		l.outline_size = 0
		l.shaded = true
		l.position = Vector3(0, float(line[1]), 0.06)
		board.add_child(l)
	# (D247: no floating tag over the board; the tooltip says what it is)
	board.set_meta(&"tooltip", tr("Land for rent") + " · " + tr(String(NAMES.get(id, id))))


func _town_centre() -> Vector2:
	var box := Rect2()
	var first := true
	for id: String in game.land_plots:
		var r: Rect2 = MarketGrid.PLOTS[id][0]
		box = r if first else box.merge(r)
		first = false
	return box.get_center() if not first else Vector2.ZERO


## A dry, free spot inside the plot, as near the player's land as it can be.
func _spot(id: String) -> Vector3:
	var r: Rect2 = (MarketGrid.PLOTS[id][0] as Rect2).grow(-1.5)
	var town: Vector2 = _town_centre()
	var start := Vector2(clampf(town.x, r.position.x, r.end.x), clampf(town.y, r.position.y, r.end.y))
	var grid: MarketGrid = market.world.grid if market.world != null else null
	for ring: int in 40:
		for i: int in maxi(1, ring * 6):
			var a: float = TAU * float(i) / float(maxi(1, ring * 6))
			var p: Vector2 = start + Vector2(cos(a), sin(a)) * float(ring)
			if not r.has_point(p):
				continue
			var w := Vector3(p.x, 0, p.y)
			if grid != null:
				var c: Vector2i = grid.cell_of(w)
				if grid.kind(c) != "land" or grid.taken(c):
					continue
			var h: float = market.terrain.height(p.x, p.y) if market.terrain != null else 0.0
			if h < LookDev.WATER_LEVEL + 0.15:
				continue
			return Vector3(p.x, h, p.y)
	return Vector3.INF
