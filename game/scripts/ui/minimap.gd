class_name Minimap
extends Control
## Round minimap with a compass ring: the area painting around the player, with dots for
## NPCs (yellow "!" when they have news), exits (cyan arrows) and enemies (magenta).

const SPAN := 760.0           # world pixels across the minimap (smaller than the map height)

signal clicked
const MASK_SHADER := preload("res://assets/shaders/circle_mask.gdshader")

var area: Area
var _map: Control
var _ring: Control
var _ground: Texture2D
var _t := 0.0


func setup(owner_area: Area) -> void:
	area = owner_area
	_ground = load(area._layers_dir + "/ground.png")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = "Mapa do mundo (M)"
	gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			clicked.emit())
	_map = Control.new()
	_map.size = size
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = MASK_SHADER
	mat.set_shader_parameter("center", size / 2.0)
	mat.set_shader_parameter("radius", size.x / 2.0 - 4.0)
	_map.material = mat
	_map.draw.connect(_draw_map)
	add_child(_map)
	_ring = Control.new()
	_ring.size = size
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	add_child(_ring)


func _process(delta: float) -> void:
	_t += delta
	_map.queue_redraw()


## Center of the view in world pixels: follows the player but never shows past the painting.
func _view_center() -> Vector2:
	var world := _ground.get_size() * area._scale
	var half := SPAN / 2.0
	var p := area.player.position
	return Vector2(clampf(p.x, half, maxf(half, world.x - half)), clampf(p.y, half, maxf(half, world.y - half)))


func _to_mini(world: Vector2) -> Vector2:
	return size / 2.0 + (world - _view_center()) * (size.x / SPAN)


func _draw_map() -> void:
	_map.draw_rect(Rect2(Vector2.ZERO, size), Color("0b1016"))
	if area == null or area.player == null or _ground == null:
		return
	var s: float = area._scale
	var half := SPAN / 2.0 / s                       # in painting pixels
	var center := _view_center() / s
	var want := Rect2(center - Vector2(half, half), Vector2(half, half) * 2.0)
	var have := want.intersection(Rect2(Vector2.ZERO, _ground.get_size()))
	if have.size.x > 0 and have.size.y > 0:
		var k := size.x / want.size.x
		var dest := Rect2((have.position - want.position) * k, have.size * k)
		_map.draw_texture_rect_region(_ground, dest, have, Color(0.85, 0.88, 0.95))

	for exit in area.data.get("exits", []):
		var p := _to_mini(Vector2(exit["arrow"][0], exit["arrow"][1]) * s)
		var d := Vector2(exit["direction"][0], exit["direction"][1]).normalized()
		var side := d.orthogonal()
		_map.draw_colored_polygon(PackedVector2Array([p + d * 6, p - d * 4 + side * 5, p - d * 4 - side * 5]), UiTheme.CYAN)
	for enemy in area.find_children("*", "MapEnemy", true, false):
		if enemy.concealed:
			continue
		_map.draw_circle(_to_mini(enemy.position), 4.0, UiTheme.MAGENTA)
	for npc in area.npcs:
		var p := _to_mini(npc.position)
		if npc.has_news():
			_map.draw_circle(p, 5.0 + sin(_t * 4.0), Color("ffcf5a"))
		else:
			_map.draw_circle(p, 3.0, Color("e6dcc4"))
	# Player: a cyan arrow pointing the way the character last walked.
	var c := _to_mini(area.player.position)
	var fwd: Vector2 = area.player.facing_dir
	var side := Vector2(-fwd.y, fwd.x)
	_map.draw_colored_polygon(PackedVector2Array([c + fwd * 8, c - fwd * 5 - side * 6, c - fwd * 2, c - fwd * 5 + side * 6]), UiTheme.CYAN)


func _draw_ring() -> void:
	var c := size / 2.0
	var r := size.x / 2.0
	_ring.draw_arc(c, r - 3, 0, TAU, 64, Color("1a242e"), 6.0, true)
	_ring.draw_arc(c, r - 3, 0, TAU, 64, Color("5d7080"), 1.5, true)
	_ring.draw_arc(c, r - 7, 0, TAU, 64, Color(UiTheme.CYAN, 0.35), 1.0, true)
	var letters := {"N": Vector2(0, -1), "L": Vector2(1, 0), "S": Vector2(0, 1), "O": Vector2(-1, 0)}
	for l in letters:
		var p: Vector2 = c + letters[l] * (r + 1)
		_ring.draw_circle(p, 9, Color("1a242e"))
		_ring.draw_arc(p, 9, 0, TAU, 16, Color("5d7080"), 1.2, true)
		_ring.draw_string(UiTheme.title_font, p + Vector2(-5, 5), l, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("e6dcc4"))
