class_name CharacterData
extends RefCounted
## Reads data/character_creation.json and computes the player's derived stats.

const DATA_PATH := "res://data/character_creation.json"

static var _cache: Dictionary = {}


static func config() -> Dictionary:
	if _cache.is_empty():
		var file := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
		if parsed is Dictionary:
			_cache = parsed
		else:
			push_error("Falha ao ler %s" % DATA_PATH)
	return _cache


## Options of one appearance category ("cloak", "light", "mask", "weapon").
static func options(category: String) -> Array:
	return config().get("appearance", {}).get(category, {}).get("options", [])


static func option(category: String, id: String) -> Dictionary:
	for opt in options(category):
		if opt.get("id") == id:
			return opt
	var all := options(category)
	return all[0] if not all.is_empty() else {}


static func color_of(category: String, id: String) -> Color:
	return Color(option(category, id).get("color", "#ffffff"))


static func default_appearance() -> Dictionary:
	var result := {}
	for category in config().get("appearance", {}).keys():
		var all := options(category)
		if not all.is_empty():
			result[category] = all[0]["id"]
	return result


static func random_appearance() -> Dictionary:
	var result := {}
	for category in config().get("appearance", {}).keys():
		var all := options(category)
		if not all.is_empty():
			result[category] = all.pick_random()["id"]
	return result


static func attribute_rules() -> Dictionary:
	return config().get("attributes", {})


static func base_attributes() -> Dictionary:
	var rules := attribute_rules()
	var result := {}
	for attr in rules.get("list", []):
		result[attr["id"]] = int(rules.get("base_value", 3))
	return result


## Stats shown in character creation; battle formulas will build on these.
static func derived_stats(attributes: Dictionary) -> Dictionary:
	var precision := int(attributes.get("precision", 0))
	var generalization := int(attributes.get("generalization", 0))
	var robustness := int(attributes.get("robustness", 0))
	var context := int(attributes.get("context", 0))
	return {
		"max_hp": 60 + robustness * 10,
		"max_context": 10 + context * 5,
		"hit_chance": mini(70 + precision * 3, 99),
		"novelty_bonus": generalization * 4,
	}


static func new_player(player_name: String, appearance: Dictionary, attributes: Dictionary) -> Dictionary:
	var player := {
		"name": player_name,
		"appearance": appearance.duplicate(),
		"attributes": attributes.duplicate(),
		"level": 1,
		"xp": 0,
		"tokens": 0,
	}
	ItemData.ensure_kit(player)  # starting weapon, cloak and bread
	SkillTree.ensure(player)     # 1 Peso for the Rede Neural
	var stats := ItemData.stats_for(player)
	player["hp"] = stats["max_hp"]
	player["context"] = stats["max_context"]
	return player
