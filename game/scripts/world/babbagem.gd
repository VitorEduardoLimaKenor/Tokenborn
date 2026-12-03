extends Control
## Placeholder for Babbagem until the exploration delivery: shows the saved character
## and lets the player save and return to the title screen.

const AUTOSAVE_SECONDS := 60.0


func _ready() -> void:
	UiTheme.add_background(self, "res://assets/backgrounds/babbagem_blur.jpg", 0.45)
	var player: Dictionary = SaveManager.data.get("player", {})

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = "GlowPanel"
	center.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	panel.add_child(row)

	var avatar := LumenAvatar.new()
	avatar.custom_minimum_size = Vector2(200, 300)
	avatar.appearance = player.get("appearance", {})
	row.add_child(avatar)

	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(440, 0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	row.add_child(box)
	box.add_child(UiTheme.label("Babbagem", "TitleLabel"))
	box.add_child(UiTheme.wrapped_label(
		"%s acaba de chegar à Cidade das Engrenagens. A exploração da cidade chega na próxima entrega." % player.get("name", "Lumen")))
	box.add_child(UiTheme.label("Jogo salvo no slot %d." % SaveManager.current_slot, "MutedLabel"))
	var back := UiTheme.button("Salvar e voltar ao menu", "PrimaryButton")
	back.pressed.connect(func():
		SaveManager.save_game()
		Router.go("title"))
	box.add_child(back)
	back.grab_focus()

	SaveManager.save_game()
	var timer := Timer.new()
	timer.wait_time = AUTOSAVE_SECONDS
	timer.autostart = true
	timer.timeout.connect(SaveManager.save_game)
	add_child(timer)


func _notification(what: int) -> void:
	# Keep play time when the window is closed.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		SaveManager.save_game()
