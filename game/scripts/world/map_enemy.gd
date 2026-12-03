class_name MapEnemy
extends Node2D
## An enemy standing on the map (from "encounters" in the area JSON). It hovers with a
## magenta glow; touching it starts the battle. Gone for good once its flag is set.

signal touched(encounter: Dictionary)

var encounter: Dictionary = {}
var _sprite: Sprite2D
var _t := 0.0
var _armed := false


func setup(data: Dictionary, art_scale: float) -> void:
	encounter = data
	name = str(data.get("id", "Enemy"))
	position = Vector2(data["feet"][0], data["feet"][1]) * art_scale

	var shadow := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a) * 18.0, sin(a) * 6.0) * art_scale)
	shadow.polygon = pts
	shadow.color = Color(0, 0, 0, 0.4)
	add_child(shadow)

	_sprite = Sprite2D.new()
	_sprite.texture = load(data["sprite"])
	_sprite.scale = Vector2.ONE * (float(data.get("height", 46)) * art_scale / _sprite.texture.get_height())
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
	add_child(_sprite)

	var light := PointLight2D.new()
	light.texture = Ambience.radial_texture()
	light.color = UiTheme.MAGENTA
	light.energy = 0.3
	light.texture_scale = 1.0
	light.position = Vector2(0, -float(data.get("height", 46)) * art_scale * 0.2)
	_sprite.self_modulate = Npc.SPRITE_TINT
	add_child(light)

	var zone := Area2D.new()
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = float(data.get("trigger_radius", 48)) * art_scale
	shape.shape = circle
	zone.add_child(shape)
	zone.body_entered.connect(func(body: Node2D):
		if _armed and body is Player:
			touched.emit(encounter))
	add_child(zone)
	# Don't fire for a player who appears inside the zone (e.g. right after loading).
	get_tree().create_timer(0.6).timeout.connect(func(): _armed = true)


func _process(delta: float) -> void:
	_t += delta
	_sprite.position.y = sin(_t * 2.4) * 3.0
	_sprite.rotation = sin(_t * 1.3) * 0.04
