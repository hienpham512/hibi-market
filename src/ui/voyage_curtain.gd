class_name VoyageCurtain
extends CanvasLayer
## D1381 (the owner: "when going to the island it should have a different loading screen, not like the one to switch
## to other land"): the sea crossing between the mainland and Hoshimi-jima, its own transition (the noren curtain is
## the land's). It fades in on a painted sea — the sky by the hour's light, rolling waves, gulls — Grandmother's
## mothership sails across, the island (or the mainland's hills) rising ahead; a line says where to. The place changes
## behind it (same calls as NorenCurtain: `covered`, `hold`, `finished`), then it fades out. About 2.5 s.

signal covered
signal finished

const MIN_SECONDS: float = 2.2
const FADE_IN: float = 0.35
const FADE_OUT: float = 0.45

var to_island: bool = true
var hold: bool = false
var _scene: VoyageScene
var _label: Label


func _ready() -> void:
	layer = 90  # (over the notices too: a crossing is the whole screen)
	_scene = VoyageScene.new()
	_scene.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scene.mouse_filter = Control.MOUSE_FILTER_STOP
	_scene.modulate.a = 0.0
	_scene.visible = false
	add_child(_scene)
	_label = Label.new()
	_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", 30)
	_label.add_theme_color_override(&"font_color", Color("fff3dc"))
	_label.add_theme_color_override(&"font_outline_color", Color(0.10, 0.12, 0.22, 0.85))
	_label.add_theme_constant_override(&"outline_size", 8)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scene.add_child(_label)


func play() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	_scene.to_island = to_island
	_scene.hour = GameClock.hour()
	_scene.t = 0.0
	_label.text = tr("Sailing to Hoshimi-jima…") if to_island else tr("Sailing back to the mainland…")
	_label.size = Vector2(size.x, 48)
	_label.position = Vector2(0, size.y * 0.12)
	_scene.visible = true
	var fade := create_tween()
	fade.tween_property(_scene, ^"modulate:a", 1.0, FADE_IN)
	await fade.finished
	covered.emit()
	var waited: float = 0.0
	while (waited < MIN_SECONDS or hold) and waited < 10.0:  # (the crossing seen whole; never stuck)
		await get_tree().process_frame
		waited += get_process_delta_time()
	hold = false
	await get_tree().process_frame
	var out := create_tween()
	out.tween_property(_scene, ^"modulate:a", 0.0, FADE_OUT)
	await out.finished
	_scene.visible = false
	finished.emit()


## The painted crossing itself (drawn, no pictures to load: it shows at once).
class VoyageScene:
	extends Control

	var to_island: bool = true
	var hour: float = 12.0
	var t: float = 0.0

	func _process(delta: float) -> void:
		if visible:
			t += delta
			queue_redraw()

	func _sky() -> Array[Color]:
		if hour < 5.0 or hour >= 20.0:  # night: indigo, a moon
			return [Color("141a36"), Color("2c3466"), Color("1b2a4a"), Color("0e1830")]
		if hour < 8.0 or hour >= 17.0:  # dawn or dusk: warm
			return [Color("4a3f78"), Color("f2a36b"), Color("3d5a7a"), Color("1f3350")]
		return [Color("7fb4e0"), Color("d9ecf5"), Color("3f86a8"), Color("235a7a")]  # day

	func _draw() -> void:
		var s: Vector2 = size
		var c: Array[Color] = _sky()
		var horizon: float = s.y * 0.58
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(s.x, 0), Vector2(s.x, horizon), Vector2(0, horizon)]),
			PackedColorArray([c[0], c[0], c[1], c[1]]))
		draw_polygon(PackedVector2Array([Vector2(0, horizon), Vector2(s.x, horizon), Vector2(s.x, s.y), Vector2(0, s.y)]),
			PackedColorArray([c[2], c[2], c[3], c[3]]))
		var night: bool = hour < 5.0 or hour >= 20.0
		var sun := Vector2(s.x * 0.78, horizon - s.y * (0.26 if not night else 0.32))
		draw_circle(sun, s.y * 0.06, Color("fff4d8") if night else Color("fff0c0", 0.95))
		draw_circle(sun, s.y * 0.09, Color(1.0, 0.95, 0.8, 0.18))
		if night:
			for k: int in 40:  # stars
				var p := Vector2(fposmod(k * 137.5, s.x), fposmod(k * 71.3, horizon * 0.85))
				draw_circle(p, 1.2 + (k % 3) * 0.5, Color(1, 1, 1, 0.5 + 0.4 * sin(t * 2.0 + k)))
		# the land ahead (the island's hump with its lantern hill, or the mainland's long hills), drawing nearer
		var near: float = clampf(t / 2.6, 0.0, 1.0)
		var land_x: float = s.x * (0.98 - 0.18 * near)
		var land_c := Color(c[2].darkened(0.45), 0.95)
		if to_island:
			var w: float = s.x * 0.22
			var pts := PackedVector2Array()
			for k: int in 17:
				var f: float = k / 16.0
				pts.append(Vector2(land_x - w * 0.5 + w * f, horizon - s.y * 0.07 * sin(f * PI) * (1.0 + 0.3 * sin(f * 9.0))))
			pts.append(Vector2(land_x + w * 0.5, horizon))
			pts.append(Vector2(land_x - w * 0.5, horizon))
			draw_colored_polygon(pts, land_c)
			var tower := Vector2(land_x + w * 0.18, horizon - s.y * 0.085)  # the Lantern Shrine's tower, its light
			draw_rect(Rect2(tower + Vector2(-3, -s.y * 0.03), Vector2(6, s.y * 0.03)), land_c.darkened(0.2))
			draw_circle(tower + Vector2(0, -s.y * 0.032), 4.0 + 1.5 * sin(t * 4.0), Color(1.0, 0.85, 0.5, 0.9))
		else:
			var pts2 := PackedVector2Array()
			for k: int in 25:
				var f2: float = k / 24.0
				var hx: float = -10.0 + (s.x * 0.55 + 10.0) * f2  # (the long hills on the left, sloping into the sea)
				var rise: float = clampf((1.0 - f2) * 3.0, 0.0, 1.0)
				pts2.append(Vector2(hx, horizon - s.y * (0.045 + 0.025 * sin(f2 * 7.0) + 0.015 * sin(f2 * 17.0)) * rise * (0.6 + 0.4 * near)))
			pts2.append(Vector2(s.x * 0.55, horizon))
			pts2.append(Vector2(-10.0, horizon))
			draw_colored_polygon(pts2, land_c)
		# waves: rows of soft crests rolling by
		for row: int in 7:
			var y: float = horizon + (s.y - horizon) * (0.08 + row * 0.14)
			var amp: float = 3.0 + row * 2.2
			var speed: float = 40.0 + row * 28.0
			var pts3 := PackedVector2Array()
			for k: int in 49:
				var x: float = s.x * k / 48.0
				pts3.append(Vector2(x, y + amp * sin((x + t * speed) / (60.0 + row * 18.0) + row)))
			draw_polyline(pts3, Color(1, 1, 1, 0.10 + row * 0.035), 1.5 + row * 0.5, true)
		# the mothership: hull, cabin, two masts with sails, her lanterns; rocking on the swell, crossing the screen
		var sx: float = lerpf(-s.x * 0.12, s.x * 1.08, clampf((t - 0.1) / 3.0, 0.0, 1.0)) if to_island \
			else lerpf(s.x * 1.12, -s.x * 0.08, clampf((t - 0.1) / 3.0, 0.0, 1.0))
		var sy: float = horizon + (s.y - horizon) * 0.42 + 6.0 * sin(t * 2.2)
		var tilt: float = 0.05 * sin(t * 2.2 + 0.6)
		var dir: float = 1.0 if to_island else -1.0
		var u: float = s.y * 0.13  # (her size)
		var xf := Transform2D(tilt, Vector2(sx, sy))
		var hull := PackedVector2Array([Vector2(-1.3 * u * dir, -0.25 * u), Vector2(1.5 * u * dir, -0.32 * u),
			Vector2(1.1 * u * dir, 0.12 * u), Vector2(-1.0 * u * dir, 0.12 * u)])
		draw_colored_polygon(xf * hull, Color("3a2a22"))
		draw_colored_polygon(xf * PackedVector2Array([Vector2(-1.3 * u * dir, -0.25 * u), Vector2(1.5 * u * dir, -0.32 * u),
			Vector2(1.45 * u * dir, -0.24 * u), Vector2(-1.25 * u * dir, -0.18 * u)]), Color("8a3a2a"))
		draw_colored_polygon(xf * PackedVector2Array([Vector2(-0.9 * u * dir, -0.25 * u), Vector2(-0.3 * u * dir, -0.27 * u),
			Vector2(-0.3 * u * dir, -0.52 * u), Vector2(-0.9 * u * dir, -0.5 * u)]), Color("5a4232"))
		for m: Array in [[0.15, 1.35, 0.95], [0.9, 1.0, 0.6]]:  # [x, mast height, sail width]: square cloth sails
			var mx: float = float(m[0]) * u * dir
			var top: float = -0.3 * u - float(m[1]) * u
			draw_line(xf * Vector2(mx, -0.3 * u), xf * Vector2(mx, top - 0.06 * u), Color("2a1e18"), 3.0)
			var half: float = float(m[2]) * u * 0.5
			var bottom: float = -0.45 * u
			var billow: float = (0.10 + 0.04 * sin(t * 1.6)) * u * dir  # (the wind fills it forward)
			var sail := PackedVector2Array()
			for k: int in 9:  # top yard, straight
				sail.append(Vector2(mx - half + 2.0 * half * k / 8.0, top))
			for k: int in 9:  # the foot, bowed by the wind
				var f4: float = 1.0 - k / 8.0
				sail.append(Vector2(mx - half + 2.0 * half * f4 + billow * sin(f4 * PI) * 0.4, bottom + 0.06 * u * sin(f4 * PI)))
			draw_colored_polygon(xf * sail, Color("f1e6cc"))
			for k: int in range(1, 4):  # its cloth seams
				var sxk: float = mx - half + 2.0 * half * k / 4.0
				draw_line(xf * Vector2(sxk, top), xf * Vector2(sxk, bottom + 0.04 * u), Color(0.75, 0.66, 0.5, 0.7), 1.5)
			draw_line(xf * Vector2(mx - half - 0.05 * u, top), xf * Vector2(mx + half + 0.05 * u, top), Color("2a1e18"), 3.0)
		for k: int in 4:
			draw_circle(xf * Vector2((-0.8 + k * 0.6) * u * dir, -0.36 * u), 3.5, Color(1.0, 0.72, 0.38, 0.95))
		var wake := PackedVector2Array()  # her wake behind her
		for k: int in 12:
			var f3: float = k / 11.0
			wake.append(Vector2(sx - dir * (1.2 * u + f3 * s.x * 0.25), sy + 0.12 * u + 3.0 * sin(t * 5.0 + k)))
		draw_polyline(wake, Color(1, 1, 1, 0.35), 2.0, true)
		# gulls
		if not night:
			for g: int in 3:
				var gp := Vector2(fposmod(s.x * (0.2 + g * 0.27) + t * (30.0 + g * 12.0) * dir, s.x), s.y * (0.18 + g * 0.06) + 8.0 * sin(t * 1.3 + g))
				var flap: float = 6.0 * sin(t * 6.0 + g * 2.0)
				draw_polyline(PackedVector2Array([gp + Vector2(-12, -flap), gp, gp + Vector2(12, -flap)]), Color(0.15, 0.15, 0.2, 0.8), 2.0, true)
