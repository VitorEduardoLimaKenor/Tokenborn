class_name Area
extends Node2D
## An explorable area built from data/areas/<area_id>.json and the layers made by
## tools/build_area_layers.py: painted ground, props cut from the painting (y-sorted, so the
## player can walk behind them), NPC sprites, collisions, lights, the player, HUD and pause menu.
## Coordinates in the JSON are pixels of the painting; `scale` enlarges the painting in the world.
## F3 shows collisions (pink), the walkable edge (cyan) and the props' depth lines (yellow).

const AUTOSAVE_SECONDS := 60.0
## How close (world pixels) the player must be to talk to an NPC.
const TALK_DISTANCE := 100.0

@export var area_id := "babbagem"

var data: Dictionary = {}
var player: Player
var hud: Hud
var npcs: Array[Npc] = []
var objects: Array[WorldObject] = []
var interactables: Array[Interactable] = []

var _scale := 1.0
var _layers_dir := ""
var _entities: Node2D
var _debug: Node2D
var _menu_layer: CanvasLayer
var _menu: Dictionary = {}
var _talk_target: Npc        # NPC clicked on: talk when the player gets there
var _nearest: Node2D         # NPC or lootable object that would answer to E right now
var _inventory: CharacterMenu
var _dialogue: DialogueBox
var _exits_armed := false
var _codex: CodexScreen
var _journal: QuestJournal
var _world_map: WorldMapScreen
var _record: RecordScreen
var _gates: Node2D                  # obstacles that open with a flag (secret passages)
var _random_walk := 0.0             # distance walked inside a random-encounter zone
var _random_cooldown := 0.0
var _last_pos := Vector2.ZERO


func _ready() -> void:
	data = _load_data()
	_scale = float(data.get("scale", 1.0))
	_layers_dir = data.get("layers_dir", "")
	_build_ground()
	_entities = Node2D.new()
	_entities.y_sort_enabled = true  # props, NPCs and the player sorted by their feet
	add_child(_entities)
	_build_props()
	_build_objects()
	_build_npcs()
	_build_interactables()
	_build_collisions()
	_spawn_player()
	_build_exits()
	_build_encounters()
	_build_triggers()
	var ambience := Ambience.new()
	add_child(ambience)
	ambience.setup(data.get("lights", []), _scale, world_size())

	hud = Hud.new()
	hud.menu_requested.connect(_open_menu)
	hud.codex_requested.connect(open_codex)
	hud.inventory_requested.connect(open_inventory)
	hud.quests_requested.connect(open_quests)
	hud.map_requested.connect(open_world_map)
	add_child(hud)
	hud.setup(self)
	hud.show_area_title(data.get("name", ""), data.get("subtitle", ""))
	hud.show_hint("WASD ou setas para andar · clique para ir até um ponto · I inventário · N rede neural · C Códex · J missões · M mapa · Esc menu")

	if CodexData.unlock("place_" + area_id):
		var note := Timer.new()  # child of the area: never fires after leaving it
		note.wait_time = 3.8
		note.one_shot = true
		note.autostart = true
		note.timeout.connect(func():
			hud.toast("◆ Novo no Códex: %s · aperte C" % CodexData.entry("place_" + area_id)["title"])
			hud.refresh())
		add_child(note)
	for f in data.get("on_enter_flags", []):
		SaveManager.set_flag(f)
	SaveManager.data["location"] = {"area": area_id, "label": data.get("name", area_id)}
	_save()
	_last_pos = player.position
	_random_cooldown = 1.5
	var timer := Timer.new()
	timer.wait_time = AUTOSAVE_SECONDS
	timer.autostart = true
	timer.timeout.connect(_save)
	add_child(timer)


func _load_data() -> Dictionary:
	var path := "res://data/areas/%s.json" % area_id
	var file := FileAccess.open(path, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text()) if file else null
	if parsed is Dictionary:
		return parsed
	push_error("Área não encontrada ou inválida: %s" % path)
	return {}


func _to_world(points: Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for p in points:
		result.append(Vector2(p[0], p[1]) * _scale)
	return result


static func _top_left(points: Array) -> Vector2:
	var tl := Vector2(INF, INF)
	for p in points:
		tl = Vector2(minf(tl.x, floorf(p[0])), minf(tl.y, floorf(p[1])))
	return tl


func _build_ground() -> void:
	var bg := Sprite2D.new()
	bg.texture = load(_layers_dir + "/ground.png")
	bg.centered = false
	bg.scale = Vector2.ONE * _scale
	bg.z_index = -10
	add_child(bg)


func world_size() -> Vector2:
	var tex: Texture2D = load(_layers_dir + "/ground.png")
	return tex.get_size() * _scale


## Each prop is the same painted pixels cut out and drawn again on top, placed in the
## y-sort at its "sort_y" (where it touches the ground): above it, the player is hidden behind it.
func _build_props() -> void:
	var front := Node2D.new()
	front.z_index = 5  # "front" props always cover the player
	add_child(front)
	for prop in data.get("props", []):
		var tl := _top_left(prop["polygon"])
		var anchor := Node2D.new()
		var sprite := Sprite2D.new()
		sprite.texture = load("%s/props/%s.png" % [_layers_dir, prop["id"]])
		sprite.centered = false
		sprite.scale = Vector2.ONE * _scale
		if prop.get("front", false):
			anchor.position = tl * _scale
			front.add_child(anchor)
		else:
			var sort_y := float(prop.get("sort_y", tl.y))
			anchor.position = Vector2(tl.x, sort_y) * _scale
			sprite.position = Vector2(0, tl.y - sort_y) * _scale
			_entities.add_child(anchor)
		anchor.add_child(sprite)


func _build_objects() -> void:
	for entry in data.get("objects", []):
		if not ResourceLoader.exists(entry.get("sprite", "")):
			continue  # art not generated yet
		var obj := WorldObject.new()
		obj.setup(entry, _scale)
		_entities.add_child(obj)
		objects.append(obj)


func _build_npcs() -> void:
	for entry in data.get("npcs", []):
		if entry.has("sprite") and not ResourceLoader.exists(entry["sprite"]) and not entry.has("polygon"):
			continue  # art not generated yet
		var npc := Npc.new()
		npc.setup(entry, _layers_dir, _scale)
		_entities.add_child(npc)
		npcs.append(npc)


func _build_collisions() -> void:
	_debug = Node2D.new()
	_debug.visible = false
	_debug.z_index = 60
	_debug.draw.connect(_draw_debug)
	add_child(_debug)

	# Walkable boundary: only its edges collide, so the player stays inside.
	var walls := StaticBody2D.new()
	var edge := CollisionPolygon2D.new()
	edge.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	var boundary := _to_world(data.get("walkable", []))
	if boundary.size() > 0:
		boundary.append(boundary[0])
	edge.polygon = boundary
	walls.add_child(edge)
	add_child(walls)

	for obstacle in data.get("obstacles", []):
		if obstacle is Dictionary:
			continue  # conditional: built by _build_gates
		var body := StaticBody2D.new()
		var poly := CollisionPolygon2D.new()
		poly.polygon = _to_world(obstacle)
		body.add_child(poly)
		add_child(body)
	_gates = Node2D.new()
	add_child(_gates)
	_build_gates()


## Obstacles written as {"polygon": [...], "unless_flag": "x"} block the way until the flag
## is set (a secret passage opened by a switch, a path cleared after a fight...).
func _build_gates() -> void:
	for child in _gates.get_children():
		child.queue_free()
	for obstacle in data.get("obstacles", []):
		if not obstacle is Dictionary or SaveManager.has_flag(obstacle.get("unless_flag", "")):
			continue
		var body := StaticBody2D.new()
		var poly := CollisionPolygon2D.new()
		poly.polygon = _to_world(obstacle["polygon"])
		body.add_child(poly)
		_gates.add_child(body)


func _obstacle_polygon(obstacle: Variant) -> Array:
	return obstacle["polygon"] if obstacle is Dictionary else obstacle


func _build_interactables() -> void:
	for entry in data.get("interactables", []):
		var it := Interactable.new()
		_entities.add_child(it)
		it.setup(entry, area_id, _scale)
		it.revealed.connect(_on_secret_revealed)
		interactables.append(it)


func _on_secret_revealed(it: Interactable) -> void:
	SaveManager.set_flag("found_secret_%s_%s" % [area_id, it.data.get("id", "")])
	hud.toast("✦ Você encontrou algo escondido!")


func _draw_debug() -> void:
	var boundary := _to_world(data.get("walkable", []))
	if boundary.size() > 1:
		boundary.append(boundary[0])
		_debug.draw_polyline(boundary, Color(0.2, 1, 0.9, 0.9), 3.0)
	for obstacle in data.get("obstacles", []):
		var gate_open: bool = obstacle is Dictionary and SaveManager.has_flag(obstacle.get("unless_flag", ""))
		_debug.draw_colored_polygon(_to_world(_obstacle_polygon(obstacle)), Color(0.3, 1, 0.4, 0.25) if gate_open else Color(1, 0.2, 0.5, 0.35))
	for r in data.get("random_encounters", []):
		var poly := _to_world(r["zone"])
		poly.append(poly[0])
		_debug.draw_polyline(poly, Color(1, 0.4, 1, 0.9), 2.0)
	for it in interactables:
		_debug.draw_circle(it.position, 6, Color(1, 1, 0.3))
	for prop in data.get("props", []):
		var poly := _to_world(prop["polygon"])
		poly.append(poly[0])
		_debug.draw_polyline(poly, Color(1, 0.85, 0.1, 0.9), 2.0)
		if not prop.get("front", false) and prop.has("sort_y"):
			var y := float(prop["sort_y"]) * _scale
			_debug.draw_line(Vector2(poly[0].x - 30, y), Vector2(poly[0].x + 160, y), Color(1, 0.85, 0.1), 1.5)
	for i in objects.size():
		var entry: Dictionary = data["objects"].filter(func(o): return o["id"] == objects[i].name)[0]
		_debug.draw_rect(objects[i].base_rect(_scale, entry), Color(1, 0.2, 0.5, 0.35))
	for exit in data.get("exits", []):
		_debug.draw_colored_polygon(_to_world(exit["zone"]), Color(0.3, 1, 0.4, 0.3))
	if player:
		_debug.draw_circle(player.position, 4, Color.WHITE)


## Exits: a glowing arrow at the edge of the map; walking into the zone goes to the target
## area, or shows a "coming soon" note while that area does not exist yet.
func _build_exits() -> void:
	for exit in data.get("exits", []):
		var arrow := ExitArrow.new()
		arrow.position = Vector2(exit["arrow"][0], exit["arrow"][1]) * _scale
		arrow.direction = Vector2(exit["direction"][0], exit["direction"][1]).normalized()
		arrow.label = exit.get("label", "")
		arrow.z_index = 45
		add_child(arrow)

		var zone := Area2D.new()
		var shape := CollisionPolygon2D.new()
		shape.polygon = _to_world(exit["zone"])
		zone.add_child(shape)
		zone.body_entered.connect(func(body: Node2D):
			if body == player and _exits_armed:
				_use_exit(exit))
		add_child(zone)
	# Ignore exits for a moment after arriving (the player may appear inside one).
	get_tree().create_timer(0.6).timeout.connect(func(): _exits_armed = true)


## "triggers": zones that set story flags when the player walks in (progress markers).
func _build_triggers() -> void:
	for t in data.get("triggers", []):
		if t.get("set_flags", []).all(func(f): return SaveManager.has_flag(f)):
			continue
		var zone := Area2D.new()
		var shape := CollisionPolygon2D.new()
		shape.polygon = _to_world(t["zone"])
		zone.add_child(shape)
		zone.body_entered.connect(func(body: Node2D):
			if body != player:
				return
			var before := QuestData.snapshot()
			for f in t.get("set_flags", []):
				SaveManager.set_flag(f)
			if t.get("message", "") != "":
				hud.toast(t["message"])
			_notify_quests(before)
			zone.queue_free())
		add_child(zone)


func _build_encounters() -> void:
	for entry in data.get("encounters", []):
		if SaveManager.has_flag(entry.get("flag", "")):
			continue
		if entry.get("requires_flag", "") != "" and not SaveManager.has_flag(entry["requires_flag"]):
			continue
		var enemy := MapEnemy.new()
		_entities.add_child(enemy)
		enemy.setup(entry, _scale)
		enemy.touched.connect(_start_battle)


func _start_battle(encounter: Dictionary) -> void:
	if player.frozen:
		return
	player.frozen = true
	# Come back a step away from the enemy, so the battle doesn't restart at once.
	var feet := Vector2(encounter["feet"][0], encounter["feet"][1]) * _scale
	var away := (player.position - feet).normalized()
	if away == Vector2.ZERO:
		away = Vector2.UP
	var back := feet + away * (float(encounter.get("trigger_radius", 48)) * _scale + 40.0)
	if is_walkable(back):
		player.position = back
	_save()
	hud.toast(encounter.get("warning", "Um inimigo apareceu!"))
	_go_battle(encounter)


## Starts a battle; the encounter may set "background", "tint", "win_scene" and "flag".
func _go_battle(encounter: Dictionary) -> void:
	BattleScreen.pending = {
		"enemies": encounter["enemies"],
		"return_area": area_id,
		"flag": encounter.get("flag", ""),
		"background": encounter.get("background", data.get("battle_bg", BattleScreen.DEFAULT_BG)),
	}
	for key in ["tint", "win_scene"]:
		if encounter.has(key):
			BattleScreen.pending[key] = encounter[key]
	await get_tree().create_timer(0.8).timeout
	Router.go("battle")


## Random battles while walking inside a "random_encounters" zone (fog, tall reeds...).
func _check_random_encounter() -> void:
	var moved := player.position.distance_to(_last_pos)
	_last_pos = player.position
	if player.frozen or moved <= 0.0:
		return
	if _random_cooldown > 0.0:
		_random_cooldown -= moved / 200.0
		return
	for r in data.get("random_encounters", []):
		if not Geometry2D.is_point_in_polygon(player.position, _to_world(r["zone"])):
			continue
		_random_walk += moved
		if _random_walk < 140.0:
			return
		_random_walk = 0.0
		if randf() < float(r.get("chance", 0.18)):
			var groups: Array = r["groups"]
			player.frozen = true
			_save()
			hud.toast(r.get("warning", "Algo surge na névoa!"))
			_go_battle({"enemies": groups.pick_random()})
		return


func _use_exit(exit: Dictionary) -> void:
	var target: String = exit.get("target", "")
	var needed: String = exit.get("requires_flag", "")
	if needed != "" and not SaveManager.has_flag(needed):
		hud.toast(exit.get("blocked_text", "O caminho está bloqueado."))
		return
	if target == "" and exit.has("battle"):
		# Area not built yet: the exit leads straight into its battle (e.g. the boss lair).
		player.frozen = true
		for f in exit.get("set_flags", []):
			SaveManager.set_flag(f)
		hud.toast(exit.get("battle_text", "Você chega ao fim do caminho..."))
		_save()
		_go_battle(exit["battle"])
		return
	if target != "" and Router.SCENES.has(target) and FileAccess.file_exists("res://data/areas/%s.json" % target):
		player.frozen = true
		_save()
		# Arrive in the target area at the entry linked to this exit.
		SaveManager.data["location"] = {"area": target, "entry": exit.get("target_entry", "")}
		SaveManager.save_game()
		Router.go(target)
	else:
		hud.toast("%s · caminho em construção" % exit.get("label", "Saída"))


## True when something standing at `feet` (drawn `size` big) is in front of the player
## (its feet lower on screen) and its body covers the player's feet.
func _covers_player(feet: Vector2, size: Vector2) -> bool:
	var dx := absf(player.position.x - feet.x)
	var dy := feet.y - player.position.y
	return dy > 0.0 and dy < size.y * 0.85 and dx < size.x * 0.5 + 14.0 * player.actor_scale


func is_walkable(world_point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(world_point, _to_world(data.get("walkable", [])))


func _spawn_player() -> void:
	player = Player.new()
	player.setup(SaveManager.data.get("player", {}).get("appearance", {}), float(data.get("actor_scale", 1.0)))
	var spawn: Array = data.get("spawn", [0, 0])
	player.position = Vector2(spawn[0], spawn[1]) * _scale
	var loc: Dictionary = SaveManager.data.get("location", {})
	var saved: Variant = loc.get("position")
	var entries: Dictionary = data.get("entries", {})
	if loc.get("area") == area_id and entries.has(str(loc.get("entry", ""))):
		var e: Array = entries[loc["entry"]]
		player.position = Vector2(e[0], e[1]) * _scale
	elif saved is Array and loc.get("area") == area_id:
		var p := Vector2(saved[0], saved[1]) * _scale
		if is_walkable(p):  # the map may have changed since that save
			player.position = p
	_entities.add_child(player)

	var cam := Camera2D.new()
	var size := world_size()
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = int(size.x)
	cam.limit_bottom = int(size.y)
	# "camera_zoom" brings the camera closer in areas whose painting looks far away.
	cam.zoom = Vector2.ONE * float(data.get("camera_zoom", 1.0))
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	player.add_child(cam)
	cam.make_current()


func _process(_delta: float) -> void:
	for npc in npcs:
		npc.set_player_distance(npc.position.distance_to(player.position))
		npc.set_covering_player(_covers_player(npc.position, npc.body_size()))
	for obj in objects:
		obj.set_covering_player(_covers_player(obj.position, obj.body_size()))
	for it in interactables:
		it.update_reveal(it.position.distance_to(player.position))
	_check_random_encounter()
	_update_talk_hint()
	if _talk_target and not _dialogue and player.position.distance_to(_talk_target.position) <= TALK_DISTANCE:
		var npc := _talk_target
		_talk_target = null
		start_dialogue(npc)
	if _debug.visible:
		_debug.queue_redraw()


func _save() -> void:
	if player:
		var p := player.position / _scale
		SaveManager.data["location"]["position"] = [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]
	SaveManager.save_game()


# ---------- Talking ----------

func _update_talk_hint() -> void:
	var best: Node2D = null
	if not player.frozen:
		var best_d := TALK_DISTANCE
		for npc in npcs:
			var d := npc.position.distance_to(player.position)
			if npc.can_talk() and d <= best_d:
				best = npc
				best_d = d
		for obj in objects:
			var d := obj.position.distance_to(player.position)
			if obj.can_loot() and d <= best_d:
				best = obj
				best_d = d
		for it in interactables:
			var d := it.position.distance_to(player.position)
			if it.can_use() and d <= best_d:
				best = it
				best_d = d
	if best != _nearest:
		if _nearest:
			_nearest.set_interact_hint(false)
		if best:
			best.set_interact_hint(true)
		_nearest = best


func start_dialogue(npc: Npc) -> void:
	if _dialogue or not npc.can_talk():
		return
	player.frozen = true
	npc.face(player.position)
	if _nearest:
		_nearest.set_interact_hint(false)
		_nearest = null
	hud.visible = false
	var before := QuestData.snapshot()
	_dialogue = DialogueBox.new()
	add_child(_dialogue)
	_dialogue.start(npc.dialogue_id, npc.character_id)
	_dialogue.finished.connect(func():
		npc.face(null)
		player.frozen = false
		_dialogue = null
		hud.visible = true
		hud.refresh()
		for n in npcs:
			n.refresh_news()
		_notify_quests(before))


func _notify_quests(before: Dictionary) -> void:
	var notes := QuestData.changes(before, QuestData.snapshot())
	if not notes.is_empty():
		hud.toast("◆ " + "  ·  ".join(notes) + "  (J)")
	hud.refresh()


func search(obj: WorldObject) -> void:
	var found := obj.take_loot()
	if found != "":
		obj.set_interact_hint(false)
		_nearest = null
		hud.toast("◆ Encontrou: " + found)
		hud.refresh()
		_save()


## The character window: "inventory", "character" or "network" tab.
func open_inventory(tab := "inventory") -> void:
	if _inventory or _codex or _dialogue or _journal or _world_map:
		return
	_close_menu()
	player.frozen = true
	hud.visible = false
	_inventory = CharacterMenu.new()
	_inventory.tab = tab
	var done := func():
		_inventory = null
		player.frozen = false
		hud.visible = true
		hud.refresh()
	_inventory.closed.connect(done)
	_inventory.switch_to.connect(func(screen: String):
		done.call()
		if screen == "codex":
			open_codex()
		else:
			open_quests())
	add_child(_inventory)


func use_interactable(it: Interactable) -> void:
	var d := it.data
	var kind: String = d.get("kind", "")
	var first_time := not it.is_done()
	var before := QuestData.snapshot()
	SaveManager.set_flag(it.flag)
	for f in d.get("set_flags", []):
		SaveManager.set_flag(f)
	_check_flag_groups()
	var found: Array[String] = []
	if first_time and kind != "registro":
		var loot: Dictionary = d.get("loot", {})
		if not loot.get("items", []).is_empty():
			found.append(ItemData.give(loot["items"]))
		if int(loot.get("tokens", 0)) > 0:
			SaveManager.add_tokens(int(loot["tokens"]))
			found.append("%d tokens" % int(loot["tokens"]))
		if int(loot.get("weights", 0)) > 0:
			var p: Dictionary = SaveManager.data["player"]
			SkillTree.ensure(p)
			p["weights"] = int(p["weights"]) + int(loot["weights"])
			found.append("+%d Peso" % int(loot["weights"]))
	it.set_interact_hint(false)
	_nearest = null
	match kind:
		"pickup":
			it.visible = false
			hud.toast("◆ " + str(d.get("message", "Pegou: " + ", ".join(found))))
		"chest":
			it.refresh()  # shows the open chest from now on
			hud.toast("◆ Baú aberto: " + (", ".join(found) if not found.is_empty() else "vazio"))
		"switch":
			_build_gates()
			hud.toast(str(d.get("message", "Algo se moveu...")))
		"registro":
			var page: String = d.get("record", "")
			var new_page := CodexData.unlock(page)
			_record = RecordScreen.new()
			_record.entry_id = page
			player.frozen = true
			_record.closed.connect(func():
				_record = null
				player.frozen = false
				if new_page:
					hud.toast("◆ Novo no Códex: " + CodexData.entry(page)["title"]))
			add_child(_record)
	hud.refresh()
	_notify_quests(before)
	_save()


## "flag_groups": {"cards_all_found": ["card_1", "card_2", ...]} sets the group flag once
## all of its flags are set.
func _check_flag_groups() -> void:
	var groups: Dictionary = data.get("flag_groups", {})
	for g in groups:
		if not SaveManager.has_flag(g) and groups[g].all(func(f): return SaveManager.has_flag(f)):
			SaveManager.set_flag(g)


func open_world_map() -> void:
	if _world_map or _journal or _codex or _dialogue or _inventory:
		return
	_close_menu()
	player.frozen = true
	hud.visible = false
	_world_map = WorldMapScreen.new()
	var wp: Array = data.get("world_pos", [265, 575])
	_world_map.region = str(data.get("region", "Vale dos Dados Brutos"))
	_world_map.here = Vector2(wp[0], wp[1])
	_world_map.here_name = data.get("name", "")
	_world_map.closed.connect(func():
		_world_map = null
		player.frozen = false
		hud.visible = true)
	add_child(_world_map)


func open_quests() -> void:
	if _journal or _codex or _dialogue or _inventory or _world_map:
		return
	_close_menu()
	player.frozen = true
	hud.visible = false
	_journal = QuestJournal.new()
	_journal.closed.connect(func():
		_journal = null
		player.frozen = false
		hud.visible = true
		hud.refresh())
	add_child(_journal)


func open_codex() -> void:
	if _codex or _dialogue or _inventory or _journal or _world_map:
		return
	_close_menu()
	player.frozen = true
	hud.visible = false
	_codex = CodexScreen.new()
	_codex.closed.connect(func():
		_codex = null
		player.frozen = false
		hud.visible = true
		hud.refresh())
	add_child(_codex)


func _npc_at(point: Vector2) -> Npc:
	for npc in npcs:
		if npc.can_talk() and npc.body_rect().has_point(point):
			return npc
	return null


func _unhandled_input(event: InputEvent) -> void:
	if _dialogue or _codex or _inventory or _journal or _world_map or _record:
		return  # those screens handle input
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not player.frozen:
			var clicked := _npc_at(get_global_mouse_position())
			_talk_target = clicked
			if clicked:
				# Walk to the side of the NPC closest to the player.
				var side := signf(player.position.x - clicked.position.x)
				player.walk_to(clicked.position + Vector2((side if side != 0.0 else 1.0) * 60.0, 10.0))
			else:
				player.walk_to(get_global_mouse_position())
	elif (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")) and _nearest and not player.frozen:
		get_viewport().set_input_as_handled()
		if _nearest is Npc:
			start_dialogue(_nearest)
		elif _nearest is WorldObject:
			search(_nearest)
		elif _nearest is Interactable:
			use_interactable(_nearest)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M and _menu.is_empty():
		get_viewport().set_input_as_handled()
		open_world_map()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_J and _menu.is_empty():
		get_viewport().set_input_as_handled()
		open_quests()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_I and _menu.is_empty():
		get_viewport().set_input_as_handled()
		open_inventory()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_P and _menu.is_empty():
		get_viewport().set_input_as_handled()
		open_inventory("character")
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_N and _menu.is_empty():
		get_viewport().set_input_as_handled()
		open_inventory("network")
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_C and _menu.is_empty():
		get_viewport().set_input_as_handled()
		open_codex()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_F3:
		_debug.visible = not _debug.visible
		_debug.queue_redraw()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _menu.is_empty():
			_open_menu()
		else:
			_close_menu()


# ---------- Pause menu ----------

func _open_menu() -> void:
	if not _menu.is_empty():
		return
	player.frozen = true
	_menu_layer = CanvasLayer.new()
	_menu_layer.layer = 20
	add_child(_menu_layer)
	var holder := Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.theme = UiTheme.theme
	_menu_layer.add_child(holder)
	_menu = UiTheme.modal(holder)
	var box: VBoxContainer = _menu.box
	box.custom_minimum_size = Vector2(340, 0)
	var title := UiTheme.label("Pausa", "HeadingLabel", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var status := UiTheme.label("", "MutedLabel")
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var resume := UiTheme.button("Continuar", "PrimaryButton")
	resume.pressed.connect(_close_menu)
	box.add_child(resume)
	var save := UiTheme.button("Salvar jogo")
	save.pressed.connect(func():
		_save()
		status.text = "Jogo salvo no slot %d." % SaveManager.current_slot)
	box.add_child(save)
	var inventory := UiTheme.button("Inventário e Personagem")
	inventory.pressed.connect(open_inventory)
	box.add_child(inventory)
	var network := UiTheme.button("Rede Neural")
	network.pressed.connect(open_inventory.bind("network"))
	box.add_child(network)
	var codex := UiTheme.button("Códex")
	codex.pressed.connect(open_codex)
	box.add_child(codex)
	var quests := UiTheme.button("Missões")
	quests.pressed.connect(open_quests)
	box.add_child(quests)
	var title_button := UiTheme.button("Salvar e sair para o título")
	title_button.pressed.connect(func():
		_save()
		Router.go("title"))
	box.add_child(title_button)
	box.add_child(status)
	resume.grab_focus()


func _close_menu() -> void:
	if _menu_layer:
		_menu_layer.queue_free()
	_menu_layer = null
	_menu = {}
	if player:
		player.frozen = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and player:
		_save()
