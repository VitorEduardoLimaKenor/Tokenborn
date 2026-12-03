class_name DialogueBox
extends CanvasLayer
## Conversation screen: Lumen's painting on the left, the other character's on the right,
## the speech panel at the bottom with typewriter text and answer choices.
## E / Space / Enter / click: finish the line, then go to the next one.

signal finished

const CHARS_PER_SECOND := 48.0
const DIM := Color(0.42, 0.44, 0.5)
const LIT := Color(1, 1, 1)

var _dialogue: Dictionary = {}
var _dialogue_id := ""
var _node_key := ""
var _node: Dictionary = {}
var _character_id := ""
var _player_name := ""
var _typing := false

var _player_art: LumenAvatar
var _npc_art: TextureRect
var _name_label: Label
var _text: RichTextLabel
var _choices: VBoxContainer
var _hint: Label
var _root: Control
var _codex_note: PanelContainer


## Opens the conversation `dialogue_id` with the character `character_id`.
func start(dialogue_id: String, character_id: String) -> void:
	_dialogue = DialogueData.load_dialogue(dialogue_id)
	_dialogue_id = dialogue_id
	_character_id = character_id
	var player: Dictionary = SaveManager.data.get("player", {})
	_player_name = str(player.get("name", "Lumen"))
	_build(player.get("appearance", {}))
	if CodexData.unlock("char_" + character_id):
		_note_codex([CodexData.entry("char_" + character_id)["title"]])
	_show(DialogueData.start_node(_dialogue, SaveManager.has_flag))


func _build(appearance: Dictionary) -> void:
	layer = 15
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.theme
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.gui_input.connect(_on_root_input)
	add_child(root)
	_root = root

	# Darken the scene, more at the bottom where the text is.
	var shade := TextureRect.new()
	var grad := GradientTexture2D.new()
	grad.fill_from = Vector2(0, 0)
	grad.fill_to = Vector2(0, 1)
	grad.gradient = Gradient.new()
	grad.gradient.set_color(0, Color(0, 0, 0, 0.15))
	grad.gradient.set_color(1, Color(0, 0, 0, 0.8))
	shade.texture = grad
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)

	# Portraits are taller than the screen: we see them from the knees up.
	_player_art = LumenAvatar.new()
	_player_art.bob_amount = 0.0
	_player_art.position = Vector2(-90, 120)
	_player_art.size = Vector2(680, 900)
	_player_art.appearance = appearance
	root.add_child(_player_art)

	_npc_art = TextureRect.new()
	var sprite: String = DialogueData.character(_character_id).get("sprite", "")
	if sprite != "" and ResourceLoader.exists(sprite):
		_npc_art.texture = load(sprite)
	_npc_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_npc_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_npc_art.position = Vector2(830, 80)
	_npc_art.size = Vector2(440, 920)
	_npc_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_npc_art)

	var panel := PanelContainer.new()
	panel.theme_type_variation = "GlowPanel"
	# Anchored to the bottom: longer lines and choices make it grow upward, never off-screen.
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = -440
	panel.offset_right = 440
	panel.offset_bottom = -18
	panel.custom_minimum_size = Vector2(880, 200)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	_name_label = UiTheme.label("", "HeadingLabel", 24)
	box.add_child(_name_label)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(820, 0)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_font_size_override("normal_font_size", 21)
	_text.add_theme_font_size_override("bold_font_size", 21)
	_text.add_theme_font_override("bold_font", UiTheme.body_bold)
	_text.add_theme_color_override("default_color", UiTheme.INK)
	box.add_child(_text)
	_choices = VBoxContainer.new()
	_choices.add_theme_constant_override("separation", 6)
	box.add_child(_choices)
	_hint = UiTheme.label("▼  E · Espaço · clique", "MutedLabel", 14)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	box.add_child(_hint)

	# Slide the portraits in.
	_player_art.position.x -= 300
	_npc_art.position.x += 300
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_player_art, "position:x", _player_art.position.x + 300, 0.3)
	tw.tween_property(_npc_art, "position:x", _npc_art.position.x - 300, 0.3)


func _show(key: String) -> void:
	_node_key = key
	_node = _dialogue.get("nodes", {}).get(key, {})
	if _node.is_empty():
		_close()
		return
	var speaker: String = _node.get("speaker", "")
	var is_player := speaker == "player"
	_name_label.text = _player_name if is_player else str(DialogueData.character(speaker).get("name", speaker))
	_name_label.add_theme_color_override("font_color", UiTheme.CYAN if is_player else Color("f2d8a7"))
	_player_art.modulate = LIT if is_player else DIM
	_npc_art.modulate = Npc.SPRITE_TINT if not is_player else DIM * Npc.SPRITE_TINT

	_text.text = DialogueData.format_text(str(_node.get("text", "")), _player_name)
	_text.visible_characters = 0
	_typing = true
	for child in _choices.get_children():
		child.queue_free()
	_hint.visible = false

	# Effects happen when the line is shown, so leaving early never loses them.
	for flag in _node.get("set_flags", []):
		SaveManager.set_flag(flag)
	if _node.has("give_tokens"):
		SaveManager.add_tokens(int(_node["give_tokens"]))
	if _node.has("give_weights"):
		var p: Dictionary = SaveManager.data["player"]
		SkillTree.ensure(p)
		p["weights"] = int(p["weights"]) + int(_node["give_weights"])
		_note("◆ Recebeu", "+%d Peso para a Rede Neural (N)" % int(_node["give_weights"]))
	if _node.has("give_items"):
		_note("◆ Recebeu", ItemData.give(_node["give_items"]))
	var new_pages := CodexData.unlock_terms(str(_node.get("text", "")))
	if not new_pages.is_empty():
		_note_codex(new_pages)


func _note_codex(titles: Array) -> void:
	_note("◆ Novo no Códex", ", ".join(titles))


## Note in the top-right corner ("New in the Códex", "Received ...").
func _note(title: String, text: String) -> void:
	if _codex_note:
		_codex_note.queue_free()
	_codex_note = PanelContainer.new()
	_codex_note.theme_type_variation = "GlowPanel"
	_codex_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	_codex_note.add_child(v)
	v.add_child(UiTheme.label(title, "AccentLabel", 16))
	v.add_child(UiTheme.label(text, "", 18))
	_codex_note.position = Vector2(1280 - 40, 24)
	_root.add_child(_codex_note)
	await get_tree().process_frame
	if not is_instance_valid(_codex_note):
		return
	_codex_note.position.x = 1280 - _codex_note.size.x - 24
	var note := _codex_note
	var tw := note.create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(note, "modulate:a", 0.0, 0.6)
	tw.tween_callback(note.queue_free)


func _process(delta: float) -> void:
	if not _typing:
		return
	_text.visible_characters += maxi(1, int(CHARS_PER_SECOND * delta + 0.5))
	if _text.visible_characters >= _text.get_total_character_count():
		_finish_typing()


func _finish_typing() -> void:
	_typing = false
	_text.visible_characters = -1
	var choices: Array = _node.get("choices", [])
	if choices.is_empty():
		_hint.text = "▼  E · Espaço · clique" if not _node.get("end", false) else "■  E · Espaço · clique para fechar"
		_hint.visible = true
		return
	for i in choices.size():
		var b := UiTheme.button("%d.  %s" % [i + 1, choices[i]["text"]], "ChipButton")
		b.custom_minimum_size = Vector2(0, 40)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_choose.bind(choices[i]))
		_choices.add_child(b)
	_choices.get_child(0).grab_focus()


func _choose(choice: Dictionary) -> void:
	if choice.has("correct"):
		QuestData.record_answer("%s/%s" % [_dialogue_id, _node_key], bool(choice["correct"]))
	_show(choice["next"])


func _advance() -> void:
	if _typing:
		_finish_typing()
	elif not _node.get("choices", []).is_empty():
		return  # waiting for a choice
	elif _node.get("end", false) or not _node.has("next"):
		_close()
	else:
		_show(_node["next"])


func _close() -> void:
	set_process(false)
	SaveManager.save_game()
	finished.emit()
	queue_free()


func _on_root_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_advance()
	elif event is InputEventKey and event.pressed and not event.echo:
		# Number keys pick a choice.
		var n: int = event.physical_keycode - KEY_1
		if n >= 0 and n < _choices.get_child_count() and not _typing:
			get_viewport().set_input_as_handled()
			(_choices.get_child(n) as Button).pressed.emit()
