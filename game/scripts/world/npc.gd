class_name Npc
extends Node2D
## A townsperson standing in an area. Uses its own painted sprite ("sprite" in the area
## JSON: full body, transparent background, the same art shown in dialogues); while that
## art does not exist yet, falls back to the piece cut out of the area painting ("polygon").
## The node's origin is at the feet, so y-sorting puts it in front of / behind the player.

const NAME_DISTANCE := 130.0
## Separate paintings are a bit brighter than the area painting; this blends them in.
const SPRITE_TINT := Color(0.86, 0.88, 0.93)

var npc_id := ""
var display_name := ""
## Entry of data/characters.json and file of data/dialogues/ used when talking.
var character_id := ""
var dialogue_id := ""
## Full-body art for dialogues ("" while the NPC still uses the cut-out).
var portrait_path := ""

var _pivot: Node2D
var _sprite: Sprite2D
var _name_tag: Label
var _phase := 0.0
var _t := 0.0
var _faded := false
var _hint: Label
var _default_flip := false
var _news: Label
var _has_news := false


## `data` is the NPC entry of the area JSON; `layers_dir` holds the cut-outs (npcs/<id>.png).
func setup(data: Dictionary, layers_dir: String, art_scale: float) -> void:
	npc_id = data["id"]
	display_name = data.get("name", "")
	character_id = data.get("character", "")
	dialogue_id = data.get("dialogue", "")
	var feet := Vector2(data["feet"][0], data["feet"][1])
	position = feet * art_scale

	# Pivot at the feet: stretching it keeps the feet on the ground.
	_pivot = Node2D.new()
	add_child(_pivot)
	_sprite = Sprite2D.new()
	var sprite_path: String = data.get("sprite", "")
	if sprite_path != "" and ResourceLoader.exists(sprite_path):
		portrait_path = sprite_path
		_sprite.texture = load(sprite_path)
		var height := float(data.get("height", 60)) * art_scale
		_sprite.scale = Vector2.ONE * (height / _sprite.texture.get_height())
		_sprite.centered = true
		_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
		_sprite.flip_h = data.get("facing", "left") == "right"  # the art faces left
		_sprite.self_modulate = SPRITE_TINT
		_add_shadow(art_scale)
	else:
		var top_left := Vector2(INF, INF)
		for p in data.get("polygon", []):
			top_left = Vector2(minf(top_left.x, floorf(p[0])), minf(top_left.y, floorf(p[1])))
		_sprite.texture = load("%s/npcs/%s.png" % [layers_dir, npc_id])
		_sprite.centered = false
		_sprite.scale = Vector2.ONE * art_scale
		# Placed so the painted pixels land exactly where they were in the painting.
		_sprite.position = (top_left - feet) * art_scale
	_pivot.add_child(_sprite)

	# Blocks the feet and a strip behind them, so the player can't tuck in right behind.
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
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
	_name_tag.size = Vector2(220, 30)
	_name_tag.position = Vector2(-110, -body_size().y - 34)
	_name_tag.modulate.a = 0.0
	_name_tag.z_index = 20
	add_child(_name_tag)

	_hint = UiTheme.label("E · Conversar", "AccentLabel", 15)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size = Vector2(220, 24)
	_hint.position = _name_tag.position + Vector2(0, -22)
	_hint.visible = false
	_hint.z_index = 20
	add_child(_hint)

	# "!" when there is something new to hear (quest, first talk...).
	_news = UiTheme.label("!", "TitleLabel", 40)
	_news.add_theme_color_override("font_color", Color("ffcf5a"))
	_news.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_news.size = Vector2(60, 50)
	_news.position = Vector2(-30, _name_tag.position.y - 30)
	_news.z_index = 20
	_news.visible = false
	add_child(_news)
	refresh_news()

	_default_flip = _sprite.flip_h
	_phase = randf() * TAU


func _add_shadow(art_scale: float) -> void:
	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * 15.0, sin(a) * 5.0) * art_scale)
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.35)
	add_child(shadow)
	move_child(shadow, 0)


func _process(delta: float) -> void:
	_t += delta
	# Breathing and a slight sway, each NPC with its own rhythm.
	var breath := sin(_t * 1.7 + _phase)
	_pivot.scale = Vector2(1.0 - breath * 0.006, 1.0 + breath * 0.014)
	_pivot.skew = sin(_t * 0.9 + _phase) * 0.015
	if _news.visible:
		_news.position.y = -body_size().y - 64 + sin(_t * 3.0) * 4.0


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


## Drawn size of the NPC in world pixels (width, height above the feet).
func body_size() -> Vector2:
	if _sprite.centered:
		return _sprite.texture.get_size() * _sprite.scale.abs()
	return Vector2(_sprite.texture.get_width() * _sprite.scale.x, -_sprite.position.y)


func refresh_news() -> void:
	_has_news = can_talk() and DialogueData.has_news(dialogue_id, SaveManager.has_flag)
	_news.visible = _has_news


func has_news() -> bool:
	return _has_news


func can_talk() -> bool:
	return dialogue_id != ""


func set_interact_hint(on: bool) -> void:
	_hint.visible = on
	if on:
		_news.visible = false
	else:
		refresh_news()


## Turn toward a point while talking (the art faces left); `null` restores the pose.
func face(point: Variant) -> void:
	if not _sprite.centered:
		return  # painting cut-outs can't turn
	if point == null:
		_sprite.flip_h = _default_flip
	else:
		_sprite.flip_h = (point as Vector2).x > position.x


## Painted body rectangle in world coordinates (for clicks).
func body_rect() -> Rect2:
	var size := body_size()
	return Rect2(position - Vector2(size.x / 2.0, size.y), size)
