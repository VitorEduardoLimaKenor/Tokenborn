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
var _tab := "attack"
var _target := 0

var _lumen: LumenAvatar
var _lumen_home := Vector2.ZERO
var _enemy_nodes: Array[Control] = []
var _enemy_bars: Array[ProgressBar] = []
var _target_marker: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _ctx_bar: ProgressBar
var _ctx_text: Label
var _status_row: HBoxContainer
var _turn_label: Label
var _log: Label
var _cards: HBoxContainer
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
	_show_tab("attack")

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


# ---------- HUD ----------

func _bar(color: Color) -> Dictionary:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(0, 24)
	var bar := ProgressBar.new()
	bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("070b0f")
	bg.border_color = Color("3a4a57")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.border_color = color.lightened(0.35)
	fill.border_width_top = 1
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	holder.add_child(bar)
	var text := UiTheme.label("", "", 15)
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	text.add_theme_constant_override("outline_size", 4)
	holder.add_child(text)
	return {"root": holder, "bar": bar, "text": text}


func _build_hud() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 14)
	panel.custom_minimum_size = Vector2(360, 0)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	var n := UiTheme.label(str(battle.player["name"]), "HeadingLabel", 22)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(n)
	head.add_child(UiTheme.label("Nível %d" % int(save_player.get("level", 1)), "AccentLabel", 17))
	var hp := _bar(Color("c0392b"))
	_hp_bar = hp.bar
	_hp_text = hp.text
	box.add_child(hp.root)
	var ctx := _bar(Color("2f86d6"))
	_ctx_bar = ctx.bar
	_ctx_text = ctx.text
	box.add_child(ctx.root)
	_status_row = HBoxContainer.new()
	_status_row.add_theme_constant_override("separation", 6)
	box.add_child(_status_row)

	var right := VBoxContainer.new()
	right.position = Vector2(890, 14)
	right.custom_minimum_size = Vector2(374, 0)
	right.add_theme_constant_override("separation", 8)
	add_child(right)
	var compact := battle.enemies.size() > 1
	if compact:
		right.add_theme_constant_override("separation", 4)
	for e in battle.enemies:
		var ep := PanelContainer.new()
		right.add_child(ep)
		var ev: BoxContainer = HBoxContainer.new() if compact else VBoxContainer.new()
		ev.add_theme_constant_override("separation", 10)
		ep.add_child(ev)
		if compact:
			var sb: StyleBoxTexture = UiTheme.theme.get_stylebox("panel", "PanelContainer").duplicate()
			sb.content_margin_top = 8
			sb.content_margin_bottom = 8
			ep.add_theme_stylebox_override("panel", sb)
		var en := UiTheme.label(e["name"], "HeadingLabel", 17 if compact else 20)
		en.custom_minimum_size = Vector2(150, 0) if compact else Vector2.ZERO
		en.add_theme_color_override("font_color", Color("ff9cc4"))
		ev.add_child(en)
		var b := _bar(UiTheme.MAGENTA.darkened(0.15))
		b.root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ev.add_child(b.root)
		_enemy_bars.append(b.bar)
		b.bar.set_meta("text", b.text)
		if e.has("heads"):
			var hl := UiTheme.label("Cabeças: %d" % e["heads"], "", 15)
			hl.add_theme_color_override("font_color", Color("ff9cc4"))
			ev.add_child(hl)
			_enemy_nodes[_enemy_bars.size() - 1].set_meta("heads_label", hl)

	_turn_label = UiTheme.label("", "HeadingLabel", 22)
	_turn_label.position = Vector2(0, 18)
	_turn_label.size = Vector2(1280, 30)
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_turn_label)
	_log = UiTheme.label("", "", 19)
	_log.position = Vector2(392, 52)
	_log.size = Vector2(490, 60)
	_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_log.add_theme_constant_override("outline_size", 6)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_log)


func _refresh_bars() -> void:
	var p := battle.player
	_hp_bar.max_value = p["max_hp"]
	_hp_bar.value = p["hp"]
	_hp_text.text = "Vida %d / %d" % [p["hp"], p["max_hp"]]
	_ctx_bar.max_value = p["max_ctx"]
	_ctx_bar.value = p["ctx"]
	_ctx_text.text = "Contexto %d / %d" % [p["ctx"], p["max_ctx"]]
	for i in battle.enemies.size():
		var e: Dictionary = battle.enemies[i]
		_enemy_bars[i].max_value = e["max_hp"]
		_enemy_bars[i].value = e["hp"]
		(_enemy_bars[i].get_meta("text") as Label).text = "%d / %d" % [e["hp"], e["max_hp"]]
	for child in _status_row.get_children():
		child.queue_free()
	for st in p["statuses"]:
		var info := Battle.status_info(st)
		var chip := UiTheme.label("%s (%d)" % [info.get("name", st), p["statuses"][st]], "", 15)
		chip.add_theme_color_override("font_color", Color("ff9cc4"))
		chip.tooltip_text = info.get("short", "")
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		_status_row.add_child(chip)
	_turn_label.text = "Turno %d" % battle.turn


# ---------- Action panel ----------

func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.position = Vector2(0, 548)
	panel.size = Vector2(1280, 172)
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)

	var tabs := VBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	tabs.custom_minimum_size = Vector2(190, 0)
	row.add_child(tabs)
	var group := ButtonGroup.new()
	for t in [["attack", "Ataques"], ["skill", "Habilidades"], ["item", "Itens"]]:
		var b := UiTheme.button(t[1], "ChipButton")
		b.custom_minimum_size = Vector2(0, 38)
		b.toggle_mode = true
		b.button_group = group
		b.pressed.connect(_show_tab.bind(t[0]))
		tabs.add_child(b)
		_tabs[t[0]] = b

	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 10)
	_cards.custom_minimum_size = Vector2(470, 0)
	row.add_child(_cards)

	var desc := VBoxContainer.new()
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc.add_theme_constant_override("separation", 2)
	row.add_child(desc)
	_desc_title = UiTheme.label("", "HeadingLabel", 20)
	desc.add_child(_desc_title)
	_desc_cost = UiTheme.label("", "AccentLabel", 15)
	desc.add_child(_desc_cost)
	_desc_text = UiTheme.wrapped_label("", "", 15)
	desc.add_child(_desc_text)

	_skip = UiTheme.button("Passar turno", "", 190)
	_skip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_skip.tooltip_text = "Reorganiza a memória: +%d Contexto." % int(Battle.rules().get("skip_turn_context", 8))
	_skip.mouse_entered.connect(_describe.bind("Passar turno", "Recupera mais Contexto, mas não ataca.", "+%d Contexto" % int(Battle.rules().get("skip_turn_context", 8))))
	_skip.pressed.connect(func(): _act("skip", ""))
	row.add_child(_skip)


func _show_tab(tab: String) -> void:
	_tab = tab
	for key in _tabs:
		_tabs[key].set_pressed_no_signal(key == tab)
	for child in _cards.get_children():
		child.queue_free()
	match tab:
		"attack":
			_add_skill_card(battle.player["attack"])
		"skill":
			for id in battle.player_skills():
				_add_skill_card(id)
		"item":
			var any := false
			for id in save_player.get("inventory", {}):
				if ItemData.item(id).get("type") == "consumable":
					_add_item_card(id)
					any = true
			if not any:
				_cards.add_child(UiTheme.wrapped_label("Nenhum item de batalha. Pães e Dados Limpos aparecem aqui.", "MutedLabel", 15))
	_describe("", "Escolha uma ação.", "")
	if _cards.get_child_count() > 0 and _cards.get_child(0) is Button:
		_cards.get_child(0).call_deferred("grab_focus")


func _card_button(texture: Texture2D) -> Button:
	var b := Button.new()
	b.theme_type_variation = "ChipButton"
	b.custom_minimum_size = Vector2(88, 122)
	b.icon = texture
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func _overlay(b: Button, text: String, color: Color) -> void:
	var l := UiTheme.label(text, "", 15)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	l.add_theme_constant_override("outline_size", 5)
	l.position = Vector2(8, 92)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)


func _add_skill_card(id: String) -> void:
	var s := battle.skill_for(id)
	var b := _card_button(load(s.get("card", s.get("icon", ""))))
	var cost := int(s.get("cost", 0))
	_overlay(b, "%d ◆" % cost if cost > 0 else "grátis", UiTheme.CYAN if battle.can_use(id) else Color("ff7a7a"))
	var cost_text := "Custa %d de Contexto" % cost if cost > 0 else "Sem custo"
	b.mouse_entered.connect(_describe.bind(s["name"], s.get("desc", ""), cost_text))
	b.focus_entered.connect(_describe.bind(s["name"], s.get("desc", ""), cost_text))
	b.pressed.connect(func():
		if battle.can_use(id):
			_act("skill", id)
		else:
			_log.text = "Contexto insuficiente. Passe o turno para recuperar.")
	if not battle.can_use(id):
		b.modulate = Color(0.55, 0.55, 0.6)
	_cards.add_child(b)


func _add_item_card(id: String) -> void:
	var it := ItemData.item(id)
	var b := _card_button(load(it["icon"]))
	_overlay(b, "×%d" % ItemData.count(save_player, id), UiTheme.INK)
	b.mouse_entered.connect(_describe.bind(it["name"], it.get("description", ""), ItemData.bonus_text(it)))
	b.focus_entered.connect(_describe.bind(it["name"], it.get("description", ""), ItemData.bonus_text(it)))
	b.pressed.connect(func(): _act("item", id))
	_cards.add_child(b)


func _describe(title: String, text: String, cost: String) -> void:
	_desc_title.text = title
	_desc_text.text = text
	_desc_cost.text = cost


# ---------- Turn flow ----------

func _act(kind: String, id: String) -> void:
	if _locked or battle.is_over():
		return
	_locked = true
	_set_panel_enabled(false)
	var events: Array[Dictionary] = []
	match kind:
		"skill":
			var s := Battle.skill(id)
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
	for b in _tabs.values():
		b.disabled = not on
	for c in _cards.get_children():
		if c is Button:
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
	if n >= 0 and n < _cards.get_child_count() and _cards.get_child(n) is Button:
		get_viewport().set_input_as_handled()
		(_cards.get_child(n) as Button).pressed.emit()
