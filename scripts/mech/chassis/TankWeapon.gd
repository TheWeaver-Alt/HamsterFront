extends WeaponMount
## HOWITZER-9: fire = an artillery shell lobbed onto the nearest rat in the aim cone. Alt = SIEGE MODE, a toggle
## (the owner's idea, 2026-11-05): the tank plants itself, so it cannot walk and takes less damage, and its shells
## reach much farther, hit much harder and splash wider, but come slower. Planting shakes the ground: the old Stomp
## (stuns everything beside the tank) now happens the moment the tank is dug in. ADR-0003.
##
## mode: "mobile" -> (alt) "deploying" -> "siege" -> (alt) "packing" -> "mobile". Nothing fires during the two
## transitions, and the alt button is locked until they are over.

const SELF := preload("res://scripts/mech/chassis/TankWeapon.gd")

const MOBILE := {"min": 30.0, "max": 200.0, "cone": 0.6, "damage": 26.0, "cooldown": 0.8, "radius": 24.0}
const SIEGE := {"min": 70.0, "max": 340.0, "cone": 0.95, "damage": 55.0, "cooldown": 1.45, "radius": 36.0}
const DEPLOY_TIME := 0.8
const PACK_TIME := 0.5
const SIEGE_DAMAGE_TAKEN := 0.6    # dug in: 40% less damage
const SIEGE_KNOCK := 0.25          # and hard to shove

var mode := "mobile"
var _state_t := 0.0
var _slide := 0.0              # how far the barrel has slid back after a shot


func _tick_extra(delta: float) -> void:
	_slide = move_toward(_slide, 0.0, 22.0 * delta)
	if mech.downed and mode != "mobile":
		mode = "mobile"            # a wrecked tank is not dug in (a revive starts mobile)
		_state_t = 0.0
	if mode == "deploying" or mode == "packing":
		_state_t -= delta
		if _state_t <= 0.0:
			if mode == "deploying":
				mode = "siege"
				_plant()
			else:
				mode = "mobile"


## The numbers for the current mode.
func cfg() -> Dictionary:
	return SIEGE if mode == "siege" else MOBILE


func is_sieged() -> bool:
	return mode == "siege"


func move_mult() -> float:
	return 1.0 if mode == "mobile" else 0.0


func damage_taken_mult() -> float:
	return SIEGE_DAMAGE_TAKEN if mode == "siege" else 1.0


func knock_mult() -> float:
	return 1.0 if mode == "mobile" else SIEGE_KNOCK


## 0 when the tank is rolling, 1 when it is dug in; eased while it deploys or packs up (the stabilizers swing).
func plant_amount() -> float:
	match mode:
		"deploying":
			return 1.0 - clampf(_state_t / DEPLOY_TIME, 0.0, 1.0)
		"siege":
			return 1.0
		"packing":
			return clampf(_state_t / PACK_TIME, 0.0, 1.0)
	return 0.0


func status_text() -> String:
	match mode:
		"deploying":
			return "DIGGING IN"
		"siege":
			return "SIEGE"
		"packing":
			return "PACKING"
	return ""


func muzzle_pos(side: float = 0.0) -> Vector2:
	return global_position + aim * 22.0 + aim.orthogonal() * side


## Where the shell should land: on the best rat in the aim cone, else a fixed distance along the aim.
func _aim_point() -> Vector2:
	var arena = _arena()
	var best = null
	var best_score := INF
	var c := cfg()
	if arena != null:
		for e in arena.enemies:
			if not is_instance_valid(e) or not e.alive:
				continue
			var to: Vector2 = e.global_position - global_position
			var d := to.length()
			if d < float(c["min"]) or d > float(c["max"]):
				continue
			var off := absf(aim.angle_to(to))
			if off > float(c["cone"]):
				continue
			var score := d + off * 120.0
			if score < best_score:
				best_score = score
				best = e.global_position + (e.velocity * 0.6).limit_length(24.0)
	if best != null:
		return best
	return global_position + aim * (200.0 if is_sieged() else 95.0)


func _fire() -> void:
	var arena = _arena()
	if arena == null:
		return
	var c := cfg()
	cooldown = float(c["cooldown"]) / mech.fire_rate_mult()
	var target := _aim_point()
	var mp := muzzle_pos()
	var dist := mp.distance_to(target)
	var flight := 0.55 + dist / 420.0
	var shells: int = 1 + mech.stats.gi("extra_projectiles") / 2
	var dmg: float = float(c["damage"]) * mech.damage_mult()
	var radius: float = float(c["radius"])
	var owner_ref: WeakRef = weakref(mech)
	for i in shells:
		var land := target
		if i > 0:
			land += Vector2(randf_range(-22.0, 22.0), randf_range(-14.0, 14.0))
		# a WeakRef and a script constant, never the nodes: the tank can be gone before the shell lands
		arena.shots.lob(mp, land, flight, 34.0 + dist * 0.14, "mortar",
			func(p: Vector2): SELF._land(p, radius, dmg, owner_ref), {"owner": mech})
	arena.fx.flash(mp, aim.angle(), 14.0 if is_sieged() else 10.0, Color8(255, 222, 170), 0.08)
	arena.fx.burst(mp, 8, [PixelArt.C["w"], PixelArt.C["W"], PixelArt.C["y"]], 30, 90, 0.2, 0.5, 1.0, 100.0, 3.0, aim, 0.6)
	arena.fx.smoke(mp, 3)
	recoil = 5.0 if is_sieged() else 4.0
	_slide = 5.0 if is_sieged() else 4.0
	mech.visual.kick(Vector2(0.05, -0.04) if is_sieged() else Vector2(0.1, -0.08))
	mech.knock -= aim * (8.0 if is_sieged() else 50.0)
	JuiceManager.add_trauma(0.3 if is_sieged() else 0.2)
	Sfx.play_var("mortar_fire", 0.8, 0.08, -2.0)


## A shell lands: damage with falloff, a blast, scorch, shaking.
static func _land(pos: Vector2, radius: float, dmg: float, owner_ref: WeakRef) -> void:
	var arena = GameManager.arena
	if arena == null or not is_instance_valid(arena):
		return
	var info := {"stun": 0.4, "kind": "shell"}
	var owner_node = owner_ref.get_ref()
	if owner_node != null:
		info["owner"] = owner_node
	for e in arena.enemies_in_radius(pos, radius):
		if is_instance_valid(e) and e.alive:
			var falloff := 1.0 - 0.4 * clampf(pos.distance_to(e.global_position) / radius, 0.0, 1.0)
			e.take_damage(dmg * falloff, pos, 120.0, info)
	arena.fx.explosion(pos, radius * 0.8, "fire")
	arena.fx.ring(pos, radius, Color8(255, 222, 170), 0.25)
	arena.hazards.add("scorch", pos, radius * 0.4, 6.0)
	JuiceManager.add_trauma(0.22)
	Sfx.play_var("explosion", 1.1, 0.1, -8.0)


## Alt: dig in (mobile -> siege) or pack up (siege -> mobile). The two transitions lock the trigger and the button.
func _alt() -> void:
	var arena = _arena()
	if arena == null:
		return
	if mode == "mobile":
		mode = "deploying"
		_state_t = DEPLOY_TIME
		alt_cd = DEPLOY_TIME + 0.3
		cooldown = maxf(cooldown, DEPLOY_TIME)
		mech.visual.kick(Vector2(0.2, -0.22))
		arena.fx.dust(mech.global_position + Vector2(-16, 0), 4)
		arena.fx.dust(mech.global_position + Vector2(16, 0), 4)
		Sfx.play_var("explosion", 0.5, 0.05, -10.0)
	elif mode == "siege":
		mode = "packing"
		_state_t = PACK_TIME
		alt_cd = PACK_TIME + 0.3
		cooldown = maxf(cooldown, PACK_TIME)
		arena.fx.dust(mech.global_position + Vector2(-16, 0), 3)
		arena.fx.dust(mech.global_position + Vector2(16, 0), 3)
		Sfx.play_var("select", 0.6, 0.05, -4.0)


## The tank has just dug in: the ground shakes. Damages a little, knocks back and stuns everything beside it
## for about a second (this is the old Stomp).
func _plant() -> void:
	var arena = _arena()
	if arena == null:
		return
	var origin: Vector2 = mech.global_position + Vector2(0, -2)
	var radius: float = 46.0 * mech.stats.g("alt_size_mult")
	var dmg: float = 12.0 * mech.stats.g("alt_damage_mult") * mech.damage_mult()
	var hit_any := false
	for e in arena.enemies_in_radius(origin, radius + 10.0):
		if not is_instance_valid(e) or not e.alive:
			continue
		if origin.distance_to(e.global_position) > radius + e.radius:
			continue
		e.take_damage(dmg, origin, 280.0, {"owner": mech, "kind": "stomp", "stun": 1.1})
		hit_any = true
	arena.fx.ring(origin, radius, Color8(255, 248, 231), 0.3)
	arena.fx.ring(origin, radius * 0.6, PixelArt.C["t"], 0.25)
	arena.fx.dust(origin, 14)
	mech.visual.kick(Vector2(0.3, -0.35))
	JuiceManager.add_trauma(0.4)
	if hit_any:
		JuiceManager.hit_stop(0.05)
	Sfx.play_var("explosion", 0.7, 0.08, -4.0)


## While dug in: a landing reticle where the next shell will fall, and a faint ring at the shortest range
## (the tank cannot hit what is closer than that). Drawn on the mech's overlay, so positions are relative to the mech.
func draw_overlay(ci: Node2D) -> void:
	if not is_sieged() or mech.downed:
		return
	var land: Vector2 = _aim_point() - mech.global_position
	var blink := int(Time.get_ticks_msec() / 160) % 2 == 0
	var col := Color8(255, 222, 170) if blink else Color8(255, 150, 70)
	PixelArt.draw_ring(ci, land, 5.0, col)
	for a in [Vector2(-8, 0), Vector2(5, 0), Vector2(0, -8), Vector2(0, 5)]:
		var arm: Vector2 = a
		ci.draw_rect(Rect2(land + arm, Vector2(3, 1) if arm.y == 0.0 else Vector2(1, 3)), col)
	var near := float(SIEGE["min"])
	for i in 28:
		if i % 2 == 0:
			var ang := TAU * i / 28.0
			ci.draw_rect(Rect2((Vector2(cos(ang), sin(ang) * 0.75) * near + Vector2(0, -6)).round(), Vector2(1, 1)), Color(1, 0.85, 0.6, 0.35))


func _draw_weapon() -> void:
	draw_texture(PixelArt.tex("tank_barrel"), Vector2(-2.0 - _slide, -2.0).round())
