extends Node
## Saves a screenshot of one screen, for reviewing the UI without clicking through it.
## Needs a display (use xvfb-run on a server). From the repository root:
##   godot --path game res://tests/screenshot.tscn -- --scene=slots --out=/tmp/slots.png [--with-save]
## --with-save creates a sample game in slot 1 (in a test location, never the player's saves);
## --look=cloak:moss,light:amber,weapon:staff sets its appearance.

func _ready() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else "true"

	SaveManager.path_prefix = "user://shot_save_slot_"
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		SaveManager.delete_slot(slot)
	if args.has("with-save"):
		var attrs := CharacterData.base_attributes()
		attrs["robustness"] += 5
		attrs["generalization"] += 3
		var look := {"cloak": "graphite", "light": "cyan", "weapon": "blade"}
		# --look=cloak:moss,light:amber,weapon:staff
		for pair in str(args.get("look", "")).split(",", false):
			var kv := pair.split(":")
			look[kv[0]] = kv[1]
		SaveManager.new_game(1, CharacterData.new_player(str(args.get("name", "Lumen")), look, attrs))
		SaveManager.data["play_time"] = 1520.0
		SaveManager.save_game()

	# --pre-learn=... / --pre-equip=... apply before the scene is built (for battle shots).
	if args.has("with-save"):
		var pl: Dictionary = SaveManager.data["player"]
		for id in str(args.get("pre-learn", "")).split(",", false):
			pl["weights"] = int(pl.get("weights", 0)) + 1
			SkillTree.learn(pl, id)
		for id in str(args.get("pre-equip", "")).split(",", false):
			ItemData.add(pl, id)
			ItemData.equip(pl, id)
		for id in str(args.get("pre-give", "")).split(",", false):
			ItemData.add(pl, id)
	# --enemies=spamling,duplicata sets up the battle scene.
	if args.has("enemies"):
		BattleScreen.pending = {"enemies": str(args["enemies"]).split(","), "return_area": "babbagem"}
		if args.has("bg"):
			BattleScreen.pending["background"] = "res://assets/backgrounds/battle/%s.jpg" % args["bg"]
	var scene: PackedScene = load(Router.SCENES[args.get("scene", "title")])
	var screen := scene.instantiate()
	get_tree().root.add_child.call_deferred(screen)
	for i in 30:
		await get_tree().process_frame
	# --at=x,y puts the player at that point of the painting.
	if args.has("at") and screen.get("player") != null:
		var xy := str(args["at"]).split(",")
		screen.player.position = Vector2(float(xy[0]), float(xy[1])) * screen._scale
		for i in 15:
			await get_tree().process_frame
	# --learn=embeddings,rag learns Rede Neural neurons (gives the Pesos needed).
	if args.has("learn"):
		var pl: Dictionary = SaveManager.data["player"]
		for id in str(args["learn"]).split(","):
			pl["weights"] = int(pl.get("weights", 0)) + 1
			SkillTree.learn(pl, id)
		pl["weights"] = int(pl["weights"]) + 1
	# --give=bread,compass gives items; --inventory opens the inventory; --select=item shows it.
	if args.has("give"):
		for id in str(args["give"]).split(","):
			ItemData.add(SaveManager.data["player"], id)
	if args.has("inventory") and screen.has_method("open_inventory"):
		screen.open_inventory(str(args.get("tab", "inventory")) if args.has("tab") else "inventory")
		for i in 10:
			await get_tree().process_frame
		if args.has("select"):
			screen._inventory._select_item(args["select"])
		for i in 5:
			await get_tree().process_frame
	# --status=bias,poisoned puts statuses on the player in battle; --tab=skill picks a tab.
	if screen is BattleScreen:
		for st in str(args.get("status", "")).split(",", false):
			screen.battle.player["statuses"][st] = 2
		# --heads=1 sets the Spamhydra's heads (shows that art).
		if args.has("heads"):
			for i in screen.battle.enemies.size():
				if screen.battle.enemies[i].has("heads"):
					screen.battle.enemies[i]["heads"] = int(args["heads"])
					screen._set_heads(i, int(args["heads"]), false)
		screen._refresh_bars()
		if args.has("tab"):
			screen._show_tab(args["tab"])
		if args.has("explain"):
			screen._explain_status(args["explain"])
		for i in 5:
			await get_tree().process_frame
	# --worldmap opens the world map.
	if args.has("worldmap") and screen.has_method("open_world_map"):
		screen.open_world_map()
		for i in 5:
			await get_tree().process_frame
	# --quests opens the quest journal.
	if args.has("quests") and screen.has_method("open_quests"):
		SaveManager.set_flag("met_adelace")
		SaveManager.set_flag("elisa_quest_started")
		SaveManager.set_flag("elisa_asked_boolinho")
		screen.open_quests()
		for i in 5:
			await get_tree().process_frame
	# --unlock=token,vies opens those Códex pages; --codex shows the Códex.
	if args.has("unlock"):
		for id in str(args["unlock"]).split(","):
			CodexData.unlock(id)
		if screen.get("hud") != null:
			screen.hud.refresh()
	if args.has("codex") and screen.has_method("open_codex"):
		screen.open_codex()
		for i in 10:
			await get_tree().process_frame
		if args.has("page"):
			screen._codex._tabs[CodexData.entry(args["page"])["category"]].button_pressed = true
			screen._codex._show_category(CodexData.entry(args["page"])["category"])
			screen._codex._select(args["page"])
		for i in 5:
			await get_tree().process_frame
	# --talk=adelace opens that NPC's dialogue; --node=q1 jumps to a line of it.
	if args.has("talk") and screen.get("npcs") != null:
		for npc in screen.npcs:
			if npc.npc_id == args["talk"]:
				screen.start_dialogue(npc)
		for i in 20:
			await get_tree().process_frame
		if args.has("node"):
			screen._dialogue._show(args["node"])
		screen._dialogue._finish_typing()
		for i in 5:
			await get_tree().process_frame
	# --debug shows an area's collision shapes (same as F3 in the game).
	if args.has("debug") and screen.get("_debug") != null:
		screen._debug.visible = true
		screen._debug.queue_redraw()
	# --zoom=0.5 zooms the camera out around the middle of the area.
	if args.has("zoom") and screen.get("player") != null:
		var cam := Camera2D.new()
		cam.zoom = Vector2.ONE * float(args["zoom"])
		cam.position = screen.world_size() / 2.0
		screen.add_child(cam)
		cam.make_current()
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args.get("out", "user://screenshot.png"))
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		SaveManager.delete_slot(slot)
	get_tree().quit()
