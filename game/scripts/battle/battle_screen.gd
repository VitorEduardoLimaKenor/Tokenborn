class_name BattleScreen
extends Control
## The battle scene (side view): Lumen on the left, enemies on the right, the action panel
## at the bottom (Ataques / Habilidades / Itens + Passar turno). Rules live in Battle.
##
## Areas start a battle by filling `pending` and going to the "battle" scene:
##   BattleScreen.pending = {"enemies": ["spamling"], "return_area": "babbagem",
##                           "flag": "defeated_gate_spamling", "background": "res://...",
##                           "win_scene": "act1_end" (optional), "tint": "c7d1e6" (optional)}

const DEFAULT_BG := "res://assets/backgrounds/battle/babbagem.jpg"
const STATIC_SHADER := preload("res://assets/shaders/enemy_static.gdshader")
const PLAYER_FEET := Vector2(330, 530)
const PLAYER_HEIGHT := 380.0
const ENEMY_FEET := [Vector2(960, 535), Vector2(1150, 545), Vector2(790, 500)]
const BG_HEIGHT := 554.0

static var pending: Dictionary = {}

var battle := Battle.new()
var cfg: Dictionary = {}
var save_player: Dictionary = {}

var _locked := true
var _tab := "weapon"
var _target := 0

var _lumen: LumenAvatar
var _lumen_home := Vector2.ZERO
var _enemy_nodes: Array[Control] = []
var _enemy_minibars: Array[ProgressBar] = []
var _target_marker: Label
var _hp: Dictionary
var _ctx: Dictionary
var _foe_hp: Dictionary
var _foe_ctx: Dictionary
var _foe_row: HBoxContainer
var _status_row: HBoxContainer
var _turn_label: Label
var _log: Label
var _main: HBoxContainer
var _items: HBoxContainer
var _actions: Array[Button] = []
var _flee: Button
var _desc: PanelContainer
var _desc_title: Label
var _desc_text: Label
var _desc_cost: Label
var _tabs: Dictionary = {}
var _skip: Button


func _ready() -> void:
	cfg = pending if not pending.is_empty() else {"enemies": ["spamling"], "return_area": "babbagem"}
	pending = {}
	save_player = SaveManager.data.get("player", {})
	ItemData.ensure_kit(save_player)
	var seen: Array = []
	for kind in Battle.table("enemies"):
		if CodexData.is_unlocked(Battle.enemy_info(kind).get("codex", "")):
			seen.append(kind)
	battle.rng.randomize()
	battle.setup(save_player, cfg.get("enemies", ["spamling"]), seen)

	_build_scene()
	_build_hud()
	_build_panel()
	_refresh_bars()
	_show_tab("weapon")

	var new_pages: Array[String] = []
	for kind in cfg.get("enemies", []):
		if CodexData.unlock(Battle.enemy_info(kind).get("codex", "")):
			new_pages.append(Battle.enemy_info(kind)["name"])
	var names := ", ".join(battle.enemies.map(func(e): return e["name"]))
	_log.text = "%s apareceu!" % names
	if not new_pages.is_empty():
		_log.text += "  ◆ Novo no Códex: " + ", ".join(new_pages)
	_locked = false


# ---------- Scene ----------

func _build_scene() -> void:
	var dark := ColorRect.new()
	dark.color = Color("070b10")
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dark)
	var bg := TextureRect.new()
	bg.texture = load(cfg.get("background", DEFAULT_BG))
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = Vector2(1280, BG_HEIGHT)
	bg.modulate = Color(cfg.get("tint", "c7d1e6"))
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_lumen = LumenAvatar.new()
	_lumen.bob_amount = 2.0
	_lumen.size = Vector2(PLAYER_HEIGHT * 0.8, PLAYER_HEIGHT)
	_lumen.position = PLAYER_FEET - Vector2(_lumen.size.x / 2.0, PLAYER_HEIGHT)
	_lumen_home = _lumen.position
	_lumen.appearance = save_player.get("appearance", {})
	add_child(_shadow(PLAYER_FEET, 90))
	add_child(_lumen)

	for i in battle.enemies.size():
		var info := Battle.enemy_info(battle.enemies[i]["kind"])
		var feet: Vector2 = ENEMY_FEET[i % ENEMY_FEET.size()]
		var height := float(info.get("height", 240))
		add_child(_shadow(feet, height * 0.28))
		var node := _enemy_visual(info, height)
		node.position = feet - Vector2(node.size.x / 2.0, height)
		node.set_meta("home", node.position)
		node.mouse_filter = Control.MOUSE_FILTER_STOP
		node.gui_input.connect(_on_enemy_input.bind(i))
		add_child(node)
		_enemy_nodes.append(node)
		if battle.enemies[i].has("heads"):
			_set_heads(i, battle.enemies[i]["heads"], false)
		var tw := node.create_tween().set_loops()
		tw.tween_property(node, "position:y", node.position.y - 6, 1.1 + i * 0.2).set_trans(Tween.TRANS_SINE)
		tw.tween_property(node, "position:y", node.position.y, 1.1 + i * 0.2).set_trans(Tween.TRANS_SINE)

	_target_marker = UiTheme.label("▼", "AccentLabel", 26)
	_target_marker.add_theme_color_override("font_color", UiTheme.MAGENTA)
	add_child(_target_marker)
	_place_marker()


func _shadow(feet: Vector2, radius: float) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = feet
	c.draw.connect(func():
		var pts := PackedVector2Array()
		for k in 24:
			var a := TAU * k / 24.0
			pts.append(Vector2(cos(a) * radius, sin(a) * radius * 0.18))
		c.draw_colored_polygon(pts, Color(0, 0, 0, 0.4)))
	return c


## Enemy art, or a provisional look made from another enemy while the art is missing.
func _enemy_visual(info: Dictionary, height: float) -> Control:
	if info.has("heads"):
		return _hydra_visual(info, height)
	var path: String = info.get("sprite", "")
	var placeholder: Dictionary = info.get("placeholder", {})
	var style := ""
	if not ResourceLoader.exists(path):
		path = placeholder.get("base", "res://assets/sprites/enemies/spamling.png")
		style = placeholder.get("style", "")
	var tex: Texture2D = load(path)
	var w := height * tex.get_width() / tex.get_height()
	var holder := Control.new()
	holder.size = Vector2(w, height)
	if style == "copies":
		for offset in [Vector2(-22, -6), Vector2(20, 4)]:
			var ghost := _texture_rect(tex, holder.size)
			ghost.position = offset
			ghost.modulate = Color(0.75, 0.75, 0.85, 0.35)
			holder.add_child(ghost)
	var main := _texture_rect(tex, holder.size)
	if style == "copies":
		main.modulate = Color(0.8, 0.8, 0.88)
	elif style == "static":
		var mat := ShaderMaterial.new()
		mat.shader = STATIC_SHADER
		main.material = mat
	holder.add_child(main)
	return holder


## The Spamhydra: its painting already has PAINTED_HEADS heads; extra heads grow around it
## as separate head sprites, and the body darkens a little as heads burn below that number.
const PAINTED_HEADS := 5
const EXTRA_HEAD_SPOTS := [Vector2(-0.05, 0.12), Vector2(1.0, 0.1), Vector2(0.5, -0.1)]


func _hydra_visual(info: Dictionary, height: float) -> Control:
	var tex: Texture2D = load(info["sprite"])
	var w := height * tex.get_width() / tex.get_height()
	var holder := Control.new()
	holder.size = Vector2(w, height)
	var body := _texture_rect(tex, holder.size)
	body.name = "Body"
	holder.add_child(body)
	var heads := Control.new()
	heads.name = "Heads"
	heads.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(heads)
	holder.set_meta("head_texture", load(info["hydra_parts"]["head"]))
	return holder


func _set_heads(index: int, count: int, animate := true) -> void:
	var holder := _enemy_nodes[index]
	var heads: Control = holder.get_node("Heads")
	var head_tex: Texture2D = holder.get_meta("head_texture")
	var extra := clampi(count - PAINTED_HEADS, 0, EXTRA_HEAD_SPOTS.size())
	var old := heads.get_child_count()
	for i in range(heads.get_child_count() - 1, extra - 1, -1):
		heads.get_child(i).queue_free()
	var hs := Vector2(holder.size.x * 0.42, holder.size.x * 0.42 * head_tex.get_height() / head_tex.get_width())
	for k in range(old, extra):
		var head := _texture_rect(head_tex, hs)
		head.pivot_offset = hs / 2.0
		var spot: Vector2 = EXTRA_HEAD_SPOTS[k]
		head.position = Vector2(spot.x * holder.size.x, spot.y * holder.size.y) - hs / 2.0
		if spot.x > 0.6:
			head.flip_h = true
		heads.add_child(head)
		if animate:
			head.scale = Vector2.ZERO
			head.create_tween().tween_property(head, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK)
	# Fewer heads than painted: the body looks burnt.
	var burnt := clampi(PAINTED_HEADS - count, 0, PAINTED_HEADS)
	(holder.get_node("Body") as CanvasItem).modulate = Color(1, 1, 1).lerp(Color(0.55, 0.45, 0.5), burnt / 4.0)
	var label: Label = holder.get_meta("heads_label") if holder.has_meta("heads_label") else null
	if label:
		label.text = "Cabeças: %d" % count


func _texture_rect(tex: Texture2D, size: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _place_marker() -> void:
	var alive := battle.alive_enemies()
	if alive.is_empty():
		_target_marker.visible = false
		return
	if not _target in alive:
		_target = alive[0]
	var node := _enemy_nodes[_target]
	_target_marker.visible = battle.enemies.size() > 1
	_target_marker.position = node.get_meta("home") + Vector2(node.size.x / 2.0 - 10, -34)


func _on_enemy_input(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.pressed and battle.enemies[index]["hp"] > 0:
		_target = index
		_place_marker()


# ---------- HUD (top) ----------
## Long bars like the reference: Vida with the name inside and the numbers on the outer
## side, Contexto under it; the player on the left, the targeted enemy mirrored on the right.

const HP_COLOR := Color("a8261f")
const CTX_COLOR := Color("2d6fc2")


func _bar(color: Color, size: Vector2, mirrored := false) -> Dictionary:
	var holder := Control.new()
	holder.custom_minimum_size = size
	holder.size = size
	var bar := ProgressBar.new()
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.show_percentage = false
	if mirrored:
		bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("07090c")
	bg.border_color = Color("5a6470")
	bg.set_border_width_all(2)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.border_color = color.lightened(0.45)
	fill.border_width_top = 2
	fill.set_expand_margin_all(-2)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	holder.add_child(bar)
	var numbers := UiTheme.label("", "", 14)
	numbers.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	numbers.add_theme_constant_override("outline_size", 4)
	numbers.set_anchors_preset(Control.PRESET_FULL_RECT)
	numbers.offset_left = 10
	numbers.offset_right = -10
	numbers.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	numbers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if mirrored else HORIZONTAL_ALIGNMENT_LEFT
	holder.add_child(numbers)
	var title := UiTheme.label("", "HeadingLabel", 17)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("outline_size", 5)
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	holder.add_child(title)
	return {"root": holder, "bar": bar, "numbers": numbers, "title": title}


func _plate(pos: Vector2, mirrored: bool) -> Dictionary:
	var plate := PanelContainer.new()
	plate.position = pos
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxTexture = UiTheme.theme.get_stylebox("panel", "PanelContainer").duplicate()
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	plate.add_theme_stylebox_override("panel", sb)
	add_child(plate)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	plate.add_child(v)
	var hp := _bar(HP_COLOR, Vector2(420, 30), mirrored)
	v.add_child(hp.root)
	var ctx := _bar(CTX_COLOR, Vector2(300, 16), mirrored)
	ctx.numbers.add_theme_font_size_override("font_size", 12)
	if mirrored:
		ctx.root.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(ctx.root)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	if mirrored:
		row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(row)
	return {"hp": hp, "ctx": ctx, "row": row}


func _build_hud() -> void:
	var me := _plate(Vector2(10, 8), false)
	_hp = me.hp
	_ctx = me.ctx
	_status_row = me.row
	_hp.title.text = str(battle.player["name"]).to_upper()
	var foe := _plate(Vector2(1280 - 10 - 448, 8), true)
	_foe_hp = foe.hp
	_foe_ctx = foe.ctx
	_foe_row = foe.row
	_foe_ctx.root.visible = false

	# Center: turn medallion and the battle log.
	var medal := Control.new()
	medal.size = Vector2(60, 60)
	medal.position = Vector2(640 - 30, 8)
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	medal.draw.connect(func():
		var c := Vector2(30, 30)
		medal.draw_circle(c, 29, Color("0d1318"))
		medal.draw_arc(c, 29, 0, TAU, 40, Color("6b7d8c"), 2.5, true)
		medal.draw_arc(c, 23, 0, TAU, 40, Color(UiTheme.CYAN, 0.6), 1.5, true))
	add_child(medal)
	_turn_label = UiTheme.label("", "TitleLabel", 24)
	_turn_label.size = medal.size
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_turn_label.tooltip_text = "Turno"
	medal.add_child(_turn_label)
	_log = UiTheme.label("", "", 18)
	_log.position = Vector2(440, 74)
	_log.size = Vector2(400, 60)
	_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_log.add_theme_constant_override("outline_size", 6)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_log)

	# Small bars over each enemy when there is more than one.
	if battle.enemies.size() > 1:
		for i in battle.enemies.size():
			var node := _enemy_nodes[i]
			var b := _bar(HP_COLOR, Vector2(110, 10))
			b.numbers.visible = false
			b.root.position = node.get_meta("home") + Vector2(node.size.x / 2.0 - 55, -18)
			b.root.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(b.root)
			_enemy_minibars.append(b.bar)


func _status_chip(text: String, tip: String, color: Color) -> Control:
	var l := UiTheme.label(text, "", 13)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	l.add_theme_constant_override("outline_size", 4)
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l


func _refresh_bars() -> void:
	var p := battle.player
	_hp.bar.max_value = p["max_hp"]
	_hp.bar.value = p["hp"]
	_hp.numbers.text = "%d/%d" % [p["hp"], p["max_hp"]]
	_ctx.bar.max_value = p["max_ctx"]
	_ctx.bar.value = p["ctx"]
	_ctx.numbers.text = "%d/%d" % [p["ctx"], p["max_ctx"]]
	for child in _status_row.get_children():
		child.queue_free()
	for st in p["statuses"]:
		var info := Battle.status_info(st)
		_status_row.add_child(_status_chip("● %s %d" % [info.get("name", st), p["statuses"][st]], info.get("short", ""), Color("ff8fbd")))
	if float(p.get("guard", 0)) > 0:
		_status_row.add_child(_status_chip("● Filtro ativo", "Metade do dano bloqueada", UiTheme.CYAN))

	var alive := battle.alive_enemies()
	var t: int = _target if _target in alive or alive.is_empty() else alive[0]
	var e: Dictionary = battle.enemies[t]
	_foe_hp.bar.max_value = e["max_hp"]
	_foe_hp.bar.value = e["hp"]
	_foe_hp.numbers.text = "%d/%d" % [e["hp"], e["max_hp"]]
	_foe_hp.title.text = str(e["name"]).to_upper()
	for child in _foe_row.get_children():
		child.queue_free()
	if e.has("heads"):
		_foe_row.add_child(_status_chip("Cabeças: %d" % e["heads"], "Cortar sem limpar faz nascer mais", Color("ff8fbd")))
	if battle.enemies.size() > 1:
		_foe_row.add_child(_status_chip("Alvo %d de %d · clique num inimigo para mirar" % [alive.find(t) + 1, alive.size()], "", Color("c9d4dc")))
	if battle.stolen_tokens > 0:
		_foe_row.add_child(_status_chip("Tokens roubados: %d" % battle.stolen_tokens, "Vença para recuperar", Color("ffcf5a")))
	for i in _enemy_minibars.size():
		_enemy_minibars[i].max_value = battle.enemies[i]["max_hp"]
		_enemy_minibars[i].value = battle.enemies[i]["hp"]
		_enemy_minibars[i].get_parent().visible = battle.enemies[i]["hp"] > 0
	_turn_label.text = str(battle.turn)


# ---------- Action panel (bottom) ----------
## [Arma | Habilidades]  [main area: weapon + equipment skill, or skill cards]  [items]  [Passar turno | Fugir]

const PANEL_Y := 566.0


func _build_panel() -> void:
	var frame := PanelContainer.new()
	frame.position = Vector2(0, PANEL_Y - 8)
	frame.size = Vector2(1280, 720 - PANEL_Y + 8)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)

	var tabs := VBoxContainer.new()
	tabs.position = Vector2(14, PANEL_Y + 6)
	tabs.add_theme_constant_override("separation", 8)
	add_child(tabs)
	var group := ButtonGroup.new()
	for t in [["weapon", "Arma"], ["skill", "Habilidades"]]:
		var b := UiTheme.button(t[1], "ChipButton", 160)
		b.custom_minimum_size = Vector2(160, 58)
		b.add_theme_font_override("font", UiTheme.title_font)
		b.add_theme_font_size_override("font_size", 19)
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_show_tab.bind(t[0]))
		tabs.add_child(b)
		_tabs[t[0]] = b

	_main = HBoxContainer.new()
	_main.position = Vector2(188, PANEL_Y)
	_main.size = Vector2(680, 140)
	_main.add_theme_constant_override("separation", 10)
	add_child(_main)

	# Consumables, always at hand (like potions).
	var items_box := VBoxContainer.new()
	items_box.position = Vector2(884, PANEL_Y - 2)
	items_box.add_theme_constant_override("separation", 2)
	add_child(items_box)
	var it_title := UiTheme.label("ITENS", "MutedLabel", 13)
	it_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	items_box.add_child(it_title)
	_items = HBoxContainer.new()
	_items.add_theme_constant_override("separation", 8)
	items_box.add_child(_items)

	var right := VBoxContainer.new()
	right.position = Vector2(1100, PANEL_Y + 6)
	right.add_theme_constant_override("separation", 8)
	add_child(right)
	_skip = UiTheme.button("Passar turno", "DangerButton", 166)
	_skip.custom_minimum_size = Vector2(166, 58)
	_skip.add_theme_font_size_override("font_size", 17)
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.mouse_entered.connect(_describe.bind("Passar turno", "Reorganiza a memória e recupera Contexto, mas não ataca.", "+%d Contexto" % int(Battle.rules().get("skip_turn_context", 8))))
	_skip.pressed.connect(func(): _act("skip", ""))
	right.add_child(_skip)
	_flee = UiTheme.button("Fugir", "DangerButton", 166)
	_flee.custom_minimum_size = Vector2(166, 58)
	_flee.add_theme_font_size_override("font_size", 17)
	_flee.focus_mode = Control.FOCUS_NONE
	_flee.disabled = not battle.can_flee()
	_flee.tooltip_text = "" if battle.can_flee() else "Não dá para fugir de um chefe."
	_flee.mouse_entered.connect(_describe.bind("Fugir", "Tenta escapar da luta (%d%% de chance). Se falhar, os inimigos atacam." % int(float(Battle.rules().get("flee_chance", 0.7)) * 100), ""))
	_flee.pressed.connect(func(): _act("flee", ""))
	right.add_child(_flee)

	# Description strip just above the panel.
	_desc = PanelContainer.new()
	_desc.position = Vector2(188, PANEL_Y - 74)
	_desc.custom_minimum_size = Vector2(900, 0)
	_desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desc.visible = false
	add_child(_desc)
	var dv := HBoxContainer.new()
	dv.add_theme_constant_override("separation", 14)
	_desc.add_child(dv)
	_desc_title = UiTheme.label("", "HeadingLabel", 19)
	dv.add_child(_desc_title)
	_desc_cost = UiTheme.label("", "AccentLabel", 15)
	dv.add_child(_desc_cost)
	_desc_text = UiTheme.label("", "", 15)
	_desc_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desc_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_desc_text)


func _show_tab(tab: String) -> void:
	_tab = tab
	for key in _tabs:
		_tabs[key].set_pressed_no_signal(key == tab)
	for child in _main.get_children():
		child.queue_free()
	_actions.clear()
	if tab == "weapon":
		_main.add_child(_weapon_panel())
		_main.add_child(_equipment_panel())
	else:
		for id in battle.player_skills():
			_main.add_child(_skill_card(id))
	_refresh_items()


func _refresh_items() -> void:
	for child in _items.get_children():
		child.queue_free()
	var shown := 0
	for id in save_player.get("inventory", {}):
		var it := ItemData.item(id)
		if it.get("type") != "consumable":
			continue
		_items.add_child(_item_slot(id))
		shown += 1
		if shown >= 2:
			break
	while shown < 2:
		var empty := Button.new()
		empty.theme_type_variation = "ChipButton"
		empty.custom_minimum_size = Vector2(92, 118)
		empty.disabled = true
		_items.add_child(empty)
		shown += 1


func _slot_button(size: Vector2) -> Button:
	var b := Button.new()
	b.theme_type_variation = "ChipButton"
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	return b


func _tex(path: String, size: Vector2, pos: Vector2) -> TextureRect:
	var r := TextureRect.new()
	if ResourceLoader.exists(path):
		r.texture = load(path)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.size = size
	r.position = pos
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _text(t: String, variation: String, size: int, pos: Vector2, color := Color.WHITE) -> Label:
	var l := UiTheme.label(t, variation, size)
	l.position = pos
	if color != Color.WHITE:
		l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Damage range of a skill for this player (same math as Battle._player_strike, no bonuses).
func _damage_range(s: Dictionary) -> String:
	var power: Array = s.get("power", [0, 0])
	var extra := int(battle.player["attrs"].get(s.get("scales", ""), 0)) * 0.8
	var hits := int(s.get("hits", 1))
	var txt := "%d - %d de dano" % [roundi(power[0] + extra), roundi(power[1] + extra)]
	return txt + (" ×%d" % hits if hits > 1 else "")


func _weapon_panel() -> Button:
	var id: String = battle.player["attack"]
	var s := battle.skill_for(id)
	var weapon := ItemData.item(ItemData.equipped(save_player, "core"))
	var b := _slot_button(Vector2(400, 136))
	b.add_child(_tex(weapon.get("icon", s.get("card", "")), Vector2(116, 116), Vector2(10, 10)))
	b.add_child(_text("ARMA · " + str(weapon.get("name", "Ataque")).to_upper(), "MutedLabel", 13, Vector2(138, 12)))
	b.add_child(_text(s["name"], "HeadingLabel", 22, Vector2(138, 32)))
	b.add_child(_text(_damage_range(s), "AccentLabel", 18, Vector2(138, 64), Color("e6dcc4")))
	var names := {"precision": "Precisão", "context": "Contexto", "generalization": "Generalização"}
	b.add_child(_text("Sem custo · mais forte com %s" % names.get(s.get("scales", ""), "?"), "MutedLabel", 13, Vector2(138, 96)))
	_hook(b, s["name"], s.get("desc", ""), "Sem custo")
	b.pressed.connect(func(): _act("skill", id))
	_actions.append(b)
	return b


func _equipment_panel() -> Button:
	var skills: Dictionary = battle.player.get("equip_skills", {})
	var b := _slot_button(Vector2(270, 136))
	if skills.is_empty():
		b.disabled = true
		b.add_child(_text("EQUIPAMENTO", "MutedLabel", 13, Vector2(14, 12)))
		var l := UiTheme.wrapped_label("Equipe um Filtro ou Módulo com habilidade (Filtro Antispam, Lampião, Pascalina) para usá-la aqui.", "MutedLabel", 13)
		l.position = Vector2(14, 34)
		l.size = Vector2(242, 90)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
		return b
	var id: String = skills.keys()[0]
	var s := battle.skill_for(id)
	var item_icon := ""
	for slot in save_player.get("equipment", {}):
		var it := ItemData.item(str(save_player["equipment"][slot]))
		if it.get("skill", "") == id:
			item_icon = it.get("icon", "")
	b.add_child(_tex(item_icon, Vector2(84, 84), Vector2(10, 30)))
	b.add_child(_text(str(skills[id]).to_upper(), "MutedLabel", 12, Vector2(12, 10)))
	b.add_child(_text(s["name"], "HeadingLabel", 17, Vector2(102, 34)))
	b.add_child(_text("%d ◆ Contexto" % int(s.get("cost", 0)), "AccentLabel", 15, Vector2(102, 62), UiTheme.CYAN if battle.can_use(id) else Color("ff7a7a")))
	_hook(b, s["name"], s.get("desc", ""), "Custa %d de Contexto" % int(s.get("cost", 0)))
	b.pressed.connect(_try_skill.bind(id))
	if not battle.can_use(id):
		b.modulate = Color(0.6, 0.6, 0.65)
	_actions.append(b)
	return b


func _skill_card(id: String) -> Button:
	var s := battle.skill_for(id)
	var b := _slot_button(Vector2(92, 136))
	b.add_child(_tex(s.get("card", s.get("icon", "")), Vector2(78, 104), Vector2(7, 6)))
	var cost := int(s.get("cost", 0))
	var c := _text("%d ◆" % cost if cost > 0 else "grátis", "", 14, Vector2(8, 88), UiTheme.CYAN if battle.can_use(id) else Color("ff7a7a"))
	c.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	c.add_theme_constant_override("outline_size", 5)
	b.add_child(c)
	var src := battle.skill_source(id)
	var tag := _text(src if src.length() <= 12 else src.substr(0, 11) + "…", "MutedLabel", 11, Vector2(6, 114))
	tag.size = Vector2(80, 18)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(tag)
	_hook(b, s["name"], s.get("desc", ""), ("Custa %d de Contexto" % cost if cost > 0 else "Sem custo") + " · " + src)
	b.pressed.connect(_try_skill.bind(id))
	if not battle.can_use(id):
		b.modulate = Color(0.55, 0.55, 0.6)
	_actions.append(b)
	return b


func _item_slot(id: String) -> Button:
	var it := ItemData.item(id)
	var b := _slot_button(Vector2(92, 118))
	b.add_child(_tex(it["icon"], Vector2(76, 76), Vector2(8, 8)))
	var q := _text("×%d" % ItemData.count(save_player, id), "TitleLabel", 20, Vector2(26, 84))
	q.size = Vector2(40, 26)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(q)
	_hook(b, it["name"], it.get("description", ""), ItemData.bonus_text(it))
	b.pressed.connect(func(): _act("item", id))
	return b


func _hook(b: Button, title: String, text: String, cost: String) -> void:
	b.mouse_entered.connect(_describe.bind(title, text, cost))
	b.mouse_exited.connect(func(): _desc.visible = false)


func _try_skill(id: String) -> void:
	if battle.can_use(id):
		_act("skill", id)
	else:
		_log.text = "Contexto insuficiente. Passe o turno para recuperar."


func _describe(title: String, text: String, cost: String) -> void:
	_desc_title.text = title
	_desc_text.text = text
	_desc_cost.text = cost
	_desc.visible = title != ""


# ---------- Turn flow ----------

func _act(kind: String, id: String) -> void:
	if _locked or battle.is_over():
		return
	_locked = true
	_set_panel_enabled(false)
	var events: Array[Dictionary] = []
	match kind:
		"flee":
			if battle.try_flee():
				_log.text = "%s escapou!" % battle.player["name"]
				await _lunge(_lumen, _lumen_home, Vector2(-160, 0))
				save_player["hp"] = battle.player["hp"]
				save_player["context"] = battle.player["ctx"]
				SaveManager.save_game()
				Router.go(str(cfg.get("return_area", "babbagem")))
				return
			events = [{"type": "log", "text": "Não conseguiu fugir!"}]
		"skill":
			var s := battle.skill_for(id)
			if s.has("power"):
				await _lunge(_lumen, _lumen_home, Vector2(70, 0))
			events = battle.use_skill(id, _target)
		"item":
			events = battle.use_item(save_player, id)
		"skip":
			events = battle.skip_turn()
	await _play(events)
	if not battle.is_over():
		await _play(battle.enemy_turns())
	if not battle.is_over():
		await _play(battle.end_round())
	if battle.is_over():
		_finish()
		return
	_refresh_bars()
	_place_marker()
	_show_tab(_tab)
	_set_panel_enabled(true)
	_locked = false


func _set_panel_enabled(on: bool) -> void:
	_skip.disabled = not on
	_flee.disabled = not on or not battle.can_flee()
	for b in _tabs.values():
		b.disabled = not on
	for c in _main.get_children() + _items.get_children():
		if c is Button and c.get_child_count() > 0:
			c.disabled = not on


func _play(events: Array[Dictionary]) -> void:
	for e in events:
		match e["type"]:
			"log":
				_log.text = e["text"]
				if e.has("source"):
					var node := _enemy_nodes[e["source"]]
					await _lunge(node, node.get_meta("home"), Vector2(-70, 0))
				else:
					await _wait(0.35)
			"damage":
				if str(e["target"]) == "player":
					_hit_flash(_lumen, Color(1.0, 0.35, 0.4))
					_float_number(PLAYER_FEET + Vector2(0, -PLAYER_HEIGHT * 0.7), "-%d" % e["amount"], Color("ff6b6b"))
				else:
					var node := _enemy_nodes[e["target"]]
					_hit_flash(node, Color(2.0, 2.0, 2.0))
					_float_number(node.get_meta("home") + Vector2(node.size.x / 2.0, 0), "-%d" % e["amount"], Color.WHITE)
				if e.get("text", "") != "":
					_log.text = e["text"]
				_refresh_bars()
				await _wait(0.45)
			"miss":
				var pos: Vector2 = PLAYER_FEET + Vector2(0, -PLAYER_HEIGHT * 0.7)
				if str(e["target"]) != "player":
					var node := _enemy_nodes[e["target"]]
					pos = node.get_meta("home") + Vector2(node.size.x / 2.0, 0)
				_float_number(pos, "Errou", Color("c9d4dc"))
				_log.text = e.get("text", "Errou!")
				await _wait(0.45)
			"heal":
				var heal_pos: Vector2 = PLAYER_FEET + Vector2(0, -PLAYER_HEIGHT * 0.7)
				if str(e["target"]) != "player":
					var hnode := _enemy_nodes[e["target"]]
					heal_pos = hnode.get_meta("home") + Vector2(hnode.size.x / 2.0, 30)
				_float_number(heal_pos, "+%d" % e["amount"], Color("6be38a"))
				_refresh_bars()
				await _wait(0.4)
			"heads":
				_log.text = e["text"]
				_set_heads(e["target"], e["heads"])
				await _wait(0.5)
			"status":
				if e.get("text", "") != "":
					_log.text = e["text"]
				_refresh_bars()
				await _wait(0.3)
				await _explain_status(e["status"])
			"cleanse":
				_log.text = e["text"]
				_refresh_bars()
				await _wait(0.35)
			"defeated":
				_log.text = e["text"]
				var node := _enemy_nodes[e["target"]]
				var tw := create_tween()
				tw.tween_property(node, "modulate:a", 0.0, 0.5)
				await tw.finished
				_place_marker()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _lunge(node: Control, home: Vector2, offset: Vector2) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	tw.tween_property(node, "position", home + offset, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position", home, 0.18).set_ease(Tween.EASE_IN)
	await tw.finished


func _hit_flash(node: CanvasItem, color: Color) -> void:
	var tw := create_tween()
	tw.tween_property(node, "self_modulate", color, 0.06)
	tw.tween_property(node, "self_modulate", Color.WHITE, 0.25)


func _float_number(pos: Vector2, text: String, color: Color) -> void:
	var l := UiTheme.label(text, "TitleLabel", 34)
	l.add_theme_color_override("font_color", color)
	l.size = Vector2(200, 40)
	l.position = pos - Vector2(100, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 60, 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


## The first time a status hits, explain the real concept behind it (and open its Códex page).
func _explain_status(status: String) -> void:
	var flag := "seen_status_" + status
	if SaveManager.has_flag(flag):
		return
	SaveManager.set_flag(flag)
	var info := Battle.status_info(status)
	var new_page := CodexData.unlock(info.get("codex", ""))
	var m := UiTheme.modal(self)
	var box: VBoxContainer = m.box
	box.custom_minimum_size = Vector2(620, 0)
	box.add_child(UiTheme.label("Novo efeito: %s" % info.get("name", status), "HeadingLabel", 26))
	box.add_child(UiTheme.label(info.get("short", ""), "AccentLabel", 17))
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.custom_minimum_size = Vector2(580, 0)
	text.add_theme_font_size_override("normal_font_size", 18)
	text.add_theme_font_size_override("bold_font_size", 18)
	text.add_theme_font_override("bold_font", UiTheme.body_bold)
	text.text = DialogueData.format_text(info.get("explain", ""), str(battle.player["name"]))
	box.add_child(text)
	if new_page:
		box.add_child(UiTheme.label("◆ Novo no Códex: %s" % CodexData.entry(info["codex"])["title"], "MutedLabel", 15))
	var ok := UiTheme.button("Entendi", "PrimaryButton")
	box.add_child(ok)
	ok.grab_focus()
	await ok.pressed
	m.layer.queue_free()


# ---------- End ----------

func _finish() -> void:
	_refresh_bars()
	_set_panel_enabled(false)
	var lines: Array[String] = []
	var title := ""
	if battle.won():
		title = "Vitória!"
		var reward := battle.rewards()
		var levels := Battle.apply_victory(save_player, battle.player, reward)
		lines.append("+%d Dados (experiência)" % reward["xp"])
		lines.append("+%d tokens" % reward["tokens"])
		if battle.stolen_tokens > 0:
			lines.append("Você recuperou os %d tokens que o Raspador pegou." % battle.stolen_tokens)
		if not reward["items"].is_empty():
			lines.append("Itens: " + ", ".join(reward["items"].map(func(it): return ItemData.item(it["id"])["name"])))
		if levels > 0:
			lines.append("Subiu para o nível %d! +%d pontos de atributo (aba Personagem) e +1 Peso para a Rede Neural (N)." % [
				int(save_player["level"]), int(save_player.get("unspent_points", 0))])
		if cfg.get("flag", "") != "":
			SaveManager.set_flag(cfg["flag"])
	else:
		title = "Derrota"
		var lost := Battle.apply_defeat(save_player, battle.stolen_tokens)
		SaveManager.data["location"] = {"area": "babbagem"}  # back to the town square
		lines.append("Sua IA ficou sobrecarregada e voltou para a praça de Babbagem.")
		if lost > 0:
			lines.append("Perdeu %d tokens." % lost)
		lines.append("Dica: Checagem de Fatos remove Viés e Alucinação; Limpeza de Dados é forte contra dados sujos.")
	SaveManager.save_game()

	var m := UiTheme.modal(self)
	var box: VBoxContainer = m.box
	box.custom_minimum_size = Vector2(560, 0)
	var t := UiTheme.label(title, "TitleLabel", 44)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not battle.won():
		t.add_theme_color_override("font_color", UiTheme.MAGENTA)
	box.add_child(t)
	for line in lines:
		box.add_child(UiTheme.wrapped_label(line, "", 18))
	var cont := UiTheme.button("Continuar", "PrimaryButton")
	var next_scene := str(cfg.get("win_scene", "")) if battle.won() else ""
	if next_scene == "":
		next_scene = str(cfg.get("return_area", "babbagem")) if battle.won() else "babbagem"
	cont.pressed.connect(func(): Router.go(next_scene))
	box.add_child(cont)
	cont.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _locked or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var n: int = event.physical_keycode - KEY_1
	if n >= 0 and n < _actions.size() and not _actions[n].disabled:
		get_viewport().set_input_as_handled()
		_actions[n].pressed.emit()
	elif event.physical_keycode == KEY_TAB:
		get_viewport().set_input_as_handled()
		_show_tab("skill" if _tab == "weapon" else "weapon")
