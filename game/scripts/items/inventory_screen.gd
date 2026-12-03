class_name InventoryScreen
extends CanvasLayer
## Inventory and equipment: Lumen with the 4 equipment slots and the attributes (with
## bonuses) on the left, the item grid and the selected item's details on the right.
## I or Esc closes it.

signal closed

const GRID_COLUMNS := 6
const GRID_SLOTS := 18
const CELL := 80

var _player: Dictionary
var _avatar: LumenAvatar
var _slot_buttons: Dictionary = {}   # slot id -> Button
var _grid: GridContainer
var _stats_box: VBoxContainer
var _details: VBoxContainer
var _tokens: Label
var _selected_item := ""
var _selected_slot := ""     # set when the selection is an equipped item


func _ready() -> void:
	layer = 18
	_player = SaveManager.data.get("player", {})
	ItemData.ensure_kit(_player)

	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.theme
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	UiTheme.add_background(root, "res://assets/backgrounds/menu_blur.jpg", 0.72)

	var title := UiTheme.label("Inventário", "TitleLabel", 38)
	title.position = Vector2(40, 18)
	root.add_child(title)
	_tokens = UiTheme.label("", "AccentLabel", 18)
	_tokens.position = Vector2(44, 70)
	root.add_child(_tokens)
	var close := UiTheme.button("Fechar", "", 150)
	close.position = Vector2(1280 - 150 - 32, 22)
	close.pressed.connect(_close)
	root.add_child(close)

	# Left: equipment.
	var left := PanelContainer.new()
	left.position = Vector2(32, 104)
	left.size = Vector2(500, 596)
	root.add_child(left)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left.add_child(lv)
	lv.add_child(UiTheme.label("Equipamento", "HeadingLabel"))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	lv.add_child(row)
	var col_l := VBoxContainer.new()
	col_l.add_theme_constant_override("separation", 30)
	col_l.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col_l)
	_avatar = LumenAvatar.new()
	_avatar.custom_minimum_size = Vector2(190, 300)
	_avatar.appearance = _player.get("appearance", {})
	row.add_child(_avatar)
	var col_r := VBoxContainer.new()
	col_r.add_theme_constant_override("separation", 30)
	col_r.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col_r)
	var slots := ItemData.slots()
	for i in slots.size():
		var holder := VBoxContainer.new()
		holder.add_theme_constant_override("separation", 2)
		var b := _cell_button()
		b.pressed.connect(_select_slot.bind(slots[i]["id"]))
		holder.add_child(b)
		var caption := UiTheme.label(slots[i]["name"], "MutedLabel", 14)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		holder.add_child(caption)
		(col_l if i < 2 else col_r).add_child(holder)
		_slot_buttons[slots[i]["id"]] = b
	_stats_box = VBoxContainer.new()
	_stats_box.add_theme_constant_override("separation", 4)
	lv.add_child(_stats_box)

	# Right top: item grid.
	var grid_panel := PanelContainer.new()
	grid_panel.position = Vector2(548, 104)
	grid_panel.size = Vector2(700, 318)
	root.add_child(grid_panel)
	var gv := VBoxContainer.new()
	grid_panel.add_child(gv)
	gv.add_child(UiTheme.label("Itens", "HeadingLabel"))
	_grid = GridContainer.new()
	_grid.columns = GRID_COLUMNS
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 8)
	gv.add_child(_grid)

	# Right bottom: details.
	var details_panel := PanelContainer.new()
	details_panel.theme_type_variation = "GlowPanel"
	details_panel.position = Vector2(548, 446)
	details_panel.size = Vector2(700, 254)
	root.add_child(details_panel)
	_details = VBoxContainer.new()
	_details.add_theme_constant_override("separation", 6)
	details_panel.add_child(_details)

	_refresh()


func _cell_button() -> Button:
	var b := Button.new()
	b.theme_type_variation = "ChipButton"
	b.custom_minimum_size = Vector2(CELL, CELL)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", CELL - 14)
	return b


func _set_cell(b: Button, id: String, qty := 0) -> void:
	for child in b.get_children():
		child.queue_free()
	var it := ItemData.item(id)
	b.icon = load(it["icon"]) if not it.is_empty() and ResourceLoader.exists(it.get("icon", "")) else null
	b.tooltip_text = it.get("name", "")
	if it.is_empty():
		return
	var strip := ColorRect.new()  # rarity color along the bottom
	strip.color = ItemData.rarity_color(it)
	strip.position = Vector2(8, CELL - 7)
	strip.size = Vector2(CELL - 16, 3)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(strip)
	if qty > 1:
		var q := UiTheme.label("×%d" % qty, "", 15)
		q.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		q.add_theme_constant_override("outline_size", 5)
		q.position = Vector2(CELL - 34, CELL - 30)
		b.add_child(q)


func _refresh() -> void:
	_tokens.text = "◆ %d tokens" % int(_player.get("tokens", 0))
	for slot in _slot_buttons:
		_set_cell(_slot_buttons[slot], ItemData.equipped(_player, slot))
	for child in _grid.get_children():
		child.queue_free()
	var ids: Array = _player.get("inventory", {}).keys()
	for i in GRID_SLOTS:
		var b := _cell_button()
		if i < ids.size():
			_set_cell(b, ids[i], ItemData.count(_player, ids[i]))
			b.pressed.connect(_select_item.bind(ids[i]))
		else:
			b.disabled = true
		_grid.add_child(b)
	_refresh_stats()
	if _selected_slot != "":
		_select_slot(_selected_slot)
	elif _selected_item != "" and ItemData.count(_player, _selected_item) > 0:
		_select_item(_selected_item)
	else:
		_show_details("")


func _refresh_stats() -> void:
	for child in _stats_box.get_children():
		child.queue_free()
	var total := ItemData.total_attributes(_player)
	var points := int(_player.get("unspent_points", 0))
	if points > 0:
		_stats_box.add_child(UiTheme.label("Pontos para distribuir: %d" % points, "AccentLabel", 17))
	for a in CharacterData.attribute_rules().get("list", []):
		var line := HBoxContainer.new()
		var n := UiTheme.label(a["name"], "", 17)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(n)
		var bonus := ItemData.bonus_of(_player, a["id"])
		line.add_child(UiTheme.label(str(total.get(a["id"], 0)), "AccentLabel", 17))
		var b := UiTheme.label("(+%d)" % bonus if bonus > 0 else "", "MutedLabel", 15)
		b.custom_minimum_size = Vector2(46, 0)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(b)
		if points > 0:
			var plus := UiTheme.button("+", "SmallButton", 34)
			plus.custom_minimum_size = Vector2(34, 30)
			plus.tooltip_text = a.get("real_life", "")
			plus.pressed.connect(_spend_point.bind(a["id"]))
			line.add_child(plus)
		_stats_box.add_child(line)
	var s := ItemData.stats_for(_player)
	_stats_box.add_child(UiTheme.label("Vida %d/%d  ·  Contexto %d/%d  ·  Acerto %d%%" % [
		int(_player.get("hp", s.max_hp)), s.max_hp, int(_player.get("context", s.max_context)), s.max_context, s.hit_chance], "MutedLabel", 15))


func _spend_point(attribute: String) -> void:
	if int(_player.get("unspent_points", 0)) <= 0:
		return
	_player["unspent_points"] = int(_player["unspent_points"]) - 1
	_player["attributes"][attribute] = int(_player["attributes"].get(attribute, 0)) + 1
	# A higher maximum also raises the current value by the same amount.
	var before := ItemData.stats_for(_player)
	_player["hp"] = int(_player.get("hp", before.max_hp)) + (10 if attribute == "robustness" else 0)
	_player["context"] = int(_player.get("context", before.max_context)) + (5 if attribute == "context" else 0)
	ItemData.clamp_resources(_player)
	_refresh()


func _select_item(id: String) -> void:
	_selected_item = id
	_selected_slot = ""
	_show_details(id)


func _select_slot(slot: String) -> void:
	_selected_slot = slot
	_selected_item = ""
	var id := ItemData.equipped(_player, slot)
	if id == "":
		_show_details("", "Espaço de %s vazio. Escolha um item na lista para equipar." % ItemData.slot_name(slot))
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
	icon.custom_minimum_size = Vector2(72, 72)
	head.add_child(icon)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)
	var title := UiTheme.label(it["name"], "HeadingLabel", 24)
	title.add_theme_color_override("font_color", ItemData.rarity_color(it))
	info.add_child(title)
	var kind := ItemData.slot_name(it.get("slot", "")) if it["type"] == "equipment" else "Consumível"
	info.add_child(UiTheme.label("%s · %s" % [kind, ItemData.rarity(it["rarity"])["name"]], "MutedLabel", 15))
	info.add_child(UiTheme.label(ItemData.bonus_text(it), "AccentLabel", 17))

	var buttons := VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	head.add_child(buttons)
	if _selected_slot != "":
		var b := UiTheme.button("Desequipar", "", 170)
		b.pressed.connect(func():
			ItemData.unequip(_player, _selected_slot)
			_selected_slot = ""
			_selected_item = id
			_refresh())
		buttons.add_child(b)
	elif it["type"] == "equipment":
		var b := UiTheme.button("Equipar", "PrimaryButton", 170)
		b.pressed.connect(func():
			ItemData.equip(_player, id)
			_selected_slot = it["slot"]
			_refresh())
		buttons.add_child(b)
	elif it["type"] == "consumable":
		var b := UiTheme.button("Usar", "PrimaryButton", 170)
		b.pressed.connect(func():
			if ItemData.use(_player, id):
				_refresh()
			else:
				_flash("Vida e Contexto já estão cheios."))
		buttons.add_child(b)

	_details.add_child(UiTheme.wrapped_label(it.get("description", ""), "", 17))
	var lesson := UiTheme.wrapped_label("Na vida real: " + it.get("real_life", ""), "MutedLabel", 15)
	_details.add_child(lesson)


func _flash(text: String) -> void:
	var l := UiTheme.label(text, "AccentLabel", 16)
	_details.add_child(l)
	_details.move_child(l, 0)


func _close() -> void:
	SaveManager.save_game()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_I):
		get_viewport().set_input_as_handled()
		_close()
