class_name LumenAvatar
extends Control
## Placeholder drawing of the player's AI character, built from the chosen appearance.
## It will be replaced by painted art later; the appearance options stay the same.

const DESIGN_SIZE := Vector2(200, 300)

@export var animated := true

var appearance: Dictionary = {}:
	set(value):
		appearance = value
		queue_redraw()

var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if appearance.is_empty():
		appearance = CharacterData.default_appearance()
	set_process(animated)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x / DESIGN_SIZE.x, size.y / DESIGN_SIZE.y)
	var offset := (size - DESIGN_SIZE * s) / 2.0
	draw_set_transform(offset, 0.0, Vector2(s, s))

	var cloak := CharacterData.color_of("cloak", appearance.get("cloak", ""))
	var light := CharacterData.color_of("light", appearance.get("light", ""))
	var mask: String = appearance.get("mask", "visor")
	var weapon: String = appearance.get("weapon", "blade")
	var bob := sin(_t * 2.0) * 1.5

	# Ground shadow.
	draw_colored_polygon(_ellipse(Vector2(100, 288), 62, 10), Color(0, 0, 0, 0.4))

	if weapon == "staff":
		_draw_staff(light, bob)

	# Cloak body with a ragged hem.
	var body := PackedVector2Array([
		Vector2(64, 108 + bob), Vector2(136, 108 + bob), Vector2(150, 200), Vector2(158, 272),
		Vector2(142, 282), Vector2(128, 271), Vector2(114, 286), Vector2(100, 274),
		Vector2(86, 287), Vector2(72, 272), Vector2(56, 284), Vector2(42, 270), Vector2(52, 196),
	])
	draw_colored_polygon(body, cloak)
	# Shadow side of the cloak (light comes from the left).
	draw_colored_polygon(PackedVector2Array([
		Vector2(118, 110 + bob), Vector2(136, 108 + bob), Vector2(150, 200), Vector2(158, 272),
		Vector2(142, 282), Vector2(128, 271), Vector2(122, 200),
	]), cloak.darkened(0.35))
	draw_polyline(PackedVector2Array([Vector2(64, 108 + bob), Vector2(52, 196), Vector2(42, 270)]),
		cloak.lightened(0.25), 2.0, true)
	# Inner robe and a circuit line of light down the front.
	draw_colored_polygon(PackedVector2Array([
		Vector2(90, 126 + bob), Vector2(110, 126 + bob), Vector2(120, 278), Vector2(80, 278),
	]), cloak.darkened(0.55))
	draw_polyline(PackedVector2Array([
		Vector2(100, 132 + bob), Vector2(100, 200), Vector2(108, 212), Vector2(108, 262),
	]), Color(light, 0.55), 2.0, true)
	draw_circle(Vector2(108, 262), 2.5, light)
	draw_rect(Rect2(70, 176, 60, 8), Color("2a2018"))

	# Hood: drape over the shoulders, then the hood itself and its dark opening.
	draw_colored_polygon(PackedVector2Array([
		Vector2(58, 96 + bob), Vector2(142, 96 + bob), Vector2(148, 122 + bob), Vector2(52, 122 + bob),
	]), cloak.lightened(0.05))
	draw_colored_polygon(_ellipse(Vector2(100, 74 + bob), 42, 46), cloak.lightened(0.08))
	draw_colored_polygon(PackedVector2Array([
		Vector2(74, 44 + bob), Vector2(100, 18 + bob), Vector2(126, 44 + bob),
	]), cloak.lightened(0.08))
	draw_colored_polygon(_ellipse(Vector2(100, 80 + bob), 26, 31), Color("05080b"))

	# Soft glow coming from inside the hood.
	for i in 5:
		draw_circle(Vector2(100, 80 + bob), 30.0 - i * 4.0, Color(light, 0.05))
	_draw_mask(mask, light, bob)

	# Hands of light.
	for hand in [Vector2(60, 190 + bob), Vector2(142, 186 + bob)]:
		draw_circle(hand, 12, Color(light, 0.18))
		draw_circle(hand, 7, light)

	if weapon == "blade":
		_draw_blade(light, bob)

	# Floating tokens around the head.
	var spots := [Vector2(48, 52), Vector2(154, 40), Vector2(166, 98), Vector2(36, 108), Vector2(150, 146)]
	for i in spots.size():
		var p: Vector2 = spots[i] + Vector2(0, sin(_t * 1.6 + i * 1.3) * 4.0)
		draw_polyline(_hexagon(p, 6), Color(light, 0.75), 1.5, true)


func _draw_mask(mask: String, light: Color, bob: float) -> void:
	var y := 78 + bob
	match mask:
		"eyes":
			for x in [90.0, 110.0]:
				draw_circle(Vector2(x, y), 8, Color(light, 0.25))
				draw_colored_polygon(_ellipse(Vector2(x, y), 5, 3.5), light)
		"circuit":
			draw_colored_polygon(_ellipse(Vector2(100, y + 2), 18, 23), Color(light, 0.22))
			draw_line(Vector2(100, y - 16), Vector2(100, y + 20), Color(light, 0.8), 1.5, true)
			draw_polyline(PackedVector2Array([Vector2(100, y - 6), Vector2(90, y - 12), Vector2(85, y - 12)]),
				Color(light, 0.8), 1.5, true)
			draw_polyline(PackedVector2Array([Vector2(100, y + 6), Vector2(111, y + 12), Vector2(115, y + 12)]),
				Color(light, 0.8), 1.5, true)
			draw_circle(Vector2(85, y - 12), 2, light)
			draw_circle(Vector2(115, y + 12), 2, light)
			draw_line(Vector2(87, y), Vector2(94, y), light, 3.0, true)
			draw_line(Vector2(106, y), Vector2(113, y), light, 3.0, true)
		_:  # visor
			draw_line(Vector2(82, y), Vector2(118, y), Color(light, 0.3), 14.0, true)
			draw_line(Vector2(84, y), Vector2(116, y), light, 6.0, true)


func _draw_blade(light: Color, bob: float) -> void:
	var hand := Vector2(142, 186 + bob)
	var tip := Vector2(194, 244 + bob)
	draw_line(hand, tip, Color(light, 0.22), 16.0, true)
	draw_line(hand, tip, light, 5.0, true)
	draw_line(hand + Vector2(-8, 8), hand + Vector2(8, -8), Color("8a9aa8"), 4.0, true)


func _draw_staff(light: Color, bob: float) -> void:
	var top := Vector2(156, 96 + bob)
	draw_line(top, Vector2(150, 286), Color("3a2f25"), 6.0, true)
	draw_line(top + Vector2(0, 30), Vector2(152, 230), Color(light, 0.5), 1.5, true)
	draw_circle(top, 18, Color(light, 0.2))
	draw_circle(top, 10, light)


static func _ellipse(center: Vector2, rx: float, ry: float, points := 28) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in points:
		var a := TAU * i / points
		result.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return result


static func _hexagon(center: Vector2, r: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for i in 7:
		var a := TAU * i / 6.0 + PI / 6.0
		result.append(center + Vector2(cos(a), sin(a)) * r)
	return result
