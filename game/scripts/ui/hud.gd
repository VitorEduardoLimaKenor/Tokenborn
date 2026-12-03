class_name Hud
extends CanvasLayer
## Exploration HUD, laid out like the reference game:
##   top-left   4 icon buttons (Inventário, Códex, Missões, Menu) with badges for news;
##   top-center Vida | level emblem | Contexto, and a thin experience bar;
##   top-right  round minimap with compass, area name and tokens.

signal menu_requested
signal codex_requested
signal inventory_requested
signal quests_requested
signal map_requested

const HP_COLOR := Color("b8322a")
const CONTEXT_COLOR := Color("2f7fd0")
const BAR_W := 230.0

var _root: Control
var _hp_bar: ProgressBar
var _hp_text: Label
var _ctx_bar: ProgressBar
var _ctx_text: Label
var _xp_bar: ProgressBar
var _level: Label
var _tokens: Label
var _area_name: Label
var _buttons: Dictionary = {}
var minimap: Minimap


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.theme  # a CanvasLayer does not pass the window theme down
	add_child(_root)
	_build_buttons()
	_build_bars()
	refresh()


## Called by the area once it exists (the minimap needs its map and player).
func setup(area: Area) -> void:
	minimap = Minimap.new()
	minimap.size = Vector2(150, 150)
	minimap.position = Vector2(1280 - 150 - 22, 20)
	minimap.setup(area)
	minimap.clicked.connect(func(): map_requested.emit())
	_root.add_child(minimap)
	_area_name = UiTheme.label(str(area.data.get("name", "")), "HeadingLabel", 16)
	_area_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_area_name.add_theme_constant_override("outline_size", 5)
	_area_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_area_name.size = Vector2(240, 24)
	_area_name.position = minimap.position + Vector2(-45 - 30, 160)
	_area_name.autowrap_mode = TextServer.AUTOWRAP_OFF
	_area_name.clip_text = true
	if _area_name.text.length() > 16:
		_area_name.add_theme_font_size_override("font_size", 13)
	_root.add_child(_area_name)
	# Currency box under the area name: a token coin and the amount.
	var box := PanelContainer.new()
	box.tooltip_text = "Tokens: a moeda da Rede"
	var sb: StyleBoxTexture = UiTheme.theme.get_stylebox("panel", "PanelContainer").duplicate()
	sb.texture_margin_left = 12
	sb.texture_margin_right = 12
	sb.texture_margin_top = 12
	sb.texture_margin_bottom = 12
	sb.content_margin_left = 10
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	box.add_theme_stylebox_override("panel", sb)
	box.custom_minimum_size = Vector2(120, 0)
	box.position = minimap.position + Vector2(15, 188)
	_root.add_child(box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var coin := Control.new()
	coin.custom_minimum_size = Vector2(26, 26)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.draw.connect(func():
		var c := Vector2(13, 13)
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in 7:
			var a := TAU * i / 6.0 + PI / 6.0
			outer.append(c + Vector2(cos(a), sin(a)) * 12.0)
			inner.append(c + Vector2(cos(a), sin(a)) * 7.0)
		coin.draw_circle(c, 13, Color(UiTheme.CYAN, 0.18))
		coin.draw_colored_polygon(outer, Color("123a40"))
		coin.draw_polyline(outer, UiTheme.CYAN, 2.0, true)
		coin.draw_polyline(inner, Color(UiTheme.CYAN, 0.7), 1.2, true)
		coin.draw_circle(c, 2.2, UiTheme.CYAN))
	row.add_child(coin)
	_tokens = UiTheme.label("", "HeadingLabel", 20)
	_tokens.add_theme_color_override("font_color", Color("e6dcc4"))
	_tokens.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tokens.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_tokens)
	refresh()


func _build_buttons() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(16, 16)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	_root.add_child(grid)
	for spec in [["inventory", "bag", "I", "Inventário, Personagem e Rede Neural (I, P, N)", inventory_requested],
			["codex", "book", "C", "Códex (C)", codex_requested],
			["quests", "scroll", "J", "Missões (J)", quests_requested],
			["menu", "gear", "Esc", "Menu (Esc)", menu_requested]]:
		var b := IconButton.new(spec[1], spec[2], spec[3])
		var sig: Signal = spec[4]
		b.pressed.connect(func(): sig.emit())
		grid.add_child(b)
		_buttons[spec[0]] = b


func _bar(fill_color: Color) -> Dictionary:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(BAR_W, 24)
	var bar := ProgressBar.new()
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("06090d")
	bg.border_color = Color("4a5b68")
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = fill_color.lightened(0.4)
	fill.border_width_top = 2
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	holder.add_child(bar)
	var text := UiTheme.label("", "", 14)
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	text.add_theme_constant_override("outline_size", 4)
	holder.add_child(text)
	return {"root": holder, "bar": bar, "text": text}


func _build_bars() -> void:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(BAR_W * 2 + 110, 0)
	frame.position = Vector2(640 - (BAR_W * 2 + 110) / 2.0, 10)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxTexture = UiTheme.theme.get_stylebox("panel", "PanelContainer").duplicate()
	sb.content_margin_top = 10
	sb.content_margin_bottom = 8
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	frame.add_theme_stylebox_override("panel", sb)
	_root.add_child(frame)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	frame.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var hp := _bar(HP_COLOR)
	_hp_bar = hp.bar
	_hp_text = hp.text
	row.add_child(hp.root)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(74, 24)
	row.add_child(gap)
	var ctx := _bar(CONTEXT_COLOR)
	_ctx_bar = ctx.bar
	_ctx_text = ctx.text
	_ctx_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	row.add_child(ctx.root)
	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = false
	_xp_bar.custom_minimum_size = Vector2(0, 5)
	var xbg := StyleBoxFlat.new()
	xbg.bg_color = Color("06090d")
	var xfill := StyleBoxFlat.new()
	xfill.bg_color = Color("d8b25a")
	_xp_bar.add_theme_stylebox_override("background", xbg)
	_xp_bar.add_theme_stylebox_override("fill", xfill)
	_xp_bar.tooltip_text = "Experiência (Dados)"
	v.add_child(_xp_bar)

	# Level emblem over the middle, between the two bars.
	var emblem := Control.new()
	emblem.size = Vector2(70, 70)
	emblem.position = Vector2(640 - 35, 4)
	emblem.mouse_filter = Control.MOUSE_FILTER_PASS
	emblem.tooltip_text = "Nível"
	emblem.draw.connect(func():
		var c := Vector2(35, 35)
		emblem.draw_circle(c, 33, Color("10171e"))
		emblem.draw_circle(c, 27, Color("16303a"))
		emblem.draw_arc(c, 33, 0, TAU, 48, Color("6b7d8c"), 2.5, true)
		emblem.draw_arc(c, 27, 0, TAU, 48, Color(UiTheme.CYAN, 0.7), 1.5, true)
		for i in 4:
			var a := TAU * i / 4.0 + PI / 4.0
			emblem.draw_circle(c + Vector2(cos(a), sin(a)) * 30, 2.5, UiTheme.CYAN))
	_root.add_child(emblem)
	_level = UiTheme.label("1", "TitleLabel", 26)
	_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_level.size = emblem.size
	_level.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblem.add_child(_level)


func refresh() -> void:
	var player: Dictionary = SaveManager.data.get("player", {})
	var stats := ItemData.stats_for(player)
	var hp := int(player.get("hp", stats.max_hp))
	var context := int(player.get("context", stats.max_context))
	_hp_bar.max_value = stats.max_hp
	_hp_bar.value = hp
	_hp_text.text = "Vida %d / %d" % [hp, stats.max_hp]
	_ctx_bar.max_value = stats.max_context
	_ctx_bar.value = context
	_ctx_text.text = "Contexto %d / %d" % [context, stats.max_context]
	var level := int(player.get("level", 1))
	_level.text = str(level)
	_xp_bar.max_value = level * int(Battle.rules().get("xp_per_level", 100))
	_xp_bar.value = int(player.get("xp", 0))
	if _tokens:
		_tokens.text = str(int(player.get("tokens", 0)))
	var unread := CodexData.unread_count()
	_buttons["codex"].set_badge(str(unread) if unread > 0 else "")
	var points := int(player.get("unspent_points", 0)) + int(player.get("weights", 0))
	_buttons["inventory"].set_badge("+%d" % points if points > 0 else "")
	_buttons["quests"].set_badge("!" if QuestJournal.has_updates() else "")


## Big area name that fades in and out, like entering a new region.
func show_area_title(title: String, subtitle: String) -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 130
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := UiTheme.label(title, "TitleLabel", 54)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var s := UiTheme.label(subtitle, "MutedLabel", 22)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	s.add_theme_constant_override("outline_size", 5)
	box.add_child(s)
	box.modulate.a = 0.0
	_root.add_child(box)
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 0.8)
	tw.tween_interval(2.2)
	tw.tween_property(box, "modulate:a", 0.0, 1.0)
	tw.tween_callback(box.queue_free)


func show_hint(text: String, seconds := 7.0) -> void:
	var hint := UiTheme.label(text, "MutedLabel", 16)
	hint.position = Vector2(20, 686)
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	hint.add_theme_constant_override("outline_size", 4)
	_root.add_child(hint)
	var tw := create_tween()
	tw.tween_interval(seconds)
	tw.tween_property(hint, "modulate:a", 0.0, 1.0)
	tw.tween_callback(hint.queue_free)


## Short message near the bottom of the screen (one at a time).
func toast(text: String) -> void:
	var old := _root.get_node_or_null("Toast")
	if old:
		old.queue_free()
	var panel := PanelContainer.new()
	panel.name = "Toast"
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -60
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(UiTheme.label(text, "", 18))
	_root.add_child(panel)
	var tw := panel.create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(panel, "modulate:a", 0.0, 0.6)
	tw.tween_callback(panel.queue_free)
