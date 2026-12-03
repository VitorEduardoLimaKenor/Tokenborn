class_name ExitArrow
extends Node2D
## A glowing double chevron at a map edge, gently pushing toward the exit direction,
## with the destination name under it.

var direction := Vector2.UP
var label := ""
var color := Color(0.25, 0.94, 0.88)

var _t := 0.0
var _label: Label


func _ready() -> void:
	if label != "":
		_label = Label.new()
		_label.text = label
		_label.theme = UiTheme.theme
		_label.theme_type_variation = "HeadingLabel"
		_label.add_theme_font_size_override("font_size", 17)
		_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		_label.add_theme_constant_override("outline_size", 6)
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.size = Vector2(240, 26)
		# The name goes on the side opposite to where the arrow points.
		_label.position = -direction * 46.0 - Vector2(120, 13)
		add_child(_label)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var push := (sin(_t * 3.0) * 0.5 + 0.5) * 10.0
	var side := direction.orthogonal()
	var pulse := 0.65 + sin(_t * 3.0) * 0.35
	draw_circle(Vector2.ZERO, 30, Color(color, 0.12 * pulse))
	for i in 2:
		var tip := direction * (push + i * 14.0 - 6.0)
		var a := tip - direction * 12.0 + side * 14.0
		var b := tip - direction * 12.0 - side * 14.0
		var alpha := (0.55 + i * 0.45) * pulse
		draw_polyline(PackedVector2Array([a, tip, b]), Color(0, 0, 0, 0.5 * alpha), 9.0, true)
		draw_polyline(PackedVector2Array([a, tip, b]), Color(color, alpha), 5.0, true)
