extends Node
## Automated playtest: two bot pilots defend the Silo through several waves, building towers,
## banking/cramming seeds, spitting, sprinting into overheat and drafting cards.
## Usage:
##   godot --path . res://tools/SmokeTest.tscn -- --waves=4 --speed=3 [--shots] [--spawn-all] [--lob-free] [--stuck]
## Prints a summary; screenshots go to res://screenshots/ when --shots is given (needs a GPU/Xvfb).

const ArenaScene := preload("res://scenes/MainArena.tscn")

var arena = null
var waves_target := 3
var speed := 3.0
var take_shots := false
var spawn_all := false
var _spawned_all := false
var lob_free := false
var economy := false
var lang_check := false
var _lang_done := false
var _lang_failed := 0
var boss_check := false
var _boss_stage := 0
var _boss_frames := 0
var _boss_failed := 0
var _boss = null
var _boss_enemies := 0
var _boss_gas := false
var final_run := false        # --final-wave=N: play a whole short game, ending at the Gouda
var start_wave := 1           # --start-wave=N: begin at wave N (the waves before it are skipped, the bots keep their 400 seeds)
var mechs_check := false
var _mech_stage := 0
var _mech_frames := 0
var _mech_failed := 0
var _mech_rats: Array = []
var cards_check := false
var _cards_done := false
var music := false
var shop := false
var _shop_done := false
var _shop_failed := 0
var _economy_done := false
var _economy_failed := 0
var _gate_stage := 0
var _gate_frames := 0
var _gate_asked := 0
var _gate_level := 0
var _gate_fail_base := 0
var _gate_tower = null
var _gate_learning: Array = []
var stuck := false
var _stuck_stage := 0
var _stuck_cases := 0
var _stuck_wedged := 0
var _embedded_frames := 0
var _embedded_episodes := 0
var _embedded_streak := 0
var _lob_stage := 0
var _lob_rat = null
var stress := 0
var _hops := 0
var _sieges := 0              # times a tank bot dug in (siege mode)
var _siege_seen: Dictionary = {}
var _was_hopping: Dictionary = {}
var _perf_samples: Array = []
var t := 0.0
var frame := 0
var shot_i := 0
var _bot_t := 0.0
var _next_shot := 4.0
var _built := 0
var _errors_seen := 0
var _max_wave := 0
var _drafts := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--waves="):
			waves_target = int(a.get_slice("=", 1))
		elif a.begins_with("--speed="):
			speed = float(a.get_slice("=", 1))
		elif a == "--shots":
			take_shots = true
		elif a == "--spawn-all":
			spawn_all = true
		elif a.begins_with("--learning="):
			var lv := int(a.get_slice("=", 1))
			GameManager.learning_levels = [lv, lv]
		elif a.begins_with("--chassis="):
			var picks := a.get_slice("=", 1).split(",")
			GameManager.player_chassis = [picks[0], picks[picks.size() - 1]]
		elif a == "--mechs":
			mechs_check = true
		elif a == "--boss":
			boss_check = true
		elif a == "--lang":
			lang_check = true
		elif a.begins_with("--start-wave="):
			start_wave = int(a.get_slice("=", 1))
		elif a.begins_with("--final-wave="):
			GameManager.final_wave = int(a.get_slice("=", 1))
			final_run = true
		elif a == "--cards":
			cards_check = true
		elif a == "--shop":
			shop = true
		elif a == "--music":
			music = true
		elif a == "--economy":
			economy = true
		elif a == "--lob-free":
			lob_free = true
		elif a == "--stuck":
			stuck = true
		elif a == "--kid":
			GameManager.difficulty = "kid"
		elif a.begins_with("--stress="):
			stress = int(a.get_slice("=", 1))
	process_mode = Node.PROCESS_MODE_ALWAYS
	if music:
		_music_check()
	GameManager.num_players = 2
	GameManager.player_devices = ["bot", "bot"]
	arena = ArenaScene.instantiate()
	arena.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(arena)
	for p in GameManager.players:
		p.input.set_device("bot")
		p.stats.set_flag("jetpack")   # bots hop cliffs to reach plateau pads
	GameManager.seeds = 400
	GameManager.seeds_changed.emit(GameManager.seeds)
	if start_wave > 1:
		GameManager.wave = start_wave - 1
	Engine.time_scale = speed
	print("[smoke] start: waves=%d speed=%.1f" % [waves_target, speed])


func _physics_process(delta: float) -> void:
	frame += 1
	t += delta
	_max_wave = maxi(_max_wave, GameManager.wave)
	if Engine.time_scale > 0.2 and Engine.time_scale < speed and GameManager.phase != "gameover":
		Engine.time_scale = speed
	if _stuck_stage != 1:
		_drive_bots(delta)
	_count_embedded()
	if stuck and _stuck_stage == 0 and GameManager.phase == "build" and frame >= 10:
		_stuck_stage = 1
		_stuck_run()
	for p in GameManager.players:
		var h: bool = p.hop_t > 0.0
		if h and not _was_hopping.get(p.player_id, false):
			_hops += 1
		_was_hopping[p.player_id] = h
	if stress > 0 and frame == 60:
		for k in stress:
			var b: Vector2i = ArenaMap.BURROWS[k % ArenaMap.BURROWS.size()]
			arena.spawn_rat("squeaker", ArenaMap.cell_center(b) + Vector2(randf_range(-6, 6), randf_range(-6, 6)), 3.0, 1.0)
	if stress > 0 and frame > 60 and frame % 30 == 0:
		_perf_samples.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		if _perf_samples.size() % 10 == 0:
			print("[smoke] stress enemies=%d physics_ms=%.2f fps=%d particles_shots=%d" % [arena.enemies.size(), _perf_samples[-1], Engine.get_frames_per_second(), arena.shots.shots.size()])
	if spawn_all and not _spawned_all and frame >= 90 and (not stuck or _stuck_stage == 2):
		_spawned_all = true
		for k in ["squeaker", "jezzail", "monk", "roomba", "ogre"]:
			arena.spawn_rat(k, ArenaMap.cell_center(ArenaMap.BURROWS[0]) + Vector2(randf_range(-6, 6), 0), 1.0, 1.0)
	if cards_check and not _cards_done:
		_cards_check()
	if shop and not _shop_done and frame >= 25 and (not stuck or _stuck_stage == 2):
		_shop_check()
	if mechs_check and _mech_stage < 3 and frame >= 30 and (not stuck or _stuck_stage == 2):
		_mechs_step()
	if boss_check and _boss_stage < 9 and frame >= 30:
		_boss_step()
	if lang_check and not _lang_done and frame >= 20:
		_lang_step()
	if economy and not _economy_done and frame >= 20:
		_economy_check()
	if economy and _economy_done and _gate_stage < 3 and (not stuck or _stuck_stage == 2):
		_gate_step()
	if lob_free:
		_lob_free_step()
	if GameManager.phase == "gameover" or GameManager.wave > waves_target or t > 60.0 * waves_target + 60.0:
		_finish()
	elif GameManager.phase == "victory" and arena.game_over_ui.visible and not boss_check:
		_finish()          # a whole game played to its ending (--final-wave)
	elif boss_check and _boss_stage >= 9:
		_finish()


func _process(_delta: float) -> void:
	if take_shots and t >= _next_shot:
		_next_shot += 9.0
		_shot()


func _shot() -> void:
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://screenshots"))
	var path := "res://screenshots/smoke_%02d.png" % shot_i
	img.save_png(path)
	print("[smoke] screenshot ", path, " phase=", GameManager.phase, " wave=", GameManager.wave)
	shot_i += 1


func _drive_bots(delta: float) -> void:
	_bot_t += delta
	var i := 0
	for p in GameManager.players:
		if not is_instance_valid(p):
			continue
		var inp: PlayerInput = p.input
		var held := {}
		var move := Vector2.ZERO
		var target = arena.nearest_enemy(p.global_position, 200.0)
		var quiz_up: bool = arena.math_quiz != null and arena.math_quiz.active
		if GameManager.phase == "draft" or quiz_up:
			# mash confirm on alternate frames so the draft UI sees presses
			held["confirm"] = frame % 6 < 3
			if frame % 40 == 0:
				held["right"] = true
		else:
			# build phase: spend seeds on new towers, then upgrades (sprinting = jetpack hops)
			var build_dest := Vector2.INF
			if GameManager.phase == "build" and GameManager.seeds >= 40:
				var pad := _nearest_free_pad(p.global_position)
				if pad != Vector2i(-1, -1) and _built < 16:
					build_dest = ArenaMap.cell_center(pad)
					if p.global_position.distance_to(build_dest) < 10.0 and frame % 20 == 0:
						p.selected_tower = (_built + i) % 5
						held["build"] = true
						_built += 1
				else:
					var tw = _cheapest_upgrade(p.global_position)
					if tw != null:
						build_dest = tw.global_position + Vector2(0, 14)
						if p.global_position.distance_to(build_dest) < 12.0 and frame % 20 == 0:
							held["build"] = true
			if build_dest != Vector2.INF:
				move = (build_dest - p.global_position).normalized() if p.global_position.distance_to(build_dest) > 4.0 else Vector2.ZERO
				held["sprint"] = true
			elif p.pouch.fill() > 0.8:
				# go bank (or cram a tower if one is right here)
				var to_silo: Vector2 = ArenaMap.SILO_CENTER + Vector2(0, 34) - p.global_position
				move = to_silo.normalized() if to_silo.length() > 20.0 else Vector2.ZERO
				if to_silo.length() < 40.0 and frame % 10 == 0:
					held["interact"] = true
			else:
				# orbit the silo, stay near the action
				var ang := _bot_t * 0.6 + i * PI
				var dest := ArenaMap.SILO_CENTER + Vector2(cos(ang) * 70.0, sin(ang) * 55.0)
				if target != null and randf() < 0.5:
					dest = target.global_position.lerp(ArenaMap.SILO_CENTER, 0.5)
				move = (dest - p.global_position).normalized() if p.global_position.distance_to(dest) > 6.0 else Vector2.ZERO
			if target != null:
				inp.bot_aim = (target.global_position - p.global_position).normalized()
				held["fire"] = true
				if p.chassis == "tank":
					pass     # the tank's alt digs in or packs up: handled below
				elif p.global_position.distance_to(target.global_position) < 30.0 and frame % 30 == i:
					held["alt"] = true
			if p.chassis == "tank":
				# dig in when a rat is in the long-range band and nothing else needs the tank; pack up to build,
				# bank or when the rats are gone (a dug-in tank cannot walk)
				var sieged: bool = p.weapon.is_sieged()
				var busy: bool = build_dest != Vector2.INF or p.pouch.fill() > 0.8 or GameManager.phase != "wave"
				if not sieged and target != null and not busy and p.global_position.distance_to(target.global_position) > 70.0 						and frame % 30 == i:
					held["alt"] = true
				elif sieged and (target == null or busy) and frame % 30 == i:
					held["alt"] = true
				if p.weapon.mode == "siege" and not _siege_seen.get(p.player_id, false):
					_siege_seen[p.player_id] = true
					_sieges += 1
				elif p.weapon.mode == "mobile":
					_siege_seen[p.player_id] = false
			# sprint in bursts to exercise the wheel, vent sometimes
			if build_dest == Vector2.INF and int(_bot_t * 0.5 + i) % 3 == 0:
				held["sprint"] = true
			if p.wheel.heat > 70.0 and frame % 50 == 0 and randf() < 0.5:
				held["vent"] = true
			if p.pouch.amount > 20 and frame % 600 == 300 + i:
				held["spit"] = true
			if GameManager.phase == "build" and (GameManager.seeds < 40 or arena.build_timer < 8.0) and frame % 30 == 0:
				held["ready"] = true
		inp.bot_move = move
		inp.bot_held = held
		i += 1


func _cheapest_upgrade(pos: Vector2):
	var best = null
	var bd := INF
	for t in arena.towers:
		if not is_instance_valid(t) or t.level >= GameManager.MAX_TOWER_LEVEL:
			continue
		if GameManager.tower_cost(t.kind, t.level + 1) > GameManager.seeds:
			continue
		var d := pos.distance_to(t.global_position)
		if d < bd:
			bd = d
			best = t
	return best


func _nearest_free_pad(pos: Vector2) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bd := INF
	for c in ArenaMap.PADS:
		if arena.pad_towers.has(c):
			continue
		var d := pos.distance_to(ArenaMap.cell_center(c))
		if d < bd:
			bd = d
			best = c
	return best


## Regression for "Lambda capture ... was freed" (--lob-free): a mortar shell is in flight when
## its tower dies. Stage 0 builds a mortar and fires it at a rat, then destroys the tower;
## stage 1 waits for the shell to land (a freed capture logs an ERROR, which tools/check.sh fails on).
func _lob_free_step() -> void:
	if _lob_stage == 0 and GameManager.phase == "build" and frame >= 100 and (not stuck or _stuck_stage == 2):
		_lob_stage = 3
		var cell := _nearest_free_pad(ArenaMap.SILO_CENTER)
		if cell == Vector2i(-1, -1) or not arena.try_build(GameManager.players[0], cell, "mortar"):
			push_error("lob-free: could not build a mortar")
			return
		var tower = arena.pad_towers[cell]
		_lob_rat = arena.spawn_rat("squeaker", tower.global_position + Vector2(48, 0), 1.0, 0.01)
		tower.brain._fire(_lob_rat)
		if not _mortar_in_flight():
			push_error("lob-free: the mortar did not fire")
			return
		tower.destroy()
		_lob_stage = 1
	elif _lob_stage == 1 and not _mortar_in_flight():
		if is_instance_valid(_lob_rat):
			_lob_rat.take_damage(9999.0, _lob_rat.global_position, 0.0, {})
		print("[smoke] lob-free: mortar shell landed after its tower was destroyed")
		_lob_stage = 2


## Counts and reports a failed economy assertion (the ERROR line is what tools/check.sh fails on).
func _econ_fail(msg: String) -> void:
	_economy_failed += 1
	push_error("economy: " + msg)


## Silo store rules (--economy, ADR-0002): the capacity caps add_seeds and banking, and upgrades raise it.
func _economy_check() -> void:
	_economy_done = true
	var p = GameManager.players[0]
	var saved_seeds: int = GameManager.seeds
	var saved_learning: Array = GameManager.learning_levels.duplicate()
	GameManager.learning_levels = [0, 0]
	p.pouch.take_all()
	if GameManager.silo_level != 1 or GameManager.silo_capacity != int(GameManager.SILO_CAPACITY[0]):
		_econ_fail("a new run should start at Silo level 1")
	GameManager.seeds = GameManager.silo_capacity - 10
	var got: int = GameManager.add_seeds(30)
	if got != 10 or GameManager.seeds != GameManager.silo_capacity or GameManager.store_space() != 0:
		_econ_fail("add_seeds should fill the store and return 10, got %d (seeds=%d)" % [got, GameManager.seeds])
	if GameManager.add_seeds(5) != 0:
		_econ_fail("add_seeds should add nothing to a full store")
	p.pouch.add(20)
	if p._bank_seeds(20) != 0 or p.pouch.amount != 20:
		_econ_fail("banking into a full store must leave the seeds in the cheeks")
	GameManager.seeds = GameManager.silo_capacity - 8
	if p._bank_seeds(20) != 8 or p.pouch.amount != 12 or GameManager.seeds != GameManager.silo_capacity:
		_econ_fail("banking should move only what fits (8), pouch=%d seeds=%d" % [p.pouch.amount, GameManager.seeds])
	p.pouch.take_all()
	# each upgrade costs seeds and raises the capacity; the top level refuses another
	for lv in range(2, GameManager.SILO_CAPACITY.size() + 1):
		GameManager.seeds = 1000
		var cost: int = GameManager.silo_upgrade_cost()
		arena.try_upgrade_silo(p)
		if GameManager.silo_level != lv or GameManager.silo_capacity != int(GameManager.SILO_CAPACITY[lv - 1]) or GameManager.seeds != 1000 - cost:
			_econ_fail("upgrade to level %d failed (level=%d capacity=%d seeds=%d)" % [lv, GameManager.silo_level, GameManager.silo_capacity, GameManager.seeds])
	GameManager.seeds = 1000
	arena.try_upgrade_silo(p)
	if GameManager.silo_level != GameManager.SILO_CAPACITY.size() or GameManager.seeds != 1000:
		_econ_fail("the top level must refuse another upgrade")
	GameManager.silo_level = 1
	GameManager.silo_capacity = int(GameManager.SILO_CAPACITY[0])
	GameManager.seeds = 1
	arena.try_upgrade_silo(p)
	if GameManager.silo_level != 1:
		_econ_fail("an upgrade must not go through without the seeds")
	# back to the run's starting state
	GameManager.learning_levels = saved_learning
	GameManager.seeds = saved_seeds
	GameManager.seeds_changed.emit(GameManager.seeds)
	if _economy_failed == 0:
		print("[smoke] economy: ok")


## Learning Mode and upgrades (--economy): the owner asked (2026-11-05) that upgrading never triggers a puzzle.
## With Learning Mode on, upgrading the Silo and then a tower must ask nothing and leave the tree unpaused
## (puzzles belong to the vending machine's cards only).
func _gate_step() -> void:
	var p = GameManager.players[0]
	if _gate_stage == 0:
		_gate_fail_base = _economy_failed
		_gate_learning = GameManager.learning_levels.duplicate()
		GameManager.learning_levels = [2, 2]
		GameManager.seeds = 400
		GameManager.seeds_changed.emit(GameManager.seeds)
		_gate_asked = GameManager.math_asked
		_gate_frames = 0
		arena.try_upgrade_silo(p)
		_gate_stage = 1
		return
	_gate_frames += 1
	if _gate_frames > 2400:
		_econ_fail("the upgrade never happened under Learning Mode (stage %d)" % _gate_stage)
		_finish_gate()
	elif _gate_stage == 1 and GameManager.silo_level == 2:
		_gate_assert("Silo upgrade")
		_gate_tower = null
		for t in arena.towers:
			if is_instance_valid(t) and t.alive and t.level < GameManager.MAX_TOWER_LEVEL:
				_gate_tower = t
				break
		if _gate_tower == null:
			var cell := _nearest_free_pad(ArenaMap.SILO_CENTER)
			if cell != Vector2i(-1, -1) and arena.try_build(p, cell, "gatling"):
				_gate_tower = arena.pad_towers[cell]
		if _gate_tower == null:
			_econ_fail("there was no tower to upgrade for the gate check")
			_finish_gate()
			return
		GameManager.seeds = 400
		_gate_asked = GameManager.math_asked
		_gate_level = _gate_tower.level
		_gate_frames = 0
		arena.try_upgrade(p, _gate_tower)
		_gate_stage = 2
	elif _gate_stage == 2 and is_instance_valid(_gate_tower) and _gate_tower.level > _gate_level:
		_gate_assert("tower upgrade")
		_finish_gate()


func _gate_assert(what: String) -> void:
	if GameManager.math_asked != _gate_asked:
		_econ_fail("the %s must not ask a puzzle (asked %d, then %d)" % [what, _gate_asked, GameManager.math_asked])
	if get_tree().paused:
		_econ_fail("the tree stayed paused after the %s puzzle" % what)


func _finish_gate() -> void:
	GameManager.learning_levels = _gate_learning
	get_tree().paused = false
	GameManager.silo_level = 1
	GameManager.silo_capacity = int(GameManager.SILO_CAPACITY[0])
	_gate_stage = 3
	if _economy_failed == _gate_fail_base:
		print("[smoke] economy gate: ok (Silo and tower upgrades asked no puzzle with Learning Mode on)")


## Picture-first cards (--cards): every card has a picture, arrows and a short name (see CardFaces.validate).
func _cards_check() -> void:
	_cards_done = true
	var problems := CardFaces.validate(CardDB.cards)
	for p in problems:
		push_error("cards: " + str(p))
	if problems.is_empty():
		print("[smoke] cards: ok (%d cards have a picture, arrows and a short name)" % CardDB.cards.size())


## The menu song (ADR-0004) must import, load as an MP3 and loop. Music never loads it when
## headless, so a missing or broken file would otherwise go unnoticed until someone ran the game.
func _music_check() -> void:
	var song: AudioStreamMP3 = Music.load_title_song()
	if song == null:
		push_error("music: the menu song did not load (%s)" % Music.TITLE_SONG)
		return
	var seconds: float = song.get_length()
	var ok := true
	if not song.loop:
		push_error("music: the menu song does not loop")
		ok = false
	if seconds < 20.0 or seconds > 600.0:
		push_error("music: the menu song is %.1f seconds long, expected 20 to 600" % seconds)
		ok = false
	if ok:
		print("[smoke] music: ok (menu song loads and loops, %.0f s)" % seconds)


func _shop_fail(msg: String) -> void:
	_shop_failed += 1
	push_error("shop: " + msg)


## A stand-in for the Learning Mode quiz, so the puzzle part of the shop is deterministic: it records what it was
## asked and is "solved" by the test.
func _stub_quiz():
	var s := GDScript.new()
	s.source_code = "extends Node\nsignal solved(player, first_try)\nvar active := false\nvar asked: Array = []\nfunc ask(p, lvl, why := \"\"):\n\tactive = true\n\tasked.append(why)\n"
	s.reload()
	var n := Node.new()
	n.set_script(s)
	return n


## Opens the card draft for these pilots with fixed hands (instead of random ones) and the cursor on slot 0.
func _shop_open(ui, pilots: Array, hands: Array) -> void:
	ui.open(pilots)
	for i in pilots.size():
		var hand: Array = []
		for id in hands[i]:
			hand.append(CardDB.get_card(id))
		ui.hands[i] = hand
		ui.cursor[i] = 0
		pilots[i].input.bot_held = {}


func _shop_close(ui) -> void:
	ui.visible = false
	ui._state = 0   # S.IDLE
	ui._finished_emitted = true


## Seeds at the vending machine (--shop, ADR-0002 item 5): prices follow the arrows; the first card is free, the rest
## cost seeds from one shared store; a card you cannot afford is refused and a pilot with nothing affordable is done;
## and with Learning Mode on every card asks one puzzle, the seeds being paid when the card is chosen.
func _shop_check() -> void:
	_shop_done = true
	var ui = arena.draft_ui
	var p1 = GameManager.players[0]
	var p2 = GameManager.players[1]
	if ui.visible:
		_shop_fail("the draft was already open")
		return
	# prices: every card has one, more arrows cost more, a cursed card is cheaper than a plain one
	var last_plain := 0
	for power in [1, 2, 3]:
		var plain: int = CardDB.PRICE_BY_POWER[power]
		if plain <= last_plain:
			_shop_fail("%d arrows should cost more than %d (%d)" % [power, power - 1, plain])
		last_plain = plain
		if int(CardDB.PRICE_CURSED[power]) >= plain:
			_shop_fail("a cursed card with %d arrows should cost less than a plain one" % power)
	for card in CardDB.cards:
		var power := int(CardFaces.of(card)["power"])
		var want: int = CardDB.PRICE_CURSED[power] if card["tier"] == "cursed" else CardDB.PRICE_BY_POWER[power]
		if CardDB.price(card) != want or CardDB.price(card) <= 0:
			_shop_fail("%s costs %d, expected %d" % [card["id"], CardDB.price(card), want])
	var saved_seeds: int = GameManager.seeds
	var saved_buys: int = GameManager.card_purchases
	var saved_spent: int = GameManager.card_seeds_spent
	var saved_learning: Array = GameManager.learning_levels.duplicate()
	var saved_quiz = arena.math_quiz
	GameManager.learning_levels = [0, 0]
	# the store pays: enough seeds, then too few
	GameManager.seeds = 50
	if not GameManager.buy_card(30) or GameManager.seeds != 20:
		_shop_fail("buy_card(30) from 50 seeds should leave 20, left %d" % GameManager.seeds)
	if GameManager.buy_card(21) or GameManager.seeds != 20:
		_shop_fail("buy_card(21) from 20 seeds should be refused and leave 20, left %d" % GameManager.seeds)
	GameManager.card_purchases = saved_buys
	GameManager.card_seeds_spent = saved_spent
	# two pilots, one store
	var n1: int = p1.owned_cards.get("vampire_sunflower", 0)
	var n2: int = p1.owned_cards.get("duct_tape", 0)
	var n3: int = p1.owned_cards.get("jetpack", 0)
	var m1: int = p2.owned_cards.get("espresso", 0)
	var m2: int = p2.owned_cards.get("bubble_wrap", 0)
	var m3: int = p2.owned_cards.get("salted_seeds", 0)
	GameManager.seeds = 100
	_shop_open(ui, [p1, p2], [["vampire_sunflower", "duct_tape", "jetpack"], ["espresso", "bubble_wrap", "salted_seeds"]])
	ui._request_take(0)
	if GameManager.seeds != 100 or not ui.picked[0] or int(p1.owned_cards.get("vampire_sunflower", 0)) != n1 + 1:
		_shop_fail("the first card is free: seeds %d (want 100), picked %s" % [GameManager.seeds, ui.picked[0]])
	if ui.cursor[0] != 1:
		_shop_fail("after a card the cursor should move to the next one on the machine, it is on %d" % ui.cursor[0])
	ui._request_take(0)
	if GameManager.seeds != 80 or int(p1.owned_cards.get("duct_tape", 0)) != n2 + 1:
		_shop_fail("the second card costs 20: seeds %d (want 80)" % GameManager.seeds)
	ui.cursor[0] = 0
	ui._request_take(0)
	if GameManager.seeds != 80 or int(p1.owned_cards.get("vampire_sunflower", 0)) != n1 + 1:
		_shop_fail("a card already taken must not be taken or charged again (seeds %d)" % GameManager.seeds)
	ui.cursor[1] = 0
	ui._request_take(1)
	ui._request_take(1)
	if GameManager.seeds != 60 or int(p2.owned_cards.get("espresso", 0)) != m1 + 1 or int(p2.owned_cards.get("bubble_wrap", 0)) != m2 + 1:
		_shop_fail("the other pilot pays from the same store: seeds %d (want 60)" % GameManager.seeds)
	# too poor for the 35-seed card: refused, nothing changes, and that pilot has nothing affordable left
	GameManager.seeds = 30
	ui.cursor[0] = 2
	ui._request_take(0)
	if GameManager.seeds != 30 or int(p1.owned_cards.get("jetpack", 0)) != n3 or ui.taken[0].size() != 2 or ui._notice_t[0] <= 0.0:
		_shop_fail("a 35-seed card with 30 seeds must be refused with a message (seeds %d)" % GameManager.seeds)
	if ui._can_buy_any(0):
		_shop_fail("with 30 seeds nothing affordable should be left in the first pilot's hand")
	# pilots finish on their own when nothing is affordable; with seeds to spare they keep shopping
	GameManager.seeds = 40
	for pl in [p1, p2]:
		pl.input.bot_held = {}
	ui._update_pick()
	if ui.done[0] or ui.done[1]:
		_shop_fail("with 40 seeds both pilots still have a card to buy, done=%s" % [ui.done])
	ui.cursor[1] = 2
	ui._request_take(1)
	for pl in [p1, p2]:
		pl.input.bot_held = {}
	ui._update_pick()
	if GameManager.seeds != 20 or not ui.done[0] or not ui.done[1] or int(p2.owned_cards.get("salted_seeds", 0)) != m3 + 1:
		_shop_fail("with 20 seeds left both pilots should be done (seeds %d, done=%s)" % [GameManager.seeds, ui.done])
	if GameManager.card_purchases != saved_buys + 3 or GameManager.card_seeds_spent != saved_spent + 60:
		_shop_fail("three cards for 60 seeds were bought, the counters say %d for %d" % [GameManager.card_purchases - saved_buys, GameManager.card_seeds_spent - saved_spent])
	_shop_close(ui)
	# Learning Mode: every card asks one puzzle; a bought card is paid for at once and applied once it is solved
	var stub = _stub_quiz()
	add_child(stub)
	arena.math_quiz = stub
	GameManager.learning_levels = [2, 2]
	GameManager.seeds = 100
	n1 = p1.owned_cards.get("vampire_sunflower", 0)
	n2 = p1.owned_cards.get("duct_tape", 0)
	_shop_open(ui, [p1], [["vampire_sunflower", "duct_tape", "jetpack"]])
	ui._request_take(0)
	ui._update_quiz_queue()
	if not ui.awaiting[0] or ui.picked[0] or stub.asked.size() != 1 or GameManager.seeds != 100:
		_shop_fail("the free card should wait for one puzzle, free of charge (asked %d, seeds %d)" % [stub.asked.size(), GameManager.seeds])
	stub.active = false
	stub.solved.emit(p1, true)
	if not ui.picked[0] or int(p1.owned_cards.get("vampire_sunflower", 0)) != n1 + 1:
		_shop_fail("solving the puzzle should give the free card")
	ui._request_take(0)
	ui._update_quiz_queue()
	if GameManager.seeds != 80 or int(p1.owned_cards.get("duct_tape", 0)) != n2:
		_shop_fail("a bought card is paid when chosen and not applied before its puzzle (seeds %d)" % GameManager.seeds)
	if stub.asked.size() != 2 or not String(stub.asked[1]).begins_with("BUY"):
		_shop_fail("the bought card should ask its own puzzle, asked %s" % [stub.asked])
	stub.active = false
	stub.solved.emit(p1, true)
	if GameManager.seeds != 80 or int(p1.owned_cards.get("duct_tape", 0)) != n2 + 1:
		_shop_fail("solving the puzzle should apply the bought card once and not charge again (seeds %d)" % GameManager.seeds)
	_shop_close(ui)
	arena.math_quiz = saved_quiz
	stub.free()
	GameManager.learning_levels = saved_learning
	GameManager.seeds = saved_seeds
	GameManager.seeds_changed.emit(GameManager.seeds)
	GameManager.card_purchases = saved_buys
	GameManager.card_seeds_spent = saved_spent
	if _shop_failed == 0:
		print("[smoke] shop: ok (prices, free pick, paid cards, shared store, too poor, done on their own, a puzzle per card)")


## The four mechs (--mechs, ADR-0003; run it with --chassis=tank,drone): the weight ordering, flight, the hover sag,
## the jetpack exclusion, the heat-weight rule, and that each new weapon and alt attack really hurts a rat.
func _mech_fail(msg: String) -> void:
	_mech_failed += 1
	push_error("mechs: " + msg)


func _mechs_step() -> void:
	var tank = GameManager.players[0]
	var drone = GameManager.players[1]
	if _mech_stage == 0:
		_mech_stage = 3
		if tank.chassis != "tank" or drone.chassis != "drone":
			_mech_fail("run this check with --chassis=tank,drone")
			return
		# weight: the speed lost with full cheeks, by mech (ADR-0003: tank < spider < robot < drone)
		var slow := {}
		for id in Chassis.IDS:
			slow[id] = float(Chassis.def(id)["stats"]["pouch_slow"])
		if not (slow["tank"] < slow["wheeler"] and slow["wheeler"] < slow["brawler"] and slow["brawler"] < slow["drone"]):
			_mech_fail("the weight order should be tank < wheeler < brawler < drone, got %s" % [slow])
		for m in [tank, drone]:
			m.pouch.amount = int(m.pouch.capacity())
			if absf(m.pouch.speed_mult() - (1.0 - float(slow[m.chassis]))) > 0.01:
				_mech_fail("%s full-pouch speed should be %.2f, got %.2f" % [m.chassis, 1.0 - float(slow[m.chassis]), m.pouch.speed_mult()])
		# the drone sags lower the fuller it is
		var low: float = drone.visual.hover_height()
		drone.pouch.amount = 0
		var high: float = drone.visual.hover_height()
		tank.pouch.amount = 0
		if low >= high:
			_mech_fail("a full drone should hover lower than an empty one (%.0f vs %.0f)" % [low, high])
		# flight: the drone ignores cliffs and towers, the tank does not
		if not drone.flies() or tank.flies():
			_mech_fail("only the drone should fly")
		if (drone.collision_mask & (GameManager.L_CLIFF | GameManager.L_TOWERS)) != 0:
			_mech_fail("the drone's collision mask must leave out cliffs and towers")
		if (tank.collision_mask & GameManager.L_CLIFF) == 0:
			_mech_fail("the tank must be stopped by cliffs")
		# the jetpack card never reaches the drone, and the filter is the only reason
		var jet: Dictionary = CardDB.get_card("jetpack").duplicate()
		drone.owned_cards.erase("jetpack")
		if CardDB.is_eligible(jet, drone):
			_mech_fail("the jetpack card must not be offered to the drone")
		jet.erase("not_chassis")
		if not CardDB.is_eligible(jet, drone):
			_mech_fail("without not_chassis the jetpack card should be offered (the filter is the only reason)")
		# the spider ball's rule: with heat_weight a full pouch heats the wheel faster
		tank.stats.base["heat_weight"] = 0.8
		tank.wheel.heat = 0.0
		tank.wheel.tick(0.5, true)
		var cool: float = tank.wheel.heat
		tank.wheel.heat = 0.0
		tank.pouch.amount = int(tank.pouch.capacity())
		tank.wheel.tick(0.5, true)
		var hot: float = tank.wheel.heat
		tank.stats.base["heat_weight"] = 0.0
		tank.pouch.amount = 0
		tank.wheel.heat = 0.0
		if hot < cool * 1.6:
			_mech_fail("heat_weight 0.8 should heat a full-pouch wheel about 1.8x faster (%.1f vs %.1f)" % [hot, cool])
		# weapons: gust and stomp act at once; shells and seed bombs need time to land
		tank.global_position = Vector2(470, 110)
		drone.global_position = Vector2(470, 150)
		tank.weapon.aim = Vector2.RIGHT
		drone.weapon.aim = Vector2.RIGHT
		var stomp_rat = arena.spawn_rat("squeaker", tank.global_position + Vector2(20, 0), 30.0, 0.01)
		var gust_rat = arena.spawn_rat("squeaker", drone.global_position + Vector2(30, 0), 30.0, 0.01)
		var shell_rat = arena.spawn_rat("squeaker", tank.global_position + Vector2(95, -30), 30.0, 0.01)
		var bomb_rat = arena.spawn_rat("squeaker", drone.global_position + Vector2(34, 40), 30.0, 0.01)
		_mech_rats = [shell_rat, bomb_rat, stomp_rat, gust_rat]
		_mech_frames = 0
		_mech_stage = 1
		return
	_mech_frames += 1
	# a few frames later the arena's spatial index knows the new rats: stomp and gust act at once, shell and bomb fly
	if _mech_stage == 1 and _mech_frames >= 12:
		var stomp_rat = _mech_rats[2]
		var gust_rat = _mech_rats[3]
		_siege_check(tank, stomp_rat)
		drone.weapon._alt()
		if gust_rat.stun_t <= 0.0 or gust_rat.knock.length() < 1.0:
			_mech_fail("the gust should shove and stun a rat ahead of the drone (stun %.2f, knock %.1f)" % [gust_rat.stun_t, gust_rat.knock.length()])
		tank.weapon._fire()
		drone.weapon.aim = Vector2(0.65, 0.76).normalized()
		drone.weapon._fire()
		_mech_frames = 0
		_mech_stage = 2
		return
	if _mech_stage == 2 and _mech_frames >= 150:
		if _mech_rats[0].hp >= _mech_rats[0].max_hp:
			_mech_fail("the tank's shell should have damaged the rat it was aimed at")
		if _mech_rats[1].hp >= _mech_rats[1].max_hp:
			_mech_fail("the drone's seed bomb should have damaged the rat below it")
		for r in _mech_rats:
			if is_instance_valid(r) and r.alive:
				r.take_damage(99999.0, r.global_position, 0.0, {"quiet": true})
		_mech_stage = 3
		if _mech_failed == 0:
			print("[smoke] mechs: ok (weight order, flight, hover sag, jetpack filter, heat weight, siege mode, gust, shell, seed bomb)")


## Siege mode (the tank's alt): it digs in over a moment (nothing fires, it cannot walk), the ground shakes and stuns
## a rat beside it, a dug-in tank takes less damage and shoves less, its shells reach farther and hit harder, and
## the alt button packs it up again. Calls the weapon's own tick so no real time has to pass.
func _siege_check(tank, stomp_rat) -> void:
	var w = tank.weapon
	if w.mode != "mobile" or w.move_mult() != 1.0 or w.damage_taken_mult() != 1.0:
		_mech_fail("a new tank should be mobile, free to move and take full damage")
	var mobile_dmg: float = float(w.cfg()["damage"])
	# a rat well beyond the mobile range but inside the siege range, straight ahead (to the left: the yard is only
	# 640 px wide and the tank stands at its right-hand end)
	w.aim = Vector2.LEFT
	var far_rat = arena.spawn_rat("squeaker", tank.global_position + Vector2(-260, 0), 30.0, 0.01)
	if w._aim_point().distance_to(tank.global_position) > 200.0:
		_mech_fail("a mobile tank must not reach a rat 260 px away")
	w._alt()
	if w.mode != "deploying" or w.move_mult() != 0.0 or w.cooldown < 0.7 or w.alt_cd < 0.8:
		_mech_fail("digging in should root the tank and lock its trigger and alt (mode %s)" % w.mode)
	w._alt()      # pressing again mid-way changes nothing
	for i in 6:
		w._tick_extra(0.2)
	if w.mode != "siege":
		_mech_fail("the tank should be dug in a second later (mode %s)" % w.mode)
		return
	if stomp_rat.hp >= stomp_rat.max_hp or stomp_rat.stun_t <= 0.0:
		_mech_fail("planting should hurt and stun a rat beside the tank (hp %.1f/%.1f, stun %.2f)" % [stomp_rat.hp, stomp_rat.max_hp, stomp_rat.stun_t])
	if w.move_mult() != 0.0 or w.damage_taken_mult() >= 1.0 or w.knock_mult() >= 1.0 or w.plant_amount() < 1.0:
		_mech_fail("a dug-in tank cannot walk, takes less damage and is hard to shove")
	if float(w.cfg()["damage"]) < mobile_dmg * 1.6 or float(w.cfg()["max"]) < 300.0 or float(w.cfg()["cooldown"]) <= float(w.MOBILE["cooldown"]):
		_mech_fail("siege shells should hit much harder and farther, and come slower")
	if w._aim_point().distance_to(far_rat.global_position) > 30.0:
		_mech_fail("a dug-in tank should aim at the rat 260 px away (aims at %s)" % w._aim_point())
	var before: float = tank.hp
	tank.take_damage(50.0, Vector2.INF, true)
	if before - tank.hp > 50.0 * float(w.SIEGE_DAMAGE_TAKEN) + 0.01:
		_mech_fail("a dug-in tank should take %d%% of the damage (took %.1f of 50)" % [int(float(w.SIEGE_DAMAGE_TAKEN) * 100.0), before - tank.hp])
	tank.hp = before
	w.alt_cd = 0.0
	w._alt()
	for i in 4:
		w._tick_extra(0.2)
	if w.mode != "mobile" or w.move_mult() != 1.0:
		_mech_fail("the alt button should pack the tank up again (mode %s)" % w.mode)
	if is_instance_valid(far_rat):
		far_rat.take_damage(99999.0, far_rat.global_position, 0.0, {"quiet": true})
	w.aim = Vector2.RIGHT
	# leave the tank dug in for the shell test below
	w.alt_cd = 0.0
	w._alt()
	for i in 6:
		w._tick_extra(0.2)


## The Great Horned Gouda (--boss): in a build phase with no other rats, spawn it and drive each of its moves
## directly (summon, spit, roll), then its phases, its dizzy bonus and its death. Killing it must win the run: the
## clan scatters, the victory screen opens, and "keep playing" turns the ending off and goes on to the next draft.
func _boss_fail(msg: String) -> void:
	_boss_failed += 1
	push_error("boss: " + msg)


## The Gouda is the last wave's boss and only that wave's (the owner moved it to wave 20, 2026-11-07): by default the
## final wave is 20; waves 5, 10 and 15 have no Gouda; wave 20 has exactly one, with two Bruisers and a real swarm.
func _boss_roster_check() -> void:
	if not final_run and (GameManager.final_wave != 20 or not GameManager.is_final_wave(20) or GameManager.is_final_wave(10)):
		_boss_fail("the Gouda should come on wave 20 by default (final_wave is %d)" % GameManager.final_wave)
	for n in [5, 10, 15, 20]:
		var goudas := 0
		var ogres := 0
		var rats := 0
		for g in arena.spawner.build_roster(n):
			for k in g["units"]:
				rats += 1
				if k == "gouda":
					goudas += 1
				elif k == "ogre":
					ogres += 1
		var want := 1 if GameManager.is_final_wave(n) else 0
		if goudas != want:
			_boss_fail("wave %d should have %d Gouda (has %d)" % [n, want, goudas])
		if GameManager.is_final_wave(n) and n == 20 and (ogres != 2 or rats < 60):
			_boss_fail("wave 20 should bring two Bruisers and a real swarm (%d ogres, %d rats)" % [ogres, rats])


func _boss_step() -> void:
	_boss_frames += 1
	var players: Array = GameManager.players
	if _boss_stage == 0:
		arena.build_timer = 9999.0         # the bots must not start wave 1 on their own
		_boss_roster_check()
		for p in players:
			p.global_position = Vector2(300, 250)
		_boss = arena.spawn_rat("gouda", Vector2(430, 150), 1.0, 1.0)
		if _boss == null or not _boss.is_boss or arena.boss != _boss:
			_boss_fail("the Gouda should spawn as the arena's boss")
		if not is_equal_approx(_boss.max_hp, 2600.0 * GameManager.enemy_hp_mult()):
			_boss_fail("the Gouda should have 2600 base health (has %.0f)" % _boss.max_hp)
		_boss_frames = 0
		_boss_stage = 1
		return
	var b = null
	if _boss_stage < 6:
		if not is_instance_valid(_boss) or not _boss.alive:
			return
		b = _boss.brain
		if _boss_stage < 4:
			_boss.hp = _boss.max_hp           # the bots and towers must not finish it before the scenario does
	arena.build_timer = 9999.0
	GameManager.silo_hp = GameManager.silo_max_hp
	for p in players:
		p.hp = p.max_hp()
	match _boss_stage:
		1:
			if _boss_frames == 60:
				if b.state != "walk":
					_boss_fail("a new Gouda should walk (state %s)" % b.state)
				_boss_enemies = arena.enemies.size()
				b.summon_cd = 0.0
				b.spit_cd = 999.0
				b.roll_cd = 999.0
			elif _boss_frames > 60 and int(arena.boss_log.get("summons", 0)) >= 1:
				# the call just happened: the new rats are in the yard before the bots can shoot any
				if arena.enemies.size() < _boss_enemies + 5:
					_boss_fail("summoning should add at least 5 rats (%d before, %d after)" % [_boss_enemies, arena.enemies.size()])
				for e in arena.enemies.duplicate():
					if e != _boss and is_instance_valid(e):
						e.take_damage(99999.0, e.global_position, 0.0, {"quiet": true})
				for p in players:
					p.global_position = _boss.global_position + Vector2(-70, 20)
				b.spit_cd = 0.0
				_boss_frames = 0
				_boss_stage = 2
			elif _boss_frames > 600:
				_boss_fail("the Gouda never summoned")
				_boss_stage = 9
		2:
			if _boss_frames > 400:
				_boss_fail("the Gouda never spat")
				_boss_stage = 9
			elif int(arena.boss_log.get("spits", 0)) >= 1:
				_boss_frames = 0
				_boss_stage = 3
		3:
			# wait for the flasks to land and leave a cloud, then send it rolling at the pilots
			for h in arena.hazards.hazards:
				if h.kind == "gas":
					_boss_gas = true
			if _boss_frames == 150:
				if not _boss_gas:
					_boss_fail("mold flasks should leave gas clouds")
				for p in players:
					p.global_position = _boss.global_position + Vector2(-90, 0)
				b.roll_cd = 0.0
				b.spit_cd = 999.0
				b.summon_cd = 999.0
			elif _boss_frames > 150 and int(arena.boss_log.get("rolls", 0)) >= 1:
				if b.state == "roll":
					_boss_frames = 150
				else:
					_boss_frames = 0
					_boss_stage = 4
					_boss_enemies = int(arena.boss_log.get("crashes", 0))
			elif _boss_frames > 700:
				_boss_fail("the Gouda never rolled")
				_boss_stage = 9
		4:
			# the dizzy bonus, the phases, and the roar on a phase change
			b.state = "dizzy"
			if not is_equal_approx(b.modify_damage(10.0, {}), 10.0 * float(b.DIZZY_BONUS)):
				_boss_fail("a dizzy Gouda should take %.1fx damage" % float(b.DIZZY_BONUS))
			b.state = "walk"
			b.summon_cd = 999.0
			b.roll_cd = 999.0
			b.spit_cd = 999.0
			_boss.hp = _boss.max_hp * 0.5
			_boss_stage = 5
			_boss_frames = 0
		5:
			# a stunned rat does not run its brain, so a tower's stun could hide the phase change from this check
			_boss.stun_t = 0.0
			_boss.trip_t = 0.0
			if _boss_frames == 3:
				if b.phase != 2:
					_boss_fail("at half health the Gouda should be in phase 2 (is %d)" % b.phase)
				_boss.hp = _boss.max_hp * 0.2
			elif _boss_frames == 6:
				if b.phase != 3:
					_boss_fail("at a fifth of its health the Gouda should be in phase 3 (is %d)" % b.phase)
				# some rats are left in the yard when it falls: they must all go
				for k in 4:
					arena.spawn_rat("squeaker", _boss.global_position + Vector2(40, -20 + k * 8), 1.0, 1.0)
				_boss.take_damage(999999.0, _boss.global_position, 0.0, {"quiet": true})
				if GameManager.phase != "victory" or GameManager.run_active:
					_boss_fail("killing the Gouda should win the run at once (phase %s)" % GameManager.phase)
				_boss_frames = 0
				_boss_stage = 6
		6:
			if arena.game_over_ui.visible:
				if not arena.game_over_ui.victory or arena.game_over_ui.options.size() != 3:
					_boss_fail("the victory screen should open with three options")
				if arena.enemies.size() > 0:
					_boss_fail("the clan should have scattered (%d rats left)" % arena.enemies.size())
				if not get_tree().paused:
					_boss_fail("the victory screen should pause the game")
				arena.game_over_ui.sel = 1
				arena.game_over_ui._choose()
				_boss_frames = 0
				_boss_stage = 7
			elif _boss_frames > 900:
				_boss_fail("the victory screen never opened")
				_boss_stage = 9
		7:
			# right after "keep playing" the game runs again (the draft that follows pauses it on purpose)
			if GameManager.phase == "draft":
				_boss_stage = 9
				if _boss_failed == 0:
					print("[smoke] boss: ok (summon, spit, roll, phases, dizzy, death, victory, keep playing; crashes=%d)" % int(arena.boss_log.get("crashes", 0)))
				return
			if not GameManager.endless or get_tree().paused or not GameManager.run_active:
				_boss_fail("keep playing should turn the ending off and unpause the game (endless %s, paused %s, run_active %s, phase %s)" % [GameManager.endless, get_tree().paused, GameManager.run_active, GameManager.phase])
				_boss_stage = 9
			elif GameManager.is_final_wave(GameManager.final_wave):
				_boss_fail("with endless on, the final wave is just a wave")
				_boss_stage = 9
			elif _boss_frames > 900:
				_boss_fail("after keep playing the vending machine should open (phase %s)" % GameManager.phase)
				_boss_stage = 9


## Lithuanian (--lang, ADR-0005). The table must be sound: placeholders in the same order, every letter has a glyph,
## upper-case English gives upper-case Lithuanian, no translation is itself an English key (translating twice must
## change nothing), and "%d" patterns translate formatted text. Then the code is scanned: every string literal that the
## game could draw (the same rule as tools' translation list) needs a translation, so a new on-screen string cannot
## ship untranslated. The rest of the run then plays in Lithuanian with `Lang.track_missing` on, so any string that is
## drawn without a translation is reported.
func _lang_fail(msg: String) -> void:
	_lang_failed += 1
	push_error("lang: " + msg)


func _lang_step() -> void:
	_lang_done = true
	var table: Dictionary = Lang.LtTable.TABLE
	var slot_rx := RegEx.create_from_string("%[0-9.]*[dsf]")
	var bad := 0
	for key in table.keys():
		var lt: String = table[key]
		# the same placeholders in the same order
		var a: Array = []
		for m in slot_rx.search_all(key):
			a.append(m.get_string())
		var b: Array = []
		for m2 in slot_rx.search_all(lt):
			b.append(m2.get_string())
		if a != b:
			_lang_fail("placeholders differ: '%s' -> '%s'" % [key, lt])
			bad += 1
		# every character can be drawn
		for ch in lt:
			var up: String = ch.to_upper()
			var ok: bool = PixelArt.GLYPHS.has(up)
			if not ok:
				for k in PixelArt.EXTRA_GLYPHS.keys():
					if k == up:
						ok = true
			if not ok:
				_lang_fail("no glyph for '%s' in '%s'" % [ch, lt])
				bad += 1
				break
		# upper-case English gives upper-case Lithuanian (the font has capitals only, but keep the source style)
		if key == (key as String).to_upper() and lt != lt.to_upper():
			_lang_fail("'%s' should be upper case: '%s'" % [key, lt])
			bad += 1
		# translating a translation must not change it
		if table.has(lt) and table[lt] != lt:
			_lang_fail("'%s' (the translation of '%s') is itself an English key" % [lt, key])
			bad += 1
	# patterns: a formatted string finds its translation
	Lang.set_language("lt", false)
	var tested := 0
	for key in table.keys():
		var k: String = key
		if k.contains("%d") and not k.contains("%s") and not k.contains("%0") and not k.contains("%."):
			var got: String = Lang.t(k.replace("%d", "37"))
			var want: String = (table[key] as String).replace("%d", "37")
			tested += 1
			if got != want:
				_lang_fail("'%s' should translate to '%s', got '%s'" % [k.replace("%d", "37"), want, got])
				bad += 1
	Lang.track_missing = true
	Lang.missing.clear()
	var scanned := _lang_scan(table)
	if bad == 0 and _lang_failed == 0:
		print("[smoke] lang: ok (%d translations, %d patterns tried, %d strings in the code all translated)" % [table.size(), tested, scanned])


## Every string literal in the game's scripts that looks like on-screen text must be a key of the table.
func _lang_scan(table: Dictionary) -> int:
	var lit := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var wordy := RegEx.create_from_string("[A-Za-z]")
	var found := 0
	var dirs: Array = ["res://scripts", "res://autoloads"]
	var skip: Array = ["ArenaMap.gd", "UIArt.gd", "CardArt.gd", "MiscArt.gd", "RatArt.gd", "PixelArt.gd", "Lang.gd", "LangLt.gd", "LangLtMath.gd"]
	var stack: Array = dirs.duplicate()
	while not stack.is_empty():
		var dir: String = stack.pop_back()
		for sub in DirAccess.get_directories_at(dir):
			stack.append(dir + "/" + sub)
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd") or skip.has(f):
				continue
			var text := FileAccess.get_file_as_string(dir + "/" + f)
			var n := 0
			for line in text.split("\n"):
				n += 1
				var st := line.strip_edges()
				if st.begins_with("#"):
					continue
				for m in lit.search_all(line):
					var s: String = m.get_string(1)
					if not _lang_candidate(s):
						continue
					found += 1
					if not table.has(s):
						_lang_fail("%s/%s:%d: no Lithuanian for '%s'" % [dir, f, n, s])
	return found


## The rule that decides whether a string literal is on-screen text (it mirrors the one used to list the strings).
func _lang_candidate(s: String) -> bool:
	if s.length() < 2:
		return false
	# the first letter, not counting the letters of a placeholder ("%s DOWN!" starts with a D)
	var slot := RegEx.create_from_string("%[0-9.]*[dsf]")
	var first := ""
	for ch in slot.sub(s, "", true):
		if ch.to_upper() != ch.to_lower():
			first = ch
			break
	if first == "" or first != first.to_upper():
		return false
	var junk: Array = ["must be", "no picture", "has no face", "belongs to no card", "bad_icon", "MechPlayer.setup", "ObjectDB"]
	for j in junk:
		if s.contains(j):
			return false
	if s.begins_with(".") or s.begins_with("res://") or s.begins_with("user://"):
		return false
	if s == "PUSH" or s == "NO":
		return false
	# a text has two capitals in a row, or a word with a space after it, or a word and a mark
	var two_caps := RegEx.create_from_string("[A-Z]{2,}")
	var phrase := RegEx.create_from_string("[A-Za-z]{3,} [A-Za-z]{2,}")
	var shout := RegEx.create_from_string("[A-Za-z]{4,}[!?.]")
	if two_caps.search(s) == null and phrase.search(s) == null and shout.search(s) == null:
		return false
	return true


func _mortar_in_flight() -> bool:
	for s in arena.shots.shots:
		if s.lob and s.kind == "mortar":
			return true
	return false


## How far (px) a mech's body circle sinks into a tower's collider; 0 or less when it is clear.
func _tower_overlap(p, tw) -> float:
	var box := tw.get_node("CollisionShape2D") as CollisionShape2D
	var body := p.get_node("CollisionShape2D") as CollisionShape2D
	var d: Vector2 = (body.global_position - box.global_position).abs() - (box.shape as RectangleShape2D).size * 0.5
	var dist := Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0)
	return (body.shape as CircleShape2D).radius - dist


## Counts frames where any mech is sunk into a tower (it cannot walk there: a tower was built over
## it), as `embedded_frames` / `episodes` in the summary. A mech still sunk after a second is
## wedged for good, which is an ERROR.
func _count_embedded() -> void:
	var now := false
	for p in GameManager.players:
		if not is_instance_valid(p) or p.flies():
			continue
		for tw in arena.towers:
			if is_instance_valid(tw) and _tower_overlap(p, tw) > 0.5:
				now = true
	if not now:
		_embedded_streak = 0
		return
	_embedded_frames += 1
	_embedded_streak += 1
	if _embedded_streak == 1:
		_embedded_episodes += 1
	elif _embedded_streak == 60:
		push_error("stuck: a mech has been sunk in a tower for a second")


func _hold_build_phase(frames: int) -> void:
	for i in frames:
		arena.build_timer = 30.0
		await get_tree().physics_frame


## Regression for "stuck on a tower" (--stuck). A pilot builds from up to 14px away, inside the
## tower's collider. For every pad, build a tower with the pilot standing at several spots around
## it, then check the mech is clear of the new collider and can walk away. Before the fix, pads with
## a fence or cliff face just behind them left the mech wedged between the tower and that wall.
func _stuck_run() -> void:
	var p = GameManager.players[0]
	var saved_seeds: int = GameManager.seeds
	GameManager.seeds = 99999
	for pl in GameManager.players:
		pl.input.bot_move = Vector2.ZERO
		pl.input.bot_held = {}
	var offsets := [Vector2(0, 0), Vector2(0, 4), Vector2(0, 10), Vector2(0, -4), Vector2(0, -10), Vector2(8, 0), Vector2(-8, 0)]
	for cell: Vector2i in ArenaMap.PADS:
		if arena.pad_towers.has(cell):
			continue
		for off: Vector2 in offsets:
			p.global_position = ArenaMap.cell_center(cell) + off
			p.velocity = Vector2.ZERO
			p.knock = Vector2.ZERO
			await _hold_build_phase(2)
			if p.global_position.distance_to(ArenaMap.cell_center(cell)) >= 14.0:
				continue   # it started inside a cliff and was pushed out of build range
			if not arena.try_build(p, cell, "gatling"):
				push_error("stuck: could not build on pad %s" % [cell])
				continue
			var tw = arena.pad_towers[cell]
			await _hold_build_phase(3)
			var sunk := _tower_overlap(p, tw)
			var can_walk := false
			for k in 8:
				if not p.test_move(p.global_transform, Vector2.from_angle(TAU * k / 8.0) * 3.0):
					can_walk = true
					break
			_stuck_cases += 1
			if sunk > 0.5 or not can_walk:
				_stuck_wedged += 1
				if _stuck_wedged <= 5:
					push_error("stuck: pad %s, pilot %s from its centre: wedged in the tower (sunk %.1fpx, can walk away: %s)" % [cell, off, sunk, can_walk])
			tw.destroy()
			await _hold_build_phase(1)
	p.global_position = ArenaMap.SILO_CENTER + Vector2(-40, 36)
	GameManager.seeds = saved_seeds
	GameManager.seeds_changed.emit(GameManager.seeds)
	arena.build_timer = MainArena.FIRST_BUILD_TIME   # the bots get their usual first build phase
	_stuck_stage = 2


func _finish() -> void:
	if cards_check and not _cards_done:
		push_error("cards: the check did not run")
	if shop and not _shop_done:
		_shop_fail("the check did not run")
	if mechs_check and _mech_stage != 3:
		_mech_fail("the check did not finish (stage %d)" % _mech_stage)
	if lang_check and not _lang_done:
		_lang_fail("the check did not run")
	if lang_check and Lang.missing.size() > 0:
		for s in Lang.missing.keys():
			_lang_fail("drawn in Lithuanian without a translation: '%s'" % s)
	if boss_check and _boss_stage != 9:
		_boss_fail("the check did not finish (stage %d, t=%.0f s, stage frames %d)" % [_boss_stage, t, _boss_frames])
	if final_run:
		if GameManager.phase == "victory":
			print("[smoke] final wave: WON after %.0f s (wave %d, boss log %s)" % [GameManager.run_time, GameManager.wave, arena.boss_log])
		elif GameManager.phase == "gameover":
			print("[smoke] final wave: the bots LOST at wave %d (boss log %s)" % [GameManager.wave, arena.boss_log])
		else:
			push_error("final wave: the run neither ended in victory nor in defeat (phase %s, wave %d)" % [GameManager.phase, GameManager.wave])
	if economy and not _economy_done:
		_econ_fail("the check did not run")
	if economy and _economy_done and _gate_stage != 3:
		_econ_fail("the Learning Mode gate check did not finish (stage %d)" % _gate_stage)
	if lob_free and _lob_stage != 2:
		push_error("lob-free: the check did not complete (stage %d)" % _lob_stage)
	set_physics_process(false)
	Engine.time_scale = 1.0
	if take_shots:
		_shot()
	print("[smoke] DONE phase=%s wave=%d max_wave=%d kills=%d silo=%.0f/%.0f seeds=%d towers=%d enemies=%d cards=%s" % [
		GameManager.phase, GameManager.wave, _max_wave, GameManager.kills, GameManager.silo_hp, GameManager.silo_max_hp,
		GameManager.seeds, arena.towers.size(), arena.enemies.size(), GameManager.owned_cards])
	if stuck and _stuck_stage != 2:
		push_error("stuck: the check did not complete (stage %d)" % _stuck_stage)
	print("[smoke] stuck: cases=%d wedged=%d embedded_frames=%d episodes=%d" % [_stuck_cases, _stuck_wedged, _embedded_frames, _embedded_episodes])
	print("[smoke] jetpack hops=%d math_stars=%d asked=%d" % [_hops, GameManager.math_stars, GameManager.math_asked])
	if mechs_check:
		print("[smoke] tank siege deploys=%d" % _sieges)
	print("[smoke] silo level=%d capacity=%d banked_total=%d" % [GameManager.silo_level, GameManager.silo_capacity, GameManager.seeds_banked_total])
	print("[smoke] vending machine: cards bought=%d seeds spent=%d" % [GameManager.card_purchases, GameManager.card_seeds_spent])
	for p in GameManager.players:
		print("[smoke] P%d %s hp=%.0f/%.0f pouch=%d heat=%.0f cards=%s" % [p.player_id, p.chassis, p.hp, p.max_hp(), p.pouch.amount, p.wheel.heat, p.owned_cards])
	get_tree().quit()
