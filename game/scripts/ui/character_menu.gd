class_name CharacterMenu
extends CanvasLayer
## The character window, with tabs on top like the reference game:
##   Inventário  equipment around Lumen + item grid + item details
##   Personagem  level, experience, attributes (spend points), derived stats, resistances
##   Rede Neural the skill tree (SkillTree): neurons and synapses, spend Pesos
##   Códex / Missões open those screens (signal `switch_to`).
## I, P, N switch tabs; Esc closes.

signal closed
signal switch_to(screen: String)

const TABS := [
	["inventory", "bag", "Inventário", KEY_I],
	["character", "person", "Personagem", KEY_P],
	["network", "network", "Rede Neural", KEY_N],
	["codex", "book", "Códex", KEY_C],
	["quests", "scroll", "Missões", KEY_J],
]
const CELL := 96
const GRID_COLUMNS := 7
const GRID_SLOTS := 21

var tab := "inventory"
var _player: Dictionary
var _root: Control
var _bar: HBoxContainer
var _page: Control
var _details: VBoxContainer
var _selected_item := ""
var _selected_slot := ""
var _selected_neuron := ""
var _t := 0.0
var _net: Control


func _ready() -> void:
	layer = 18
	_player = SaveManager.data.get("player", {})
	ItemData.ensure_kit(_player)
	SkillTree.ensure(_player)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UiTheme.theme
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	UiTheme.add_background(_root, "res://assets/backgrounds/menu_blur.jpg", 0.8)
	_bar = HBoxContainer.new()
	_bar.add_theme_constant_override("separation", 10)
	_root.add_child(_bar)
	var close := IconButton.new("close", "Esc", "Fechar (Esc)")
	close.position = Vector2(1280 - 58 - 24, 16)
	close.pressed.connect(_close)
	_root.add_child(close)
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_page)
	show_tab(tab)


func show_tab(new_tab: String) -> void:
	if new_tab in ["codex", "quests"]:
		SaveManager.save_game()
		switch_to.emit(new_tab)
		queue_free()
		return
	tab = new_tab
	_build_tab_bar()
	for child in _page.get_children():
		child.queue_free()
	_net = null
	match tab:
		"inventory":
			_build_equipment_panel()
			_build_inventory()
		"character":
			_build_equipment_panel()
			_build_character()
		"network":
			_build_network()


# ---------- Tab bar ----------

func _build_tab_bar() -> void:
	for child in _bar.get_children():
		child.queue_free()
	for t in TABS:
		if t[0] == tab:
			var active := UiTheme.button(t[2].to_upper(), "PrimaryButton", 230)
			active.custom_minimum_size = Vector2(230, 58)
			active.focus_mode = Control.FOCUS_NONE
			_bar.add_child(active)
		else:
			var b := IconButton.new(t[1], OS.get_keycode_string(t[3]), "%s (%s)" % [t[2], OS.get_keycode_string(t[3])])
			b.pressed.connect(show_tab.bind(t[0]))
			_bar.add_child(b)
	await get_tree().process_frame
	if is_instance_valid(_bar):
		_bar.position = Vector2(640 - _bar.size.x / 2.0, 16)


# ---------- Left: Lumen with the equipment ----------

func _build_equipment_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(24, 92)
	panel.size = Vector2(440, 612)
	_page.add_child(panel)
	var area := Control.new()
	area.custom_minimum_size = Vector2(388, 560)
	panel.add_child(area)
	var avatar := LumenAvatar.new()
	avatar.bob_amount = 0.0
	avatar.position = Vector2(104, 40)
	avatar.size = Vector2(180, 390)
	avatar.appearance = _player.get("appearance", {})
	area.add_child(avatar)
	var places := {"core": Vector2(0, 30), "filter": Vector2(0, 250), "layer": Vector2(292, 30), "module": Vector2(292, 250)}
	for slot in places:
		var holder := VBoxContainer.new()
		holder.position = places[slot]
		holder.add_theme_constant_override("separation", 2)
		area.add_child(holder)
		var b := _cell_button()
		_set_cell(b, ItemData.equipped(_player, slot))
		b.pressed.connect(_select_slot.bind(slot))
		holder.add_child(b)
		var cap := UiTheme.label(ItemData.slot_name(slot), "MutedLabel", 14)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		holder.add_child(cap)
	var stats := ItemData.stats_for(_player)
	var bars := VBoxContainer.new()
	bars.position = Vector2(64, 468)
	bars.custom_minimum_size = Vector2(260, 0)
	bars.add_theme_constant_override("separation", 6)
	area.add_child(bars)
	bars.add_child(_bar_row(int(_player.get("hp", stats.max_hp)), stats.max_hp, Color("b8322a"), "Vida"))
	bars.add_child(_bar_row(int(_player.get("context", stats.max_context)), stats.max_context, Color("2f7fd0"), "Contexto"))


func _bar_row(value: int, max_value: int, color: Color, label: String) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(260, 24)
	var bar := ProgressBar.new()
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.show_percentage = false
	bar.max_value = max_value
	bar.value = value
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("06090d")
	bg.border_color = Color("4a5b68")
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.border_color = color.lightened(0.4)
	fill.border_width_top = 2
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	holder.add_child(bar)
	var text := UiTheme.label("%s %d / %d" % [label, value, max_value], "", 14)
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	text.add_theme_constant_override("outline_size", 4)
	holder.add_child(text)
	return holder


func _cell_button() -> Button:
	var b := Button.new()
	b.theme_type_variation = "ChipButton"
	b.custom_minimum_size = Vector2(CELL, CELL)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", CELL - 16)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _set_cell(b: Button, id: String, qty := 0) -> void:
	var it := ItemData.item(id)
	b.icon = load(it["icon"]) if not it.is_empty() and ResourceLoader.exists(it.get("icon", "")) else null
	b.tooltip_text = it.get("name", "")
	if it.is_empty():
		return
	# Rarity tint behind the item, like the reference.
	var tint := ColorRect.new()
	tint.color = Color(ItemData.rarity_color(it), 0.14)
	tint.position = Vector2(6, 6)
	tint.size = Vector2(CELL - 12, CELL - 12)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.show_behind_parent = true
	b.add_child(tint)
	var strip := ColorRect.new()
	strip.color = ItemData.rarity_color(it)
	strip.position = Vector2(8, CELL - 8)
	strip.size = Vector2(CELL - 16, 3)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(strip)
	if qty > 1:
		var q := UiTheme.label("×%d" % qty, "", 15)
		q.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		q.add_theme_constant_override("outline_size", 5)
		q.position = Vector2(CELL - 34, CELL - 30)
		b.add_child(q)


# ---------- Inventário ----------

func _build_inventory() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(480, 92)
	panel.size = Vector2(776, 612)
	_page.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := UiTheme.label("Itens", "HeadingLabel", 22)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(UiTheme.label("⬡ %d tokens" % int(_player.get("tokens", 0)), "AccentLabel", 17))
	var grid := GridContainer.new()
	grid.columns = GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	var ids: Array = _player.get("inventory", {}).keys()
	for i in GRID_SLOTS:
		var b := _cell_button()
		if i < ids.size():
			_set_cell(b, ids[i], ItemData.count(_player, ids[i]))
			b.pressed.connect(_select_item.bind(ids[i]))
		else:
			b.disabled = true
		grid.add_child(b)
	var details := PanelContainer.new()
	details.theme_type_variation = "GlowPanel"
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(details)
	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 6)
	details.add_child(_details)
	if _selected_slot != "":
		_select_slot(_selected_slot)
	elif _selected_item != "" and ItemData.count(_player, _selected_item) > 0:
		_select_item(_selected_item)
	else:
		_show_details("")


func _select_item(id: String) -> void:
	_selected_item = id
	_selected_slot = ""
	if tab != "inventory":
		show_tab("inventory")
		return
	_show_details(id)


func _select_slot(slot: String) -> void:
	_selected_slot = slot
	_selected_item = ""
	if tab != "inventory":
		show_tab("inventory")
		return
	var id := ItemData.equipped(_player, slot)
	if id == "":
		_show_details("", "Espaço de %s vazio. Escolha um item para equipar." % ItemData.slot_name(slot))
	else:
		_show_details(id)


func _show_details(id: String, empty_text := "Escolha um item para ver os detalhes.") -> void:
	for child in _details.get_children():
		child.queue_free()
	var it := ItemData.item(id)
	if it.is_empty():
		_details.add_child(UiTheme.wrapped_label(empty_text, "MutedLabel"))
		return
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	_details.add_child(head)
	var icon := TextureRect.new()
	icon.texture = load(it["icon"])
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(64, 64)
	head.add_child(icon)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)
	var title := UiTheme.label(it["name"], "HeadingLabel", 22)
	title.add_theme_color_override("font_color", ItemData.rarity_color(it))
	info.add_child(title)
	var kind := ItemData.slot_name(it.get("slot", "")) if it["type"] == "equipment" else "Consumível"
	info.add_child(UiTheme.label("%s · %s · %s" % [kind, ItemData.rarity(it["rarity"])["name"], ItemData.bonus_text(it)], "AccentLabel", 15))
	var action: Button = null
	if _selected_slot != "":
		action = UiTheme.button("Desequipar", "", 170)
		action.pressed.connect(func():
			ItemData.unequip(_player, _selected_slot)
			_selected_slot = ""
			_selected_item = id
			show_tab("inventory"))
	elif it["type"] == "equipment":
		action = UiTheme.button("Equipar", "PrimaryButton", 170)
		action.pressed.connect(func():
			ItemData.equip(_player, id)
			_selected_slot = it["slot"]
			show_tab("inventory"))
	elif it["type"] == "consumable":
		action = UiTheme.button("Usar", "PrimaryButton", 170)
		action.pressed.connect(func():
			if ItemData.use(_player, id):
				show_tab("inventory")
			else:
				_details.add_child(UiTheme.label("Vida e Contexto já estão cheios.", "AccentLabel", 15)))
	if action:
		head.add_child(action)
	_details.add_child(UiTheme.wrapped_label(it.get("description", ""), "", 16))
	_details.add_child(UiTheme.wrapped_label("Na vida real: " + it.get("real_life", ""), "MutedLabel", 15))


# ---------- Personagem ----------

func _build_character() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(480, 92)
	panel.size = Vector2(776, 612)
	_page.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	# Level badge + name + experience.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	v.add_child(top)
	var badge := PanelContainer.new()
	badge.theme_type_variation = "GlowPanel"
	badge.custom_minimum_size = Vector2(110, 100)
	top.add_child(badge)
	var bv := VBoxContainer.new()
	bv.alignment = BoxContainer.ALIGNMENT_CENTER
	badge.add_child(bv)
	var lv_label := UiTheme.label("NÍVEL", "MutedLabel", 14)
	lv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(lv_label)
	var level := int(_player.get("level", 1))
	var lv := UiTheme.label(str(level), "TitleLabel", 40)
	lv.add_theme_color_override("font_color", Color("d8b25a"))
	lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(lv)
	var who := VBoxContainer.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(who)
	who.add_child(UiTheme.label(str(_player.get("name", "Lumen")), "TitleLabel", 34))
	var need := level * int(Battle.rules().get("xp_per_level", 100))
	who.add_child(_bar_row(int(_player.get("xp", 0)), need, Color("b08a3a"), "Dados (XP)"))

	# Attributes.
	var attrs_panel := PanelContainer.new()
	v.add_child(attrs_panel)
	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 6)
	attrs_panel.add_child(av)
	var points := int(_player.get("unspent_points", 0))
	var ah := HBoxContainer.new()
	av.add_child(ah)
	var at := UiTheme.label("Atributos", "HeadingLabel", 20)
	at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ah.add_child(at)
	if points > 0:
		ah.add_child(UiTheme.label("Pontos para distribuir: %d" % points, "AccentLabel", 16))
	var total := ItemData.total_attributes(_player)
	for a in CharacterData.attribute_rules().get("list", []):
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		line.tooltip_text = a.get("real_life", "")
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		var n := UiTheme.label(a["name"], "", 18)
		n.custom_minimum_size = Vector2(170, 0)
		line.add_child(n)
		var e := UiTheme.label(a["effect"], "MutedLabel", 14)
		e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(e)
		var bonus := ItemData.bonus_of(_player, a["id"])
		line.add_child(UiTheme.label("(+%d)" % bonus if bonus > 0 else "", "MutedLabel", 14))
		var val := UiTheme.label(str(total.get(a["id"], 0)), "AccentLabel", 20)
		val.custom_minimum_size = Vector2(30, 0)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(val)
		var plus := UiTheme.button("+", "SmallButton", 36)
		plus.custom_minimum_size = Vector2(36, 32)
		plus.disabled = points <= 0
		plus.pressed.connect(_spend_point.bind(a["id"]))
		line.add_child(plus)
		av.add_child(line)

	# Derived stats tiles.
	var s := ItemData.stats_for(_player)
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 10)
	v.add_child(tiles)
	for t in [["Vida", str(s.max_hp)], ["Contexto", str(s.max_context)], ["Acerto", "%d%%" % s.hit_chance],
			["Contra o novo", "+%d%%" % s.novelty_bonus]]:
		var tp := PanelContainer.new()
		tp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tiles.add_child(tp)
		var tv := VBoxContainer.new()
		tp.add_child(tv)
		var k := UiTheme.label(t[0], "MutedLabel", 14)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(k)
		var val := UiTheme.label(t[1], "TitleLabel", 26)
		val.add_theme_color_override("font_color", Color("d8b25a"))
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(val)

	# What the Rede Neural adds.
	var learned := SkillTree.learned(_player)
	var effects: Array[String] = []
	for id in learned:
		effects.append("%s: %s" % [SkillTree.neuron(id)["name"], SkillTree.neuron(id)["effect_text"]])
	v.add_child(UiTheme.label("Rede Neural (%d neurônios · %d Pesos livres)" % [learned.size(), int(_player.get("weights", 0))], "HeadingLabel", 18))
	v.add_child(UiTheme.wrapped_label("\n".join(effects) if not effects.is_empty() else "Nenhum neurônio ajustado ainda. Abra a aba Rede Neural (N).", "MutedLabel", 14))


func _spend_point(attribute: String) -> void:
	if int(_player.get("unspent_points", 0)) <= 0:
		return
	_player["unspent_points"] = int(_player["unspent_points"]) - 1
	_player["attributes"][attribute] = int(_player["attributes"].get(attribute, 0)) + 1
	_player["hp"] = int(_player.get("hp", 0)) + (10 if attribute == "robustness" else 0)
	_player["context"] = int(_player.get("context", 0)) + (5 if attribute == "context" else 0)
	ItemData.clamp_resources(_player)
	show_tab("character")


# ---------- Rede Neural ----------

const NET_POS := Vector2(24, 92)
const NET_SIZE := Vector2(840, 612)


func _neuron_pos(n: Dictionary) -> Vector2:
	var tracks: Array = SkillTree.data()["tracks"]
	var row := 0
	for i in tracks.size():
		if tracks[i]["id"] == n["track"]:
			row = i
	return Vector2(240 + int(n["layer"]) * 170, 150 + row * 150)


func _build_network() -> void:
	var panel := PanelContainer.new()
	panel.position = NET_POS
	panel.size = NET_SIZE
	_page.add_child(panel)
	_net = Control.new()
	_net.custom_minimum_size = NET_SIZE - Vector2(52, 44)
	_net.draw.connect(_draw_network)
	panel.add_child(_net)
	var data := SkillTree.data()
	for i in data["layers"].size():
		var l := UiTheme.label("Camada " + data["layers"][i], "MutedLabel", 14)
		l.size = Vector2(160, 20)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(240 + i * 170 - 80, 52)
		_net.add_child(l)
	for i in data["tracks"].size():
		var t: Dictionary = data["tracks"][i]
		var l := UiTheme.label(t["name"], "HeadingLabel", 17)
		l.add_theme_color_override("font_color", Color(t["color"]))
		l.size = Vector2(150, 24)
		l.position = Vector2(0, 150 + i * 150 - 12)
		_net.add_child(l)
	var head := UiTheme.label("Rede Neural", "TitleLabel", 30)
	head.position = Vector2(0, 0)
	_net.add_child(head)
	var w := UiTheme.label("Pesos disponíveis: %d" % int(_player.get("weights", 0)), "AccentLabel", 18)
	w.position = Vector2(560, 8)
	_net.add_child(w)
	for n in SkillTree.neurons():
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.size = Vector2(76, 76)
		b.position = _neuron_pos(n) - Vector2(38, 38)
		b.tooltip_text = n["name"]
		b.pressed.connect(_select_neuron.bind(n["id"]))
		_net.add_child(b)
	var hint := UiTheme.wrapped_label("Cada neurônio custa 1 Peso. Uma IA aprende ajustando os pesos das ligações entre neurônios: aqui, cada peso que você ajusta conecta um neurônio novo.", "MutedLabel", 14)
	hint.position = Vector2(0, 520)
	hint.size = Vector2(780, 40)
	_net.add_child(hint)

	var side := PanelContainer.new()
	side.theme_type_variation = "GlowPanel"
	side.position = Vector2(880, 92)
	side.size = Vector2(376, 612)
	_page.add_child(side)
	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 10)
	side.add_child(_details)
	if _selected_neuron == "":
		for n in SkillTree.neurons():
			if SkillTree.missing(_player, n["id"]).is_empty() and not SkillTree.is_learned(_player, n["id"]):
				_selected_neuron = n["id"]
				break
	if _selected_neuron == "":
		_selected_neuron = SkillTree.neurons()[0]["id"]
	_select_neuron(_selected_neuron)


func _select_neuron(id: String) -> void:
	_selected_neuron = id
	if _net:
		_net.queue_redraw()
	for child in _details.get_children():
		child.queue_free()
	var n := SkillTree.neuron(id)
	var t := SkillTree.track(n["track"])
	var tl := UiTheme.label("%s · Camada %s" % [t["name"], SkillTree.data()["layers"][int(n["layer"])]], "", 14)
	tl.add_theme_color_override("font_color", Color(t["color"]))
	_details.add_child(tl)
	_details.add_child(UiTheme.wrapped_label(n["name"], "TitleLabel", 28))
	_details.add_child(UiTheme.wrapped_label(n["effect_text"], "AccentLabel", 17))
	var box := PanelContainer.new()
	var bv := VBoxContainer.new()
	box.add_child(bv)
	bv.add_child(UiTheme.label("Na vida real", "AccentLabel", 15))
	bv.add_child(UiTheme.wrapped_label(n["real_life"], "", 15))
	_details.add_child(box)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_details.add_child(spacer)
	if SkillTree.is_learned(_player, id):
		_details.add_child(UiTheme.label("✓ Neurônio conectado", "AccentLabel", 18))
	else:
		var missing := SkillTree.missing(_player, id)
		if not missing.is_empty():
			var names: Array = missing.map(func(m): return SkillTree.neuron(m)["name"])
			_details.add_child(UiTheme.wrapped_label("Requer: " + ", ".join(names), "MutedLabel", 15))
		var b := UiTheme.button("Ajustar peso (1)", "PrimaryButton")
		b.disabled = not SkillTree.can_learn(_player, id)
		if missing.is_empty() and int(_player.get("weights", 0)) <= 0:
			_details.add_child(UiTheme.wrapped_label("Sem Pesos livres. Suba de nível ou complete missões.", "MutedLabel", 15))
		b.pressed.connect(func():
			if SkillTree.learn(_player, id):
				SaveManager.save_game()
				show_tab("network"))
		_details.add_child(b)


func _process(delta: float) -> void:
	_t += delta
	if _net:
		_net.queue_redraw()


func _draw_network() -> void:
	var off := Vector2.ZERO
	# Synapses first.
	for n in SkillTree.neurons():
		for r in n.get("requires", []):
			var a := _neuron_pos(SkillTree.neuron(r)) + off
			var b := _neuron_pos(n) + off
			var both := SkillTree.is_learned(_player, r) and SkillTree.is_learned(_player, n["id"])
			var half := SkillTree.is_learned(_player, r)
			var color := Color(UiTheme.CYAN, 0.9) if both else (Color(UiTheme.CYAN, 0.35) if half else Color("33414d"))
			_net.draw_line(a, b, color, 4.0 if both else 2.0, true)
			if both:
				# A pulse of "signal" travelling along the synapse.
				var k := fmod(_t * 0.6 + a.x * 0.003, 1.0)
				_net.draw_circle(a.lerp(b, k), 3.5, Color.WHITE)
	for n in SkillTree.neurons():
		var p := _neuron_pos(n) + off
		var color := Color(SkillTree.track(n["track"])["color"])
		var learned := SkillTree.is_learned(_player, n["id"])
		var available := not learned and SkillTree.missing(_player, n["id"]).is_empty()
		if learned:
			_net.draw_circle(p, 40, Color(color, 0.18))
			_net.draw_circle(p, 32, Color(color, 0.85))
			_net.draw_circle(p, 26, Color("0c151c"))
		else:
			_net.draw_circle(p, 32, Color("0c151c"))
		var ring := color if learned else (color if available else Color("3d4b57"))
		var width := 3.0
		if available:
			width = 2.0 + 1.5 * (0.5 + 0.5 * sin(_t * 4.0))
		_net.draw_arc(p, 32, 0, TAU, 40, ring, width, true)
		if n["id"] == _selected_neuron:
			_net.draw_arc(p, 38, 0, TAU, 40, Color.WHITE, 1.5, true)
		var text_color := Color.WHITE if learned else (color if available else Color("6b7884"))
		var size := 18 if String(n["abbr"]).length() <= 2 else 15
		var w := UiTheme.title_font.get_string_size(n["abbr"], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		_net.draw_string(UiTheme.title_font, p + Vector2(-w / 2.0, size * 0.35), n["abbr"], HORIZONTAL_ALIGNMENT_LEFT, -1, size, text_color)
		var name_w := UiTheme.body_font.get_string_size(n["name"], HORIZONTAL_ALIGNMENT_LEFT, 150, 13).x
		_net.draw_string(UiTheme.body_font, p + Vector2(-minf(name_w, 150) / 2.0, 54), n["name"], HORIZONTAL_ALIGNMENT_CENTER, 150, 13, Color("c9d4dc") if learned or available else Color("6b7884"))


func _close() -> void:
	SaveManager.save_game()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	for t in TABS:
		if event.physical_keycode == t[3]:
			get_viewport().set_input_as_handled()
			if t[0] == tab:
				_close()
			else:
				show_tab(t[0])
			return
