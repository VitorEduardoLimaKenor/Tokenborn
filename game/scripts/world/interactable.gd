class_name Interactable
extends Node2D
## Something to interact with on the map ("interactables" in the area JSON):
##   kind "chest"    a chest with loot (items, tokens), opened once per save
##   kind "registro" a lore record: shows its text and unlocks its Códex page
##   kind "pickup"   a small glowing thing on the ground (e.g. a lost punched card)
##   kind "switch"   something to push/pull that sets a flag (opens a secret passage)
## "hidden": true  -> invisible until the player comes close ("reveal_radius"),
##                   then it appears with a sparkle: a secret found.
## Every interactable has an "id"; it is done once the flag "used_<area>_<id>" is set.

signal revealed(node: Interactable)

const DEFAULT_REVEAL := 150.0

var data: Dictionary = {}
var flag := ""
var secret := false
var _visual: Node2D
var _hint: Label
var _t := 0.0
var _is_revealed := true
var _art_scale := 1.0


func setup(entry: Dictionary, area_id: String, art_scale: float) -> void:
	data = entry
	_art_scale = art_scale
	name = str(entry.get("id", "Interactable"))
	flag = "used_%s_%s" % [area_id, entry.get("id", "")]
	position = Vector2(entry["pos"][0], entry["pos"][1]) * art_scale
	secret = bool(entry.get("hidden", false)) and not is_done()
	_is_revealed = not secret

	_visual = Node2D.new()
	add_child(_visual)
	var sprite_path: String = entry.get("sprite", "")
	if sprite_path == "":
		sprite_path = {"chest": "res://assets/sprites/objects/chest.png",
			"registro": "res://assets/sprites/objects/registro.png"}.get(entry.get("kind", ""), "")
	if sprite_path != "" and ResourceLoader.exists(sprite_path):
		var s := Sprite2D.new()
		s.texture = load(sprite_path)
		var h := float(entry.get("height", 34)) * art_scale
		s.scale = Vector2.ONE * (h / s.texture.get_height())
		s.offset = Vector2(0, -s.texture.get_height() / 2.0)
		s.self_modulate = Npc.SPRITE_TINT
		_visual.add_child(s)
	_visual.draw.connect(_draw_fallback)

	if entry.get("kind", "") in ["chest", "registro", "switch"] and not entry.get("walk_through", false):
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(26, 12) * art_scale
		shape.shape = rect
		shape.position = Vector2(0, -6) * art_scale
		body.add_child(shape)
		add_child(body)

	_hint = UiTheme.label(_hint_text(), "AccentLabel", 15)
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_hint.add_theme_constant_override("outline_size", 5)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.size = Vector2(200, 24)
	_hint.position = Vector2(-100, -float(entry.get("height", 34)) * art_scale - 30)
	_hint.visible = false
	_hint.z_index = 20
	add_child(_hint)

	if secret:
		_visual.modulate.a = 0.0
	if is_done() and entry.get("kind", "") == "pickup":
		visible = false


func _hint_text() -> String:
	match data.get("kind", ""):
		"chest":
			return "E · Abrir"
		"registro":
			return "E · Ler registro"
		"pickup":
			return "E · Pegar"
		"switch":
			return "E · " + str(data.get("verb", "Empurrar"))
	return "E · Usar"


func is_done() -> bool:
	return SaveManager.has_flag(flag)


func is_revealed() -> bool:
	return _is_revealed


## Usable right now (revealed, and not used yet, except records that can be re-read).
func can_use() -> bool:
	if not _is_revealed or not visible:
		return false
	return data.get("kind", "") == "registro" or not is_done()


func set_interact_hint(on: bool) -> void:
	_hint.visible = on


## Called every frame by the area with the distance to the player.
func update_reveal(distance: float) -> void:
	if _is_revealed:
		return
	if distance <= float(data.get("reveal_radius", DEFAULT_REVEAL)):
		_is_revealed = true
		create_tween().tween_property(_visual, "modulate:a", 1.0, 0.6)
		revealed.emit(self)


func _process(delta: float) -> void:
	_t += delta
	_visual.queue_redraw()


func _draw_fallback() -> void:
	var a := _visual.modulate.a
	if a <= 0.01:
		return
	var kind: String = data.get("kind", "")
	var done := is_done()
	var glow := 0.5 + 0.5 * sin(_t * 3.0)
	if kind == "pickup":
		# A glowing card/shard on the ground.
		var c := Color(UiTheme.CYAN, 0.25 + 0.25 * glow)
		_visual.draw_circle(Vector2(0, -6), 16 + glow * 6, c)
		_visual.draw_rect(Rect2(-7, -16, 14, 18), Color("e6dcc4"))
		for i in 3:
			_visual.draw_rect(Rect2(-4 + i * 3, -12 + i * 4, 2, 2), Color("2a2018"))
		_visual.draw_rect(Rect2(-7, -16, 14, 18), UiTheme.CYAN, false, 1.5)
	elif kind == "switch" and _visual.get_child_count() == 0:
		var col := Color("6b7d8c") if not done else Color(UiTheme.CYAN, 0.8)
		_visual.draw_rect(Rect2(-12, -10, 24, 10), Color("3a4652"))
		_visual.draw_line(Vector2(0, -8), Vector2(10 if done else -10, -30), col, 4.0, true)
		_visual.draw_circle(Vector2(10 if done else -10, -30), 5, col)
	elif _visual.get_child_count() == 0 and kind == "chest":
		_visual.draw_rect(Rect2(-16, -22, 32, 22), Color("4a3524"))
		_visual.draw_rect(Rect2(-16, -22, 32, 22), Color("1a120c"), false, 2.0)
		_visual.draw_rect(Rect2(-16, -14, 32, 3), Color("8a8f96"))
		if not done:
			_visual.draw_line(Vector2(-12, -14), Vector2(12, -14), Color(UiTheme.CYAN, 0.6 + 0.4 * glow), 2.0)
	elif _visual.get_child_count() == 0 and kind == "registro":
		_visual.draw_rect(Rect2(-10, -26, 20, 26), Color("4b5560"))
		_visual.draw_rect(Rect2(-8, -34, 16, 10), Color(UiTheme.CYAN, 0.6 + 0.3 * glow))
	# Sparkle on things still to be found/used.
	if not done and kind != "registro":
		var p := Vector2(sin(_t * 1.7) * 10, -30 - cos(_t * 2.3) * 6) * _art_scale * 0.7
		var s := 3.0 + glow * 3.0
		_visual.draw_line(p - Vector2(s, 0), p + Vector2(s, 0), Color(1, 1, 1, 0.9), 1.5)
		_visual.draw_line(p - Vector2(0, s), p + Vector2(0, s), Color(1, 1, 1, 0.9), 1.5)


## Height of the drawn thing in world pixels (for the covering check).
func body_size() -> Vector2:
	return Vector2(40, float(data.get("height", 34)) * _art_scale)
