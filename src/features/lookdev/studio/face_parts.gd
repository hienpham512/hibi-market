class_name FaceParts
extends RefCounted
## D198, the owner: "In studio face, I should be able to adjust the position of the face parts like eyes, eyebrows,
## mouth, add missing parts, options to select instead of drawing". The face atlas (face_layers.gdshader, 4 x 4 cells
## of 256 px at 1024) read as parts: each part is the cells that belong together (the eyes are the white, the iris,
## the lid and the closed, happy and sleepy eyes), moved, spaced and sized as one, or swapped for another character's.

const GRID: int = 4
## part -> [cells, mirrored (two halves, spaced apart), the cell that shows it in a thumbnail on top of the others]
const PARTS: Dictionary = {
	"Eyes": [[0, 1, 2, 3, 11, 12], true, [0, 1, 12]],
	"Brows": [[4], true, [4]],
	"Mouth": [[5, 6, 7, 8, 13], false, [5]],
	"Nose": [[10], false, [10]],
	"Blush": [[9], true, [9]],
}
const NAMES: Array[String] = ["Eyes", "Brows", "Mouth", "Nose", "Blush"]
## The Hana-style flag's corner (face_layers.gdshader: the eyes at 0.265 instead of 0.31), at 256 px a cell.
const FLAG: Rect2i = Rect2i(3 * 256 - 16, 3 * 256, 16, 16)


static func cell_size(atlas: Image) -> int:
	return atlas.get_width() / GRID


static func cell_rect(atlas: Image, cell: int) -> Rect2i:
	var c: int = cell_size(atlas)
	return Rect2i(Vector2i(cell % GRID, cell / GRID) * c, Vector2i(c, c))


static func cells(part: String) -> Array:
	return PARTS[part][0]


static func mirrored(part: String) -> bool:
	return PARTS[part][1]


## The part's cells as they are now (the snapshot a move starts from).
static func snapshot(atlas: Image, part: String) -> Dictionary:
	var out: Dictionary = {}
	for cell: int in cells(part):
		out[cell] = atlas.get_region(cell_rect(atlas, cell))
	return out


## Draws the part from its snapshot moved up (+) or down (-) by `up`, its halves `spacing` further apart (+) or closer
## (-), `size` times as big, and `width` / `height` times as wide / tall on top (each half about its own middle);
## moves in fractions of a cell.
static func place(atlas: Image, part: String, shots: Dictionary, up: float, spacing: float, size: float,
		width: float = 1.0, height: float = 1.0) -> void:
	for cell: int in shots:
		var shot: Image = shots[cell]
		var c: int = shot.get_width()
		var out := Image.create_empty(c, c, false, Image.FORMAT_RGBA8)
		var halves: Array[Rect2i] = []
		if mirrored(part):
			halves.append(Rect2i(0, 0, c / 2, c))
			halves.append(Rect2i(c / 2, 0, c - c / 2, c))
		else:
			halves.append(Rect2i(0, 0, c, c))
		for h: int in halves.size():
			var piece: Image = shot.get_region(halves[h])
			var used: Rect2i = piece.get_used_rect()
			if used.size.x <= 0 or used.size.y <= 0:
				continue
			var bit: Image = piece.get_region(used)
			var w: int = maxi(1, roundi(used.size.x * size * width))
			var hgt: int = maxi(1, roundi(used.size.y * size * height))
			if w != used.size.x or hgt != used.size.y:
				bit.resize(w, hgt, Image.INTERPOLATE_BILINEAR)
			var middle := Vector2(halves[h].position) + Vector2(used.position) + Vector2(used.size) / 2.0
			var side: float = 0.0 if halves.size() == 1 else (-1.0 if h == 0 else 1.0)
			middle += Vector2(side * spacing * c, -up * c)
			out.blend_rect(bit, Rect2i(Vector2i.ZERO, bit.get_size()), Vector2i(roundi(middle.x - w / 2.0), roundi(middle.y - hgt / 2.0)))
		atlas.blit_rect(out, Rect2i(Vector2i.ZERO, out.get_size()), cell_rect(atlas, cell).position)


## Puts another atlas's part in place of this one's (for the eyes, its eye-position flag too).
static func copy_part(atlas: Image, other: Image, part: String) -> void:
	for cell: int in cells(part):
		var r: Rect2i = cell_rect(atlas, cell)
		atlas.blit_rect(other, r, r.position)
	if part == "Eyes":
		var scale: int = cell_size(atlas) / 256
		var r := Rect2i(FLAG.position * scale, FLAG.size * scale)
		atlas.blit_rect(other, r, r.position)


static func clear_part(atlas: Image, part: String) -> void:
	for cell: int in cells(part):
		atlas.fill_rect(cell_rect(atlas, cell), Color(0, 0, 0, 0))


## A small picture of the part (its main cells over the skin colour), and whether there is anything in it.
static func thumbnail(atlas: Image, part: String, skin: Color, px: int = 96) -> Image:
	var c: int = cell_size(atlas)
	var pic := Image.create_empty(c, c, false, Image.FORMAT_RGBA8)
	pic.fill(skin)
	for cell: int in PARTS[part][2]:
		var r: Rect2i = cell_rect(atlas, cell)
		pic.blend_rect(atlas, r, Vector2i.ZERO)
	pic.resize(px, px, Image.INTERPOLATE_BILINEAR)
	return pic


static func has_part(atlas: Image, part: String) -> bool:
	for cell: int in PARTS[part][2]:
		if atlas.get_region(cell_rect(atlas, cell)).get_used_rect().size.x > 0:
			return true
	return false


## A key that is the same for the same drawing (to show each style once).
static func key(atlas: Image, part: String) -> String:
	var small: Image = thumbnail(atlas, part, Color(0, 0, 0, 0), 24)
	return str(hash(small.get_data()))
