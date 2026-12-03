class_name Battle
extends RefCounted
## Turn-based battle rules, without any screen: the BattleScreen shows what this returns.
## Data in data/battle/ (skills, statuses, enemies, rules).
##
## A round: the player acts (attack, skill, item or skip) -> each enemy acts -> statuses tick,
## Contexto regenerates. Every step returns a list of events for the screen to animate:
##   {"type": "damage", "target": "player" | enemy index, "amount": n, "text": ...}
##   {"type": "miss" | "heal" | "status" | "cleanse" | "log" | "defeated", ...}

const DATA_DIR := "res://data/battle"

static var _cache: Dictionary = {}

var rng := RandomNumberGenerator.new()
var player: Dictionary = {}        # name, hp, max_hp, ctx, max_ctx, hit, novelty, robustness, statuses, attack
var enemies: Array[Dictionary] = []
var turn := 1
## Enemy kinds met for the first time in this battle (Generalização bonus applies to them).
var novel_kinds: Array[String] = []
## Tokens taken by a Raspador: given back on victory, lost on defeat.
var stolen_tokens := 0


static func table(name: String) -> Dictionary:
	if not _cache.has(name):
		var file := FileAccess.open("%s/%s.json" % [DATA_DIR, name], FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
		_cache[name] = parsed if parsed is Dictionary else {}
	return _cache[name]


static func skill(id: String) -> Dictionary:
	return table("skills").get(id, {})


static func status_info(id: String) -> Dictionary:
	return table("statuses").get(id, {})


static func enemy_info(kind: String) -> Dictionary:
	return table("enemies").get(kind, {})


static func rules() -> Dictionary:
	return table("rules")


## `save_player` is SaveManager.data.player; `kinds` the enemy kinds ("spamling", ...).
func setup(save_player: Dictionary, kinds: Array, seen_kinds: Array = []) -> void:
	var stats := ItemData.stats_for(save_player)
	var attrs := ItemData.total_attributes(save_player)
	var weapon: String = save_player.get("appearance", {}).get("weapon", "blade")
	player = {
		"name": save_player.get("name", "Lumen"),
		"hp": int(save_player.get("hp", stats.max_hp)), "max_hp": stats.max_hp,
		"ctx": int(save_player.get("context", stats.max_context)), "max_ctx": stats.max_context,
		"hit": stats.hit_chance, "novelty": stats.novelty_bonus,
		"robustness": int(attrs.get("robustness", 0)),
		"attrs": attrs, "statuses": {},
		"attack": rules().get("attack_by_weapon", {}).get(weapon, "attack_blade"),
		# Rede Neural effects
		"resist": SkillTree.resist(save_player),
		"skill_mods": SkillTree.skill_mods(save_player),
		"seen_bonus": SkillTree.sum(save_player, "seen_bonus"),
		"boss_bonus": SkillTree.sum(save_player, "boss_bonus"),
		"ctx_on_hit": int(SkillTree.sum(save_player, "ctx_on_hit")),
		"extra_skills": SkillTree.unlocked_skills(save_player),
		"equip_skills": _equipment_skills(save_player),
		"guard": 0.0,
	}
	enemies.clear()
	for kind in kinds:
		var info := enemy_info(kind)
		var e := {"kind": kind, "name": info.get("name", kind), "hp": int(info["hp"]), "max_hp": int(info["hp"]),
			"dodge": int(info.get("dodge", 0)), "accuracy": int(info.get("accuracy", 85)), "statuses": {}}
		if info.has("heads"):  # Spamhydra: cutting without cleaning grows heads
			e["heads"] = int(info["heads"]["start"])
			e["max_heads"] = int(info["heads"]["max"])
			e["regrow_heal"] = int(info["heads"].get("regrow_heal", 0))
		enemies.append(e)
		if not kind in seen_kinds and not kind in novel_kinds:
			novel_kinds.append(kind)


# ---------- Queries ----------

func player_skills() -> Array:
	return rules().get("player_skills", []) + player.get("extra_skills", []) + player.get("equip_skills", {}).keys()


## {skill id: item name} for equipped items that grant a battle skill.
static func _equipment_skills(save_player: Dictionary) -> Dictionary:
	var result := {}
	for slot in save_player.get("equipment", {}):
		var it := ItemData.item(str(save_player["equipment"][slot]))
		if it.has("skill"):
			result[it["skill"]] = it["name"]
	return result


## Where a skill comes from, shown on its card: "Básica", "Rede Neural" or the item name.
func skill_source(skill_id: String) -> String:
	if player.get("equip_skills", {}).has(skill_id):
		return player["equip_skills"][skill_id]
	if skill_id in player.get("extra_skills", []):
		return "Rede Neural"
	return "Básica"


## Fleeing: impossible against bosses; otherwise a chance (enemies act if it fails).
func can_flee() -> bool:
	for e in enemies:
		var info := enemy_info(e["kind"])
		if info.get("boss", false) or info.get("miniboss", false):
			return false
	return true


func try_flee() -> bool:
	return can_flee() and rng.randf() < float(rules().get("flee_chance", 0.7))


## The skill as this player uses it (Rede Neural changes applied: cost, heal...).
func skill_for(skill_id: String) -> Dictionary:
	var s := skill(skill_id).duplicate()
	var mods: Dictionary = player.get("skill_mods", {}).get(skill_id, {})
	if mods.has("cost"):
		s["cost"] = maxi(0, int(s.get("cost", 0)) + int(mods["cost"]))
	if mods.has("heal"):
		s["heal"] = int(s.get("heal", 0)) + int(mods["heal"])
	return s


func can_use(skill_id: String) -> bool:
	return int(skill_for(skill_id).get("cost", 0)) <= int(player["ctx"])


func alive_enemies() -> Array[int]:
	var result: Array[int] = []
	for i in enemies.size():
		if enemies[i]["hp"] > 0:
			result.append(i)
	return result


func is_over() -> bool:
	return player["hp"] <= 0 or alive_enemies().is_empty()


func won() -> bool:
	return alive_enemies().is_empty() and player["hp"] > 0


func player_hit_chance(target: int) -> int:
	var chance := int(player["hit"]) - int(enemies[target]["dodge"])
	if player["statuses"].has("bias"):
		chance -= int(rules().get("bias_hit_penalty", 25))
	return clampi(chance, 5, 99)


# ---------- Player actions ----------

func use_skill(skill_id: String, target: int) -> Array[Dictionary]:
	var s := skill_for(skill_id)
	var events: Array[Dictionary] = []
	if not can_use(skill_id):
		return events
	player["ctx"] -= int(s.get("cost", 0))
	events.append({"type": "log", "text": "%s usou %s." % [player["name"], s["name"]]})
	for status in s.get("cleanse", []):
		if player["statuses"].erase(status):
			events.append({"type": "cleanse", "target": "player", "status": status,
				"text": "%s foi removido." % status_info(status).get("name", status)})
	if s.has("heal"):
		var before: int = player["hp"]
		player["hp"] = mini(player["hp"] + int(s["heal"]), player["max_hp"])
		events.append({"type": "heal", "target": "player", "amount": player["hp"] - before})
	if s.has("power"):
		for h in int(s.get("hits", 1)):
			if alive_enemies().is_empty():
				break
			events.append_array(_player_strike(s, target))
	if s.has("guard"):
		player["guard"] = float(s["guard"])
		events.append({"type": "log", "text": "%s ergueu um filtro: metade do dano será bloqueada." % player["name"]})
	if s.has("ctx_gain"):
		player["ctx"] = mini(player["ctx"] + int(s["ctx_gain"]), player["max_ctx"])
		events.append({"type": "log", "text": "+%d Contexto." % int(s["ctx_gain"])})
	return events


func attack(target: int) -> Array[Dictionary]:
	return use_skill(player["attack"], target)


## Uses a consumable from the save's inventory. Returns [] if it can't be used.
func use_item(save_player: Dictionary, item_id: String) -> Array[Dictionary]:
	var it := ItemData.item(item_id)
	if it.get("type") != "consumable" or ItemData.count(save_player, item_id) <= 0:
		return []
	ItemData.remove(save_player, item_id)
	var events: Array[Dictionary] = [{"type": "log", "text": "%s usou %s." % [player["name"], it["name"]]}]
	var effect: Dictionary = it.get("effect", {})
	if effect.has("hp"):
		var before: int = player["hp"]
		player["hp"] = mini(player["hp"] + int(effect["hp"]), player["max_hp"])
		events.append({"type": "heal", "target": "player", "amount": player["hp"] - before})
	if effect.has("context"):
		player["ctx"] = mini(player["ctx"] + int(effect["context"]), player["max_ctx"])
		events.append({"type": "log", "text": "+%d Contexto." % int(effect["context"])})
	return events


func skip_turn() -> Array[Dictionary]:
	var gain := int(rules().get("skip_turn_context", 8))
	player["ctx"] = mini(player["ctx"] + gain, player["max_ctx"])
	return [{"type": "log", "text": "%s reorganiza a memória: +%d Contexto." % [player["name"], gain]}]


func _player_strike(s: Dictionary, target: int) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if target < 0 or target >= enemies.size() or enemies[target]["hp"] <= 0:
		var alive := alive_enemies()
		if alive.is_empty():
			return events
		target = alive[0]
	var sure: bool = s.get("never_miss", false)
	# Hallucination: the strike may go to a mirage.
	if not sure and player["statuses"].has("hallucination") and rng.randf() < float(rules().get("mirage_chance", 0.4)):
		# The mirage hits back: part of the blow comes back on the player ("mirage_self_damage").
		var pw: Array = s.get("power", [0, 0])
		var self_dmg := roundi(rng.randi_range(int(pw[0]), int(pw[1])) * float(rules().get("mirage_self_damage", 0.0))) if pw.size() == 2 else 0
		if self_dmg > 0:
			player["hp"] = maxi(player["hp"] - self_dmg, 0)
			events.append({"type": "miss", "target": target, "text": "Alucinação! %s atacou uma miragem e se feriu." % player["name"]})
			events.append({"type": "damage", "target": "player", "amount": self_dmg, "text": "Miragem"})
		else:
			events.append({"type": "miss", "target": target, "text": "Alucinação! %s atacou uma miragem." % player["name"]})
		return events
	if not sure and rng.randi_range(1, 100) > player_hit_chance(target):
		events.append({"type": "miss", "target": target, "text": "Errou!"})
		return events
	var power: Array = s["power"]
	var amount := float(rng.randi_range(int(power[0]), int(power[1])))
	amount += int(player["attrs"].get(s.get("scales", ""), 0)) * 0.8
	var enemy: Dictionary = enemies[target]
	var notes: Array[String] = []
	if s.has("bonus_vs") and s["bonus_vs"] in enemy_info(enemy["kind"]).get("tags", []):
		amount *= float(s.get("bonus_mult", 1.5))
		notes.append("eficaz contra dados sujos")
	if enemy["kind"] in novel_kinds:
		amount *= 1.0 + int(player["novelty"]) / 100.0
		notes.append("Generalização: inimigo novo")
	elif float(player.get("seen_bonus", 0)) > 0:
		amount *= 1.0 + float(player["seen_bonus"])
		notes.append("Fine-tuning")
	var big: bool = enemy_info(enemy["kind"]).get("boss", false) or enemy_info(enemy["kind"]).get("miniboss", false)
	if float(player.get("boss_bonus", 0)) > 0 and big:
		amount *= 1.0 + float(player["boss_bonus"])
		notes.append("Red Teaming")
	var dmg := maxi(1, roundi(amount))
	enemy["hp"] = maxi(enemy["hp"] - dmg, 0)
	events.append({"type": "damage", "target": target, "amount": dmg, "text": " · ".join(notes)})
	if int(player.get("ctx_on_hit", 0)) > 0:
		player["ctx"] = mini(player["ctx"] + int(player["ctx_on_hit"]), player["max_ctx"])
	if enemy["hp"] == 0:
		events.append({"type": "defeated", "target": target, "text": "%s foi derrotado!" % enemy["name"]})
	elif enemy.has("heads"):
		if s.get("cuts_heads", false):
			if enemy["heads"] > 1:
				enemy["heads"] -= 1
				events.append({"type": "heads", "target": target, "heads": enemy["heads"],
					"text": "A Limpeza de Dados queimou uma cabeça!"})
		else:
			# Cutting without cleaning always feeds it: it heals, and grows a head if it can.
			var healed := mini(int(enemy.get("regrow_heal", 0)), enemy["max_hp"] - enemy["hp"])
			enemy["hp"] += healed
			if enemy["heads"] < enemy["max_heads"]:
				enemy["heads"] += 1
				events.append({"type": "heads", "target": target, "heads": enemy["heads"],
					"text": "Nasceu outra cabeça! Agora são %d." % enemy["heads"]})
			else:
				events.append({"type": "heads", "target": target, "heads": enemy["heads"],
					"text": "O corte sem limpeza alimentou a Spamhydra!"})
			if healed > 0:
				events.append({"type": "heal", "target": target, "amount": healed})
			events.append({"type": "status", "target": target, "status": "hydra_regrow", "text": ""})
	return events


# ---------- Enemy turn and end of round ----------

func enemy_turns() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for i in alive_enemies():
		if player["hp"] <= 0:
			break
		events.append_array(_enemy_act(i))
	return events


func _pick_skill(kind: String) -> String:
	var options: Array = enemy_info(kind).get("skills", [])
	var total := 0
	for o in options:
		total += int(o.get("weight", 1))
	var roll := rng.randi_range(1, maxi(total, 1))
	for o in options:
		roll -= int(o.get("weight", 1))
		if roll <= 0:
			return o["id"]
	return options[0]["id"] if not options.is_empty() else ""


func _enemy_act(i: int) -> Array[Dictionary]:
	var enemy: Dictionary = enemies[i]
	var s := skill(_pick_skill(enemy["kind"]))
	var events: Array[Dictionary] = [{"type": "log", "source": i, "text": "%s usou %s." % [enemy["name"], s.get("name", "?")]}]
	var hits := int(s.get("hits", 1)) * (int(enemy.get("heads", 1)) if s.get("per_head", false) else 1)
	for h in hits:
		if rng.randi_range(1, 100) > int(enemy["accuracy"]):
			events.append({"type": "miss", "target": "player", "source": i, "text": "%s errou." % enemy["name"]})
			continue
		var power: Array = s.get("power", [3, 5])
		var raw := float(rng.randi_range(int(power[0]), int(power[1])))
		var dmg := maxi(1, roundi(raw * (1.0 - minf(int(player["robustness"]) * 0.03, 0.5)) * (1.0 - float(player.get("guard", 0.0)))))
		player["hp"] = maxi(player["hp"] - dmg, 0)
		events.append({"type": "damage", "target": "player", "source": i, "amount": dmg})
	if s.has("drain_ctx") and player["hp"] > 0:
		var lost := mini(int(s["drain_ctx"]), int(player["ctx"]))
		player["ctx"] -= lost
		events.append({"type": "log", "source_none": true,
			"text": "Dados faltando! %s esqueceu %d de Contexto." % [player["name"], lost]})
	if s.has("steal_tokens") and player["hp"] > 0:
		stolen_tokens += int(s["steal_tokens"])
		events.append({"type": "log", "text": "O %s pegou %d tokens sem pedir! (total: %d)" % [enemy["name"], int(s["steal_tokens"]), stolen_tokens]})
	var apply: Dictionary = s.get("apply", {})
	if not apply.is_empty() and player["hp"] > 0 and rng.randf() < float(apply.get("chance", 1.0)):
		var status: String = apply["status"]
		if rng.randf() < float(player.get("resist", {}).get(status, 0.0)):
			events.append({"type": "log", "text": "%s resistiu a %s (Rede Neural)." % [player["name"], status_info(status).get("name", status)]})
		else:
			player["statuses"][status] = int(apply.get("turns", 2))
			events.append({"type": "status", "target": "player", "status": status,
				"text": "%s está com %s!" % [player["name"], status_info(status).get("name", status)]})
	return events


func end_round() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if player["statuses"].has("poisoned") and player["hp"] > 0:
		# Poison left untreated gets worse every round ("poison_growth").
		var ticks := int(player.get("poison_ticks", 0))
		var poison := int(rules().get("poison_damage", 6)) + ticks * int(rules().get("poison_growth", 0))
		player["poison_ticks"] = ticks + 1
		player["hp"] = maxi(player["hp"] - poison, 0)
		events.append({"type": "damage", "target": "player", "amount": poison, "text": "Dados Envenenados"})
	if not player["statuses"].has("poisoned"):
		player["poison_ticks"] = 0
	for status in player["statuses"].keys():
		player["statuses"][status] -= 1
		if player["statuses"][status] <= 0:
			player["statuses"].erase(status)
			events.append({"type": "cleanse", "target": "player", "status": status,
				"text": "%s passou." % status_info(status).get("name", status)})
	player["ctx"] = mini(player["ctx"] + int(rules().get("context_regen", 3)), player["max_ctx"])
	player["guard"] = 0.0
	turn += 1
	return events


# ---------- Result ----------

## Rewards for a victory: {"xp", "tokens", "items": [{"id", "qty"}]}.
func rewards() -> Dictionary:
	var xp := 0
	var tokens := 0
	var items: Array = []
	for e in enemies:
		var info := enemy_info(e["kind"])
		xp += int(info.get("xp", 0))
		var t: Array = info.get("tokens", [0, 0])
		tokens += rng.randi_range(int(t[0]), int(t[1]))
		for drop in info.get("drops", []):
			if rng.randf() < float(drop.get("chance", 0)):
				items.append({"id": drop["id"], "qty": 1})
	return {"xp": xp, "tokens": tokens, "items": items}


## Writes Vida/Contexto back to the save and applies the rewards. Returns levels gained.
static func apply_victory(save_player: Dictionary, state_player: Dictionary, reward: Dictionary) -> int:
	save_player["hp"] = state_player["hp"]
	save_player["context"] = state_player["ctx"]
	save_player["tokens"] = int(save_player.get("tokens", 0)) + int(reward["tokens"])
	for it in reward["items"]:
		ItemData.add(save_player, it["id"], int(it["qty"]))
	save_player["xp"] = int(save_player.get("xp", 0)) + int(reward["xp"])
	var gained := 0
	var per_level := int(rules().get("xp_per_level", 100))
	while int(save_player["xp"]) >= int(save_player.get("level", 1)) * per_level:
		save_player["xp"] = int(save_player["xp"]) - int(save_player.get("level", 1)) * per_level
		save_player["level"] = int(save_player.get("level", 1)) + 1
		save_player["unspent_points"] = int(save_player.get("unspent_points", 0)) + int(rules().get("points_per_level", 2))
		save_player["weights"] = int(save_player.get("weights", 0)) + 1
		gained += 1
	if gained > 0:
		var stats := ItemData.stats_for(save_player)
		save_player["hp"] = stats.max_hp
		save_player["context"] = stats.max_context
	return gained


## After a defeat: back with half Vida and some tokens lost (plus any stolen). Returns tokens lost.
static func apply_defeat(save_player: Dictionary, stolen := 0) -> int:
	var stats := ItemData.stats_for(save_player)
	var lost := int(floor(int(save_player.get("tokens", 0)) * float(rules().get("defeat_token_loss", 0.1))))
	lost = mini(lost + stolen, int(save_player.get("tokens", 0)))
	save_player["tokens"] = int(save_player.get("tokens", 0)) - lost
	save_player["hp"] = maxi(stats.max_hp / 2, 1)
	save_player["context"] = stats.max_context
	return lost
