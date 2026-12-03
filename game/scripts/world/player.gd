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
var _idle_time := 0.0
var _base_scale := Vector2.ONE
var _shadow: Polygon2D
var _last_step := 0
## Last direction walked (the minimap arrow points this way).
var facing_dir := Vector2.RIGHT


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
	_shadow = shadow

	_sprite = Sprite2D.new()
	var weapon := CharacterData.option("weapon", appearance.get("weapon", ""))
	_sprite.texture = load(weapon.get("sprite", ""))
	_sprite.centered = true
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)  # feet at the node origin
	_sprite.scale = Vector2.ONE * (height / _sprite.texture.get_height())
	_base_scale = _sprite.scale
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


## Walking without frames: a step bounce with squash and stretch, a lean toward where the
## character goes, the shadow breathing with each step and a puff of dust at every footfall.
## Standing still, a slow breathing.
const STEP_SPEED := 10.0


func _animate(dir: Vector2, delta: float) -> void:
	if _sprite == null:
		return
	if dir.x != 0.0:
		_sprite.flip_h = dir.x < 0.0
	if dir != Vector2.ZERO:
		facing_dir = dir.normalized()
		_idle_time = 0.0
		_walk_time += delta * STEP_SPEED
		var step := absf(sin(_walk_time))           # 0 at each footfall, 1 mid-stride
		_sprite.position.y = -step * 7.0 * actor_scale
		var squash := 1.0 - 0.06 * (1.0 - step)      # a little flatter when the foot lands
		_sprite.scale = _base_scale * Vector2(2.0 - squash, squash)
		_sprite.rotation = dir.x * 0.07 + sin(_walk_time) * 0.05
		_shadow.scale = Vector2.ONE * (1.0 - step * 0.15)
		var steps := int(_walk_time / PI)
		if steps != _last_step:
			_last_step = steps
			_dust()
	else:
		_walk_time = 0.0
		_idle_time += delta
		var breath := sin(_idle_time * 2.2) * 0.012
		_sprite.position.y = lerpf(_sprite.position.y, 0.0, 0.3)
		_sprite.rotation = lerpf(_sprite.rotation, 0.0, 0.3)
		_sprite.scale = _sprite.scale.lerp(_base_scale * Vector2(1.0 - breath * 0.5, 1.0 + breath), 0.3)
		_shadow.scale = _shadow.scale.lerp(Vector2.ONE, 0.3)


func _dust() -> void:
	var puff := CPUParticles2D.new()
	puff.one_shot = true
	puff.emitting = true
	puff.amount = 6
	puff.lifetime = 0.45
	puff.explosiveness = 0.9
	puff.direction = Vector2(-facing_dir.x, -0.4)
	puff.spread = 50.0
	puff.gravity = Vector2(0, -12)
	puff.initial_velocity_min = 10.0 * actor_scale
	puff.initial_velocity_max = 26.0 * actor_scale
	puff.scale_amount_min = 1.5 * actor_scale
	puff.scale_amount_max = 3.0 * actor_scale
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.75, 0.72, 0.65, 0.45))
	ramp.set_color(1, Color(0.75, 0.72, 0.65, 0.0))
	puff.color_ramp = ramp
	puff.position = Vector2(randf_range(-6, 6), 2) * actor_scale
	puff.z_index = -1
	add_child(puff)
	puff.finished.connect(puff.queue_free)


func facing_left() -> bool:
	return _sprite != null and _sprite.flip_h
