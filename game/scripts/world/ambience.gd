class_name Ambience
extends Node2D
## Life for an area: night tint, flickering torch lights with embers, the pulsing data
## beacon with rising bits, and drifting fog. Built from the "lights" list of the area JSON.

const NIGHT_TINT := Color(0.6, 0.66, 0.8)
const TORCH_COLOR := Color(1.0, 0.62, 0.28)
const FOG_SHADER := preload("res://assets/shaders/fog.gdshader")

var _torches: Array[PointLight2D] = []
var _beacons: Array[PointLight2D] = []
var _streams: Array[PointLight2D] = []
var _noise := FastNoiseLite.new()
var _t := 0.0


func setup(lights: Array, art_scale: float, world_size: Vector2) -> void:
	var tint := CanvasModulate.new()
	tint.color = NIGHT_TINT
	add_child(tint)

	for light in lights:
		var pos := Vector2(light["pos"][0], light["pos"][1]) * art_scale
		match light.get("type", ""):
			"torch":
				_add_torch(pos)
			"beacon":
				_add_beacon(pos)
			"stream":
				var d := Vector2(light["dir"][0], light["dir"][1]).normalized()
				_add_stream(pos, d, float(light.get("length", 160)) * art_scale)

	_add_fog(world_size)


static func radial_texture(size := 256) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.gradient = Gradient.new()
	tex.gradient.set_color(0, Color(1, 1, 1, 1))
	tex.gradient.set_color(1, Color(1, 1, 1, 0))
	tex.width = size
	tex.height = size
	return tex


func _fade_ramp(color: Color) -> Gradient:
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	return ramp


func _add_torch(pos: Vector2) -> void:
	var light := PointLight2D.new()
	light.texture = radial_texture()
	light.color = TORCH_COLOR
	light.energy = 0.9
	light.texture_scale = 1.7
	light.position = pos
	add_child(light)
	_torches.append(light)

	var embers := CPUParticles2D.new()
	embers.position = pos
	embers.amount = 10
	embers.lifetime = 1.6
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 5.0
	embers.direction = Vector2(0, -1)
	embers.spread = 25.0
	embers.gravity = Vector2(0, -25)
	embers.initial_velocity_min = 12.0
	embers.initial_velocity_max = 30.0
	embers.scale_amount_min = 1.5
	embers.scale_amount_max = 3.0
	embers.color_ramp = _fade_ramp(Color(1.0, 0.7, 0.3))
	embers.z_index = 40
	add_child(embers)


func _add_beacon(pos: Vector2) -> void:
	var light := PointLight2D.new()
	light.texture = radial_texture()
	light.color = UiTheme.CYAN
	light.energy = 0.7
	light.texture_scale = 2.3
	light.position = pos
	add_child(light)
	_beacons.append(light)

	var bits := CPUParticles2D.new()
	bits.position = pos
	bits.amount = 26
	bits.lifetime = 3.2
	bits.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bits.emission_rect_extents = Vector2(28, 10)
	bits.direction = Vector2(0, -1)
	bits.spread = 12.0
	bits.gravity = Vector2.ZERO
	bits.initial_velocity_min = 18.0
	bits.initial_velocity_max = 40.0
	bits.scale_amount_min = 2.0
	bits.scale_amount_max = 4.0
	bits.color_ramp = _fade_ramp(Color(0.6, 1.0, 0.95))
	bits.z_index = 40
	add_child(bits)


## Data flowing along the river: faint cyan light and bits drifting with the current.
func _add_stream(pos: Vector2, dir: Vector2, length: float) -> void:
	var light := PointLight2D.new()
	light.texture = radial_texture()
	light.color = UiTheme.CYAN
	light.energy = 0.35
	light.texture_scale = length / 160.0
	light.position = pos
	add_child(light)
	_streams.append(light)
	var bits := CPUParticles2D.new()
	bits.position = pos
	bits.amount = 18
	bits.lifetime = 2.6
	bits.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bits.emission_rect_extents = Vector2(length * 0.45, 14)
	bits.rotation = dir.angle()
	bits.direction = Vector2.RIGHT
	bits.spread = 6.0
	bits.gravity = Vector2.ZERO
	bits.initial_velocity_min = 25.0
	bits.initial_velocity_max = 55.0
	bits.scale_amount_min = 1.5
	bits.scale_amount_max = 3.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.6, 1.0, 0.95, 0.0))
	ramp.add_point(0.3, Color(0.6, 1.0, 0.95, 0.9))
	ramp.set_color(ramp.get_point_count() - 1, Color(0.6, 1.0, 0.95, 0.0))
	bits.color_ramp = ramp
	bits.z_index = -5  # on the water, under characters
	add_child(bits)


func _add_fog(world_size: Vector2) -> void:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.006
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = 512
	tex.height = 512
	tex.seamless = true
	tex.noise = noise
	var fog := Sprite2D.new()
	fog.texture = tex
	fog.centered = false
	fog.scale = world_size / 512.0
	fog.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var mat := ShaderMaterial.new()
	mat.shader = FOG_SHADER
	mat.set_shader_parameter("tiling", Vector2(2.5, 1.2))
	fog.material = mat
	fog.z_index = 30
	add_child(fog)


func _process(delta: float) -> void:
	_t += delta
	for i in _torches.size():
		# Smooth random flicker per torch.
		var n := _noise.get_noise_2d(_t * 60.0, i * 100.0)
		_torches[i].energy = 0.85 + n * 0.3
	for light in _beacons:
		light.energy = 0.7 + sin(_t * 2.2) * 0.18
	for i in _streams.size():
		_streams[i].energy = 0.3 + sin(_t * 1.4 + i) * 0.08
