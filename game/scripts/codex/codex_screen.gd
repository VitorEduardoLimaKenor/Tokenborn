class_name CodexScreen
extends CanvasLayer
## The Códex book: categories on top, page list on the left (locked pages show "???",
## unread ones a dot), the page on the right. C or Esc closes it.

signal closed

var _category := "concepts"
var _selected := ""
var _list: VBoxContainer
var _page: VBoxContainer
var _progress: Label
var _tabs: Dictionary = {}
var _buttons: Dictionary = {}   # page id -> list button
var _list_group := ButtonGroup.new()


func _ready() -> void:
	layer = 18
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.theme
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	UiTheme.add_background(root, "res://assets/backgrounds/menu_blur.jpg", 0.72)

	var title := UiTheme.label("Códex", "TitleLabel", 38)
	title.position = Vector2(40, 18)
	root.add_child(title)
	_progress = UiTheme.label("", "MutedLabel")
	_progress.position = Vector2(44, 70)
	root.add_child(_progress)

	var close := UiTheme.button("Fechar", "", 150)
	close.position = Vector2(1280 - 150 - 32, 22)
	close.pressed.connect(_close)
	root.add_child(close)

	var tabs := HBoxContainer.new()
	tabs.position = Vector2(420, 28)
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	var group := ButtonGroup.new()
	for cat in CodexData.categories():
		var b := UiTheme.button(cat["name"], "ChipButton")
		b.custom_minimum_size = Vector2(0, 42)
		b.toggle_mode = true
		b.button_group = group
		b.pressed.connect(_show_category.bind(cat["id"]))
		tabs.add_child(b)
		_tabs[cat["id"]] = b

	var list_panel := PanelContainer.new()
	list_panel.position = Vector2(32, 104)
	list_panel.size = Vector2(370, 590)
	root.add_child(list_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_panel.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	var page_panel := PanelContainer.new()
	page_panel.theme_type_variation = "GlowPanel"
	page_panel.position = Vector2(418, 104)
	page_panel.size = Vector2(830, 590)
	root.add_child(page_panel)
	var page_scroll := ScrollContainer.new()
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page_panel.add_child(page_scroll)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 12)
	page_scroll.add_child(_page)

	# Open on the first unread page, if any.
	var first_unread := ""
	for e in CodexData.entries():
		if CodexData.is_unlocked(e["id"]) and not CodexData.is_read(e["id"]):
			first_unread = e["id"]
			break
	if first_unread != "":
		_category = CodexData.entry(first_unread)["category"]
	_tabs[_category].button_pressed = true
	_show_category(_category)
	if first_unread != "":
		_select(first_unread)


func _refresh_progress() -> void:
	_progress.text = "Páginas descobertas: %d de %d" % [CodexData.unlocked_count(), CodexData.entries().size()]


func _show_category(category: String) -> void:
	_category = category
	_refresh_progress()
	for child in _list.get_children():
		child.queue_free()
	_buttons.clear()
	_list_group = ButtonGroup.new()
	var first := ""
	for e in CodexData.entries_in(category):
		var unlocked := CodexData.is_unlocked(e["id"])
		var text: String = e["title"] if unlocked else "???"
		if unlocked and not CodexData.is_read(e["id"]):
			text = "●  " + text
		var b := UiTheme.button(text, "ChipButton")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 40)
		b.disabled = not unlocked
		b.toggle_mode = true
		b.button_group = _list_group
		_buttons[e["id"]] = b
		b.tooltip_text = "" if unlocked else "Continue explorando para descobrir."
		b.pressed.connect(_select.bind(e["id"]))
		_list.add_child(b)
		if unlocked and first == "":
			first = e["id"]
	if first != "":
		_select(first)
	else:
		_show_empty()


func _show_empty() -> void:
	for child in _page.get_children():
		child.queue_free()
	_page.add_child(UiTheme.label("Nenhuma página descoberta aqui ainda.", "HeadingLabel"))
	_page.add_child(UiTheme.wrapped_label("Converse com as pessoas e explore a Rede: cada conceito que aparecer em destaque vira uma página.", "MutedLabel"))


func _select(id: String) -> void:
	_selected = id
	var e := CodexData.entry(id)
	var was_new := not CodexData.is_read(id)
	CodexData.mark_read(id)
	for child in _page.get_children():
		child.queue_free()

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_page.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	row.add_child(col)

	var cat_name := ""
	for cat in CodexData.categories():
		if cat["id"] == e["category"]:
			cat_name = cat["name"]
	col.add_child(UiTheme.label(cat_name, "MutedLabel", 15))
	col.add_child(UiTheme.wrapped_label(e["title"], "TitleLabel", 34))
	col.add_child(_rich(e.get("body", ""), 19))

	if e.get("real_life", "") != "":
		col.add_child(_box("Na vida real", e["real_life"]))
	if e.get("inspired_by", "") != "":
		col.add_child(_box("Inspirado em", e["inspired_by"]))

	var sprite: String = e.get("sprite", "")
	if sprite != "" and ResourceLoader.exists(sprite):
		var art := TextureRect.new()
		art.texture = load(sprite)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(230, 470)
		art.self_modulate = Npc.SPRITE_TINT
		row.add_child(art)

	var button: Button = _buttons.get(id)
	if button:
		button.button_pressed = true  # respects the group (unlike set_pressed_no_signal)
		if was_new:
			button.text = e["title"]  # drop the "new" dot


func _rich(text: String, size: int) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_font_override("bold_font", UiTheme.body_bold)
	r.add_theme_color_override("default_color", UiTheme.INK)
	var player_name := str(SaveManager.data.get("player", {}).get("name", "Lumen"))
	r.text = DialogueData.format_text(text, player_name)
	return r


func _box(title: String, text: String) -> PanelContainer:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(UiTheme.label(title, "AccentLabel", 17))
	v.add_child(_rich(text, 17))
	return p


func _close() -> void:
	SaveManager.save_game()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_C):
		get_viewport().set_input_as_handled()
		_close()
