class_name QuestData
extends RefCounted
## Quests (data/quests.json), driven by the story flags the dialogues and battles set:
##   a quest starts when its "start_flag" is set ("" = from the beginning);
##   its current step is the first one whose "done_flag" is not set;
##   it is complete when every step is done.
## Also keeps the score of the educational questions (choices with "correct").

const DATA_PATH := "res://data/quests.json"

static var _data: Dictionary = {}


static func quests() -> Array:
	if _data.is_empty():
		var file := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
		_data = parsed if parsed is Dictionary else {"quests": []}
	return _data.get("quests", [])


static func quest(id: String) -> Dictionary:
	for q in quests():
		if q["id"] == id:
			return q
	return {}


static func is_started(q: Dictionary) -> bool:
	var flag: String = q.get("start_flag", "")
	return flag == "" or SaveManager.has_flag(flag)


## Index of the current step; steps.size() when complete; -1 when not started.
static func step_index(q: Dictionary) -> int:
	if not is_started(q):
		return -1
	var steps: Array = q.get("steps", [])
	for i in steps.size():
		if not SaveManager.has_flag(steps[i]["done_flag"]):
			return i
	return steps.size()


static func is_complete(q: Dictionary) -> bool:
	return step_index(q) >= q.get("steps", []).size()


## {quest id: step index} for every quest (to notice changes).
static func snapshot() -> Dictionary:
	var result := {}
	for q in quests():
		result[q["id"]] = step_index(q)
	return result


## Messages for what changed between two snapshots ("Nova missão", "Missão concluída"...).
static func changes(before: Dictionary, after: Dictionary) -> Array[String]:
	var notes: Array[String] = []
	for q in quests():
		var a := int(before.get(q["id"], -1))
		var b := int(after.get(q["id"], -1))
		if a == b:
			continue
		if a == -1 and b >= 0:
			notes.append("Nova missão: " + q["name"])
		elif b >= q["steps"].size():
			notes.append("Missão concluída: " + q["name"])
		else:
			notes.append("%s: %s" % [q["name"], q["steps"][b]["text"]])
	return notes


# ---------- Educational questions ----------

static func _quiz() -> Dictionary:
	if not SaveManager.data.has("progress"):
		SaveManager.data["progress"] = {}
	if not SaveManager.data["progress"].has("quiz"):
		SaveManager.data["progress"]["quiz"] = {}
	return SaveManager.data["progress"]["quiz"]


## Records the FIRST answer given to a question (key = dialogue + node).
static func record_answer(key: String, correct: bool) -> void:
	var quiz := _quiz()
	if not quiz.has(key):
		quiz[key] = correct


static func quiz_score() -> Vector2i:
	var quiz := _quiz()
	var right := 0
	for k in quiz:
		if quiz[k]:
			right += 1
	return Vector2i(right, quiz.size())
