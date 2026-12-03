class_name RecordScreen
extends CanvasLayer
## Shows a lore record (a "Registro" page of the Códex): an old data tablet's text.

signal closed

var entry_id := ""


func _ready() -> void:
	layer = 16
	var e := CodexData.entry(entry_id)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.theme
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var m := UiTheme.modal(root)
	var box: VBoxContainer = m.box
	box.custom_minimum_size = Vector2(700, 0)
	box.add_child(UiTheme.label("Registro encontrado", "MutedLabel", 15))
	box.add_child(UiTheme.label(e.get("title", "Registro"), "TitleLabel", 32))
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.custom_minimum_size = Vector2(660, 0)
	text.add_theme_font_size_override("normal_font_size", 18)
	text.add_theme_font_size_override("italics_font_size", 18)
	text.add_theme_font_size_override("bold_font_size", 18)
	text.add_theme_font_override("bold_font", UiTheme.body_bold)
	text.add_theme_color_override("default_color", Color("e6dcc4"))
	var player_name := str(SaveManager.data.get("player", {}).get("name", "Lumen"))
	text.text = "[i]" + DialogueData.format_text(str(e.get("body", "")), player_name) + "[/i]"
	box.add_child(text)
	if e.get("real_life", "") != "":
		var p := PanelContainer.new()
		var v := VBoxContainer.new()
		p.add_child(v)
		v.add_child(UiTheme.label("O que isso ensina", "AccentLabel", 15))
		v.add_child(UiTheme.wrapped_label(e["real_life"], "", 16))
		box.add_child(p)
	var ok := UiTheme.button("Fechar", "PrimaryButton")
	ok.pressed.connect(_close)
	box.add_child(ok)
	ok.grab_focus()


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_close()
