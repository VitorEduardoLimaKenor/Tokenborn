class_name SkillTree
extends RefCounted
## The "Rede Neural" skill tree (data/skill_tree.json): neurons in 3 tracks x 4 layers.
## Learning a neuron costs 1 Peso (weight). In the save, the player has:
##   "weights": unspent Pesos        "skills": [learned neuron ids]
## Effects of learned neurons: attribute bonuses, max Contexto, status resistances,
## changes to battle skills, damage bonuses and new battle skills.

const DATA_PATH := "res://data/skill_tree.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(DATA_PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
		_data = parsed if parsed is Dictionary else {"tracks": [], "neurons": [], "layers": []}
	return _data


static func neurons() -> Array:
	return data().get("neurons", [])


static func neuron(id: String) -> Dictionary:
	for n in neurons():
		if n["id"] == id:
			return n
	return {}


static func track(id: String) -> Dictionary:
	for t in data().get("tracks", []):
		if t["id"] == id:
			return t
	return {}


## Saves made before the tree existed get the Pesos they would have earned.
static func ensure(player: Dictionary) -> void:
	if not player.has("skills"):
		player["skills"] = []
	if not player.has("weights"):
		player["weights"] = int(player.get("level", 1))


static func learned(player: Dictionary) -> Array:
	return player.get("skills", [])


static func is_learned(player: Dictionary, id: String) -> bool:
	return id in learned(player)


## Missing requirements (neuron ids) for `id`.
static func missing(player: Dictionary, id: String) -> Array:
	return neuron(id).get("requires", []).filter(func(r): return not is_learned(player, r))


static func can_learn(player: Dictionary, id: String) -> bool:
	return not neuron(id).is_empty() and not is_learned(player, id) \
		and missing(player, id).is_empty() and int(player.get("weights", 0)) > 0


static func learn(player: Dictionary, id: String) -> bool:
	if not can_learn(player, id):
		return false
	player["weights"] = int(player["weights"]) - 1
	player["skills"].append(id)
	ItemData.clamp_resources(player)
	return true


# ---------- Effects ----------

static func _effects(player: Dictionary) -> Array:
	var result := []
	for id in learned(player):
		result.append(neuron(id).get("effects", {}))
	return result


static func attribute_bonus(player: Dictionary) -> Dictionary:
	var total := {}
	for e in _effects(player):
		for k in e.get("attributes", {}):
			total[k] = int(total.get(k, 0)) + int(e["attributes"][k])
	return total


static func sum(player: Dictionary, key: String) -> float:
	var total := 0.0
	for e in _effects(player):
		total += float(e.get(key, 0))
	return total


static func resist(player: Dictionary) -> Dictionary:
	var r := {}
	for e in _effects(player):
		for k in e.get("resist", {}):
			r[k] = maxf(float(r.get(k, 0.0)), float(e["resist"][k]))
	return r


static func skill_mods(player: Dictionary) -> Dictionary:
	var mods := {}
	for e in _effects(player):
		for skill_id in e.get("skill_mods", {}):
			if not mods.has(skill_id):
				mods[skill_id] = {}
			for k in e["skill_mods"][skill_id]:
				mods[skill_id][k] = float(mods[skill_id].get(k, 0)) + float(e["skill_mods"][skill_id][k])
	return mods


static func unlocked_skills(player: Dictionary) -> Array:
	var skills := []
	for e in _effects(player):
		if e.has("unlock_skill"):
			skills.append(e["unlock_skill"])
	return skills
