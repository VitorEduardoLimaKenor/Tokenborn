extends Node
## Player settings (fullscreen, volume), stored in user://settings.cfg.

const PATH := "user://settings.cfg"

var fullscreen := false
var volume := 0.8  # 0.0 to 1.0


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		fullscreen = cfg.get_value("video", "fullscreen", false)
		volume = cfg.get_value("audio", "volume", 0.8)
	apply()


func apply() -> void:
	# The browser decides fullscreen for web builds; only toggle it on desktop.
	if not OS.has_feature("web"):
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("audio", "volume", volume)
	cfg.save(PATH)
