class_name Area
extends Node2D
## An explorable area built from data/areas/<area_id>.json: painted background,
## walkable boundary, obstacles, the player, camera, HUD and pause menu.
## Coordinates in the JSON are pixels of the painting; `scale` enlarges the painting in the world.
## F3 shows the collision shapes (to adjust the JSON).

const AUTOSAVE_SECONDS := 60.0

@export var area_id := "babbagem"

var data: Dictionary = {}
var player: Player
var hud: Hud

var _scale := 1.0
var _debug: Node2D
var _menu_layer: CanvasLayer
var _menu: Dictionary = {}


func _ready() -> void:
	data = _load_data()
	_scale = float(data.get("scale", 1.0))
	_build_background()
	_build_collisions()
	_spawn_player()
	hud = Hud.new()
	hud.menu_requested.connect(_open_menu)
	add_child(hud)
	hud.show_area_title(data.get("name", ""), data.get("subtitle", ""))
	hud.show_hint("WASD ou setas para andar · clique para ir até um ponto · Esc abre o menu")

	SaveManager.data["location"] = {"area": area_id, "label": data.get("name", area_id)}
	_save()
	var timer := Timer.new()
	timer.wait_time = AUTOSAVE_SECONDS
	timer.autostart = true
	timer.timeout.connect(_save)
	add_child(timer)


func _load_data() -> Dictionary:
	var path := "res://data/areas/%s.json" % area_id
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
	if parsed is Dictionary:
		return parsed
	push_error("Área não encontrada ou inválida: %s" % path)
	return {}


func _to_world(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in points:
		result.append(Vector2(p[0], p[1]) * _scale)
	return result


func _build_background() -> void:
	var bg := Sprite2D.new()
	bg.texture = load(data.get("background", ""))
	bg.centered = false
	bg.scale = Vector2.ONE * _scale
	bg.z_index = -10
	add_child(bg)


func world_size() -> Vector2:
	var tex: Texture2D = load(data.get("background", ""))
	return tex.get_size() * _scale


func _build_collisions() -> void:
	_debug = Node2D.new()
	_debug.visible = false
	_debug.z_index = 50
	_debug.draw.connect(_draw_debug)
	add_child(_debug)

	# Walkable boundary: only its edges collide, so the player stays inside.
	var walls := StaticBody2D.new()
	var edge := CollisionPolygon2D.new()
	edge.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	var boundary := _to_world(data.get("walkable", []))
	if boundary.size() > 0:
		boundary.append(boundary[0])
	edge.polygon = boundary
	walls.add_child(edge)
	add_child(walls)

	for obstacle in data.get("obstacles", []):
		var body := StaticBody2D.new()
		var poly := CollisionPolygon2D.new()
		poly.polygon = _to_world(obstacle)
		body.add_child(poly)
		add_child(body)


func _draw_debug() -> void:
	var boundary := _to_world(data.get("walkable", []))
	if boundary.size() > 1:
		boundary.append(boundary[0])
		_debug.draw_polyline(boundary, Color(0.2, 1, 0.9, 0.9), 3.0)
	for obstacle in data.get("obstacles", []):
		var poly := _to_world(obstacle)
		_debug.draw_colored_polygon(poly, Color(1, 0.2, 0.5, 0.35))
	for npc in data.get("npcs", []):
		var p := Vector2(npc["pos"][0], npc["pos"][1]) * _scale
		_debug.draw_string(UiTheme.body_font, p + Vector2(-30, -60), npc.get("name", ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 16)


func _spawn_player() -> void:
	player = Player.new()
	player.setup(SaveManager.data.get("player", {}).get("appearance", {}))
	var loc: Dictionary = SaveManager.data.get("location", {})
	var saved: Variant = loc.get("position")
	var start: Array = saved if saved is Array and loc.get("area") == area_id else data.get("spawn", [0, 0])
	player.position = Vector2(start[0], start[1]) * _scale
	add_child(player)

	var cam := Camera2D.new()
	var size := world_size()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	player.add_child(cam)
	cam.make_current()


func _save() -> void:
	if player:
		var p := player.position / _scale
		SaveManager.data["location"]["position"] = [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]
	SaveManager.save_game()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not player.frozen:
			player.walk_to(get_global_mouse_position())
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_F3:
		_debug.visible = not _debug.visible
		_debug.queue_redraw()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _menu.is_empty():
			_open_menu()
		else:
			_close_menu()


# ---------- Pause menu ----------

func _open_menu() -> void:
	if not _menu.is_empty():
		return
	player.frozen = true
	_menu_layer = CanvasLayer.new()
	_menu_layer.layer = 20
	add_child(_menu_layer)
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.theme = UiTheme.theme
	_menu_layer.add_child(holder)
	_menu = UiTheme.modal(holder)
	var box: VBoxContainer = _menu.box
	box.custom_minimum_size = Vector2(340, 0)
	var title := UiTheme.label("Pausa", "HeadingLabel", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var status := UiTheme.label("", "MutedLabel")
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var resume := UiTheme.button("Continuar", "PrimaryButton")
	resume.pressed.connect(_close_menu)
	box.add_child(resume)
	var save := UiTheme.button("Salvar jogo")
	save.pressed.connect(func():
		_save()
		status.text = "Jogo salvo no slot %d." % SaveManager.current_slot)
	box.add_child(save)
	var title_button := UiTheme.button("Salvar e sair para o título")
	title_button.pressed.connect(func():
		_save()
		Router.go("title"))
	box.add_child(title_button)
	box.add_child(status)
	resume.grab_focus()


func _close_menu() -> void:
	if _menu_layer:
		_menu_layer.queue_free()
	_menu_layer = null
	_menu = {}
	player.frozen = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and player:
		_save()
