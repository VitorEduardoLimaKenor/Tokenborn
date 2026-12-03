class_name LumenAvatar
extends Control
## The player's painted character. The weapon picks the painting; the cloak and light
## colors are applied by assets/shaders/character_recolor.gdshader.

const RECOLOR_SHADER := preload("res://assets/shaders/character_recolor.gdshader")

## Gentle idle floating, in pixels.
@export var bob_amount := 3.0
## Flips the painting to face left (enemies' side looks right by default).
@export var face_left := false

var appearance: Dictionary = {}:
	set(value):
		appearance = value
		_apply_appearance()

var _texture: Texture2D
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	material = ShaderMaterial.new()
	material.shader = RECOLOR_SHADER


func _ready() -> void:
	if appearance.is_empty():
		appearance = CharacterData.default_appearance()
	set_process(bob_amount > 0.0)


func _apply_appearance() -> void:
	var weapon := CharacterData.option("weapon", appearance.get("weapon", ""))
	var path: String = weapon.get("sprite", "")
	_texture = load(path) if path != "" and ResourceLoader.exists(path) else null
	if _texture == null:
		push_warning("Sprite do personagem não encontrado: %s" % path)
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("cloak_color", CharacterData.color_of("cloak", appearance.get("cloak", "")))
	mat.set_shader_parameter("light_color", CharacterData.color_of("light", appearance.get("light", "")))
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	if _texture == null:
		return
	# Fit the painting inside the control, keeping its proportions, feet on the bottom.
	var tex_size := _texture.get_size()
	var s := minf(size.x / tex_size.x, size.y / tex_size.y)
	var draw_size := tex_size * s
	var pos := Vector2((size.x - draw_size.x) / 2.0, size.y - draw_size.y)
	pos.y += (sin(_t * 1.8) - 1.0) * bob_amount
	if face_left:
		draw_set_transform(Vector2(size.x, 0), 0.0, Vector2(-1, 1))
	draw_texture_rect(_texture, Rect2(pos, draw_size), false)
