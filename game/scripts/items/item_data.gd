class_name ItemData
extends RefCounted
## Items, equipment and inventory (data/items.json).
##
## In the save, the player has:
##   "inventory": {item id: quantity}        items carried (equipped ones are not counted here)
##   "equipment": {slot id: item id or ""}   slots: core (Núcleo), layer (Camada), filter (Filtro), module (Módulo)
## Equipment adds its "bonus" to the attributes; consumables apply their "effect" (hp, context).

const DATA_PATH := "res://data/items.json"
const ATTRIBUTES := ["precision", "generalization", "robustness", "context"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
		_data = parsed if parsed is Dictionary else {"items": [], "slots": [], "rarities": []}
	return _data


static func items() -> Array:
	return data().get("items", [])


static func item(id: String) -> Dictionary:
	for it in items():
		if it["id"] == id:
			return it
	return {}


static func slots() -> Array:
	return data().get("slots", [])


static func slot_name(slot: String) -> String:
	for s in slots():
		if s["id"] == slot:
			return s["name"]
	return slot


static func rarity(id: String) -> Dictionary:
	for r in data().get("rarities", []):
		if r["id"] == id:
			return r
	return {"name": id, "color": "#ffffff"}


static func rarity_color(it: Dictionary) -> Color:
	return Color(rarity(it.get("rarity", "common"))["color"])


## "+2 Precisão, +1 Robustez"
static func bonus_text(it: Dictionary) -> String:
	var parts: Array[String] = []
	var names := {}
	for a in CharacterData.attribute_rules().get("list", []):
		names[a["id"]] = a["name"]
	for key in it.get("bonus", {}):
		parts.append("+%d %s" % [int(it["bonus"][key]), names.get(key, key)])
	for key in it.get("effect", {}):
		parts.append("+%d %s" % [int(it["effect"][key]), "Vida" if key == "hp" else "Contexto"])
	return ", ".join(parts)


# ---------- Player inventory and equipment ----------

## Gives a new character (or an old save without items) the starting kit.
static func ensure_kit(player: Dictionary) -> void:
	if player.has("inventory") and player.has("equipment"):
		return
	var kit: Dictionary = data().get("starting_kit", {})
	var equipment := {}
	for s in slots():
		equipment[s["id"]] = ""
	for slot in kit.get("equipment", {}):
		equipment[slot] = kit["equipment"][slot]
	var weapon: String = kit.get("weapon_by_appearance", {}).get(player.get("appearance", {}).get("weapon", "blade"), "")
	if weapon != "":
		equipment[item(weapon).get("slot", "core")] = weapon
	player["equipment"] = equipment
	player["inventory"] = kit.get("inventory", {}).duplicate()


static func count(player: Dictionary, id: String) -> int:
	return int(player.get("inventory", {}).get(id, 0))


static func add(player: Dictionary, id: String, qty := 1) -> void:
	if item(id).is_empty() or qty <= 0:
		return
	ensure_kit(player)
	player["inventory"][id] = count(player, id) + qty


static func remove(player: Dictionary, id: String, qty := 1) -> bool:
	if count(player, id) < qty:
		return false
	var left := count(player, id) - qty
	if left > 0:
		player["inventory"][id] = left
	else:
		player["inventory"].erase(id)
	return true


static func equipped(player: Dictionary, slot: String) -> String:
	return str(player.get("equipment", {}).get(slot, ""))


## Moves an item from the inventory to its slot; whatever was there goes back to the inventory.
static func equip(player: Dictionary, id: String) -> bool:
	var it := item(id)
	if it.get("type") != "equipment" or not remove(player, id):
		return false
	var slot: String = it["slot"]
	var old := equipped(player, slot)
	if old != "":
		add(player, old)
	player["equipment"][slot] = id
	clamp_resources(player)
	return true


static func unequip(player: Dictionary, slot: String) -> bool:
	var old := equipped(player, slot)
	if old == "":
		return false
	player["equipment"][slot] = ""
	add(player, old)
	clamp_resources(player)
	return true


## Applies a consumable outside battle. Returns false if it would do nothing.
static func use(player: Dictionary, id: String) -> bool:
	var it := item(id)
	if it.get("type") != "consumable" or count(player, id) <= 0:
		return false
	var stats := stats_for(player)
	var effect: Dictionary = it.get("effect", {})
	var hp := int(player.get("hp", stats.max_hp))
	var ctx := int(player.get("context", stats.max_context))
	if (not effect.has("hp") or hp >= stats.max_hp) and (not effect.has("context") or ctx >= stats.max_context):
		return false
	remove(player, id)
	player["hp"] = mini(hp + int(effect.get("hp", 0)), stats.max_hp)
	player["context"] = mini(ctx + int(effect.get("context", 0)), stats.max_context)
	return true


## Attributes with the equipment and Rede Neural bonuses added.
static func total_attributes(player: Dictionary) -> Dictionary:
	var total: Dictionary = player.get("attributes", {}).duplicate()
	var tree := SkillTree.attribute_bonus(player)
	for key in tree:
		total[key] = int(total.get(key, 0)) + int(tree[key])
	for slot in player.get("equipment", {}):
		var id: String = player["equipment"][slot]
		for key in item(id).get("bonus", {}):
			total[key] = int(total.get(key, 0)) + int(item(id)["bonus"][key])
	return total


static func bonus_of(player: Dictionary, attribute: String) -> int:
	return int(total_attributes(player).get(attribute, 0)) - int(player.get("attributes", {}).get(attribute, 0))


static func stats_for(player: Dictionary) -> Dictionary:
	var stats := CharacterData.derived_stats(total_attributes(player))
	stats["max_context"] = int(stats["max_context"]) + int(SkillTree.sum(player, "max_context"))
	return stats


## Keeps current Vida/Contexto within the maximums after equipment changes.
static func clamp_resources(player: Dictionary) -> void:
	var stats := stats_for(player)
	player["hp"] = mini(int(player.get("hp", stats.max_hp)), stats.max_hp)
	player["context"] = mini(int(player.get("context", stats.max_context)), stats.max_context)


## Gives a list of [{"id", "qty"}] to the current player and returns "Pão de Pascoal ×2, ...".
static func give(list: Array) -> String:
	var player: Dictionary = SaveManager.data.get("player", {})
	var names: Array[String] = []
	for entry in list:
		var qty := int(entry.get("qty", 1))
		add(player, entry["id"], qty)
		names.append(item(entry["id"]).get("name", entry["id"]) + (" ×%d" % qty if qty > 1 else ""))
	return ", ".join(names)
