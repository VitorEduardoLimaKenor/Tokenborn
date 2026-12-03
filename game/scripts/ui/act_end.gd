extends Control
## End of Act 1: the story beat, what the player learned and their numbers
## (Códex pages, correct answers, level, play time). Useful for presenting the prototype.

func _ready() -> void:
	UiTheme.add_background(self, "res://assets/backgrounds/title.png", 0.62)
	SaveManager.set_flag("act1_complete")
	SaveManager.save_game()
	var player: Dictionary = SaveManager.data.get("player", {})
	var player_name := str(player.get("name", "Lumen"))

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 60
	root.offset_right = -60
	root.offset_top = 60
	root.offset_bottom = -30
	root.add_theme_constant_override("separation", 14)
	add_child(root)
	var head := UiTheme.label("Fim do Ato 1", "TitleLabel", 52)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(head)
	var sub := UiTheme.label("Vale dos Dados Brutos", "MutedLabel", 20)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(sub)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	root.add_child(cols)

	# Story + what was learned.
	var left := PanelContainer.new()
	left.theme_type_variation = "GlowPanel"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left.add_child(lv)
	lv.add_child(UiTheme.wrapped_label(
		"%s derrotou a Spamhydra e limpou a Grota GIGO. O Rio Booleano voltou a correr limpo até Babbagem.\n\n" % player_name
		+ "Mas o Malgoritmo continua envenenando a Rede. Na Floresta dos Rótulos, um general que decora tudo e não aprende nada já espera por você.", "", 18))
	lv.add_child(UiTheme.label("O que você aprendeu", "HeadingLabel", 22))
	var learned: Array[String] = []
	for e in CodexData.entries_in("concepts"):
		if CodexData.is_unlocked(e["id"]):
			learned.append(e["title"])
	lv.add_child(UiTheme.wrapped_label(", ".join(learned) if not learned.is_empty() else "Abra o Códex (C) para revisar os conceitos.", "AccentLabel", 17))

	# Numbers.
	var right := PanelContainer.new()
	right.custom_minimum_size = Vector2(400, 0)
	cols.add_child(right)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right.add_child(rv)
	rv.add_child(UiTheme.label("Sua jornada", "HeadingLabel", 22))
	var score := QuestData.quiz_score()
	var side_done := 0
	var side_total := 0
	for q in QuestData.quests():
		if q["type"] == "side":
			side_total += 1
			if QuestData.is_complete(q):
				side_done += 1
	for line in [
		["Nível", str(int(player.get("level", 1)))],
		["Tempo de jogo", SaveManager.format_play_time(float(SaveManager.data.get("play_time", 0.0)))],
		["Páginas do Códex", "%d de %d" % [CodexData.unlocked_count(), CodexData.entries().size()]],
		["Perguntas acertadas", "%d de %d" % [score.x, score.y]],
		["Missões secundárias", "%d de %d" % [side_done, side_total]],
		["Tokens", str(int(player.get("tokens", 0)))],
	]:
		var row := HBoxContainer.new()
		var k := UiTheme.label(line[0], "", 18)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(k)
		row.add_child(UiTheme.label(line[1], "AccentLabel", 18))
		rv.add_child(row)
	rv.add_child(UiTheme.wrapped_label("Ato 2: Floresta dos Rótulos, em breve.", "MutedLabel", 16))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(spacer)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	root.add_child(buttons)
	var cont := UiTheme.button("Continuar explorando Babbagem", "PrimaryButton", 360)
	cont.pressed.connect(func(): Router.go("babbagem"))
	buttons.add_child(cont)
	var title := UiTheme.button("Voltar ao título", "", 240)
	title.pressed.connect(func(): Router.go("title"))
	buttons.add_child(title)
	cont.grab_focus()
