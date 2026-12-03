extends Control
## Character creation: name, appearance and the starting attribute points.

const COLOR_CATEGORIES := ["cloak", "light"]
const TEXT_CATEGORIES := ["mask", "weapon"]

var _appearance: Dictionary = {}
var _attributes: Dictionary = {}
var _rules: Dictionary = {}

var _avatar: LumenAvatar
var _name_edit: LineEdit
var _name_preview: Label
var _choice_labels: Dictionary = {}    # category -> Label showing the chosen option
var _choice_buttons: Dictionary = {}   # category -> {option_id: Button}
var _points_label: Label
var _attr_rows: Dictionary = {}        # attr id -> {"value", "pips", "minus", "plus"}
var _stats_label: Label
var _lesson_title: Label
var _lesson_text: Label
var _start_button: Button
var _start_hint: Label


func _ready() -> void:
	_rules = CharacterData.attribute_rules()
	_appearance = CharacterData.default_appearance()
	_attributes = CharacterData.base_attributes()

	UiTheme.add_background(self, "res://assets/backgrounds/menu_blur.jpg", 0.7)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 36
	root.offset_right = -36
	root.offset_top = 12
	root.offset_bottom = -12
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	root.add_child(UiTheme.label("Crie sua IA", "TitleLabel", 32))
	root.add_child(UiTheme.label("Você é uma IA que acabou de nascer de um único token. Escolha sua aparência e como vai aprender.", "MutedLabel"))

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 14)
	root.add_child(columns)
	columns.add_child(_build_appearance_panel())
	columns.add_child(_build_preview())
	columns.add_child(_build_attributes_panel())

	root.add_child(_build_footer())

	_refresh_appearance()
	_refresh_attributes()
	_show_lesson(_rules.get("list", [])[0])
	_name_edit.call_deferred("grab_focus")


# ---------- Appearance ----------

func _build_appearance_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)
	box.add_child(UiTheme.label("Aparência", "HeadingLabel"))

	box.add_child(UiTheme.label("Nome", "MutedLabel"))
	_name_edit = LineEdit.new()
	_name_edit.text = CharacterData.config().get("default_name", "Lumen")
	_name_edit.max_length = int(CharacterData.config().get("max_name_length", 16))
	_name_edit.placeholder_text = "Nome da sua IA"
	_name_edit.text_changed.connect(func(_t: String): _refresh_start())
	box.add_child(_name_edit)

	var appearance_cfg: Dictionary = CharacterData.config().get("appearance", {})
	for category in COLOR_CATEGORIES + TEXT_CATEGORIES:
		var cfg: Dictionary = appearance_cfg.get(category, {})
		var caption := UiTheme.label("", "MutedLabel")
		_choice_labels[category] = caption
		box.add_child(caption)
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 8)
		box.add_child(row)
		var group := ButtonGroup.new()
		_choice_buttons[category] = {}
		for opt in cfg.get("options", []):
			var b: Button = _swatch(Color(opt["color"])) if category in COLOR_CATEGORIES else _chip(opt["name"])
			b.button_group = group
			b.tooltip_text = opt["name"]
			b.pressed.connect(_choose.bind(category, opt["id"]))
			row.add_child(b)
			_choice_buttons[category][opt["id"]] = b
		if cfg.has("hint"):
			box.add_child(UiTheme.wrapped_label(cfg["hint"], "MutedLabel", 14))
	return panel


func _swatch(color: Color) -> Button:
	# A colored gem set in a steel ring; the ring glows cyan when chosen.
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(46, 46)
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = color if state != "focus" else Color(0, 0, 0, 0)
		sb.set_corner_radius_all(23)
		sb.set_border_width_all(4)
		sb.border_color = Color("4d5d6a")
		match state:
			"hover":
				sb.border_color = Color("8fa3b3")
			"pressed", "hover_pressed", "focus":
				sb.border_color = UiTheme.CYAN
				sb.shadow_color = Color(UiTheme.CYAN, 0.45)
				sb.shadow_size = 6
		b.add_theme_stylebox_override(state, sb)
	return b


func _chip(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.theme_type_variation = "ChipButton"
	b.custom_minimum_size = Vector2(0, 40)
	return b


func _choose(category: String, id: String) -> void:
	_appearance[category] = id
	_refresh_appearance()


func _refresh_appearance() -> void:
	var appearance_cfg: Dictionary = CharacterData.config().get("appearance", {})
	for category in _choice_labels:
		var opt := CharacterData.option(category, _appearance.get(category, ""))
		_choice_labels[category].text = "%s: %s" % [appearance_cfg[category].get("label", category), opt.get("name", "")]
		var b: Button = _choice_buttons[category].get(opt.get("id", ""))
		if b:
			b.set_pressed_no_signal(true)
	_avatar.appearance = _appearance.duplicate()


# ---------- Preview ----------

func _build_preview() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	_avatar = LumenAvatar.new()
	_avatar.custom_minimum_size = Vector2(0, 360)
	_avatar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_avatar)
	_name_preview = UiTheme.label("", "TitleLabel", 30)
	_name_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name_preview)
	var random := UiTheme.button("Aleatória", "", 200)
	random.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	random.pressed.connect(func():
		_appearance = CharacterData.random_appearance()
		_refresh_appearance())
	box.add_child(random)
	return box


# ---------- Attributes ----------

func _build_attributes_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	panel.add_child(box)

	var head := HBoxContainer.new()
	box.add_child(head)
	var heading := UiTheme.label("Atributos", "HeadingLabel")
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(heading)
	_points_label = UiTheme.label("", "AccentLabel")
	head.add_child(_points_label)

	for attr in _rules.get("list", []):
		box.add_child(_attribute_row(attr))

	var reset := UiTheme.button("Redistribuir pontos", "ChipButton", 0)
	reset.custom_minimum_size = Vector2(0, 36)
	reset.size_flags_horizontal = Control.SIZE_SHRINK_END
	reset.pressed.connect(func():
		_attributes = CharacterData.base_attributes()
		_refresh_attributes())
	box.add_child(reset)

	_stats_label = UiTheme.label("", "", 17)
	box.add_child(_stats_label)

	var lesson := PanelContainer.new()
	lesson.theme_type_variation = "GlowPanel"
	lesson.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lesson_box := VBoxContainer.new()
	lesson.add_child(lesson_box)
	_lesson_title = UiTheme.label("", "AccentLabel", 17)
	lesson_box.add_child(_lesson_title)
	_lesson_text = UiTheme.wrapped_label("", "", 16)
	lesson_box.add_child(_lesson_text)
	box.add_child(lesson)
	return panel


func _attribute_row(attr: Dictionary) -> Control:
	var id: String = attr["id"]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.mouse_entered.connect(_show_lesson.bind(attr))

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	text.add_child(UiTheme.label(attr["name"], "AccentLabel", 18))
	var effect := UiTheme.wrapped_label(attr["effect"], "MutedLabel", 14)
	text.add_child(effect)
	row.add_child(text)

	var minus := UiTheme.button("−", "SmallButton", 40)
	minus.custom_minimum_size = Vector2(40, 40)
	minus.pressed.connect(_change.bind(id, -1))
	minus.focus_entered.connect(_show_lesson.bind(attr))
	row.add_child(minus)

	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 3)
	pips.alignment = BoxContainer.ALIGNMENT_CENTER
	for i in int(_rules.get("max_value", 8)):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(9, 20)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
	row.add_child(pips)

	var value := UiTheme.label("", "AccentLabel", 20)
	value.custom_minimum_size = Vector2(22, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)

	var plus := UiTheme.button("+", "SmallButton", 40)
	plus.custom_minimum_size = Vector2(40, 40)
	plus.pressed.connect(_change.bind(id, 1))
	plus.focus_entered.connect(_show_lesson.bind(attr))
	row.add_child(plus)

	_attr_rows[id] = {"value": value, "pips": pips, "minus": minus, "plus": plus}
	return row


func _points_left() -> int:
	var base := int(_rules.get("base_value", 3))
	var spent := 0
	for id in _attributes:
		spent += int(_attributes[id]) - base
	return int(_rules.get("starting_points", 8)) - spent


func _change(id: String, delta: int) -> void:
	var value := int(_attributes[id]) + delta
	if value < int(_rules.get("base_value", 3)) or value > int(_rules.get("max_value", 8)):
		return
	if delta > 0 and _points_left() <= 0:
		return
	_attributes[id] = value
	_refresh_attributes()
	for attr in _rules.get("list", []):
		if attr["id"] == id:
			_show_lesson(attr)


func _refresh_attributes() -> void:
	var left := _points_left()
	var base := int(_rules.get("base_value", 3))
	var max_value := int(_rules.get("max_value", 8))
	_points_label.text = "Pontos: %d" % left
	for id in _attr_rows:
		var r: Dictionary = _attr_rows[id]
		var v := int(_attributes[id])
		r.value.text = str(v)
		r.minus.disabled = v <= base
		r.plus.disabled = v >= max_value or left <= 0
		var pips: HBoxContainer = r.pips
		for i in pips.get_child_count():
			var pip: ColorRect = pips.get_child(i)
			if i < base:
				pip.color = UiTheme.CYAN_DIM
			elif i < v:
				pip.color = UiTheme.CYAN
			else:
				pip.color = Color(UiTheme.PANEL_EDGE, 0.8)
	var s := CharacterData.derived_stats(_attributes)
	_stats_label.text = "Vida %d   ·   Contexto %d   ·   Acerto %d%%   ·   Contra o novo +%d%%" % [
		s.max_hp, s.max_context, s.hit_chance, s.novelty_bonus]
	_refresh_start()


func _show_lesson(attr: Dictionary) -> void:
	_lesson_title.text = "Na vida real: %s" % attr.get("name", "")
	_lesson_text.text = attr.get("real_life", "")


# ---------- Footer ----------

func _build_footer() -> HBoxContainer:
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 16)
	var back := UiTheme.button("Voltar", "", 160)
	back.pressed.connect(func(): Router.go("slots"))
	footer.add_child(back)
	_start_hint = UiTheme.label("", "MutedLabel")
	_start_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer.add_child(_start_hint)
	_start_button = UiTheme.button("Começar jornada", "PrimaryButton", 260)
	_start_button.pressed.connect(_start)
	footer.add_child(_start_button)
	return footer


func _refresh_start() -> void:
	if _name_preview == null or _start_button == null:
		return
	var player_name := _name_edit.text.strip_edges()
	_name_preview.text = player_name if player_name != "" else "…"
	var left := _points_left()
	if player_name == "":
		_start_hint.text = "Dê um nome à sua IA."
	elif left > 0:
		_start_hint.text = "Distribua os %d pontos que faltam." % left
	else:
		_start_hint.text = "Salvo no slot %d." % _target_slot()
	_start_button.disabled = player_name == "" or left > 0


func _target_slot() -> int:
	return SaveManager.pending_slot if SaveManager.pending_slot > 0 else 1


func _start() -> void:
	var player := CharacterData.new_player(_name_edit.text.strip_edges(), _appearance, _attributes)
	if SaveManager.new_game(_target_slot(), player):
		SaveManager.pending_slot = 0
		Router.go("babbagem")
	else:
		_start_hint.text = "Não foi possível salvar. Tente de novo."


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Router.go("slots")
