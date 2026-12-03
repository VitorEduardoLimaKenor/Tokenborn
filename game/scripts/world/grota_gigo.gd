extends Control
## Journey to the Grota GIGO: the world map with the path from Babbagem along the
## Rio Booleano, the story text, and the way into the Spamhydra boss battle.

const MAP_SIZE := 600.0
const MAP_POS := Vector2(40, 60)
# Points on the world map painting (800x800).
const BABBAGEM := Vector2(265, 575)
const PATH := [Vector2(265, 575), Vector2(318, 600), Vector2(372, 606), Vector2(432, 628)]
const GROTA := Vector2(432, 628)

var _map: Control
var _t := 0.0


func _ready() -> void:
	UiTheme.add_background(self, "res://assets/backgrounds/menu_blur.jpg", 0.75)
	var first_time := CodexData.unlock("place_grota_gigo")
	SaveManager.save_game()

	var frame := PanelContainer.new()
	frame.position = MAP_POS - Vector2(14, 14)
	frame.size = Vector2(MAP_SIZE + 28, MAP_SIZE + 28)
	add_child(frame)
	_map = Control.new()
	_map.position = MAP_POS
	_map.size = Vector2(MAP_SIZE, MAP_SIZE)
	_map.clip_contents = true
	add_child(_map)
	var tex := TextureRect.new()
	tex.texture = load("res://assets/backgrounds/world_map.png")
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.size = _map.size
	_map.add_child(tex)
	var overlay := Control.new()
	overlay.size = _map.size
	overlay.draw.connect(_draw_route.bind(overlay))
	_map.add_child(overlay)
	set_process(true)

	var panel := PanelContainer.new()
	panel.theme_type_variation = "GlowPanel"
	panel.position = Vector2(690, 60)
	panel.size = Vector2(550, 600)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UiTheme.label("Vale dos Dados Brutos", "MutedLabel", 16))
	box.add_child(UiTheme.label("Grota GIGO", "TitleLabel", 42))

	var defeated := SaveManager.has_flag("defeated_spamhydra")
	var player_name := str(SaveManager.data.get("player", {}).get("name", "Lumen"))
	var story := ""
	if defeated:
		story = "A grota está em silêncio. Sem a Spamhydra, o Rio Booleano volta a correr limpo até Babbagem.\n\nMais ao norte, a Floresta dos Rótulos espera. O Ato 2 chega em breve."
	else:
		story = ("%s segue o *Rio Booleano* para fora de Babbagem. A água vai ficando turva, cheia de mensagens rasgadas e dados repetidos.\n\n" % player_name
			+ "Numa grota escura na beira do rio, o lixo se acumula há anos. GIGO vem de *lixo entra, lixo sai*. Ali dorme a *Spamhydra*.\n\n"
			+ "Lembre-se do que a Arquimaga disse: cortar sem limpar só faz nascer mais cabeças.")
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.custom_minimum_size = Vector2(500, 0)
	text.add_theme_font_size_override("normal_font_size", 19)
	text.add_theme_font_size_override("bold_font_size", 19)
	text.add_theme_font_override("bold_font", UiTheme.body_bold)
	text.text = DialogueData.format_text(story, player_name)
	box.add_child(text)
	if first_time:
		box.add_child(UiTheme.label("◆ Novo no Códex: Grota GIGO", "AccentLabel", 16))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var main := UiTheme.button("Ver o resumo do Ato 1" if defeated else "Enfrentar a Spamhydra", "PrimaryButton")
	main.pressed.connect(_fight if not defeated else func(): Router.go("act1_end"))
	box.add_child(main)
	var back := UiTheme.button("Voltar a Babbagem")
	back.pressed.connect(func(): Router.go("babbagem"))
	box.add_child(back)
	main.grab_focus()


func _fight() -> void:
	BattleScreen.pending = {
		"enemies": ["spamhydra"],
		"return_area": "babbagem",
		"win_scene": "act1_end",
		"flag": "defeated_spamhydra",
		"tint": "b9a9c9",
	}
	Router.go("battle")


func _to_map(p: Vector2) -> Vector2:
	return p * (MAP_SIZE / 800.0)


func _process(delta: float) -> void:
	_t += delta
	for child in _map.get_children():
		child.queue_redraw()


func _draw_route(c: Control) -> void:
	var pts := PackedVector2Array()
	for p in PATH:
		pts.append(_to_map(p))
	# Dashed route.
	for i in pts.size() - 1:
		var a := pts[i]
		var b := pts[i + 1]
		var steps := int(a.distance_to(b) / 10.0)
		for k in steps:
			if k % 2 == 0:
				c.draw_line(a.lerp(b, float(k) / steps), a.lerp(b, float(k + 1) / steps), Color("3ff0e0"), 3.0, true)
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	c.draw_circle(_to_map(BABBAGEM), 9, Color("3ff0e0"))
	var defeated := SaveManager.has_flag("defeated_spamhydra")
	var color := Color("3ff0e0") if defeated else Color("ff3d8b")
	c.draw_circle(_to_map(GROTA), 14 + pulse * 8, Color(color, 0.25))
	c.draw_circle(_to_map(GROTA), 9, color)
	for label in [[_to_map(BABBAGEM) + Vector2(-60, 32), "Babbagem"], [_to_map(GROTA) + Vector2(18, 6), "Grota GIGO"]]:
		c.draw_string_outline(UiTheme.title_font, label[0], label[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 6, Color(0.05, 0.05, 0.08))
		c.draw_string(UiTheme.title_font, label[0], label[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("f2e6c8"))
