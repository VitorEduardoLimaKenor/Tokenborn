class_name CodexData
extends RefCounted
## The Códex: an encyclopedia of AI concepts, characters and places (data/codex.json).
## Pages unlock as they appear in the game:
##   - a *highlighted term* in a dialogue line unlocks the page that lists it in "terms";
##   - talking to a character unlocks "char_<character id>";
##   - entering an area unlocks "place_<area id>".
## Progress is saved in the slot under progress.codex = {page id: {"read": bool}}.

const DATA_PATH := "res://data/codex.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
		_data = parsed if parsed is Dictionary else {"categories": [], "entries": []}
	return _data


static func entries() -> Array:
	return data().get("entries", [])


static func categories() -> Array:
	return data().get("categories", [])


static func entry(id: String) -> Dictionary:
	for e in entries():
		if e["id"] == id:
			return e
	return {}


static func entries_in(category: String) -> Array:
	return entries().filter(func(e): return e.get("category") == category)


## Page id for a highlighted term ("" if no page lists it).
static func id_for_term(term: String) -> String:
	var key := term.strip_edges().to_lower()
	for e in entries():
		for t in e.get("terms", []):
			if str(t).to_lower() == key:
				return e["id"]
	return ""


## The *terms* written in a dialogue text.
static func terms_in(text: String) -> Array[String]:
	var result: Array[String] = []
	var parts := text.split("*")
	for i in range(1, parts.size(), 2):
		result.append(parts[i])
	return result


# ---------- Progress (in the save) ----------

static func _progress() -> Dictionary:
	if not SaveManager.data.has("progress"):
		SaveManager.data["progress"] = {}
	if not SaveManager.data["progress"].has("codex"):
		SaveManager.data["progress"]["codex"] = {}
	return SaveManager.data["progress"]["codex"]


static func is_unlocked(id: String) -> bool:
	return _progress().has(id)


static func is_read(id: String) -> bool:
	return bool(_progress().get(id, {}).get("read", false))


## Unlocks a page. Returns true when it was new.
static func unlock(id: String) -> bool:
	if id == "" or entry(id).is_empty() or is_unlocked(id):
		return false
	_progress()[id] = {"read": false}
	return true


static func mark_read(id: String) -> void:
	if is_unlocked(id):
		_progress()[id]["read"] = true


## Unlocks the pages of every *term* in the text. Returns the titles that were new.
static func unlock_terms(text: String) -> Array[String]:
	var titles: Array[String] = []
	for term in terms_in(text):
		var id := id_for_term(term)
		if unlock(id):
			titles.append(entry(id)["title"])
	return titles


static func unlocked_count() -> int:
	return entries().filter(func(e): return is_unlocked(e["id"])).size()


static func unread_count() -> int:
	return entries().filter(func(e): return is_unlocked(e["id"]) and not is_read(e["id"])).size()
