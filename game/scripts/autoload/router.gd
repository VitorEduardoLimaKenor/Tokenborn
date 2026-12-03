extends CanvasLayer
## Changes scenes with a short fade to black.

const SCENES := {
	"title": "res://scenes/ui/title_screen.tscn",
	"slots": "res://scenes/ui/save_slots.tscn",
	"creation": "res://scenes/ui/character_creation.tscn",
	"babbagem": "res://scenes/world/babbagem.tscn",
	"battle": "res://scenes/battle/battle.tscn",
	"grota_gigo": "res://scenes/world/grota_gigo.tscn",
	"rio": "res://scenes/world/rio.tscn",
	"brejo": "res://scenes/world/brejo.tscn",
	"hollerith": "res://scenes/world/hollerith.tscn",
	"act1_end": "res://scenes/ui/act1_end.tscn",
}
const FADE_TIME := 0.25

var _fade: ColorRect
var _busy := false


func _ready() -> void:
	layer = 100
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func go(scene_key: String) -> void:
	if _busy or not SCENES.has(scene_key):
		return
	_busy = true
	Music.play_for_scene(scene_key)
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var out := create_tween()
	out.tween_property(_fade, "color:a", 1.0, FADE_TIME)
	await out.finished
	get_tree().change_scene_to_file(SCENES[scene_key])
	await get_tree().process_frame
	var back := create_tween()
	back.tween_property(_fade, "color:a", 0.0, FADE_TIME)
	await back.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
