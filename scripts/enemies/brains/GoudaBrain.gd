extends RatBrain
## The Great Horned Gouda, the final boss: the wheel of waxed cheese the Under-Scurriers worship. It lumbers towards
## the Silo and, as it is hurt, gets angrier. Three phases by health (above 2/3, 1/3 to 2/3, below 1/3):
##   SUMMON  rears up and calls Clan-Squeakers (and, later, a Jezzail and a Plague-Stink Monk) out of its holes
##   SPIT    lobs mold flasks onto the pilots and towers: they leave stinking green clouds
##   ROLL    winds up (a red lane shows where), then charges in a straight line, crushing what it hits. If it slams
##           into a wall it is DIZZY for a few seconds and takes extra damage: the moment to hit it hard
## When it falls the whole clan scatters and the run is won (MainArena.on_final_boss_defeated).

const SELF := preload("res://scripts/enemies/brains/GoudaBrain.gd")
const SUMMON_WINDUP := 1.1
const SPIT_WINDUP := 0.7
const ROLL_WINDUP := 0.95
const ROLL_SPEED := 185.0
const ROLL_MAX := 1.5
const DIZZY_TIME := 2.4
const DIZZY_BONUS := 1.4            # damage multiplier while dizzy
const LANE_W := 22.0                # the red telegraph lane, and the width of the crush
const MAX_ENEMIES := 70             # the Gouda stops summoning when the yard is this full

const SUMMON_CD := [13.0, 10.0, 7.5]
const ROLL_CD := [12.0, 8.0, 5.5]
const SPIT_CD := [8.0, 6.0, 4.0]
const SUMMON_SQUEAKERS := [5, 7, 9]
const SPIT_FLASKS := [2, 3, 5]

const BARKS := ["FOR THE HORNED ONE!", "Bow-bow! Seeds are GOUDA's!", "Cheesy-CRUSH the fluff-things!", "Squeak-worship me, little ones!"]
const SUMMON_BARKS := ["Rise-rise, my little crumbs!", "CLAN! CLAN! CLAN!"]
const ROLL_BARKS := ["ROLL-ROLL-ROLLLL!", "OUT OF MY WHEEL-WAY!"]
const HURT_BARKS := ["My rind! MY RIND!", "Cheese does NOT crumble!"]
const PHASE_BARKS := ["NOW I AM ANGRY! NOW I AM MOLD!", "You made the Horned One CROSS!"]

var state := "walk"           # walk | summon | spit | roll_windup | roll | dizzy | recover
var state_t := 0.0
var summon_cd := 6.0
var spit_cd := 3.5
var roll_cd := 12.0
var roll_dir := Vector2.RIGHT
var phase := 1
var _roll_t := 0.0
var _silo_hit := false
var _hit_ids: Array = []
var _spit_targets: Array = []
var _bark_t := 5.0
var _step_t := 0.0
var _hurt_t := 0.0
var _scale := 1.0
var _last_action := ""
var _trail_t := 0.0


func setup(r: RatEnemy) -> void:
	super.setup(r)
	_scale = clampf((r.hp_scale - 1.0) * 0.4 + 1.0, 1.0, 2.2)     # capped: at wave 20 a roll must not one-shot a mech
	var arena = GameManager.arena
	if arena != null and not arena.boss_log.has("summons"):
		arena.boss_log = {"summons": 0, "spits": 0, "rolls": 0, "crashes": 0, "phase": 1}


func get_bark_offset() -> float:
	return -62.0


func _log(key: String) -> void:
	var arena = GameManager.arena
	if arena != null:
		arena.boss_log[key] = int(arena.boss_log.get(key, 0)) + 1


## 1, 2 or 3 by how much health is left.
func _phase_now() -> int:
	var f := rat.hp / maxf(rat.max_hp, 1.0)
	return 1 if f > 0.66 else (2 if f > 0.33 else 3)


func physics(delta: float) -> void:
	_hurt_t = maxf(0.0, _hurt_t - delta)
	summon_cd -= delta
	spit_cd -= delta
	roll_cd -= delta
	_bark_t -= delta
	var p := _phase_now()
	if p != phase:
		phase = p
		_on_phase_change()
	match state:
		"summon":
			_hold()
			state_t -= delta
			_summon_fx(delta)
			if state_t <= 0.0:
				_do_summon()
				_set_state("recover", 0.55)
		"spit":
			_hold()
			state_t -= delta
			if state_t <= 0.0:
				_do_spit()
				_set_state("recover", 0.45)
		"roll_windup":
			_hold()
			state_t -= delta
			# the lane follows its target for the first half of the wind-up, then locks
			if state_t > ROLL_WINDUP * 0.45:
				_aim_roll()
			if state_t <= 0.0:
				_start_roll()
		"roll":
			_roll(delta)
		"dizzy":
			_hold()
			state_t -= delta
			if state_t <= 0.0:
				_set_state("walk", 0.0)
		"recover":
			_hold()
			state_t -= delta
			if state_t <= 0.0:
				_set_state("walk", 0.0)
		_:
			_walk(delta)
	if _bark_t <= 0.0:
		_bark_t = randf_range(8.0, 12.0)
		JuiceManager.bark(rat, BARKS[randi() % BARKS.size()], "boss", false, 5.0)


func _set_state(s: String, t: float) -> void:
	state = s
	state_t = t


func _hold() -> void:
	rat.velocity = rat.knock
	rat.move_and_slide()


func _walk(delta: float) -> void:
	var arena = GameManager.arena
	# heavy rocking steps
	_step_t -= delta
	if _step_t <= 0.0 and rat.velocity.length() > 5.0:
		_step_t = 0.55
		JuiceManager.add_trauma(0.07)
		arena.fx.dust(rat.global_position + Vector2(randf_range(-10, 10), 0), 3)
	rat.default_ai(delta, 1.0 + 0.2 * float(phase - 1))
	# pick the next move (one at a time, in this order of urgency)
	if summon_cd <= 0.0 and arena.enemies.size() < MAX_ENEMIES:
		_start_summon()
	elif roll_cd <= 0.0 and _roll_target() != null:
		_start_roll_windup()
	elif spit_cd <= 0.0 and not _pick_spit_targets().is_empty():
		_start_spit()


# ------------------------------------------------------------------ summon

func _start_summon() -> void:
	_last_action = "summon"
	_set_state("summon", SUMMON_WINDUP)
	summon_cd = float(SUMMON_CD[phase - 1])
	Sfx.play("ogre_roar", 0.65, -2.0)
	JuiceManager.add_trauma(0.35)
	JuiceManager.bark(rat, SUMMON_BARKS[randi() % SUMMON_BARKS.size()], "boss", true)


func _summon_fx(delta: float) -> void:
	var arena = GameManager.arena
	if randf() < 0.6:
		var a := randf() * TAU
		arena.fx.particle(rat.global_position + Vector2(cos(a) * 26.0, sin(a) * 9.0 - 6.0), Vector2(0, -34), 0.5,
			PixelArt.C["z"], 1.0, -20.0, 1.5)
	if randf() < 0.1:
		arena.fx.ring(rat.global_position + Vector2(0, -4), 30.0 * (1.0 - state_t / SUMMON_WINDUP) + 8.0, PixelArt.C["z"], 0.2)


func _do_summon() -> void:
	var arena = GameManager.arena
	_log("summons")
	var n: int = int(SUMMON_SQUEAKERS[phase - 1])
	var kinds: Array = []
	for i in n:
		kinds.append("squeaker")
	if phase >= 2:
		kinds.append("jezzail")
	if phase >= 3:
		kinds.append("monk")
	var hp_mult := maxf(1.0, rat.hp_scale * 0.8)
	for i in kinds.size():
		var a := TAU * float(i) / float(kinds.size()) + randf() * 0.4
		var pos := rat.global_position + Vector2(cos(a), sin(a) * 0.7) * randf_range(26.0, 40.0)
		if arena.map.blocks_walker(ArenaMap.to_cell(pos)):
			pos = rat.global_position + Vector2(0, 22)
		var r = arena.spawn_rat(String(kinds[i]), pos, hp_mult, 1.0)
		r.spawn_t = 0.35
	arena.fx.ring(rat.global_position + Vector2(0, -4), 44.0, PixelArt.C["z"], 0.35)
	arena.fx.burst(rat.global_position + Vector2(0, -10), 18, [PixelArt.C["y"], PixelArt.C["Y"], PixelArt.C["z"]],
		40, 140, 0.3, 0.7, 1.0, 120.0)
	JuiceManager.add_trauma(0.3)
	Sfx.play("squeak_rat", 0.6, -2.0)


# ------------------------------------------------------------------ spit

func _pick_spit_targets() -> Array:
	var out: Array = []
	var maxd := 230.0
	for p in GameManager.players:
		if is_instance_valid(p) and not p.downed and rat.global_position.distance_to(p.global_position) < maxd:
			out.append(p)
	var arena = GameManager.arena
	for t in arena.towers:
		if is_instance_valid(t) and t.alive and rat.global_position.distance_to(t.global_position) < maxd and randf() < 0.5:
			out.append(t)
	return out


func _start_spit() -> void:
	_last_action = "spit"
	_set_state("spit", SPIT_WINDUP)
	spit_cd = float(SPIT_CD[phase - 1])
	_spit_targets = _pick_spit_targets()
	Sfx.play("throw", 0.5, -2.0)


func _do_spit() -> void:
	var arena = GameManager.arena
	_log("spits")
	var flasks: int = int(SPIT_FLASKS[phase - 1])
	var from: Vector2 = rat.global_position + Vector2(0, -34)
	for i in flasks:
		var tgt = null
		var valid: Array = _spit_targets.filter(func(t): return is_instance_valid(t))
		if not valid.is_empty():
			tgt = valid[i % valid.size()]
		var land_at: Vector2 = (tgt.global_position if tgt != null else rat.global_position + Vector2.from_angle(randf() * TAU) * 60.0)
		land_at += Vector2(randf_range(-14.0, 14.0), randf_range(-10.0, 10.0))
		var dur := clampf(from.distance_to(land_at) / 150.0, 0.5, 1.2)
		# a script constant and a float, never a node or `self`: the Gouda can be gone before the flask lands
		var cloud_scale := _scale
		var land := func(pos: Vector2) -> void: SELF._flask_land(pos, cloud_scale)
		arena.shots.lob(from, land_at, dur, 44.0, "gas_flask", land, {"team": 1})
	_spit_targets = []
	Sfx.play("throw", 0.8, -4.0)


static func _flask_land(pos: Vector2, cloud_scale: float) -> void:
	var arena = GameManager.arena
	if arena == null or not is_instance_valid(arena) or GameManager.phase == "gameover" or GameManager.phase == "victory":
		return
	arena.hazards.add("gas", pos, 24.0, 7.0, 7.0 * cloud_scale)
	arena.fx.ring(pos, 20.0, PixelArt.C["z"], 0.25)
	arena.fx.burst(pos, 10, [PixelArt.C["z"], PixelArt.C["Z"], PixelArt.C["x"]], 20, 70, 0.3, 0.6, 1.0, 40.0)
	Sfx.play_var("punch", 0.7, 0.1, -10.0)


# ------------------------------------------------------------------ roll

## What the charge runs at: the nearest living pilot within reach, else the Silo.
func _roll_target():
	var p = GameManager.nearest_player(rat.global_position, 260.0)
	if p != null:
		return p
	return ArenaMap.SILO_CENTER if rat.global_position.distance_to(ArenaMap.SILO_CENTER) < 320.0 else null


func _aim_roll() -> void:
	var t = _roll_target()
	var at: Vector2 = ArenaMap.SILO_CENTER
	if t is Vector2:
		at = t
	elif t != null:
		at = t.global_position
	roll_dir = (at - rat.global_position).normalized()
	if roll_dir == Vector2.ZERO:
		roll_dir = Vector2.LEFT
	rat.facing = 1.0 if roll_dir.x >= 0.0 else -1.0


func _start_roll_windup() -> void:
	_last_action = "roll"
	roll_cd = float(ROLL_CD[phase - 1])
	_set_state("roll_windup", ROLL_WINDUP)
	_aim_roll()
	Sfx.play("ogre_roar", 0.8, -4.0)
	JuiceManager.bark(rat, ROLL_BARKS[randi() % ROLL_BARKS.size()], "boss", true)


func _start_roll() -> void:
	_log("rolls")
	_set_state("roll", ROLL_MAX)
	_roll_t = 0.0
	_silo_hit = false
	_hit_ids.clear()
	Sfx.play("throw", 0.4, 0.0)


func _roll(delta: float) -> void:
	var arena = GameManager.arena
	_roll_t += delta
	rat.velocity = roll_dir * ROLL_SPEED * (1.15 if phase >= 3 else 1.0) + rat.knock * 0.3
	rat.move_and_slide()
	_trail_t -= delta
	if _trail_t <= 0.0:
		_trail_t = 0.05
		arena.fx.dust(rat.global_position + Vector2(randf_range(-8, 8), 0), 2)
	JuiceManager.add_trauma(0.04)
	var pos := rat.global_position
	var reach := rat.radius + 6.0
	for p in GameManager.players:
		if is_instance_valid(p) and not p.downed and not _hit_ids.has(p.get_instance_id()) \
				and pos.distance_to(p.global_position) < reach + 4.0:
			_hit_ids.append(p.get_instance_id())
			p.take_damage(32.0 * _scale, pos)
			p.knock += roll_dir * 260.0
	for t in arena.towers:
		if is_instance_valid(t) and t.alive and not _hit_ids.has(t.get_instance_id()) \
				and pos.distance_to(t.global_position) < reach + 8.0:
			_hit_ids.append(t.get_instance_id())
			t.take_damage(90.0 * _scale, rat)
			arena.fx.burst(t.global_position, 10, [PixelArt.C["t"], PixelArt.C["T"], PixelArt.C["y"]], 40, 120, 0.2, 0.5, 1.0, 120.0)
	if not _silo_hit and pos.distance_to(ArenaMap.SILO_CENTER) < ArenaMap.SILO_RADIUS + rat.radius:
		_silo_hit = true
		GameManager.damage_silo(70.0 * _scale)
		arena.on_silo_hit(pos)
		_crash(pos)
		return
	if rat.get_slide_collision_count() > 0 and _roll_t > 0.15:
		_crash(pos)
	elif _roll_t >= ROLL_MAX:
		_set_state("recover", 0.7)


## Slammed into something solid: dust, shaking, and a few dizzy seconds in which it takes extra damage.
func _crash(pos: Vector2) -> void:
	var arena = GameManager.arena
	_log("crashes")
	_set_state("dizzy", DIZZY_TIME)
	rat.velocity = Vector2.ZERO
	rat.knock = -roll_dir * 60.0
	arena.fx.ring(pos, 30.0, PixelArt.C["w"], 0.3)
	arena.fx.burst(pos, 22, [PixelArt.C["T"], PixelArt.C["b"], PixelArt.C["y"], PixelArt.C["w"]], 60, 180, 0.3, 0.7, 1.0, 160.0)
	JuiceManager.add_trauma(0.7)
	JuiceManager.hit_stop(0.07)
	Sfx.play("explosion", 0.6, -2.0)
	GameManager.arena.fx.float_text(pos + Vector2(0, -50), "DIZZY!", PixelArt.C["y"], 1.4, 16.0)


# ------------------------------------------------------------------ hurt, phases and death

func modify_damage(amount: float, _info: Dictionary) -> float:
	return amount * (DIZZY_BONUS if state == "dizzy" else 1.0)


func on_damaged(amount: float, _info: Dictionary) -> void:
	if amount >= 20.0:
		_hurt_t = 0.2
	if randf() < 0.01:
		JuiceManager.bark(rat, HURT_BARKS[randi() % HURT_BARKS.size()], "boss", false, 8.0)


func _on_phase_change() -> void:
	var arena = GameManager.arena
	if phase > 1:
		arena.boss_log["phase"] = phase
		summon_cd = minf(summon_cd, 1.5)       # it calls its clan at once
		if state == "walk":
			_set_state("recover", 0.4)
		Sfx.play("ogre_roar", 0.55)
		JuiceManager.add_trauma(0.6)
		JuiceManager.bark(rat, PHASE_BARKS[randi() % PHASE_BARKS.size()], "boss", true)
		GameManager.say("THE GOUDA IS ANGRY!" if phase == 2 else "THE GOUDA IS FURIOUS!", "", Color8(255, 150, 60))
		arena.fx.ring(rat.global_position + Vector2(0, -6), 40.0, PixelArt.C["r"], 0.4)


func on_death(_info: Dictionary) -> void:
	var arena = GameManager.arena
	var pos := rat.global_position + Vector2(0, -22)
	arena.fx.explosion(pos, 40.0, "fire")
	arena.fx.explosion(pos + Vector2(randf_range(-10, 10), -8), 26.0, "warp")
	arena.fx.burst(pos, 40, [PixelArt.C["y"], PixelArt.C["Y"], PixelArt.C["r"], PixelArt.C["w"]], 60, 220, 0.5, 1.2, 2.0, 160.0)
	arena.seeds.spawn(rat.global_position + Vector2(0, -4), 60, 120.0)
	JuiceManager.hit_stop(0.25)
	JuiceManager.add_trauma(1.0)
	JuiceManager.screen_flash(Color(1.0, 0.9, 0.5, 0.5), 0.3)
	Sfx.play("explosion", 0.5)
	Sfx.play("ogre_roar", 0.45, -2.0)
	JuiceManager.bark_at(pos + Vector2(0, -34), "Gouda... crumbles... sleepy-tired...", "boss")
	GameManager.say("THE GREAT HORNED GOUDA FALLS!", "THE UNDER-SCURRIERS FLEE", Color8(255, 214, 64))
	arena.on_final_boss_defeated()


func corpse_data(ci: RatEnemy) -> Dictionary:
	return {"kind": "gouda", "variant": 0, "pos": ci.global_position, "facing": ci.facing,
		"knock": Vector2.ZERO, "vel": Vector2.ZERO}


# ------------------------------------------------------------------ drawing

func draw(ci: RatEnemy) -> void:
	var tms := Time.get_ticks_msec()
	# the roll's red lane while it winds up (and a thin one while it charges)
	if state == "roll_windup" or state == "roll":
		var prog := 1.0 - clampf(state_t / ROLL_WINDUP, 0.0, 1.0) if state == "roll_windup" else 1.0
		var blink := 0.5 + 0.5 * sin(tms * 0.04)
		var len := 170.0
		var normal := roll_dir.orthogonal()
		var a := Vector2(0, -4)
		var pts := PackedVector2Array([a + normal * LANE_W * 0.5, a + normal * LANE_W * 0.5 + roll_dir * len,
			a - normal * LANE_W * 0.5 + roll_dir * len, a - normal * LANE_W * 0.5])
		ci.draw_colored_polygon(pts, Color(1.0, 0.25, 0.2, 0.10 + 0.12 * prog * blink))
		ci.draw_line(a + normal * LANE_W * 0.5, a + normal * LANE_W * 0.5 + roll_dir * len, Color(1.0, 0.4, 0.3, 0.5 + 0.3 * blink), 1.0)
		ci.draw_line(a - normal * LANE_W * 0.5, a - normal * LANE_W * 0.5 + roll_dir * len, Color(1.0, 0.4, 0.3, 0.5 + 0.3 * blink), 1.0)
	# which face: roaring while it calls its clan, winds up, charges or is in its last third
	var sprite := "gouda_boss_0"
	if state == "summon" or state == "roll_windup" or state == "roll" or phase >= 3:
		sprite = "gouda_boss_1"
	if state == "dizzy":
		sprite = "gouda_boss_dizzy"
	var shake := Vector2.ZERO
	var squash := Vector2.ONE
	var lift := 0.0
	match state:
		"summon":
			shake = Vector2(randi_range(-1, 1), 0)
			lift = -2.0 - roundf(sin(tms * 0.02) * 1.0)
		"spit":
			squash = Vector2(1.04, 0.94)
			shake = Vector2(randi_range(-1, 1), 0)
		"roll_windup":
			var p := 1.0 - clampf(state_t / ROLL_WINDUP, 0.0, 1.0)
			squash = Vector2(1.0 + 0.12 * p, 1.0 - 0.14 * p)      # crouching down
			shake = Vector2(randi_range(-1, 1), randi_range(-1, 1)) * (1.0 if p > 0.4 else 0.0)
		"roll":
			squash = Vector2(1.14, 0.9)
		"dizzy":
			shake = Vector2(roundf(sin(tms * 0.03) * 2.0), 0)
		_:
			if ci.moving():
				squash = Vector2(1.0 + 0.03 * sin(ci.anim_t * 5.0), 1.0 - 0.03 * sin(ci.anim_t * 5.0))
				lift = -absf(sin(ci.anim_t * 2.5)) * 1.5
			else:
				squash = Vector2(1.0, 1.0 + 0.02 * sin(ci.anim_t * 2.0))
	var tint := Color.WHITE
	if phase >= 3:
		tint = Color(1.0, 0.82 + 0.1 * sin(tms * 0.01), 0.82 + 0.1 * sin(tms * 0.01))    # glowing hot
	if _hurt_t > 0.0:
		tint = Color(1.2, 1.0, 1.0)
	var tex := PixelArt.tex(sprite)
	var sz := tex.get_size()
	# anchored at the feet, scaled by the squash, and not mirrored (its face is symmetrical)
	ci.draw_set_transform(ci.vis_off + shake + Vector2(0, lift), 0.0, squash)
	ci.draw_texture(tex, Vector2(-roundf(sz.x / 2.0), -sz.y + 1), tint * ci._status_mod)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# glowing horn tips while it summons
	if state == "summon":
		var g := 0.5 + 0.5 * sin(tms * 0.02)
		for side in [-1.0, 1.0]:
			PixelArt.draw_disk(ci, Vector2(side * 26.0, -47.0 + lift), 3.0, Color(0.5, 1.0, 0.3, 0.5 * g))
	# dizzy stars orbiting the horns
	if state == "dizzy":
		var ang := tms * 0.008
		for i in 4:
			var q := Vector2(cos(ang + i * TAU / 4.0) * 18.0, -50.0 + sin(ang + i * TAU / 4.0) * 3.0)
			ci.draw_rect(Rect2(q.round(), Vector2(2, 2)), Color8(255, 214, 64) if i % 2 == 0 else Color8(255, 248, 231))


func spawn_sprite(_ci: RatEnemy) -> String:
	return "gouda_boss_0"
