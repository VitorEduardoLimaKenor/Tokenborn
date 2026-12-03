class_name Player
extends CharacterBody2D
## The player's character while exploring: painted sprite (same art and colors as the
## character creation), keyboard movement (WASD / arrows) and click-to-move.

const SPEED := 190.0
const HEIGHT := 92.0          # sprite height in world pixels at actor scale 1

## Size of characters in this area (paintings drawn closer to the camera use a bigger one).
var actor_scale := 1.0
var height := HEIGHT
var speed := SPEED
const ARRIVE_DISTANCE := 6.0
const RECOLOR_SHADER := preload("res://assets/shaders/character_recolor.gdshader")

const MOVE_KEYS := {
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"interact": [KEY_E],
}

## Set by the area while a menu or dialog is open.
var frozen := false

var _sprite: Sprite2D
var _target := Vector2.INF
var _walk_time := 0.0


static func ensure_input_actions() -> void:
	for action in MOVE_KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key in MOVE_KEYS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)


func setup(appearance: Dictionary, size_scale := 1.0) -> void:
	actor_scale = size_scale
	height = HEIGHT * size_scale
	speed = SPEED * (1.0 + (size_scale - 1.0) * 0.6)
	ensure_input_actions()
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	# Feet collider: a flat capsule, so the body slides along walls naturally.
	var shape := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 11 * actor_scale
	capsule.height = 34 * actor_scale
	shape.shape = capsule
	shape.rotation = PI / 2
	add_child(shape)

	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * 24, sin(a) * 8) * actor_scale)
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.35)
	add_child(shadow)

	_sprite = Sprite2D.new()
	var weapon := CharacterData.option("weapon", appearance.get("weapon", ""))
	_sprite.texture = load(weapon.get("sprite", ""))
	_sprite.centered = true
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)  # feet at the node origin
	_sprite.scale = Vector2.ONE * (height / _sprite.texture.get_height())
	var mat := ShaderMaterial.new()
	mat.shader = RECOLOR_SHADER
	mat.set_shader_parameter("cloak_color", CharacterData.color_of("cloak", appearance.get("cloak", "")))
	mat.set_shader_parameter("light_color", CharacterData.color_of("light", appearance.get("light", "")))
	_sprite.material = mat
	add_child(_sprite)

	# A soft light around the character, in the chosen light color.
	var glow := PointLight2D.new()
	var grad := GradientTexture2D.new()
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(0.5, 0.0)
	grad.gradient = Gradient.new()
	grad.gradient.set_color(0, Color(1, 1, 1, 1))
	grad.gradient.set_color(1, Color(1, 1, 1, 0))
	grad.width = 256
	grad.height = 256
	glow.texture = grad
	glow.color = CharacterData.color_of("light", appearance.get("light", ""))
	glow.energy = 0.45
	glow.texture_scale = 0.9
	glow.position = Vector2(0, -height * 0.55)
	glow.texture_scale *= actor_scale
	add_child(glow)


func walk_to(point: Vector2) -> void:
	_target = point


func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if not frozen:
		dir = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if dir != Vector2.ZERO:
			_target = Vector2.INF  # keyboard cancels click-to-move
		elif _target != Vector2.INF:
			var to_target := _target - global_position
			if to_target.length() <= ARRIVE_DISTANCE:
				_target = Vector2.INF
			else:
				dir = to_target.normalized()

	velocity = dir * speed
	var before := global_position
	move_and_slide()
	# Stop a click-to-move that is stuck against a wall.
	if _target != Vector2.INF and global_position.distance_to(before) < speed * delta * 0.1:
		_target = Vector2.INF
	_animate(dir, delta)


func _animate(dir: Vector2, delta: float) -> void:
	if _sprite == null:
		return
	if dir.x != 0.0:
		_sprite.flip_h = dir.x < 0.0
	if dir != Vector2.ZERO:
		_walk_time += delta * 9.0
		_sprite.position.y = -absf(sin(_walk_time)) * 4.0
		_sprite.rotation = sin(_walk_time) * 0.03
	else:
		_walk_time = 0.0
		_sprite.position.y = lerpf(_sprite.position.y, 0.0, 0.3)
		_sprite.rotation = lerpf(_sprite.rotation, 0.0, 0.3)


func facing_left() -> bool:
	return _sprite != null and _sprite.flip_h
