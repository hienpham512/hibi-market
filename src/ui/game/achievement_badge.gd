class_name AchievementBadge
extends Control
## D780 (the owner: "make the achievements look better, drawn, Japanese style, all of them"): each achievement as a mon
## (家紋) crest drawn by the game: a scalloped flower-edged disc with a double rim in its tier's metal (bronze, silver,
## gold), the picture of what it is about in the middle, its page's kanji on a small plaque at the top, a progress arc
## round the rim while it is under way (the crest dimmed), and once done a red hanko seal "済" at its lower right; the
## ones that give a title also hang a red cord with a tassel.

const METALS: Array[Color] = [Color(0.80, 0.52, 0.32), Color(0.80, 0.83, 0.88), Color(1.0, 0.80, 0.38)]  # bronze, silver, gold
const PAGE_KANJI: Dictionary = {"Farm": "農", "Market": "市", "Customers": "客", "Waters": "水", "Town": "町", "Story": "話",
	"Collections": "集"}
const PETALS: int = 12
const BRUSH_FONT: String = "res://assets/fonts/sign/YujiSyuku-Regular.ttf"  # (the signs' brush lettering)
static var _brush: Font

var picture: Texture2D
var tier: int = 0           # 0 bronze, 1 silver, 2 gold
var progress: float = 0.0   # 0..1
var done: bool = false
var titled: bool = false    # (gives a title: the red cord)
var page: String = ""
var _t: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(104, 104)


func _process(delta: float) -> void:
	if done:
		_t += delta
		queue_redraw()  # (a slow shine across the gold)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.36  # (D793: room for the plaque above and the cord below inside its height)
	var metal: Color = METALS[clampi(tier, 0, 2)]
	var dim: float = 1.0 if done else 0.55
	# the cord and tassel behind (titled)
	if titled:
		var red := Color(0.78, 0.16, 0.14, dim)
		draw_line(c + Vector2(-r * 0.25, r * 0.9), c + Vector2(-r * 0.3, r * 1.08), red, 3.0, true)
		draw_line(c + Vector2(r * 0.25, r * 0.9), c + Vector2(r * 0.3, r * 1.08), red, 3.0, true)
		draw_circle(c + Vector2(0, r * 1.04), r * 0.08, red)
		for k: int in 5:
			draw_line(c + Vector2(-r * 0.08 + k * r * 0.04, r * 1.07), c + Vector2(-r * 0.1 + k * r * 0.05, r * 1.2), red, 1.5, true)
	# the scalloped edge: a flower of petals (sakura-like mon)
	for k: int in PETALS:
		var a: float = TAU * k / PETALS
		draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.86, r * 0.24, Color(metal.darkened(0.35), dim))
	draw_circle(c, r * 0.92, Color(metal.darkened(0.35), dim))
	for k: int in PETALS:
		var a: float = TAU * k / PETALS
		draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.84, r * 0.2, Color(metal, dim))
	draw_circle(c, r * 0.88, Color(metal, dim))
	# the field and its inner ring
	draw_circle(c, r * 0.74, Color(0.10, 0.09, 0.16, 1.0))
	draw_arc(c, r * 0.74, 0, TAU, 64, Color(metal.lightened(0.25), dim), 2.0, true)
	draw_arc(c, r * 0.66, 0, TAU, 64, Color(metal, 0.35 * dim), 1.0, true)
	# the progress arc (under way)
	if not done and progress > 0.0:
		draw_arc(c, r * 0.95, -PI / 2.0, -PI / 2.0 + TAU * clampf(progress, 0.0, 1.0), 64, Color(1.0, 0.86, 0.5, 0.95), 4.0, true)
	# the picture
	if picture != null:
		var side: float = r * 1.15
		var rect := Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side))
		draw_texture_rect(picture, rect, false, Color(1, 1, 1, 1.0) if done else Color(0.7, 0.7, 0.78, 0.75))
	# a shine sweeping across a gold one
	if done and tier == 2:
		var sweep: float = fposmod(_t * 0.35, 1.6) - 0.3
		var x: float = c.x - r + sweep * r * 2.0
		if x > c.x - r * 0.7 and x < c.x + r * 0.7:
			draw_line(Vector2(x, c.y - r * 0.6), Vector2(x - r * 0.3, c.y + r * 0.6), Color(1, 1, 1, 0.18), 6.0, true)
	# the page's kanji on a plaque at the top
	var kanji: String = String(PAGE_KANJI.get(page, ""))
	if _brush == null:
		_brush = load(BRUSH_FONT) as Font
	var font: Font = _brush if _brush != null else get_theme_default_font()
	if not kanji.is_empty() and font != null:
		var plaque := Rect2(c + Vector2(-r * 0.2, -r * 1.12), Vector2(r * 0.4, r * 0.34))
		draw_rect(plaque, Color(0.12, 0.09, 0.07, 0.95))
		draw_rect(plaque, Color(metal, dim), false, 1.5)
		var fs: int = int(r * 0.26)
		var tw: float = font.get_string_size(kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, Vector2(plaque.get_center().x - tw * 0.5, plaque.get_center().y + fs * 0.36), kanji, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
			Color(metal.lightened(0.3), dim))
	# done: the red hanko seal "済"
	if done and font != null:
		var sc: Vector2 = c + Vector2(r * 0.72, r * 0.68)
		var sr: float = r * 0.28
		draw_circle(sc, sr, Color(0.80, 0.12, 0.10, 0.92))
		draw_arc(sc, sr * 0.82, 0, TAU, 32, Color(1.0, 0.92, 0.88, 0.9), 1.5, true)
		var fs2: int = int(sr * 1.05)
		var tw2: float = font.get_string_size("済", HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x
		draw_string(font, Vector2(sc.x - tw2 * 0.5, sc.y + fs2 * 0.36), "済", HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, Color(1.0, 0.94, 0.9))
