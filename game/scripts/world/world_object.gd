class_name WorldObject
extends Node2D
## A painted object placed in an area (cart, crates, lamp post...): its own sprite with a
## transparent background, standing on its "feet" point (y-sorted like the player) and
## blocking a rectangle at its base ("base": [width, height] in painting pixels).

const LIGHT_COLOR := Color(0.25, 0.94, 0.88)

var _sprite: Sprite2D
var _faded := false
var _hint: Label
## {"items": [{"id", "qty"}], "tokens": n}: something to find by searching this object.
var loot: Dictionary = {}
var loot_flag := ""


func setup(data: Dictionary, art_scale: float) -> void:
	name = str(data.get("id", "Object"))
	position = Vector2(data["feet"][0], data["feet"][1]) * art_scale

	_sprite = Sprite2D.new()
	_sprite.texture = load(data["sprite"])
	var height := float(data.get("height", 50)) * art_scale
	_sprite.scale = Vector2.ONE * (height / _sprite.texture.get_height())
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
	_sprite.flip_h = data.get("flip", false)
	_sprite.self_modulate = Npc.SPRITE_TINT
	add_child(_sprite)

	var base: Array = data.get("base", [30, 12])
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(base[0], base[1]) * art_scale
	shape.shape = rect
	shape.position = Vector2(0, -base[1] / 2.0) * art_scale
	body.add_child(shape)
	add_child(body)

	loot = data.get("loot", {})
	loot_flag = "looted_%s" % data.get("id", "")
	_hint = UiTheme.label("E · Vasculhar", "AccentLabel", 15)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size = Vector2(200, 24)
	_hint.position = Vector2(-100, -height - 30)
	_hint.visible = false
	_hint.z_index = 20
	add_child(_hint)

	# Optional glow (e.g. the cyan crystal of a lamp post): [x, y] offset from the feet.
	if data.has("light"):
		var light := PointLight2D.new()
		light.texture = Ambience.radial_texture()
		light.color = LIGHT_COLOR
		light.energy = 0.6
		light.texture_scale = 1.3
		light.position = Vector2(data["light"][0], data["light"][1]) * art_scale
		add_child(light)


## Collision rectangle in world coordinates (used by the debug view).
func base_rect(art_scale: float, data: Dictionary) -> Rect2:
	var base: Array = data.get("base", [30, 12])
	var size := Vector2(base[0], base[1]) * art_scale
	return Rect2(position - Vector2(size.x / 2.0, size.y), size)


func body_size() -> Vector2:
	return _sprite.texture.get_size() * _sprite.scale


## Same rule as NPCs: never let an object hide the player completely.
func set_covering_player(covering: bool) -> void:
	if covering == _faded:
		return
	_faded = covering
	create_tween().tween_property(_sprite, "modulate:a", 0.5 if covering else 1.0, 0.15)


func can_loot() -> bool:
	return not loot.is_empty() and not SaveManager.has_flag(loot_flag)


func set_interact_hint(on: bool) -> void:
	_hint.visible = on


## Takes what is inside (once per save). Returns a description of what was found.
func take_loot() -> String:
	if not can_loot():
		return ""
	SaveManager.set_flag(loot_flag)
	var found: Array[String] = []
	if not loot.get("items", []).is_empty():
		found.append(ItemData.give(loot["items"]))
	var tokens := int(loot.get("tokens", 0))
	if tokens > 0:
		SaveManager.add_tokens(tokens)
		found.append("%d tokens" % tokens)
	return ", ".join(found)
