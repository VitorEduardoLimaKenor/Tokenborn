class_name DialogueData
extends RefCounted
## Reads dialogues from data/dialogues/<id>.json and characters from data/characters.json.
##
## Dialogue format:
## {
##   "id": "pascoal",
##   "start": "a1",                                       first node
##   "start_if": [{"flag": "talked_pascoal", "node": "again"}],   first match wins;
##               a rule may also use "all": [flags set] and "none": [flags not set]
##   "nodes": {
##     "a1": {"speaker": "pascoal", "text": "...", "next": "a2"},
##     "q1": {"speaker": "...", "text": "...", "choices": [{"text": "...", "next": "x", "correct": true}]},
##     "again": {..., "repeat": true}        nothing new here (no "!" over the NPC)
##     "end": {"speaker": "...", "text": "...", "end": true,
##             "set_flags": ["talked_pascoal"], "give_tokens": 10}
##   }
## }
## In texts: {nome} is the player's name; *word* highlights an AI concept (cyan).

const DIALOGUES_DIR := "res://data/dialogues"
const CHARACTERS_PATH := "res://data/characters.json"
const TERM_COLOR := "3ff0e0"

static var _characters: Dictionary = {}


static func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
	return parsed if parsed is Dictionary else {}


static func load_dialogue(id: String) -> Dictionary:
	var d := _read_json("%s/%s.json" % [DIALOGUES_DIR, id])
	if d.is_empty():
		push_error("Diálogo não encontrado ou inválido: %s" % id)
	return d


static func characters() -> Dictionary:
	if _characters.is_empty():
		_characters = _read_json(CHARACTERS_PATH)
	return _characters


static func character(id: String) -> Dictionary:
	return characters().get(id, {"name": id, "sprite": ""})


## First node to show, given the story flags already set.
static func start_node(dialogue: Dictionary, has_flag: Callable) -> String:
	for rule in dialogue.get("start_if", []):
		if rule_matches(rule, has_flag):
			return rule["node"]
	return dialogue.get("start", "")


static func rule_matches(rule: Dictionary, has_flag: Callable) -> bool:
	if rule.has("flag") and not has_flag.call(rule["flag"]):
		return false
	for f in rule.get("all", []):
		if not has_flag.call(f):
			return false
	for f in rule.get("none", []):
		if has_flag.call(f):
			return false
	return true


## True when talking now would show something new (the start node isn't a "repeat" one).
static func has_news(dialogue_id: String, has_flag: Callable) -> bool:
	var d := load_dialogue(dialogue_id)
	var node: Dictionary = d.get("nodes", {}).get(start_node(d, has_flag), {})
	return not node.is_empty() and not node.get("repeat", false)


## Text ready for a RichTextLabel: player name filled in, *terms* highlighted, BBCode escaped.
static func format_text(text: String, player_name: String) -> String:
	var safe := text.replace("[", "[lb]").replace("{nome}", player_name)
	var out := ""
	var parts := safe.split("*")
	for i in parts.size():
		out += parts[i] if i % 2 == 0 else "[color=#%s][b]%s[/b][/color]" % [TERM_COLOR, parts[i]]
	return out


## Problems in a dialogue file (empty when it is fine). Used by the tests.
static func validate(dialogue: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var nodes: Dictionary = dialogue.get("nodes", {})
	var targets := [dialogue.get("start", "")]
	for rule in dialogue.get("start_if", []):
		targets.append(rule.get("node", ""))
	for key in nodes:
		var node: Dictionary = nodes[key]
		if not characters().has(node.get("speaker", "")):
			errors.append("%s: personagem desconhecido '%s'" % [key, node.get("speaker", "")])
		if node.get("text", "") == "":
			errors.append("%s: sem texto" % key)
		if str(node.get("text", "")).count("*") % 2 != 0:
			errors.append("%s: '*' sem par" % key)
		var exits := 0
		if node.has("next"):
			targets.append(node["next"])
			exits += 1
		for choice in node.get("choices", []):
			targets.append(choice.get("next", ""))
			exits += 1
		if node.get("end", false):
			exits += 1
		if exits == 0:
			errors.append("%s: não tem next, choices nem end" % key)
	for t in targets:
		if not nodes.has(t):
			errors.append("nó '%s' não existe" % t)
	return errors
