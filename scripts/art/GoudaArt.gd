extends RefCounted
## The Great Horned Gouda, the final boss: a wheel of waxed gouda with curling horns that the Under-Scurriers
## worship (the game-over idol, `horned_gouda` in UIArt, is the same god). 64x56, feet at the bottom.
## Names:
##   gouda_boss_0       calm: glowing green eyes and a toothy grin
##   gouda_boss_1       roaring: brows down, mouth wide open (summoning, charging, the last third of its health)
##   gouda_boss_dizzy   after a crash: spiral eyes, tongue out
##   gouda_crumb_<0..3> a chunk of broken wheel (death animation)

const PA := preload("res://autoloads/PixelArt.gd")
const W := 64
const H := 56
const CX := 32.0


static func make(n: String) -> Image:
	match n:
		"gouda_boss_0":
			return boss(0)
		"gouda_boss_1":
			return boss(1)
		"gouda_boss_dizzy":
			return boss(2)
	if n.begins_with("gouda_crumb_"):
		return crumb(int(n.substr(12)))
	return null


## mood: 0 calm, 1 roaring, 2 dizzy
static func boss(mood: int) -> Image:
	var img := PA.new_img(W, H)
	_horns(img)
	_wheel(img)
	_face(img, mood)
	return PA.outline(img)


static func _horns(img: Image) -> void:
	# two curling bone horns that rise from the rim of the top face, swing out and curl in at the tips
	for side in [-1.0, 1.0]:
		var sd: float = side
		for k in 20:
			var t := k / 19.0
			var x: float = CX + sd * (17.0 + t * 12.0 + sin(t * PI) * 3.0 - t * t * 5.0)
			var y := 24.0 - t * 19.0 + t * t * 3.0
			var r := lerpf(4.2, 1.1, t)
			PA.disk(img, x, y, r, PA.col("l") if k % 5 != 0 else PA.col("h"))
		# a darker underside so the horns have volume
		for k in 18:
			var t2 := k / 17.0
			var x2: float = CX + sd * (17.0 + t2 * 12.0 + sin(t2 * PI) * 3.0 - t2 * t2 * 5.0) + sd * 1.0
			var y2 := 25.0 - t2 * 19.0 + t2 * t2 * 3.0
			PA.px(img, int(x2), int(y2 + 1.0), PA.col("H"))


static func _wheel(img: Image) -> void:
	# side band, with the red wax coat around the bottom edge
	PA.ellipse(img, CX, 41, 27, 12, PA.col("Y"))
	PA.rect(img, int(CX - 27), 29, 54, 12, PA.col("Y"))
	PA.ellipse(img, CX, 41, 27, 12, PA.col("Y"))
	# the wax: a red band along the lower rim, with a bright lip
	PA.rect(img, int(CX - 27), 44, 54, 4, PA.col("r"))
	PA.ellipse(img, CX, 47, 27, 7, PA.col("r"))
	PA.rect(img, int(CX - 27), 44, 54, 1, PA.col("o"))
	PA.rect(img, int(CX - 25), 47, 50, 1, PA.col("R"))
	# top face, ringed with wax
	PA.ellipse(img, CX, 31, 27, 12, PA.col("r"))
	PA.ellipse(img, CX, 31, 25, 10.5, PA.col("y"))
	# a lit crescent and the cheese holes
	for x in range(-18, 10):
		PA.px(img, int(CX) + x, 22 + int(abs(x) * 0.12), PA.col("I"))
	for hp in [Vector2(-19, 33), Vector2(17, 35), Vector2(-4, 40), Vector2(22, 29), Vector2(-24, 44), Vector2(9, 43), Vector2(-14, 38)]:
		PA.ellipse(img, CX + hp.x, hp.y, 3.0, 2.0, PA.col("Y").darkened(0.18))
		PA.px(img, int(CX + hp.x) - 1, int(hp.y) - 1, PA.col("Y"))
	# wax drips down the side band
	for dx in [-20, -8, 6, 19]:
		PA.rect(img, int(CX) + dx, 41, 2, 4, PA.col("r"))
		PA.px(img, int(CX) + dx, 45, PA.col("R"))
	# a gold seal on the front of the band
	PA.rect(img, int(CX) - 4, 38, 8, 5, PA.col("Y"))
	PA.rect(img, int(CX) - 3, 39, 6, 3, PA.col("y"))
	PA.px(img, int(CX), 40, PA.col("R"))


static func _face(img: Image, mood: int) -> void:
	var ink := PA.col("k")
	var glow := PA.col("z")
	for side in [-1.0, 1.0]:
		var sd: float = side
		var ex := CX + sd * 10.0
		match mood:
			0:
				PA.ellipse(img, ex, 28, 5.0, 3.4, glow)
				PA.rect(img, int(ex), 25, 1, 6, ink)               # slit pupil
				PA.px(img, int(ex - sd * 3.0), 26, PA.col("x"))
			1:
				PA.ellipse(img, ex, 28, 5.0, 3.0, PA.col("I"))
				PA.rect(img, int(ex), 26, 1, 5, PA.col("r"))
				# angry brows slanting down towards the middle
				for k in 7:
					PA.px(img, int(ex - sd * 4.0 + sd * k), int(23 + k * 0.6 if sd < 0.0 else 23 + (6 - k) * 0.6 + 0.0), ink)
					PA.px(img, int(ex - sd * 4.0 + sd * k), int(24 + k * 0.6 if sd < 0.0 else 24 + (6 - k) * 0.6), ink)
			_:
				# spiral eyes: a ring with a dot
				PA.ring(img, ex, 28, 3.6, 1.0, ink)
				PA.px(img, int(ex), 28, ink)
				PA.px(img, int(ex + 1.0), 27, ink)
	match mood:
		0:
			# a wide grin with teeth
			for k in 23:
				var x := int(CX - 11 + k)
				var y := 36 + int(sin(k / 22.0 * PI) * 3.0)
				PA.px(img, x, y, ink)
				PA.px(img, x, y + 1, ink)
				if k % 4 == 1:
					PA.px(img, x, y, PA.col("w"))
					PA.px(img, x, y + 1, PA.col("w"))
		1:
			# the roar: a dark open mouth with fangs top and bottom and a red tongue
			PA.ellipse(img, CX, 38, 10.0, 4.6, ink)
			PA.ellipse(img, CX, 40, 6.0, 2.2, PA.col("R"))
			for k in 5:
				PA.rect(img, int(CX - 8 + k * 4), 34, 2, 2, PA.col("w"))
				PA.rect(img, int(CX - 6 + k * 3), 42, 2, 1, PA.col("w"))
		_:
			PA.ellipse(img, CX, 38, 5.0, 2.2, ink)
			PA.rect(img, int(CX) - 2, 38, 5, 3, PA.col("p"))          # tongue lolling out
			PA.px(img, int(CX), 41, PA.col("P"))


## A broken piece of wheel (24 px at most), for the death animation.
static func crumb(i: int) -> Image:
	var img := PA.new_img(12, 10)
	var shapes := [
		[[2, 3, 8, 5]],
		[[1, 4, 6, 4], [4, 2, 6, 5]],
		[[3, 2, 5, 6], [1, 5, 4, 3]],
		[[2, 3, 7, 4], [6, 5, 4, 3]],
	]
	for r in shapes[i % 4]:
		PA.rect(img, int(r[0]), int(r[1]), int(r[2]), int(r[3]), PA.col("y"))
		PA.rect(img, int(r[0]), int(r[1]) + int(r[3]) - 1, int(r[2]), 1, PA.col("Y"))
	if i % 2 == 0:
		PA.rect(img, 2, 2, 3, 2, PA.col("r"))          # a flake of wax
	PA.px(img, 5, 5, PA.col("Y").darkened(0.2))
	return PA.outline(img)
