class_name Hud
extends CanvasLayer
## Exploration HUD: name, level, Vida and Contexto bars, menu button, area title and a
## short controls hint.

signal menu_requested
signal codex_requested
signal inventory_requested

const HP_COLOR := Color("c0392b")
const CONTEXT_COLOR := Color("2f86d6")

var _hp_bar: ProgressBar
var _hp_text: Label
var _context_bar: ProgressBar
var _context_text: Label
var _root: Control
var _tokens: Label
var _codex_button: Button
var _inventory_button: Button
var _quest_box: VBoxContainer


func _ready() -> void:
	layer = 10
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.theme  # a CanvasLayer does not pass the window theme down
	add_child(root)
	_root = root

	# Top-left: status panel.
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 14)
	panel.custom_minimum_size = Vector2(330, 0)
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var player: Dictionary = SaveManager.data.get("player", {})
	var head := HBoxContainer.new()
	box.add_child(head)
	var name_label := UiTheme.label(str(player.get("name", "Lumen")), "HeadingLabel", 22)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	head.add_child(UiTheme.label("Nível %d" % int(player.get("level", 1)), "AccentLabel", 17))

	var hp := _bar(HP_COLOR)
	_hp_bar = hp.bar
	_hp_text = hp.text
	box.add_child(hp.root)
	var ctx := _bar(CONTEXT_COLOR)
	_context_bar = ctx.bar
	_context_text = ctx.text
	box.add_child(ctx.root)
	_tokens = UiTheme.label("", "AccentLabel", 16)
	box.add_child(_tokens)

	# Quest tracker under the status panel.
	var quests := PanelContainer.new()
	quests.position = Vector2(16, 186)
	quests.custom_minimum_size = Vector2(330, 0)
	quests.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(quests)
	_quest_box = VBoxContainer.new()
	_quest_box.add_theme_constant_override("separation", 2)
	quests.add_child(_quest_box)

	# Top-right: menu.
	var menu := UiTheme.button("Menu", "", 140)
	menu.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu.offset_left = -156
	menu.offset_right = -16
	menu.offset_top = 16
	menu.offset_bottom = 68
	menu.focus_mode = Control.FOCUS_NONE
	menu.pressed.connect(func(): menu_requested.emit())
	root.add_child(menu)

	_codex_button = UiTheme.button("Códex", "", 150)
	_codex_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_codex_button.offset_left = -322
	_codex_button.offset_right = -168
	_codex_button.offset_top = 16
	_codex_button.offset_bottom = 68
	_codex_button.focus_mode = Control.FOCUS_NONE
	_codex_button.pressed.connect(func(): codex_requested.emit())
	root.add_child(_codex_button)

	_inventory_button = UiTheme.button("Inventário", "", 170)
	_inventory_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_inventory_button.offset_left = -498
	_inventory_button.offset_right = -328
	_inventory_button.offset_top = 16
	_inventory_button.offset_bottom = 68
	_inventory_button.focus_mode = Control.FOCUS_NONE
	_inventory_button.pressed.connect(func(): inventory_requested.emit())
	root.add_child(_inventory_button)

	refresh()


func _bar(fill_color: Color) -> Dictionary:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 24)
	var bar := ProgressBar.new()
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("070b0f")
	bg.border_color = Color("3a4a57")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = fill_color.lightened(0.35)
	fill.border_width_top = 1
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	holder.add_child(bar)
	var text := UiTheme.label("", "", 15)
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	text.add_theme_constant_override("outline_size", 4)
	holder.add_child(text)
	return {"root": holder, "bar": bar, "text": text}


func refresh() -> void:
	var player: Dictionary = SaveManager.data.get("player", {})
	var stats := ItemData.stats_for(player)
	var hp := int(player.get("hp", stats.max_hp))
	var context := int(player.get("context", stats.max_context))
	_hp_bar.max_value = stats.max_hp
	_hp_bar.value = hp
	_hp_text.text = "Vida %d / %d" % [hp, stats.max_hp]
	_context_bar.max_value = stats.max_context
	_context_bar.value = context
	_context_text.text = "Contexto %d / %d" % [context, stats.max_context]
	_tokens.text = "◆ %d tokens" % int(player.get("tokens", 0))
	_refresh_quests()
	var unread := CodexData.unread_count()
	_codex_button.text = "Códex (%d)" % unread if unread > 0 else "Códex"
	_codex_button.theme_type_variation = "PrimaryButton" if unread > 0 else ""


func _refresh_quests() -> void:
	for child in _quest_box.get_children():
		child.queue_free()
	_quest_box.add_child(UiTheme.label("Missões", "HeadingLabel", 18))
	var shown := 0
	for q in QuestData.quests():
		var i := QuestData.step_index(q)
		if i < 0:
			continue
		var done: bool = i >= q["steps"].size()
		if done and q["type"] != "main":
			continue
		var title := UiTheme.label(("◆ " if q["type"] == "main" else "◇ ") + q["name"], "AccentLabel", 15)
		_quest_box.add_child(title)
		var step := UiTheme.wrapped_label("Concluída!" if done else q["steps"][i]["text"], "MutedLabel", 14)
		step.custom_minimum_size = Vector2(300, 0)
		_quest_box.add_child(step)
		shown += 1
	_quest_box.get_parent().visible = shown > 0


## Big area name that fades in and out, like entering a new region.
func show_area_title(title: String, subtitle: String) -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 120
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
