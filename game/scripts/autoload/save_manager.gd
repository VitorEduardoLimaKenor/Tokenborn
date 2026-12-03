extends Node
## Two save slots stored as JSON in user:// (IndexedDB on the web build).
##
## Save format (version 1):
## {
##   "version": 1, "created_at": unix, "updated_at": unix, "play_time": seconds,
##   "player": {"name", "appearance": {...}, "attributes": {...}, "level", "xp", "tokens"},
##   "location": {"area": "babbagem", "label": "Babbagem"},
##   "progress": {}
## }

const SLOT_COUNT := 2
const SAVE_VERSION := 1

## Slot picked on the slots screen; the game is saved there once the character exists.
var pending_slot := 0
## Slot of the game being played (0 = none).
var current_slot := 0
## Data of the game being played.
var data: Dictionary = {}

## Tests and screenshots point this elsewhere so they never touch the player's saves.
var path_prefix := "user://save_slot_"

var _session_start_ms := 0


func slot_path(slot: int) -> String:
	return "%s%d.json" % [path_prefix, slot]


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


## Returns the slot's data, or {} when it is empty or unreadable.
func read_slot(slot: int) -> Dictionary:
	if not has_save(slot):
		return {}
	var file := FileAccess.open(slot_path(slot), FileAccess.READ)
	if file == null:
		push_warning("Não foi possível abrir o save %d: %s" % [slot, error_string(FileAccess.get_open_error())])
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and parsed.has("player"):
		return parsed
	push_warning("Save %d corrompido ou em formato desconhecido." % slot)
	return {}


func new_game(slot: int, player: Dictionary) -> bool:
	var now := Time.get_unix_time_from_system()
	data = {
		"version": SAVE_VERSION,
		"created_at": now,
		"updated_at": now,
		"play_time": 0.0,
		"player": player,
		"location": {"area": "babbagem", "label": "Babbagem"},
		"progress": {},
	}
	current_slot = slot
	_session_start_ms = Time.get_ticks_msec()
	return save_game()


func load_game(slot: int) -> bool:
	var loaded := read_slot(slot)
	if loaded.is_empty():
		return false
	data = loaded
	ItemData.ensure_kit(data["player"])  # saves made before items existed
	SkillTree.ensure(data["player"])     # ...or before the Rede Neural
	current_slot = slot
	_session_start_ms = Time.get_ticks_msec()
	return true


func save_game() -> bool:
	if current_slot == 0 or data.is_empty():
		return false
	var now_ms := Time.get_ticks_msec()
	data["play_time"] = float(data.get("play_time", 0.0)) + (now_ms - _session_start_ms) / 1000.0
	_session_start_ms = now_ms
	data["updated_at"] = Time.get_unix_time_from_system()
	var file := FileAccess.open(slot_path(current_slot), FileAccess.WRITE)
	if file == null:
		push_error("Não foi possível salvar no slot %d: %s" % [current_slot, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "  "))
	return true


func delete_slot(slot: int) -> void:
	if has_save(slot):
		DirAccess.remove_absolute(slot_path(slot))
	if slot == current_slot:
		current_slot = 0
		data = {}


# ---------- Formatting for the slots screen ----------

static func format_play_time(seconds: float) -> String:
	var total := int(seconds)
	return "%dh %02dmin" % [total / 3600, (total % 3600) / 60]


## Unix time -> "03/12/2026 14:32" in the player's local time zone.
static func format_date(unix_time: float) -> String:
	var bias_minutes: int = Time.get_time_zone_from_system().get("bias", 0)
	var d := Time.get_datetime_dict_from_unix_time(int(unix_time) + bias_minutes * 60)
	return "%02d/%02d/%d %02d:%02d" % [d.day, d.month, d.year, d.hour, d.minute]


# ---------- Story progress (flags) and tokens ----------

func has_flag(flag: String) -> bool:
	return data.get("progress", {}).get("flags", {}).has(flag)


func set_flag(flag: String) -> void:
	if not data.has("progress"):
		data["progress"] = {}
	if not data["progress"].has("flags"):
		data["progress"]["flags"] = {}
	data["progress"]["flags"][flag] = true


func add_tokens(amount: int) -> void:
	if data.has("player"):
		data["player"]["tokens"] = int(data["player"].get("tokens", 0)) + amount
