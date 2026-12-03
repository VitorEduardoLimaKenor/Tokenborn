class_name WorldMapScreen
extends CanvasLayer
## World map (M or click on the minimap): the parchment map with the 5 regions, the places
## already known and a pulsing marker where the player is now.

signal closed

const MAP_SIZE := 620.0
# Points on the world map painting (800x800).
const REGIONS := [
	{"name": "Vale dos Dados Brutos", "pos": Vector2(250, 640), "act": 1},
	{"name": "Floresta dos Rótulos", "pos": Vector2(140, 300), "act": 2},
	{"name": "Forja do Treinamento", "pos": Vector2(420, 330), "act": 3},
	{"name": "Deserto das Alucinações", "pos": Vector2(610, 560), "act": 4},
	{"name": "Torre do Eco", "pos": Vector2(640, 120), "act": 5},
]
const PLACES := [
	{"name": "Babbagem", "pos": Vector2(265, 575), "codex": "place_babbagem"},
	{"name": "Montes Hollerith", "pos": Vector2(300, 470), "codex": "place_hollerith"},
	{"name": "Ponte do Bit", "pos": Vector2(345, 600), "codex": "place_rio"},
	{"name": "Brejo do Ruído Branco", "pos": Vector2(395, 655), "codex": "place_brejo"},
	{"name": "Grota GIGO", "pos": Vector2(440, 700), "codex": "place_grota_gigo"},
]

var here := Vector2(265, 575)
var here_name := "Babbagem"
var region := "Vale dos Dados Brutos"
var _overlay: Control
var _t := 0.0


func _ready() -> void:
	layer = 18
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.theme
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	UiTheme.add_background(root, "res://assets/backgrounds/menu_blur.jpg", 0.78)

	var title := UiTheme.label("Mapa da Rede", "TitleLabel", 38)
	title.position = Vector2(40, 18)
	root.add_child(title)
	var close := UiTheme.button("Fechar", "", 150)
	close.position = Vector2(1280 - 150 - 32, 22)
	close.pressed.connect(_close)
	root.add_child(close)

	var map_pos := Vector2(60, 84)
	var frame := PanelContainer.new()
	frame.position = map_pos - Vector2(12, 12)
	frame.size = Vector2(MAP_SIZE + 24, MAP_SIZE + 24)
	root.add_child(frame)
	var tex := TextureRect.new()
	tex.texture = load("res://assets/backgrounds/world_map.png")
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.position = map_pos
	tex.size = Vector2(MAP_SIZE, MAP_SIZE)
	root.add_child(tex)
	_overlay = Control.new()
	_overlay.position = map_pos
	_overlay.size = tex.size
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.draw.connect(_draw_overlay)
	root.add_child(_overlay)

	var side := PanelContainer.new()
	side.theme_type_variation = "GlowPanel"
	side.position = Vector2(730, 100)
	side.size = Vector2(500, 580)
	root.add_child(side)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	side.add_child(box)
	box.add_child(UiTheme.label("Você está em", "MutedLabel", 16))
	box.add_child(UiTheme.label(here_name, "TitleLabel", 34))
	box.add_child(UiTheme.label("%s · Ato 1" % region, "AccentLabel", 17))
	box.add_child(UiTheme.label("Regiões", "HeadingLabel", 22))
	for r in REGIONS:
		var open: bool = r["act"] == 1
		var line := UiTheme.label("%d.  %s%s" % [r["act"], r["name"], "" if open else "  (em breve)"], "" if open else "MutedLabel", 17)
		box.add_child(line)
	box.add_child(UiTheme.label("Lugares conhecidos", "HeadingLabel", 22))
	for p in PLACES:
		if CodexData.is_unlocked(p["codex"]):
			box.add_child(UiTheme.label("◆  " + p["name"], "", 17))


func _to_map(p: Vector2) -> Vector2:
	return p * (MAP_SIZE / 800.0)


func _process(delta: float) -> void:
	_t += delta
	_overlay.queue_redraw()


func _label(text: String, pos: Vector2, size: int, color: Color) -> void:
	var w := UiTheme.title_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := pos - Vector2(w / 2.0, 0)
	_overlay.draw_string_outline(UiTheme.title_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0.05, 0.05, 0.08, 0.9))
	_overlay.draw_string(UiTheme.title_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _draw_overlay() -> void:
	for r in REGIONS:
		var open: bool = r["act"] == 1
		_label(r["name"], _to_map(r["pos"]), 17, Color("f2e6c8") if open else Color(0.75, 0.7, 0.62, 0.75))
	for p in PLACES:
		if CodexData.is_unlocked(p["codex"]) and p["name"] != here_name:
			var m := _to_map(p["pos"])
			_overlay.draw_circle(m, 6, Color("e6dcc4"))
			_label(p["name"], m + Vector2(0, 22), 14, Color("e6dcc4"))
	# "You are here": pulsing cyan marker.
	var h := _to_map(here)
	var pulse := 0.5 + 0.5 * sin(_t * 3.5)
	_overlay.draw_circle(h, 14 + pulse * 10, Color(UiTheme.CYAN, 0.25))
	_overlay.draw_circle(h, 8, UiTheme.CYAN)
	_overlay.draw_arc(h, 8, 0, TAU, 20, Color.WHITE, 1.5, true)
	_label("Você está aqui", h + Vector2(0, -20), 15, UiTheme.CYAN)


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M):
		get_viewport().set_input_as_handled()
		_close()
