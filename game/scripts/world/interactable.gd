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
var _sprite: Sprite2D

const CHEST := "res://assets/sprites/objects/chest.png"
const CHEST_OPEN := "res://assets/sprites/objects/chest_open.png"
const CHEST_STANDIN := "res://assets/sprites/objects/crates.png"      # until the chest art exists
const RECORD := "res://assets/sprites/objects/registro.png"
const LOST_ITEM := "res://assets/sprites/objects/lost_card.png"
const RECORD_STANDIN := "res://assets/sprites/objects/registro_standin.png"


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
	_sprite = Sprite2D.new()
	_sprite.self_modulate = Npc.SPRITE_TINT
	_visual.add_child(_sprite)
	_update_sprite()
	_visual.draw.connect(_draw_sparkle)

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


## Painted sprite for the current state (closed/open chest, record, item on the ground).
func _texture_path() -> String:
	if data.has("sprite"):
		return data["sprite"]
	match data.get("kind", ""):
		"chest":
			if is_done() and ResourceLoader.exists(CHEST_OPEN):
				return CHEST_OPEN
			return CHEST if ResourceLoader.exists(CHEST) else CHEST_STANDIN
		"registro":
			return RECORD if ResourceLoader.exists(RECORD) else RECORD_STANDIN
		"pickup":
			return LOST_ITEM if ResourceLoader.exists(LOST_ITEM) else ""
	return ""


func _update_sprite() -> void:
	var path := _texture_path()
	if path == "" or not ResourceLoader.exists(path):
		_sprite.texture = null
		return
	_sprite.texture = load(path)
	var h := float(data.get("height", 34)) * _art_scale
	_sprite.scale = Vector2.ONE * (h / _sprite.texture.get_height())
	_sprite.offset = Vector2(0, -_sprite.texture.get_height() / 2.0)
	# An opened stand-in chest (no open art yet) just looks emptier.
	var opened_standin: bool = data.get("kind", "") == "chest" and is_done() and path != CHEST_OPEN
	_sprite.modulate = Color(0.6, 0.6, 0.65) if opened_standin else Color.WHITE


## Called by the area after using it (e.g. the chest is now open).
func refresh() -> void:
	_update_sprite()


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


## A soft glow of data where something can be found (and the only visual while a record or
## item has no art yet), plus a twinkle over things still waiting to be used.
func _draw_sparkle() -> void:
	if _visual.modulate.a <= 0.01:
		return
	var glow := 0.5 + 0.5 * sin(_t * 3.0)
	var h := float(data.get("height", 34)) * _art_scale
	var no_art := _sprite.texture == null
	if no_art and not (is_done() and data.get("kind", "") == "pickup"):
		var c := Vector2(0, -h * 0.35)
		for i in 4:
			_visual.draw_circle(c, h * (0.45 - i * 0.1), Color(UiTheme.CYAN, 0.06 + 0.04 * glow))
		for i in 5:
			var a := _t * 0.8 + i * TAU / 5.0
			var p := c + Vector2(cos(a) * h * 0.25, sin(a) * h * 0.1 - fmod(_t * 12.0 + i * 9.0, h * 0.5))
			_visual.draw_circle(p, 1.8, Color(0.75, 1.0, 0.98, 0.8))
	if is_done() or data.get("kind", "") == "registro":
		return
	var p2 := Vector2(sin(_t * 1.3) * h * 0.25, -h * (0.9 + 0.1 * cos(_t * 1.9)))
	var s := (3.0 + glow * 4.0) * minf(_art_scale, 1.6)
	_visual.draw_line(p2 - Vector2(s, 0), p2 + Vector2(s, 0), Color(1, 1, 1, 0.85), 1.5, true)
	_visual.draw_line(p2 - Vector2(0, s * 1.4), p2 + Vector2(0, s * 1.4), Color(1, 1, 1, 0.85), 1.5, true)


## Height of the drawn thing in world pixels (for the covering check).
func body_size() -> Vector2:
	return Vector2(40, float(data.get("height", 34)) * _art_scale)
