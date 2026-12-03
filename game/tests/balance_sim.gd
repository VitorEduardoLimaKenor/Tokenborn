extends Node
## Simulates many boss battles with two strategies and prints the win rates.
##   godot --headless --path game res://tests/balance_sim.tscn
## "smart" = cleans the data first (the lesson); "naive" = only attacks.

func _player(build: Dictionary, gifts := true) -> Dictionary:
	var attrs := CharacterData.base_attributes()
	for k in build:
		attrs[k] += build[k]
	var p := CharacterData.new_player("Sim", {"cloak": "night", "light": "cyan", "weapon": "blade"}, attrs)
	if gifts:
		ItemData.add(p, "spam_filter")
		ItemData.equip(p, "spam_filter")
		ItemData.add(p, "punched_cards")
		ItemData.equip(p, "punched_cards")
		ItemData.add(p, "bread", 2)
	var s := ItemData.stats_for(p)
	p["hp"] = s.max_hp
	p["context"] = s.max_context
	return p


func fight(p: Dictionary, smart: bool, seed: int) -> Array:
	var b := Battle.new()
	b.rng.seed = seed
	b.setup(p, ["spamhydra"])
	var turns := 0
	while not b.is_over() and turns < 60:
		var st: Dictionary = b.player["statuses"]
		var heads: int = b.enemies[0]["heads"]
		if not smart:
			if b.player["hp"] < 40 and ItemData.count(p, "bread") > 0:
				b.use_item(p, "bread")
			else:
				b.attack(0)
		elif (st.has("hallucination") or st.has("bias")) and b.can_use("fact_check") and heads <= 4:
			b.use_skill("fact_check", 0)
		elif b.player["hp"] < 45 and ItemData.count(p, "bread") > 0:
			b.use_item(p, "bread")
		elif b.can_use("data_cleaning"):
			b.use_skill("data_cleaning", 0)
		elif heads >= 5:
			b.skip_turn()
		else:
			b.attack(0)
		if not b.is_over():
			b.enemy_turns()
		if not b.is_over():
			b.end_round()
		turns += 1
	return [b.won(), turns, b.player["hp"]]


func _ready() -> void:
	var builds := {
		"equilibrado": {"precision": 2, "generalization": 2, "robustness": 2, "context": 2},
		"ataque": {"precision": 5, "generalization": 3},
		"contexto": {"context": 5, "robustness": 3},
	}
	for name in builds:
		for smart in [true, false]:
			var wins := 0
			var turns := 0
			for seed in 200:
				var r := fight(_player(builds[name]), smart, seed)
				wins += 1 if r[0] else 0
				turns += r[1]
			print("%-12s %-6s vitórias %3d%%  turnos médios %.1f" % [name, "limpa" if smart else "só ataca", wins / 2, turns / 200.0])
	get_tree().quit()
