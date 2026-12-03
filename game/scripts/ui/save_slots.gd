extends Control
## Save slots screen: start a new game in an empty slot, or continue / delete a saved one.

var _cards: HBoxContainer
var _first_focus: Button


func _ready() -> void:
	UiTheme.add_background(self, "res://assets/backgrounds/menu_blur.jpg", 0.55)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 60
	root.offset_right = -60
	root.offset_top = 48
	root.offset_bottom = -36
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	var title := UiTheme.label("Escolha um slot", "TitleLabel")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)
	var subtitle := UiTheme.label("O jogo é salvo no slot escolhido. Você pode ter até 2 jornadas ao mesmo tempo.", "MutedLabel")
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(subtitle)

	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(center)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 36)
	center.add_child(_cards)

	var back := UiTheme.button("Voltar", "", 180)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(func(): Router.go("title"))
	root.add_child(back)

	_build_cards()


func _build_cards() -> void:
	for child in _cards.get_children():
		child.queue_free()
	_first_focus = null
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var save := SaveManager.read_slot(slot)
		_cards.add_child(_filled_card(slot, save) if not save.is_empty() else _empty_card(slot))
	if _first_focus:
		_first_focus.call_deferred("grab_focus")


func _card_shell(slot: int, glow: bool) -> VBoxContainer:
	var panel := PanelContainer.new()
	if glow:
		panel.theme_type_variation = "GlowPanel"
	panel.custom_minimum_size = Vector2(460, 410)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UiTheme.label("Slot %d" % slot, "HeadingLabel"))
	box.set_meta("panel", panel)
	return box


func _empty_card(slot: int) -> PanelContainer:
	var box := _card_shell(slot, false)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	var empty := UiTheme.label("Vazio", "TitleLabel", 34)
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.modulate = Color(1, 1, 1, 0.35)
	box.add_child(empty)
	var hint := UiTheme.label("Nenhuma jornada salva aqui ainda.", "MutedLabel")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hint)
	var spacer2 := Control.new()
	spacer2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer2)
	var start := UiTheme.button("Novo jogo", "PrimaryButton")
	start.pressed.connect(func():
		SaveManager.pending_slot = slot
		Router.go("creation"))
	box.add_child(start)
	if _first_focus == null:
		_first_focus = start
	return box.get_meta("panel")


func _filled_card(slot: int, save: Dictionary) -> PanelContainer:
	var box := _card_shell(slot, true)
	var player: Dictionary = save.get("player", {})

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(row)

	var avatar := LumenAvatar.new()
	avatar.custom_minimum_size = Vector2(150, 225)
	avatar.appearance = player.get("appearance", {})
	row.add_child(avatar)

	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	info.add_child(UiTheme.label(str(player.get("name", "Lumen")), "TitleLabel", 32))
	info.add_child(UiTheme.label("Nível %d" % int(player.get("level", 1)), "AccentLabel"))
	info.add_child(UiTheme.label("Local: %s" % save.get("location", {}).get("label", "?")))
	info.add_child(UiTheme.label("Tempo de jogo: %s" % SaveManager.format_play_time(float(save.get("play_time", 0.0)))))
	var saved_at := UiTheme.label("Salvo em %s" % SaveManager.format_date(float(save.get("updated_at", 0))), "MutedLabel")
	info.add_child(saved_at)

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	box.add_child(buttons)
	var cont := UiTheme.button("Continuar", "PrimaryButton")
	cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cont.pressed.connect(func():
		if SaveManager.load_game(slot):
			Router.go(str(save.get("location", {}).get("area", "babbagem"))))
	buttons.add_child(cont)
	var delete := UiTheme.button("Apagar", "DangerButton", 140)
	delete.pressed.connect(_confirm_delete.bind(slot, str(player.get("name", "Lumen"))))
	buttons.add_child(delete)
	if _first_focus == null:
		_first_focus = cont
	return box.get_meta("panel")


func _confirm_delete(slot: int, player_name: String) -> void:
	var m := UiTheme.modal(self)
	var box: VBoxContainer = m.box
	box.custom_minimum_size = Vector2(500, 0)
	box.add_child(UiTheme.label("Apagar a jornada de %s?" % player_name, "HeadingLabel"))
	box.add_child(UiTheme.wrapped_label("Todo o progresso do slot %d será perdido. Isso não pode ser desfeito." % slot, "MutedLabel"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var cancel := UiTheme.button("Cancelar", "", 0)
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(func():
		m.layer.queue_free()
		_build_cards())
	row.add_child(cancel)
	var confirm := UiTheme.button("Apagar", "DangerButton", 0)
	confirm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm.pressed.connect(func():
		SaveManager.delete_slot(slot)
		m.layer.queue_free()
		_build_cards())
	row.add_child(confirm)
	cancel.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	for child in get_children():
		if child.has_meta("modal"):
			child.queue_free()
			_build_cards()
			return
	Router.go("title")
