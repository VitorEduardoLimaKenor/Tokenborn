class_name Npc
extends Node2D
## A townsperson cut out of the area painting: stands where it was painted, breathes,
## blocks the way and shows its name when the player comes close.
## The node's origin is at the feet, so y-sorting puts it in front of / behind the player.

const NAME_DISTANCE := 130.0

var npc_id := ""
var display_name := ""

var _pivot: Node2D
var _sprite: Sprite2D
var _name_tag: Label
var _phase := 0.0
var _t := 0.0
var _faded := false


## `data` is the NPC entry of the area JSON; `layers_dir` holds npcs/<id>.png.
func setup(data: Dictionary, layers_dir: String, art_scale: float) -> void:
	npc_id = data["id"]
	display_name = data.get("name", "")
	var feet := Vector2(data["feet"][0], data["feet"][1])
	var poly: Array = data["polygon"]
	var top_left := Vector2(INF, INF)
	for p in poly:
		top_left = Vector2(minf(top_left.x, floorf(p[0])), minf(top_left.y, floorf(p[1])))
	position = feet * art_scale

	# Pivot at the feet: stretching it keeps the feet on the ground.
	_pivot = Node2D.new()
	add_child(_pivot)
	_sprite = Sprite2D.new()
	_sprite.texture = load("%s/npcs/%s.png" % [layers_dir, npc_id])
	_sprite.centered = false
	_sprite.scale = Vector2.ONE * art_scale
	# Placed so the painted pixels land exactly where they were in the painting.
	_sprite.position = (top_left - feet) * art_scale
	_pivot.add_child(_sprite)

	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	# Blocks the feet and a strip behind them, so the player can't tuck in right behind.
	var rect := RectangleShape2D.new()
	rect.size = Vector2(26.0, 22.0) * art_scale
	shape.shape = rect
	shape.position = Vector2(0, -7.0) * art_scale
	body.add_child(shape)
	add_child(body)

	_name_tag = Label.new()
	_name_tag.text = display_name
	_name_tag.theme = UiTheme.theme
	_name_tag.theme_type_variation = "HeadingLabel"
	_name_tag.add_theme_font_size_override("font_size", 18)
	_name_tag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_name_tag.add_theme_constant_override("outline_size", 6)
	_name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_tag.size = Vector2(200, 30)
	_name_tag.position = Vector2(-100, _sprite.position.y - 34)
	_name_tag.modulate.a = 0.0
	_name_tag.z_index = 20
	add_child(_name_tag)

	_phase = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	# Breathing and a slight sway, each NPC with its own rhythm.
	var breath := sin(_t * 1.7 + _phase)
	_pivot.scale = Vector2(1.0 - breath * 0.006, 1.0 + breath * 0.014)
	_pivot.skew = sin(_t * 0.9 + _phase) * 0.015


func set_player_distance(distance: float) -> void:
	var target := 1.0 if distance < NAME_DISTANCE else 0.0
	_name_tag.modulate.a = move_toward(_name_tag.modulate.a, target, 0.08)


## Called by the area: when the player is behind this NPC and covered by it, the NPC
## turns see-through so the player never disappears.
func set_covering_player(covering: bool) -> void:
	if covering == _faded:
		return
	_faded = covering
	var tw := create_tween()
	tw.tween_property(_pivot, "modulate:a", 0.4 if covering else 1.0, 0.15)


## Painted size of the NPC in world pixels (width, height above the feet).
func body_size() -> Vector2:
	return _sprite.texture.get_size() * _sprite.scale
