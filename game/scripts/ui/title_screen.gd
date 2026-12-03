extends Control
## Title screen: cover painting with the menu under the logo.

const VERSION := "Protótipo v0.1"

var _play_button: Button


func _ready() -> void:
	UiTheme.add_background(self, "res://assets/backgrounds/title.png")

	# The menu sits under the painted logo; its panel also covers the painted "press start".
	var panel := PanelContainer.new()
	panel.position = Vector2(830, 432)
	panel.custom_minimum_size = Vector2(270, 0)
	add_child(panel)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	panel.add_child(menu)

	_play_button = UiTheme.button("Jogar", "PrimaryButton")
	_play_button.pressed.connect(func(): Router.go("slots"))
	menu.add_child(_play_button)

	var options := UiTheme.button("Opções")
	options.pressed.connect(_open_options)
	menu.add_child(options)

	var credits := UiTheme.button("Créditos")
	credits.pressed.connect(_open_credits)
	menu.add_child(credits)

	if not OS.has_feature("web"):
		var quit := UiTheme.button("Sair")
		quit.pressed.connect(func(): get_tree().quit())
		menu.add_child(quit)

	var footer := UiTheme.label("%s · Projeto de Informática na Educação" % VERSION, "MutedLabel", 15)
	footer.position = Vector2(24, 686)
	add_child(footer)

	_play_button.grab_focus()


func _open_options() -> void:
	var m := UiTheme.modal(self)
	var box: VBoxContainer = m.box
	box.custom_minimum_size = Vector2(440, 0)
	box.add_child(UiTheme.label("Opções", "HeadingLabel"))

	if not OS.has_feature("web"):
		var fullscreen := CheckButton.new()
		fullscreen.text = "Tela cheia"
		fullscreen.button_pressed = Settings.fullscreen
		fullscreen.toggled.connect(func(on: bool):
			Settings.fullscreen = on
			Settings.apply())
		box.add_child(fullscreen)

	box.add_child(UiTheme.label("Volume geral", "MutedLabel"))
	var volume := HSlider.new()
	volume.min_value = 0.0
	volume.max_value = 1.0
	volume.step = 0.05
	volume.value = Settings.volume
	volume.custom_minimum_size = Vector2(0, 32)
	volume.value_changed.connect(func(v: float):
		Settings.volume = v
		Settings.apply())
	box.add_child(volume)

	var close := UiTheme.button("Fechar", "PrimaryButton")
	close.pressed.connect(func():
		Settings.save()
		m.layer.queue_free()
		_play_button.grab_focus())
	box.add_child(close)
	close.grab_focus()


func _open_credits() -> void:
	var m := UiTheme.modal(self)
	var box: VBoxContainer = m.box
	box.custom_minimum_size = Vector2(560, 0)
	box.add_child(UiTheme.label("Créditos", "HeadingLabel"))
	var text := UiTheme.wrapped_label(
		"Tokenborn é um RPG educativo sobre como as Inteligências Artificiais funcionam e falham.\n\n"
		+ "Criação e desenvolvimento: Vitor Eduardo de Lima Kenor\n"
		+ "Disciplina: Informática na Educação · Ciência da Computação\n\n"
		+ "Engine: Godot 4 · Fontes: Cinzel e Atkinson Hyperlegible (SIL Open Font License)\n"
		+ "Arte conceitual gerada com IA a partir de prompts do projeto.\n\n"
		+ "Música da tela inicial: \"RPG Title 1\", de Hitctrl (CC-BY 3.0, OpenGameArt.org)\n"
		+ "Tema de exploração: \"Exploration Theme\", de CleytonKauffman (CC0, OpenGameArt.org)\n"
		+ "Música de batalha: \"Battle March\", de PlayOnLoop.com (CC-BY 3.0)\n"
		+ "Música de chefe: \"Battle in the winter\", de jobromedia (CC-BY 3.0, OpenGameArt.org)")
	box.add_child(text)
	var close := UiTheme.button("Fechar", "PrimaryButton")
	close.pressed.connect(func():
		m.layer.queue_free()
		_play_button.grab_focus())
	box.add_child(close)
	close.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	# Esc closes any open dialog.
	if event.is_action_pressed("ui_cancel"):
		for child in get_children():
			if child.has_meta("modal"):
				child.queue_free()
				_play_button.grab_focus()
				get_viewport().set_input_as_handled()
				return
