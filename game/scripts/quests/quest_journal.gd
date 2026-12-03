class_name QuestJournal
extends CanvasLayer
## Quest journal (J): every started quest with its steps, done ones checked and the
## current one highlighted. Opening it clears the "!" badge on the Missões button.

signal closed


## True when a quest changed since the journal was last opened.
static func has_updates() -> bool:
	var seen: Variant = SaveManager.data.get("progress", {}).get("quests_seen", {})
	var now := QuestData.snapshot()
	for id in now:
		if int(now[id]) >= 0 and (not seen is Dictionary or int(seen.get(id, -1)) != int(now[id])):
			return true
	return false


static func mark_seen() -> void:
	if not SaveManager.data.has("progress"):
		SaveManager.data["progress"] = {}
	SaveManager.data["progress"]["quests_seen"] = QuestData.snapshot()


func _ready() -> void:
	layer = 18
	mark_seen()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.theme
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	UiTheme.add_background(root, "res://assets/backgrounds/menu_blur.jpg", 0.72)

	var title := UiTheme.label("Missões", "TitleLabel", 38)
	title.position = Vector2(40, 18)
	root.add_child(title)
	var close := UiTheme.button("Fechar", "", 150)
	close.position = Vector2(1280 - 150 - 32, 22)
	close.pressed.connect(_close)
	root.add_child(close)

	var panel := PanelContainer.new()
	panel.theme_type_variation = "GlowPanel"
	panel.position = Vector2(200, 100)
	panel.size = Vector2(880, 590)
	root.add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)

	var any := false
	for kind in [["main", "Missão principal"], ["side", "Missões secundárias"]]:
		var started := QuestData.quests().filter(func(q): return q["type"] == kind[0] and QuestData.step_index(q) >= 0)
		if started.is_empty():
			continue
		any = true
		box.add_child(UiTheme.label(kind[1], "MutedLabel", 16))
		for q in started:
			box.add_child(_quest_block(q))
	if not any:
		box.add_child(UiTheme.wrapped_label("Nenhuma missão ainda. Converse com as pessoas de Babbagem.", "MutedLabel"))


func _quest_block(q: Dictionary) -> Control:
	var p := PanelContainer.new()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var done := QuestData.is_complete(q)
	var head := UiTheme.label(q["name"] + ("  ✓ Concluída" if done else ""), "HeadingLabel", 22)
	if done:
		head.add_theme_color_override("font_color", UiTheme.MUTED)
	v.add_child(head)
	var current := QuestData.step_index(q)
	for i in q["steps"].size():
		var text: String = q["steps"][i]["text"]
		var l: Label
		if i < current:
			l = UiTheme.wrapped_label("✓  " + text, "MutedLabel", 16)
		elif i == current:
			l = UiTheme.wrapped_label("➤  " + text, "AccentLabel", 17)
		else:
			continue  # future steps stay hidden
		v.add_child(l)
	return p


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_J):
		get_viewport().set_input_as_handled()
		_close()
