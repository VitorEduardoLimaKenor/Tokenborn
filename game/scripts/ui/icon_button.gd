class_name IconButton
extends Button
## Square metal button with a line-drawn icon (bag, book, scroll, gear), the shortcut key
## in a corner and an optional badge (a number, or "!").

const INK := Color("e6dcc4")

var icon_kind := "bag"
var key_hint := ""
var _glyph: Control
var _badge: Label
var _badge_disc: Control


func _init(kind := "bag", key := "", tip := "") -> void:
	icon_kind = kind
	key_hint = key
	tooltip_text = tip
	theme_type_variation = "ChipButton"
	custom_minimum_size = Vector2(58, 58)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	_glyph = Control.new()
	_glyph.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.draw.connect(_draw_glyph)
	add_child(_glyph)
	mouse_entered.connect(_glyph.queue_redraw)
	mouse_exited.connect(_glyph.queue_redraw)

	if key_hint != "":
		# Key cap fitted on the bottom-right corner, like part of the button.
		var w := 16.0 + key_hint.length() * 7.0
		var cap := Control.new()
		cap.size = Vector2(w, 18)
		cap.position = Vector2(58 - w + 5, 58 - 11)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.draw.connect(func():
			cap.draw_rect(Rect2(Vector2.ZERO, cap.size), Color("0b1117"))
			cap.draw_rect(Rect2(Vector2.ZERO, cap.size), Color("5d7080"), false, 1.0)
			cap.draw_line(Vector2(1, 1), Vector2(cap.size.x - 1, 1), Color(UiTheme.CYAN, 0.45), 1.0))
		add_child(cap)
		var k := UiTheme.label(key_hint, "", 11)
		k.add_theme_font_override("font", UiTheme.body_bold)
		k.add_theme_color_override("font_color", Color("c9d4dc"))
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		k.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		k.size = cap.size
		k.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.add_child(k)

	# Badge: a cyan disc with the label on top.
	_badge_disc = Control.new()
	_badge_disc.size = Vector2(22, 22)
	_badge_disc.position = Vector2(42, -6)
	_badge_disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_disc.draw.connect(func(): _badge_disc.draw_circle(Vector2(11, 11), 11, UiTheme.CYAN))
	_badge_disc.visible = false
	add_child(_badge_disc)
	_badge = UiTheme.label("", "", 13)
	_badge.add_theme_font_override("font", UiTheme.body_bold)
	_badge.add_theme_color_override("font_color", Color("061114"))
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_badge.size = Vector2(22, 22)
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_disc.add_child(_badge)


## "" hides the badge.
func set_badge(text: String) -> void:
	if _badge == null:
		return
	_badge.text = text
	_badge_disc.visible = text != ""


func _draw_glyph() -> void:
	var c := UiTheme.CYAN if is_hovered() else INK
	var g := _glyph
	var w := 2.4
	match icon_kind:
		"bag":
			var body := PackedVector2Array([Vector2(17, 24), Vector2(41, 24), Vector2(45, 44), Vector2(42, 47),
				Vector2(16, 47), Vector2(13, 44), Vector2(17, 24)])
			g.draw_polyline(body, c, w, true)
			g.draw_arc(Vector2(29, 24), 7, PI, TAU, 12, c, w, true)  # handle
			g.draw_polyline(PackedVector2Array([Vector2(17, 29), Vector2(29, 35), Vector2(41, 29)]), c, w, true)  # flap
			g.draw_circle(Vector2(29, 36), 2.2, c)
		"book":
			g.draw_polyline(PackedVector2Array([Vector2(29, 19), Vector2(20, 16), Vector2(12, 18), Vector2(12, 42),
				Vector2(20, 40), Vector2(29, 43), Vector2(38, 40), Vector2(46, 42), Vector2(46, 18), Vector2(38, 16), Vector2(29, 19)]), c, w, true)
			g.draw_line(Vector2(29, 19), Vector2(29, 43), c, w, true)
			for y in [24.0, 29.0, 34.0]:
				g.draw_line(Vector2(16, y), Vector2(25, y + 1), Color(c, 0.7), 1.6, true)
				g.draw_line(Vector2(33, y + 1), Vector2(42, y), Color(c, 0.7), 1.6, true)
		"scroll":
			g.draw_rect(Rect2(17, 17, 24, 26), c, false, w)
			g.draw_arc(Vector2(17, 20), 4, PI * 0.5, PI * 1.5, 10, c, w, true)
			g.draw_arc(Vector2(41, 40), 4, -PI * 0.5, PI * 0.5, 10, c, w, true)
			for y in [24.0, 29.0, 34.0]:
				g.draw_line(Vector2(22, y), Vector2(36, y), Color(c, 0.75), 1.6, true)
			g.draw_line(Vector2(22, 39), Vector2(30, 39), Color(c, 0.75), 1.6, true)
		"person":
			g.draw_arc(Vector2(29, 21), 7, 0, TAU, 20, c, w, true)
			g.draw_polyline(PackedVector2Array([Vector2(15, 46), Vector2(17, 36), Vector2(23, 31), Vector2(35, 31),
				Vector2(41, 36), Vector2(43, 46)]), c, w, true)
		"network":
			var cols := [[Vector2(15, 20), Vector2(15, 40)], [Vector2(29, 14), Vector2(29, 30), Vector2(29, 46)], [Vector2(43, 30)]]
			for a in cols[0]:
				for b in cols[1]:
					g.draw_line(a, b, Color(c, 0.55), 1.3, true)
			for a in cols[1]:
				g.draw_line(a, cols[2][0], Color(c, 0.55), 1.3, true)
			for col in cols:
				for p in col:
					g.draw_circle(p, 4.2, c)
		"close":
			g.draw_line(Vector2(20, 20), Vector2(38, 38), c, 3.5, true)
			g.draw_line(Vector2(38, 20), Vector2(20, 38), c, 3.5, true)
		"gear":
			var center := Vector2(29, 30)
			for i in 8:
				var a := TAU * i / 8.0
				g.draw_line(center + Vector2(cos(a), sin(a)) * 10, center + Vector2(cos(a), sin(a)) * 15, c, 4.0, true)
			g.draw_arc(center, 10, 0, TAU, 24, c, w, true)
			g.draw_arc(center, 4, 0, TAU, 16, c, w, true)
