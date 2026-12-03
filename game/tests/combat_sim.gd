extends Node
## Simulates the common battles of Act 1 with two strategies and prints win rates and the
## Vida left. "smart" cures statuses (Checagem de Fatos, Limpeza de Dados) and eats bread;
## "naive" only attacks (and eats bread).
##   godot --headless --path game res://tests/combat_sim.tscn

const GROUPS := [
	["spamling"], ["spamling", "spamling"], ["raspador", "spamling"], ["duplicata"],
	["lacuna"], ["ruido"], ["spamling", "lacuna"], ["outlier"],
]


func _player() -> Dictionary:
	var attrs := CharacterData.base_attributes()
	for k in {"precision": 2, "generalization": 2, "robustness": 2, "context": 2}:
		attrs[k] += 2
	var p := CharacterData.new_player("Sim", {"cloak": "night", "light": "cyan", "weapon": "blade"}, attrs)
	ItemData.add(p, "bread", 2)
	var s := ItemData.stats_for(p)
	p["hp"] = s.max_hp
	p["context"] = s.max_context
	return p


func fight(group: Array, smart: bool, seed: int) -> Array:
	var p := _player()
	var b := Battle.new()
	b.rng.seed = seed
	b.setup(p, group)
	var turns := 0
	while not b.is_over() and turns < 40:
		var st: Dictionary = b.player["statuses"]
		var target: int = b.alive_enemies()[0]
		if b.player["hp"] < b.player["max_hp"] * 0.35 and ItemData.count(p, "bread") > 0:
			b.use_item(p, "bread")
		elif smart and (st.has("hallucination") or st.has("bias")) and b.can_use("fact_check"):
			b.use_skill("fact_check", target)
		elif smart and st.has("poisoned") and b.can_use("data_cleaning"):
			b.use_skill("data_cleaning", target)
		else:
			b.attack(target)
		if not b.is_over():
			b.enemy_turns()
		if not b.is_over():
			b.end_round()
		turns += 1
	return [b.won(), turns, float(b.player["hp"]) / b.player["max_hp"]]


func _ready() -> void:
	for group in GROUPS:
		var line := "%-22s" % ",".join(group)
		for smart in [true, false]:
			var wins := 0
			var hp := 0.0
			for seed in 200:
				var r := fight(group, smart, seed)
				wins += 1 if r[0] else 0
				hp += r[2]
			line += "  %s %3d%% vida %2d%%" % ["cura" if smart else "ataca", wins / 2, roundi(hp / 2.0)]
		print(line)
	get_tree().quit()
