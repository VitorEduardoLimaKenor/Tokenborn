extends Node
## Automated checks. Run from the repository root:
##   godot --headless --path game res://tests/run_tests.tscn
## Exits with code 0 when everything passes, 1 otherwise.

var _failures := 0
var _checks := 0


func _ready() -> void:
	SaveManager.path_prefix = "user://test_save_slot_"
	_cleanup()

	_test_character_data()
	_test_new_game_and_reload()
	_test_two_slots_are_independent()
	_test_delete_slot()
	_test_corrupted_save()
	_test_formatting()
	_test_dialogue_files()
	_test_codex()
	_test_items()
	_test_battle_rules()
	_test_quests()
	_test_hydra()
	_test_skill_tree()
	_test_all_areas()
	_test_battle_extras()
	_test_music()
	await _test_dialogue_flow()
	await _test_battle_screen()
	await _test_player_stays_inside_babbagem()

	_cleanup()
	print("%d verificações, %d falhas" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FALHOU: ", message)


func _cleanup() -> void:
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		SaveManager.delete_slot(slot)


func _sample_player(player_name := "Ada") -> Dictionary:
	var attrs := CharacterData.base_attributes()
	attrs["precision"] += 4
	attrs["context"] += 4
	return CharacterData.new_player(player_name, {"cloak": "night", "light": "green", "weapon": "staff"}, attrs)


func _test_character_data() -> void:
	var rules := CharacterData.attribute_rules()
	check(rules.get("list", []).size() == 4, "deve haver 4 atributos")
	var base := CharacterData.base_attributes()
	check(base.size() == 4 and base["precision"] == 3, "atributos começam em 3")
	for category in ["cloak", "light", "weapon"]:
		check(not CharacterData.options(category).is_empty(), "categoria %s tem opções" % category)
	for opt in CharacterData.options("light"):
		check(opt["id"] != "magenta", "magenta é reservado para a corrupção")
	var stats := CharacterData.derived_stats({"precision": 3, "generalization": 3, "robustness": 5, "context": 7})
	check(stats["max_hp"] == 110, "vida = 60 + robustez*10")
	check(stats["max_context"] == 45, "contexto = 10 + contexto*5")
	check(CharacterData.option("cloak", "nao-existe")["id"] == "graphite", "opção inválida volta para a primeira")
	for opt in CharacterData.options("weapon"):
		check(ResourceLoader.exists(opt["sprite"]), "sprite da arma %s existe" % opt["id"])


func _test_new_game_and_reload() -> void:
	check(not SaveManager.has_save(1), "slot 1 começa vazio")
	check(SaveManager.new_game(1, _sample_player("Ada")), "novo jogo é salvo")
	check(SaveManager.has_save(1), "arquivo do slot 1 existe")
	var loaded := SaveManager.read_slot(1)
	check(loaded["player"]["name"] == "Ada", "nome é lido do save")
	check(loaded["player"]["appearance"]["weapon"] == "staff", "aparência é lida do save")
	check(int(loaded["player"]["attributes"]["precision"]) == 7, "atributos são lidos do save")
	check(loaded["location"]["area"] == "babbagem", "jogo começa em Babbagem")
	check(SaveManager.load_game(1) and SaveManager.current_slot == 1, "carregar define o slot atual")


func _test_two_slots_are_independent() -> void:
	SaveManager.new_game(2, _sample_player("Turvald"))
	check(SaveManager.read_slot(1)["player"]["name"] == "Ada", "slot 1 não muda ao criar o slot 2")
	check(SaveManager.read_slot(2)["player"]["name"] == "Turvald", "slot 2 guarda o próprio jogo")
	SaveManager.load_game(1)
	SaveManager.data["player"]["level"] = 2
	SaveManager.save_game()
	check(int(SaveManager.read_slot(1)["player"]["level"]) == 2, "salvar grava no slot atual")
	check(int(SaveManager.read_slot(2)["player"]["level"]) == 1, "salvar não mexe no outro slot")


func _test_delete_slot() -> void:
	SaveManager.load_game(2)
	SaveManager.delete_slot(2)
	check(not SaveManager.has_save(2), "apagar remove o arquivo")
	check(SaveManager.current_slot == 0 and SaveManager.data.is_empty(), "apagar o slot atual limpa o jogo em memória")
	check(SaveManager.has_save(1), "apagar o slot 2 mantém o slot 1")
	check(not SaveManager.save_game(), "sem jogo carregado, salvar não grava nada")


func _test_corrupted_save() -> void:
	var file := FileAccess.open(SaveManager.slot_path(2), FileAccess.WRITE)
	file.store_string("{isto não é json")
	file = null
	check(SaveManager.read_slot(2).is_empty(), "save corrompido aparece como vazio")
	check(not SaveManager.load_game(2), "save corrompido não carrega")


func _test_formatting() -> void:
	check(SaveManager.format_play_time(3725) == "1h 02min", "tempo de jogo formatado")
	check(SaveManager.format_date(0).length() == 16, "data no formato dd/mm/aaaa hh:mm")


func _test_player_stays_inside_babbagem() -> void:
	SaveManager.new_game(1, _sample_player("Ada"))
	var area: Area = load("res://scenes/world/babbagem.tscn").instantiate()
	add_child(area)
	await get_tree().physics_frame
	var boundary := area._to_world(area.data["walkable"])
	check(Geometry2D.is_point_in_polygon(area.player.position, boundary), "jogador nasce dentro da área andável")
	for entry in area.data.get("npcs", []) + area.data.get("objects", []):
		var feet := Vector2(entry["feet"][0], entry["feet"][1]) * area._scale
		check(Geometry2D.is_point_in_polygon(feet, boundary), "%s está dentro da área andável" % entry["id"])

	# Click far outside the map: the player walks until blocked and must stay inside.
	area.player.walk_to(Vector2(-2000, -2000))
	for i in 240:
		await get_tree().physics_frame
	check(Geometry2D.is_point_in_polygon(area.player.position, boundary), "clicar fora do mapa não tira o jogador da área")

	# Hold "right" for 4 seconds: walls stop the player.
	Input.action_press("move_right")
	for i in 240:
		await get_tree().physics_frame
	Input.action_release("move_right")
	check(Geometry2D.is_point_in_polygon(area.player.position, boundary), "andar contra a parede não atravessa")
	check(area.player.position.x > area.data["spawn"][0] * area._scale, "o teclado move o jogador")

	area._save()
	var pos: Array = SaveManager.read_slot(1)["location"]["position"]
	check(pos.size() == 2 and SaveManager.read_slot(1)["location"]["area"] == "babbagem", "posição e área ficam salvas")
	area.queue_free()
	await get_tree().process_frame


func _test_dialogue_files() -> void:
	var dir := DirAccess.open(DialogueData.DIALOGUES_DIR)
	for file in dir.get_files():
		if not file.ends_with(".json"):
			continue
		var d := DialogueData.load_dialogue(file.get_basename())
		var errors := DialogueData.validate(d)
		check(errors.is_empty(), "diálogo %s sem erros: %s" % [file, errors])
	# Every NPC that talks points to an existing dialogue and character.
	var area := DialogueData._read_json("res://data/areas/babbagem.json")
	for npc in area.get("npcs", []):
		if npc.has("dialogue"):
			check(FileAccess.file_exists("%s/%s.json" % [DialogueData.DIALOGUES_DIR, npc["dialogue"]]), "%s tem arquivo de diálogo" % npc["id"])
			check(DialogueData.characters().has(npc.get("character", "")), "%s tem personagem" % npc["id"])
	check(DialogueData.format_text("Oi {nome}, *dados*!", "Ada").contains("[color=#3ff0e0][b]dados[/b][/color]"), "termos ficam destacados")
	check(DialogueData.format_text("[x]", "Ada").begins_with("[lb]"), "colchetes do texto não viram BBCode")


func _talk_through(dialogue_id: String, character_id: String, pick_last_choice := false) -> void:
	var box := DialogueBox.new()
	add_child(box)
	box.start(dialogue_id, character_id)
	var closed := [false]
	box.finished.connect(func(): closed[0] = true)
	for i in 60:
		if closed[0]:
			break
		box._finish_typing()
		var choices: Array = box._node.get("choices", [])
		if choices.is_empty():
			box._advance()
		else:
			box._show(choices[-1 if pick_last_choice else 0]["next"])
		await get_tree().process_frame
	check(closed[0], "diálogo %s chega ao fim" % dialogue_id)


func _test_dialogue_flow() -> void:
	SaveManager.new_game(1, _sample_player("Ada"))
	check(not SaveManager.has_flag("talked_pascoal"), "começa sem ter falado com Pascoal")
	await _talk_through("pascoal", "pascoal")
	check(SaveManager.has_flag("talked_pascoal"), "falar com Pascoal marca o progresso")
	var d := DialogueData.load_dialogue("pascoal")
	check(DialogueData.start_node(d, SaveManager.has_flag) == "again", "na segunda vez Pascoal tem outra fala")

	await _talk_through("adelace", "adelace", true)
	check(SaveManager.has_flag("met_adelace") and SaveManager.has_flag("quest_explore_babbagem"), "Adelace inicia a missão")
	check(int(SaveManager.read_slot(1)["player"]["tokens"]) == 10, "Adelace dá 10 tokens e o jogo é salvo")


func _test_codex() -> void:
	var ids := {}
	var cats := CodexData.categories().map(func(c): return c["id"])
	for e in CodexData.entries():
		check(not ids.has(e["id"]), "página %s não repete id" % e["id"])
		ids[e["id"]] = true
		check(e.get("category") in cats, "página %s tem categoria válida" % e["id"])
		check(str(e.get("body", "")).count("*") % 2 == 0, "página %s sem '*' sobrando" % e["id"])
		if e.has("sprite") and e["category"] != "enemies":  # enemy art may still be pending generation
			check(ResourceLoader.exists(e["sprite"]), "imagem da página %s existe" % e["id"])
	# Every highlighted term in the dialogues opens a Códex page.
	var dir := DirAccess.open(DialogueData.DIALOGUES_DIR)
	for file in dir.get_files():
		if not file.ends_with(".json"):
			continue
		for node in DialogueData.load_dialogue(file.get_basename()).get("nodes", {}).values():
			for term in CodexData.terms_in(str(node.get("text", ""))):
				check(CodexData.id_for_term(term) != "", "termo '%s' (%s) tem página no Códex" % [term, file])
	# Each talking character has a page.
	for c in DialogueData.characters():
		if c != "player":
			check(not CodexData.entry("char_" + c).is_empty(), "personagem %s tem página no Códex" % c)

	SaveManager.new_game(1, _sample_player("Ada"))
	check(CodexData.unlocked_count() == 0, "Códex começa vazio")
	var new_titles := CodexData.unlock_terms("Isso é um *token* e também *dados*.")
	check(new_titles.size() == 2 and CodexData.is_unlocked("token"), "termos destacados desbloqueiam páginas")
	check(CodexData.unlock_terms("*token* de novo").is_empty(), "página já aberta não conta como nova")
	check(CodexData.unread_count() == 2, "páginas novas ficam como não lidas")
	CodexData.mark_read("token")
	SaveManager.save_game()
	SaveManager.load_game(1)
	check(CodexData.is_read("token") and not CodexData.is_read("dados"), "progresso do Códex fica salvo")


func _test_items() -> void:
	var slot_ids := ItemData.slots().map(func(x): return x["id"])
	var attrs := ItemData.ATTRIBUTES
	for it in ItemData.items():
		check(ResourceLoader.exists(it.get("icon", "")), "ícone de %s existe" % it["id"])
		check(not ItemData.rarity(it.get("rarity", "")).has("id") == false, "raridade de %s é válida" % it["id"])
		if it["type"] == "equipment":
			check(it.get("slot") in slot_ids, "%s tem espaço válido" % it["id"])
			for key in it.get("bonus", {}):
				check(key in attrs, "bônus '%s' de %s é um atributo" % [key, it["id"]])
		check(it.get("real_life", "") != "", "%s tem lição 'Na vida real'" % it["id"])
	# Items given in dialogues and found in objects exist.
	var dir := DirAccess.open(DialogueData.DIALOGUES_DIR)
	for file in dir.get_files():
		if file.ends_with(".json"):
			for node in DialogueData.load_dialogue(file.get_basename()).get("nodes", {}).values():
				for g in node.get("give_items", []):
					check(not ItemData.item(g["id"]).is_empty(), "item %s dado em %s existe" % [g["id"], file])
	for obj in DialogueData._read_json("res://data/areas/babbagem.json").get("objects", []):
		for g in obj.get("loot", {}).get("items", []):
			check(not ItemData.item(g["id"]).is_empty(), "item %s em %s existe" % [g["id"], obj["id"]])

	# Starting kit follows the chosen weapon.
	var attrs0 := CharacterData.base_attributes()
	var staff := CharacterData.new_player("A", {"cloak": "night", "light": "cyan", "weapon": "staff"}, attrs0)
	check(ItemData.equipped(staff, "core") == "data_staff" and ItemData.equipped(staff, "layer") == "token_cloak", "kit inicial com cajado e manto")
	check(ItemData.count(staff, "bread") == 2, "kit inicial com 2 pães")
	check(ItemData.bonus_of(staff, "context") == 2, "cajado dá +2 Contexto")
	check(int(staff["context"]) == ItemData.stats_for(staff).max_context, "começa com Contexto cheio, contando o equipamento")

	# Equip swaps; unequip returns to the bag; bonuses follow.
	var p := CharacterData.new_player("B", {"cloak": "night", "light": "cyan", "weapon": "blade"}, attrs0)
	ItemData.add(p, "pocket_calculator")
	ItemData.add(p, "punched_cards")
	check(ItemData.equip(p, "punched_cards") and ItemData.equipped(p, "module") == "punched_cards", "equipar coloca no espaço")
	check(ItemData.equip(p, "pocket_calculator") and ItemData.count(p, "punched_cards") == 1, "trocar devolve o anterior ao inventário")
	check(ItemData.bonus_of(p, "precision") == 4, "lâmina +2 e Pascalina +2 de Precisão")
	check(ItemData.unequip(p, "module") and ItemData.count(p, "pocket_calculator") == 1, "desequipar devolve ao inventário")
	check(not ItemData.equip(p, "bread"), "pão não é equipamento")

	# Consumables.
	check(not ItemData.use(p, "bread"), "com Vida cheia o pão não é gasto")
	p["hp"] = 10
	check(ItemData.use(p, "bread") and int(p["hp"]) == 45 and ItemData.count(p, "bread") == 1, "pão recupera 35 de Vida")

	# Old saves get the kit; looting gives items once.
	SaveManager.new_game(1, _sample_player("Ada"))
	SaveManager.data["player"].erase("inventory")
	SaveManager.data["player"].erase("equipment")
	SaveManager.save_game()
	SaveManager.load_game(1)
	check(ItemData.equipped(SaveManager.data["player"], "layer") == "token_cloak", "save antigo recebe o kit")
	var text := ItemData.give([{"id": "bread", "qty": 2}])
	check(text == "Pão de Pascoal ×2" and ItemData.count(SaveManager.data["player"], "bread") == 4, "presentes vão para o inventário")


func _test_battle_rules() -> void:
	for kind in Battle.table("enemies"):
		var info := Battle.enemy_info(kind)
		for sk in info.get("skills", []):
			check(not Battle.skill(sk["id"]).is_empty(), "habilidade %s de %s existe" % [sk["id"], kind])
		check(not CodexData.entry(info.get("codex", "")).is_empty(), "%s tem página no Códex" % kind)
	for id in Battle.rules()["player_skills"]:
		var sk := Battle.skill(id)
		check(not sk.is_empty() and ResourceLoader.exists(sk.get("icon", "")), "habilidade %s existe com ícone" % id)
		if sk.has("codex"):
			check(not CodexData.entry(sk["codex"]).is_empty(), "habilidade %s liga a uma página do Códex" % id)
	for st in Battle.table("statuses"):
		check(not CodexData.entry(Battle.status_info(st)["codex"]).is_empty(), "efeito %s tem página no Códex" % st)

	var p := CharacterData.new_player("Ada", {"cloak": "night", "light": "cyan", "weapon": "blade"}, CharacterData.base_attributes())
	var b := Battle.new()
	b.rng.seed = 7
	b.setup(p, ["spamling"])
	check(b.player["attack"] == "attack_blade" and b.enemies.size() == 1, "batalha monta o jogador e o inimigo")
	check(b.novel_kinds == ["spamling"], "inimigo nunca visto conta como novo (Generalização)")

	# Attacks until the enemy falls; every event list is well formed.
	var guard := 0
	while not b.is_over() and guard < 40:
		b.attack(0)
		if not b.is_over():
			b.enemy_turns()
			b.end_round()
		guard += 1
	check(b.is_over(), "a batalha termina")

	# Statuses: bias lowers hit chance; fact check removes bias and hallucination.
	var b2 := Battle.new()
	b2.setup(p, ["duplicata"])
	var base_hit := b2.player_hit_chance(0)
	b2.player["statuses"]["bias"] = 3
	check(b2.player_hit_chance(0) == maxi(base_hit - 55, 5), "Viés tira 55% de acerto")
	b2.player["statuses"]["hallucination"] = 2
	var ctx_before: int = b2.player["ctx"]
	b2.use_skill("fact_check", 0)
	check(b2.player["statuses"].is_empty(), "Checagem de Fatos remove Viés e Alucinação")
	check(b2.player["ctx"] == ctx_before - 6, "habilidade gasta Contexto")
	b2.player["ctx"] = 0
	check(b2.use_skill("consult_archive", 0).is_empty(), "sem Contexto a habilidade não é usada")
	# Poison ticks and expires.
	b2.player["statuses"]["poisoned"] = 2
	var hp_before: int = b2.player["hp"]
	b2.end_round()
	check(b2.player["hp"] == hp_before - 8, "envenenamento tira 8 de Vida no primeiro turno")
	b2.end_round()
	check(b2.player["hp"] == hp_before - 8 - 12 and not b2.player["statuses"].has("poisoned"), "sem limpeza o veneno piora (12) e depois acaba")
	# Hallucination: a mirage strike can hurt the player.
	var bh := Battle.new()
	bh.setup(p, ["spamling"])
	bh.player["statuses"]["hallucination"] = 9
	var hurt := false
	for i in 40:
		var hp0: int = bh.player["hp"]
		bh.attack(0)
		if bh.player["hp"] < hp0:
			hurt = true
		bh.enemies[0]["hp"] = bh.enemies[0]["max_hp"]
	check(hurt, "atacar alucinado pode ferir a si mesmo")
	check(b2.player["ctx"] == 6, "Contexto recupera 3 por turno (2 turnos)")
	# Data cleaning hits dirty-data enemies harder (same roll).
	var b3 := Battle.new()
	b3.setup(p, ["spamling"], ["spamling"])
	b3.player["hit"] = 200
	b3.rng.seed = 1
	var plain: int = b3._player_strike(Battle.skill("attack_blade"), 0)[0]["amount"]
	b3.enemies[0]["hp"] = 42
	b3.rng.seed = 1
	var clean: int = b3._player_strike(Battle.skill("data_cleaning"), 0)[0]["amount"]
	check(clean > plain, "Limpeza de Dados é eficaz contra dados sujos")

	# Rewards, level up and defeat.
	var q := p.duplicate(true)
	var levels := Battle.apply_victory(q, {"hp": 10, "ctx": 5}, {"xp": 130, "tokens": 7, "items": [{"id": "bread", "qty": 1}]})
	check(levels == 1 and int(q["level"]) == 2 and int(q["xp"]) == 30, "130 de XP sobe para o nível 2")
	check(int(q["unspent_points"]) == 2 and int(q["hp"]) == ItemData.stats_for(q).max_hp, "subir de nível dá 2 pontos e recupera a Vida")
	check(int(q["tokens"]) == 7 and ItemData.count(q, "bread") == 3, "recompensa dá tokens e itens")
	q["tokens"] = 50
	check(Battle.apply_defeat(q) == 5 and int(q["tokens"]) == 45, "derrota perde 10% dos tokens")


func _test_battle_screen() -> void:
	SaveManager.new_game(1, _sample_player("Ada"))
	Engine.time_scale = 20.0
	BattleScreen.pending = {"enemies": ["spamling"], "return_area": "babbagem", "flag": "defeated_test"}
	var screen: BattleScreen = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(screen)
	await get_tree().process_frame
	check(CodexData.is_unlocked("enemy_spamling"), "encontrar o Spamling abre a página dele no Códex")
	screen.battle.player["hit"] = 200  # always hit, to keep the test short
	var rounds := 0
	while not screen.battle.is_over() and rounds < 30:
		# Close any "new status" explanation that pops up.
		for child in screen.get_children():
			if child.has_meta("modal"):
				for b in child.find_children("*", "Button", true, false):
					b.pressed.emit()
		if not screen._locked:
			screen._act("skill", screen.battle.player["attack"])
		await get_tree().create_timer(0.5).timeout
		rounds += 1
	for i in 40:
		if screen.battle.is_over() and screen.find_children("*", "Button", true, false).any(func(b): return b.text == "Continuar"):
			break
		for child in screen.get_children():
			if child.has_meta("modal"):
				for b in child.find_children("*", "Button", true, false):
					if b.text == "Entendi":
						b.pressed.emit()
		await get_tree().create_timer(0.2).timeout
	Engine.time_scale = 1.0
	check(screen.battle.is_over(), "a batalha pela tela termina")
	if screen.battle.won():
		check(SaveManager.has_flag("defeated_test"), "vencer marca o inimigo como derrotado")
		check(int(SaveManager.read_slot(1)["player"]["xp"]) > 0 or int(SaveManager.read_slot(1)["player"]["level"]) > 1, "vitória dá experiência e salva")
	screen.queue_free()
	await get_tree().process_frame


func _test_quests() -> void:
	SaveManager.new_game(1, _sample_player("Ada"))
	var main := QuestData.quest("main_act1")
	var side := QuestData.quest("side_elisa")
	check(QuestData.step_index(main) == 0, "missão principal começa no passo 1 (falar com Adelace)")
	check(QuestData.step_index(side) == -1, "missão da Elisa não começa sozinha")
	var before := QuestData.snapshot()
	SaveManager.set_flag("met_adelace")
	SaveManager.set_flag("elisa_quest_started")
	var notes := QuestData.changes(before, QuestData.snapshot())
	check(notes.size() == 2 and notes.any(func(n): return n.begins_with("Nova missão")), "avisos de missão nova e de passo novo")
	# Dialogue conditions: Boolinho has the quest line only while it is pending.
	var boolinho := DialogueData.load_dialogue("boolinho")
	check(DialogueData.start_node(boolinho, SaveManager.has_flag) == "elisa1", "Boolinho fala da Elisa durante a missão")
	check(DialogueData.has_news("boolinho", SaveManager.has_flag), "Boolinho mostra ! durante a missão")
	SaveManager.set_flag("elisa_asked_boolinho")
	SaveManager.set_flag("talked_boolinho")
	check(DialogueData.start_node(boolinho, SaveManager.has_flag) == "again", "depois Boolinho volta à fala normal")
	check(not DialogueData.has_news("boolinho", SaveManager.has_flag), "sem novidade, sem !")
	SaveManager.set_flag("elisa_asked_hedra")
	check(DialogueData.start_node(DialogueData.load_dialogue("elisa"), SaveManager.has_flag) == "help", "Elisa pede socorro antes de ser salva")
	SaveManager.set_flag("rescued_elisa")
	check(DialogueData.start_node(DialogueData.load_dialogue("elisa"), SaveManager.has_flag) == "back", "Elisa espera as respostas")
	SaveManager.set_flag("elisa_quest_done")
	check(QuestData.is_complete(side), "missão da Elisa termina")
	# Quiz: only the first answer counts.
	QuestData.record_answer("elisa/back", false)
	QuestData.record_answer("elisa/back", true)
	QuestData.record_answer("elisa/q2", true)
	check(QuestData.quiz_score() == Vector2i(1, 2), "acertos contam só a primeira resposta")
	# Adelace after the gate.
	SaveManager.set_flag("defeated_gate_spamling")
	check(DialogueData.start_node(DialogueData.load_dialogue("adelace"), SaveManager.has_flag) == "after_gate", "Adelace avisa sobre a Spamhydra")


func _test_hydra() -> void:
	var p := CharacterData.new_player("Ada", {"cloak": "night", "light": "cyan", "weapon": "blade"}, CharacterData.base_attributes())
	var b := Battle.new()
	b.setup(p, ["spamhydra"], ["spamhydra"])
	b.player["hit"] = 200
	b.player["ctx"] = 100
	check(b.enemies[0]["heads"] == 3, "Spamhydra começa com 3 cabeças")
	b.enemies[0]["hp"] = 100
	b.attack(0)
	check(b.enemies[0]["heads"] == 4, "atacar sem limpar faz nascer uma cabeça")
	b.use_skill("data_cleaning", 0)
	check(b.enemies[0]["heads"] == 3, "Limpeza de Dados queima uma cabeça")
	b.enemies[0]["heads"] = 1
	b.use_skill("data_cleaning", 0)
	check(b.enemies[0]["heads"] == 1, "sempre sobra pelo menos uma cabeça")
	b.enemies[0]["heads"] = 5
	b.attack(0)
	check(b.enemies[0]["heads"] == 5, "no máximo 5 cabeças")


func _test_skill_tree() -> void:
	var ids := SkillTree.neurons().map(func(n): return n["id"])
	for n in SkillTree.neurons():
		for r in n.get("requires", []):
			check(r in ids, "requisito %s de %s existe" % [r, n["id"]])
		check(n.get("real_life", "") != "", "neurônio %s ensina algo" % n["id"])
		var e: Dictionary = n.get("effects", {})
		if e.has("unlock_skill"):
			check(not Battle.skill(e["unlock_skill"]).is_empty(), "habilidade %s de %s existe" % [e["unlock_skill"], n["id"]])
	var p := CharacterData.new_player("Ada", {"cloak": "night", "light": "cyan", "weapon": "blade"}, CharacterData.base_attributes())
	check(int(p["weights"]) == 1 and SkillTree.learned(p).is_empty(), "começa com 1 Peso e nenhum neurônio")
	check(not SkillTree.can_learn(p, "rag"), "RAG exige Embeddings")
	var prec := int(ItemData.total_attributes(p)["precision"])
	check(SkillTree.learn(p, "gradient") and int(ItemData.total_attributes(p)["precision"]) == prec + 2, "Gradiente dá +2 Precisão")
	check(not SkillTree.learn(p, "embeddings"), "sem Pesos não aprende")
	p["weights"] = 10
	var ctx := int(ItemData.stats_for(p).max_context)
	SkillTree.learn(p, "embeddings")
	SkillTree.learn(p, "rag")
	SkillTree.learn(p, "long_context")
	check(int(ItemData.stats_for(p).max_context) == ctx + 10, "Contexto Longo dá +10 de Contexto máximo")
	check(not SkillTree.can_learn(p, "mcp"), "MCP também exige Verificação de Fontes")
	SkillTree.learn(p, "fact_sources")
	check(SkillTree.learn(p, "mcp"), "MCP com os dois requisitos")
	var b := Battle.new()
	b.setup(p, ["spamling"])
	check("mcp_tool" in b.player_skills(), "MCP libera a habilidade Chamar Ferramenta")
	check(int(b.skill_for("consult_archive")["cost"]) == 5 and int(b.skill_for("consult_archive")["heal"]) == 43, "RAG muda o Consultar o Acervo")
	b.player["hit"] = 0
	b.player["statuses"]["hallucination"] = 3
	var ev := b.use_skill("mcp_tool", 0)
	check(ev.any(func(e): return e["type"] == "damage"), "Chamar Ferramenta nunca erra")
	b.player["resist"] = {"bias": 1.0}
	b.player["statuses"].clear()
	b.enemies = [{"kind": "duplicata", "name": "D", "hp": 50, "max_hp": 50, "dodge": 0, "accuracy": 999, "statuses": {}}]
	for i in 10:
		b._enemy_act(0)
	check(not b.player["statuses"].has("bias"), "resistência total ao Viés impede o efeito")
	var q := p.duplicate(true)
	var w := int(q["weights"])
	Battle.apply_victory(q, {"hp": 10, "ctx": 5}, {"xp": 100, "tokens": 0, "items": []})
	check(int(q["weights"]) == w + 1, "subir de nível dá +1 Peso")
	var old := {"name": "x", "level": 3}
	SkillTree.ensure(old)
	check(int(old["weights"]) == 3, "save antigo recebe Pesos pelo nível")


func _test_all_areas() -> void:
	var dir := DirAccess.open("res://data/areas")
	for file in dir.get_files():
		if not file.ends_with(".json"):
			continue
		var a := DialogueData._read_json("res://data/areas/" + file)
		var id: String = a.get("id", file.get_basename())
		check(ResourceLoader.exists(a.get("layers_dir", "") + "/ground.png"), "%s tem a pintura do chão" % id)
		check(Router.SCENES.has(id), "%s tem cena registrada" % id)
		var poly := PackedVector2Array()
		for p in a.get("walkable", []):
			poly.append(Vector2(p[0], p[1]))
		var inside := func(p: Array) -> bool: return Geometry2D.is_point_in_polygon(Vector2(p[0], p[1]), poly)
		check(inside.call(a.get("spawn", [0, 0])), "%s: início dentro do chão andável" % id)
		for e in a.get("entries", {}):
			check(inside.call(a["entries"][e]), "%s: entrada %s dentro do chão andável" % [id, e])
		for list_name in ["npcs", "objects", "encounters"]:
			for it in a.get(list_name, []):
				check(inside.call(it["feet"]), "%s: %s dentro do chão andável" % [id, it["id"]])
		for it in a.get("interactables", []):
			check(inside.call(it["pos"]), "%s: %s dentro do chão andável" % [id, it["id"]])
			if it.get("kind") == "registro":
				check(not CodexData.entry(it.get("record", "")).is_empty(), "%s: registro %s tem página" % [id, it["id"]])
		for ex in a.get("exits", []):
			var t: String = ex.get("target", "")
			check(t == "" or Router.SCENES.has(t), "%s: saída %s leva a uma cena" % [id, ex["id"]])
			if t != "" and FileAccess.file_exists("res://data/areas/%s.json" % t):
				var other := DialogueData._read_json("res://data/areas/%s.json" % t)
				check(other.get("entries", {}).has(ex.get("target_entry", "")), "%s: saída %s chega numa entrada de %s" % [id, ex["id"], t])
		for enc in a.get("encounters", []):
			for kind in enc["enemies"]:
				check(not Battle.enemy_info(kind).is_empty(), "%s: inimigo %s existe" % [id, kind])


func _test_battle_extras() -> void:
	var p := CharacterData.new_player("Ada", {"cloak": "night", "light": "cyan", "weapon": "staff"}, CharacterData.base_attributes())
	ItemData.add(p, "spam_filter")
	ItemData.equip(p, "spam_filter")
	var b := Battle.new()
	b.setup(p, ["spamling"])
	check("filter_spam" in b.player_skills() and b.skill_source("filter_spam") == "Filtro Antispam", "equipamento dá habilidade e mostra a origem")
	check(b.player["attack"] == "attack_staff", "cajado ataca com Pulso de Dados")
	b.player["statuses"]["hallucination"] = 2
	b.use_skill("filter_spam", 0)
	check(not b.player["statuses"].has("hallucination") and b.player["guard"] == 0.5, "Filtrar Spam remove Alucinação e ergue o filtro")
	b.end_round()
	check(b.player["guard"] == 0.0, "o filtro dura só uma rodada")
	check(b.can_flee(), "dá para fugir de inimigos comuns")
	var boss := Battle.new()
	boss.setup(p, ["spamhydra"])
	check(not boss.can_flee() and not boss.try_flee(), "não dá para fugir de chefe")
	var mini := Battle.new()
	mini.setup(p, ["outlier"])
	check(not mini.can_flee(), "não dá para fugir de mini-chefe")


func _test_music() -> void:
	check(Music.track_for("title") == "title" and Music.track_for("creation") == "title", "menus tocam o tema da tela inicial")
	check(Music.track_for("rio") == "exploration" and Music.track_for("act1_end") == "exploration", "o resto do jogo toca o tema de exploração")
	var saved_pending := BattleScreen.pending
	BattleScreen.pending = {"enemies": ["spamling", "duplicata"]}
	check(Music.track_for("battle") == "battle", "batalha comum toca a música de batalha")
	BattleScreen.pending = {"enemies": ["spamhydra"]}
	check(Music.track_for("battle") == "boss", "a Spamhydra toca a música de chefe")
	BattleScreen.pending = saved_pending
	for key in Music.TRACKS:
		var path: String = Music.TRACKS[key]["path"]
		check(ResourceLoader.exists(path), "música existe: " + path)
	Music.play("exploration")
	check(Music.current == "exploration", "Music.play troca a faixa atual")
	var stream = Music._players[Music._active].stream
	check(stream is AudioStreamOggVorbis and stream.loop, "a música toca em loop")
	Music.stop()
