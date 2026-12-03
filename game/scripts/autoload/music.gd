extends Node
## Background music: the title theme in the menus, the battle theme in fights (the boss theme
## against a boss), the exploration theme in the rest of the game. Tracks loop and crossfade
## when the Router changes to a scene with a different track.
## The overall volume follows Settings.volume (master bus).

const TRACKS := {
	"title": {"path": "res://assets/audio/music/title_theme.ogg", "db": -4.0},
	"exploration": {"path": "res://assets/audio/music/exploration_theme.ogg", "db": -8.0},
	"battle": {"path": "res://assets/audio/music/battle_theme.ogg", "db": -6.0},
	"boss": {"path": "res://assets/audio/music/boss_theme.ogg", "db": -5.0},
}
# Scenes of the Router that play the title theme.
const TITLE_SCENES := ["title", "slots", "creation"]
const FADE_TIME := 1.2
const SILENT_DB := -40.0

var current := ""
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)
	# The game starts on the title screen without going through the Router.
	_start_for_current_scene.call_deferred()


func _start_for_current_scene() -> void:
	var scene := get_tree().current_scene
	if scene == null or current != "":
		return
	var path := scene.scene_file_path
	for key in TITLE_SCENES:
		if Router.SCENES[key] == path:
			play("title")
			return
	if path == Router.SCENES["battle"]:
		play(track_for("battle"))
	elif path.begins_with("res://scenes/"):
		play("exploration")


## Track for a Router scene key (for "battle", the enemies waiting in BattleScreen.pending).
static func track_for(scene_key: String) -> String:
	if scene_key in TITLE_SCENES:
		return "title"
	if scene_key == "battle":
		for kind in BattleScreen.pending.get("enemies", []):
			var info := Battle.enemy_info(str(kind))
			if info.get("boss", false):
				return "boss"
		return "battle"
	return "exploration"


func play_for_scene(scene_key: String) -> void:
	play(track_for(scene_key))


## Crossfades to the track (does nothing if it is already playing).
func play(track: String) -> void:
	if track == current or not TRACKS.has(track):
		return
	var info: Dictionary = TRACKS[track]
	if not ResourceLoader.exists(info["path"]):
		return
	current = track
	var stream: AudioStream = load(info["path"])
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	var old := _players[_active]
	_active = 1 - _active
	var new := _players[_active]
	new.stream = stream
	new.volume_db = SILENT_DB
	new.play()
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(new, "volume_db", float(info["db"]), FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if old.playing:
		_tween.tween_property(old, "volume_db", SILENT_DB, FADE_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.chain().tween_callback(old.stop)


func stop() -> void:
	current = ""
	for p in _players:
		p.stop()
