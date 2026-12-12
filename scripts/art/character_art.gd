class_name CharacterArt
extends RefCounted
## Draws the pixel-art characters frame by frame from code, so every frame is
## perfectly consistent and can be generated without any external asset.

const W := 64
const H := 64

static var OUTLINE := Color("14111a")
static var CLOAK_D := Color("1e2740")
static var CLOAK_M := Color("2c3855")
static var CLOAK_L := Color("40506f")
static var CLOAK_HL := Color("5b6e8f")
static var TUNIC := Color("6d5b46")
static var TUNIC_L := Color("8a7256")
static var TROUSER := Color("2b2b3a")
static var TROUSER_D := Color("20202c")
static var BOOT := Color("3a2a20")
static var BOOT_D := Color("271a14")
static var SKIN := Color("dcab84")
static var SKIN_D := Color("b5825f")
static var HAIR := Color("221a20")
static var SCARF := Color("b3563f")
static var SCARF_D := Color("7d3428")
static var HAT := Color("4a3728")
static var HAT_L := Color("6a5033")
static var BAND := Color("a3683f")
static var WOOD := Color("5a4130")
static var WOOD_L := Color("80603f")
static var GLOW := Color("ffcf87")
static var GLOW_HOT := Color("fff3cc")
static var STEEL := Color("d7e6ff")


static func build_wanderer() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	_add_anim(sf, "idle", 6.0, true, _idle_poses())
	_add_anim(sf, "walk", 12.0, true, _walk_poses())
	_add_anim(sf, "jump", 8.0, false, _jump_poses())
	_add_anim(sf, "attack", 16.0, false, _attack_poses())
	return sf


static func build_keeper() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_speed("idle", 3.0)
	sf.set_animation_loop("idle", true)
	for i in 4:
		sf.add_frame("idle", ImageTexture.create_from_image(_draw_keeper(float(i) / 4.0 * TAU)))
	return sf


static func _draw_keeper(phase: float) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var robe_d := Color("1a2132")
	var robe := Color("27314a")
	var robe_l := Color("3b4866")
	var robe_hl := Color("53658a")
	var sash := Color("a8623a")
	var sash_d := Color("6b3a24")
	var straw := Color("c9a75c")
	var straw_d := Color("8f7138")
	var straw_l := Color("e8d090")
	var beard := Color("dcd7cc")
	var beard_d := Color("aaa495")
	var wood := Color("4a3524")
	var wood_l := Color("6f5036")

	var bob := 1 if sin(phase) > 0.2 else 0
	var sway := int(round(sin(phase + 0.6)))
	var cx := 30
	var sx := 50

	# staff behind the body
	_line(img, sx, 6, sx + 1, 61, Color("7a5a36"), 2)
	_line(img, sx + 1, 7, sx + 2, 59, Color("a37c4c"), 1)
	_line(img, sx + 1, 6, sx - 3, 8, Color("7a5a36"), 1)

	# legs and boots
	_rect(img, cx - 6, 50 + bob, 5, 11 - bob, robe_d)
	_rect(img, cx + 2, 50 + bob, 5, 11 - bob, robe_d)
	_rect(img, cx - 7, 58, 7, 3, Color("241a14"))
	_rect(img, cx + 1, 58, 7, 3, Color("241a14"))

	# long robe
	var top := 26
	var hem := 56
	for y in range(top, hem):
		var t := float(y - top) / float(hem - top)
		var half := lerpf(7.0, 11.5, t)
		var shift := int(round((1.0 - t) * 1.5))
		var x0 := int(round(cx + shift - half))
		var x1 := int(round(cx + shift + half))
		for x in range(x0, x1 + 1):
			if y == hem - 1 and (x - x0) % 4 == 0:
				continue
			var c := robe.lerp(robe_l, t * 0.55)
			if x < x0 + 3:
				c = robe_d
			img.set_pixel(x, y, c)
		if y > top + 4:
			_rect(img, x1 - 2, y, 2, 1, robe_hl)
		if y % 6 == 0:
			_rect(img, x0 + 3, y, 1, 1, robe_d)

	# shawl
	_rect(img, cx - 8, 24 + bob, 16, 4, robe_l)
	_rect(img, cx - 8, 24 + bob, 16, 1, robe_hl)
	_rect(img, cx - 5, 27 + bob, 10, 1, robe_d)

	# sash and bell
	_rect(img, cx - 8, 37 + bob, 17, 3, sash)
	_rect(img, cx - 8, 39 + bob, 17, 1, sash_d)
	_rect(img, cx + 6, 36 + bob, 4, 5, sash)
	_rect(img, cx + 9, 40 + bob, 2, 7, sash_d)
	_rect(img, cx + 7, 41 + bob, 2, 6, sash_d)
	_rect(img, cx - 3, 38 + bob, 2, 1, Color("d8b26a"))

	# left arm hanging
	_line(img, cx - 7, 27 + bob, cx - 9, 41 + bob, robe_l, 3)
	_rect(img, cx - 11, 42 + bob, 3, 3, SKIN)
	_rect(img, cx - 11, 42 + bob, 3, 1, SKIN_D)

	# right arm reaching the staff
	_line(img, cx + 6, 27 + bob, sx - 1, 34 + bob, robe_l, 3)
	_rect(img, sx - 2, 33 + bob, 4, 4, SKIN)
	_rect(img, sx - 2, 33 + bob, 4, 1, SKIN_D)

	# head, hunched forward
	var hx := cx + 2
	var hy := 15 + bob
	_rect(img, hx - 4, hy + 8, 8, 3, SKIN_D)
	_rect(img, hx - 5, hy, 10, 9, SKIN)
	_rect(img, hx - 5, hy, 2, 9, SKIN_D)
	_rect(img, hx + 4, hy + 3, 2, 2, SKIN)
	_rect(img, hx + 5, hy + 4, 1, 1, SKIN_D)
	_rect(img, hx + 1, hy + 3, 2, 2, OUTLINE)
	_rect(img, hx - 3, hy + 3, 2, 2, OUTLINE)
	_rect(img, hx - 3, hy + 1, 3, 1, beard_d)
	_rect(img, hx + 1, hy + 1, 3, 1, beard_d)

	# mustache and long beard
	_rect(img, hx - 4, hy + 7, 8, 2, beard)
	var widths := [9, 10, 10, 9, 8, 8, 7, 6, 5, 4, 3]
	var by := hy + 8
	for i in widths.size():
		var wdt: int = widths[i]
		var bx := int(round(hx - wdt / 2.0)) + (sway if i > 5 else 0)
		_rect(img, bx, by + i, wdt, 1, beard if i < 7 else beard_d)
	_rect(img, hx - 1, hy + 9, 3, 1, beard_d)
	_rect(img, hx - 6, hy + 1, 2, 6, beard_d)
	_rect(img, hx + 5, hy + 1, 1, 3, beard_d)

	# straw hat
	for y in range(6 + bob, 13 + bob):
		var t := float(y - (6 + bob)) / 7.0
		var half := lerpf(4.0, 11.0, t)
		var x0 := int(round(hx - half))
		var x1 := int(round(hx + half))
		_rect(img, x0, y, x1 - x0 + 1, 1, straw.lerp(straw_d, 0.25 + 0.35 * t))
		_rect(img, x0 + 1, y, 3, 1, straw_l)
	_rect(img, hx - 13, 12 + bob, 27, 2, straw)
	_rect(img, hx - 13, 13 + bob, 27, 1, straw_d)
	_rect(img, hx - 13, 12 + bob, 26, 1, straw_l)

	# paper lantern hanging from the staff
	var lx := sx - 6
	var ly := 8
	_line(img, sx - 2, 8, lx + 4, ly + 1, Color("2a2118"), 1)
	_rect(img, lx, ly + 1, 7, 9, Color("d9a55c"))
	_rect(img, lx + 1, ly + 2, 5, 7, Color("ffd690"))
	_rect(img, lx + 2, ly + 3, 3, 5, Color("fff0bf"))
	_rect(img, lx - 1, ly, 9, 1, Color("2e2118"))
	_rect(img, lx - 1, ly + 10, 9, 1, Color("2e2118"))

	_outline(img)

	for yy in range(ly + 2, ly + 16):
		for xx in range(lx - 6, lx + 13):
			if xx < 0 or xx >= W or yy < 0 or yy >= H:
				continue
			if img.get_pixel(xx, yy).a < 0.1:
				img.set_pixel(xx, yy, Color(1.0, 0.8, 0.45, 0.18))

	return img


static func build_girl() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_speed("idle", 4.0)
	sf.set_animation_loop("idle", true)
	for i in 4:
		sf.add_frame("idle", ImageTexture.create_from_image(_draw_girl(float(i) / 4.0 * TAU)))
	return sf


static func _draw_girl(phase: float) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var hair := Color("241a1e")
	var hair_l := Color("45302e")
	var red := Color("b8423a")
	var red_d := Color("852c28")
	var red_l := Color("d85a4c")
	var cream := Color("f0dcc0")
	var cream_d := Color("c9b393")
	var obi := Color("e2a94e")
	var obi_d := Color("a97a30")
	var shoe := Color("33251c")
	var paper := Color("f0ad5a")
	var paper_l := Color("ffd98e")
	var fire := Color("fff2c4")

	var bob := 1 if sin(phase) > 0.3 else 0
	var sway := int(round(sin(phase + 0.5)))
	var cx := 30
	var foot := 61

	_rect(img, cx - 6, 13 + bob, 13, 12, hair)

	_rect(img, cx - 4, 50 + bob, 3, 8 - bob, SKIN)
	_rect(img, cx + 2, 50 + bob, 3, 8 - bob, SKIN)
	_rect(img, cx - 5, foot - 3, 4, 3, shoe)
	_rect(img, cx + 2, foot - 3, 4, 3, shoe)

	for y in range(33, 56):
		var t := float(y - 33) / 23.0
		var half := lerpf(5.5, 9.5, t)
		var sh := int(round(sway * t))
		var x0 := int(round(cx + sh - half))
		var x1 := int(round(cx + sh + half))
		_rect(img, x0, y, x1 - x0 + 1, 1, red.lerp(red_d, t * 0.45))
		_rect(img, x1 - 1, y, 1, 1, red_l)
		if y >= 52:
			_rect(img, x0, y, x1 - x0 + 1, 1, red_d.lerp(red, 0.2))
	_rect(img, cx - 10 + sway, 54, 20, 1, cream_d)

	_rect(img, cx - 5, 24 + bob, 10, 9 - bob, cream)
	for i in 6:
		_rect(img, cx - 5 + i, 24 + bob + i, 2, 2, red)
		_rect(img, cx + 4 - i, 24 + bob + i, 2, 2, red_d)

	_rect(img, cx - 6, 31 + bob, 12, 3, obi)
	_rect(img, cx - 6, 33 + bob, 12, 1, obi_d)
	_rect(img, cx + 4, 30 + bob, 3, 3, obi_d)

	_line(img, cx - 5, 27 + bob, cx - 7, 34 + bob, cream_d, 2)
	_rect(img, cx - 8, 34 + bob, 2, 2, SKIN)
	_line(img, cx + 5, 27 + bob, cx + 8, 31 + bob, cream_d, 2)
	_rect(img, cx + 7, 30 + bob, 3, 3, SKIN)

	var hx := cx
	var hy := 14 + bob
	_rect(img, hx - 4, hy, 9, 10, SKIN)
	_rect(img, hx - 5, hy + 1, 2, 9, hair)
	_rect(img, hx + 4, hy + 1, 2, 9, hair)
	_rect(img, hx - 5, hy, 10, 3, hair)
	_rect(img, hx - 3, hy + 2, 2, 1, hair)
	_rect(img, hx + 3, hy + 2, 2, 1, hair)
	_rect(img, hx - 2, hy + 3, 2, 1, hair)
	_rect(img, hx - 2, hy + 5, 1, 2, OUTLINE)
	_rect(img, hx + 2, hy + 5, 1, 2, OUTLINE)
	_rect(img, hx - 1, hy + 8, 2, 1, Color("8d4a44"))
	_rect(img, hx - 4, hy + 7, 1, 1, Color("d99a86"))
	_rect(img, hx + 4, hy + 7, 1, 1, Color("d99a86"))

	for bx in [hx - 8, hx + 6]:
		_rect(img, bx, 9 + bob, 4, 4, hair)
		_rect(img, bx + 1, 9 + bob, 2, 1, hair_l)
	_rect(img, hx - 9, 12 + bob, 2, 2, red)
	_rect(img, hx + 7, 12 + bob, 2, 2, red)

	var lx := cx + 8
	var ly := 33
	_rect(img, lx + 2, 30 + bob, 1, 3, Color("2a2118"))
	_rect(img, lx, ly, 7, 8, paper)
	_rect(img, lx + 1, ly + 1, 5, 6, paper_l)
	_rect(img, lx + 2, ly + 2, 3, 4, fire)
	_rect(img, lx - 1, ly - 1, 9, 1, Color("3a2a1e"))
	_rect(img, lx - 1, ly + 8, 9, 1, Color("3a2a1e"))

	_outline(img)

	for yy in range(ly - 2, ly + 14):
		for xx in range(lx - 6, lx + 14):
			if xx < 0 or xx >= W or yy < 0 or yy >= H:
				continue
			if img.get_pixel(xx, yy).a < 0.1:
				img.set_pixel(xx, yy, Color(1.0, 0.82, 0.5, 0.16))

	return img


static func build_elder() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	_add_anim(sf, "idle", 5.0, true, _elder_idle_poses())
	return sf


static func build_shadow() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_speed("idle", 7.0)
	sf.set_animation_loop("idle", true)
	for i in 4:
		var img := _draw_shadow(float(i) / 4.0 * TAU, false)
		sf.add_frame("idle", ImageTexture.create_from_image(img))
	sf.add_animation("hurt")
	sf.set_animation_speed("hurt", 12.0)
	sf.set_animation_loop("hurt", false)
	for i in 2:
		var img := _draw_shadow(float(i) * PI, true)
		sf.add_frame("hurt", ImageTexture.create_from_image(img))
	return sf


static func build_crow() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_speed("idle", 9.0)
	sf.set_animation_loop("idle", true)
	for i in 6:
		sf.add_frame("idle", ImageTexture.create_from_image(_draw_crow(float(i) / 6.0 * TAU, false)))
	sf.add_animation("hurt")
	sf.set_animation_speed("hurt", 12.0)
	sf.set_animation_loop("hurt", false)
	for i in 2:
		sf.add_frame("hurt", ImageTexture.create_from_image(_draw_crow(float(i) * PI, true)))
	return sf


static func _draw_crow(phase: float, hurt: bool) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var body := Color("211b36")
	var body_l := Color("3a3158")
	var wing := Color("171226")
	var wing_l := Color("2e2647")
	var beak := Color("c9a76a")
	var eye := Color("9ff0ff")
	if hurt:
		body = Color("4a1f2f")
		body_l = Color("7a3448")
		wing = Color("331521")
		wing_l = Color("5c2433")
		eye = Color("fff0f0")
	var cx := 32
	var cy := 32
	var flap := sin(phase)
	var wing_dy := int(round(flap * 7.0))

	# tail feathers
	for i in 4:
		var ty := cy + 7 + i * 2
		_line(img, cx - 6, cy + 4, cx - 20 + i, ty + wing_dy / 3, wing, 2)

	# wings, flapping up and down
	_line(img, cx - 5, cy - 2, cx - 23, cy - 2 + wing_dy, wing, 5)
	_line(img, cx - 8, cy - 1, cx - 25, cy + 2 + wing_dy, wing_l, 1)
	_line(img, cx + 5, cy - 2, cx + 23, cy - 2 + wing_dy, wing, 5)
	_line(img, cx + 8, cy - 1, cx + 25, cy + 2 + wing_dy, wing_l, 1)
	for i in 3:
		_line(img, cx - 18 + i * 2, cy - 1 + wing_dy, cx - 24 + i * 2, cy + 4 + wing_dy, wing, 2)
		_line(img, cx + 18 - i * 2, cy - 1 + wing_dy, cx + 24 - i * 2, cy + 4 + wing_dy, wing, 2)

	# body
	for y in range(cy - 9, cy + 12):
		for x in range(cx - 8, cx + 9):
			var dx := (float(x) - float(cx)) / 7.5
			var dy := (float(y) - float(cy)) / 10.0
			if dx * dx + dy * dy < 1.0:
				var c := body.lerp(body_l, clampf(float(x - cx) / 16.0 + 0.4, 0.0, 1.0))
				img.set_pixel(x, y, c)
	_rect(img, cx + 1, cy - 3, 4, 7, body_l)

	# head
	for y in range(cy - 15, cy - 6):
		for x in range(cx + 4, cx + 15):
			var dx := (float(x) - float(cx + 9)) / 5.5
			var dy := (float(y) - float(cy - 10)) / 5.0
			if dx * dx + dy * dy < 1.0:
				img.set_pixel(x, y, body_l)
	_rect(img, cx + 7, cy - 17, 2, 3, wing_l)
	_rect(img, cx + 10, cy - 16, 2, 2, wing_l)

	# beak and eye
	_line(img, cx + 12, cy - 10, cx + 20, cy - 8, beak, 2)
	_rect(img, cx + 19, cy - 9, 2, 1, beak)
	_rect(img, cx + 11, cy - 12, 2, 2, eye)
	_rect(img, cx + 11, cy - 12, 1, 1, Color(1, 1, 1, 1))
	for yy in range(cy - 15, cy - 7):
		for xx in range(cx + 8, cx + 17):
			if img.get_pixel(xx, yy).a < 0.1:
				img.set_pixel(xx, yy, Color(0.55, 0.9, 1.0, 0.16))

	# talons
	for i in 2:
		var tx := cx - 2 + i * 4
		_line(img, tx, cy + 10, tx + (1 if i == 0 else -1), cy + 16, beak, 1)
		_line(img, tx, cy + 13, tx + 2, cy + 15, beak, 1)

	_outline(img)
	return img


static func build_cat() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_speed("idle", 4.0)
	sf.set_animation_loop("idle", true)
	for i in 4:
		sf.add_frame("idle", ImageTexture.create_from_image(_draw_cat(float(i) / 4.0 * TAU)))
	return sf


static func _draw_cat(phase: float) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var body := Color("1b1922")
	var body_l := Color("2f2a3a")
	var eye := Color("f2c14e")
	# body
	for y in range(30, 61):
		for x in range(18, 46):
			var dx := (float(x) - 31.0) / 9.5
			var dy := (float(y) - 47.0) / 13.0
			if dx * dx + dy * dy < 1.0:
				img.set_pixel(x, y, body)
	# head
	for y in range(22, 39):
		for x in range(26, 43):
			var dx := (float(x) - 35.0) / 7.0
			var dy := (float(y) - 31.0) / 6.5
			if dx * dx + dy * dy < 1.0:
				img.set_pixel(x, y, body)
	# ears
	_rect(img, 29, 22, 3, 5, body)
	_rect(img, 38, 22, 3, 5, body)
	_rect(img, 30, 23, 1, 2, body_l)
	# eyes
	_rect(img, 33, 30, 2, 2, eye)
	_rect(img, 38, 30, 2, 2, eye)
	_rect(img, 36, 33, 1, 1, Color("b06a72"))
	# muzzle
	_rect(img, 35, 34, 2, 1, body_l)
	# paws
	_rect(img, 27, 57, 4, 3, body_l)
	_rect(img, 34, 57, 4, 3, body_l)
	# tail
	var sway := int(round(sin(phase) * 3.0))
	for k in 14:
		var tx := 22 - k + sway
		var ty := 52 + int(sin(float(k) / 14.0 * PI) * 5.0) + k / 3
		_rect(img, tx, ty, 2, 2, body)
	_outline(img)
	return img


static func _draw_shadow(phase: float, hurt: bool) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := 32.0 + sin(phase) * 1.8
	var cy := 29.0 + cos(phase * 1.3) * 1.2
	var body_dark := Color("1b1425")
	var body_mid := Color("34254c")
	var eye := Color("d8fbff")
	if hurt:
		body_dark = Color("3a1420")
		body_mid = Color("6a2a3a")
		eye = Color("fff0f0")
	# body
	for y in range(6, 52):
		for x in range(12, 53):
			var dx := (float(x) - cx) / 11.5
			var dy := (float(y) - cy) / 13.5
			var dd := dx * dx + dy * dy
			var edge: float = Art.fbm(float(x) / 64.0, float(y) / 64.0, 4, 999, 3)
			var m: float = 1.0 - dd + (edge - 0.5) * 0.45
			if m > 0.0:
				var c := body_dark.lerp(body_mid, clampf(edge * 1.2, 0.0, 1.0))
				img.set_pixel(x, y, c)
	# tendrils
	for i in 5:
		var bx := 24 + i * 4
		var tlen := 7 + int(absf(sin(phase + float(i) * 1.3)) * 9.0)
		for k in tlen:
			var tx := bx + int(sin(phase * 1.7 + float(i) + float(k) * 0.35) * 2.2)
			var ty := 39 + k
			if ty < H and tx >= 0 and tx < W:
				var a := 1.0 - float(k) / float(tlen)
				var c := body_dark
				c.a = a
				img.set_pixel(tx, ty, c)
				if k < tlen - 2:
					img.set_pixel(tx + 1, ty, c)
	# eyes
	for ex in [27, 35]:
		_rect(img, ex, 25, 2, 3, eye)
		_rect(img, ex, 26, 2, 1, Color(1, 1, 1, 1))
		for gy in range(22, 31):
			for gx in range(ex - 3, ex + 5):
				if gx >= 0 and gx < W and gy >= 0 and gy < H and img.get_pixel(gx, gy).a < 0.1:
					img.set_pixel(gx, gy, Color(0.55, 0.9, 1.0, 0.18))
	_outline(img)
	return img


static func _add_anim(sf: SpriteFrames, anim: String, fps: float, loop: bool, poses: Array) -> void:
	sf.add_animation(anim)
	sf.set_animation_speed(anim, fps)
	sf.set_animation_loop(anim, loop)
	for p in poses:
		var img := _draw(p)
		sf.add_frame(anim, ImageTexture.create_from_image(img))


# ---------------------------------------------------------------------------
# Poses
# ---------------------------------------------------------------------------

static func _idle_poses() -> Array:
	var out := []
	for i in 4:
		var t := float(i) / 4.0 * TAU
		out.append({
			"bob": int(round(sin(t) * 0.9)),
			"stride": 0.0,
			"arm": sin(t) * 0.25,
			"cloak": sin(t + 0.9) * 0.9,
			"lantern": sin(t + 1.7) * 1.2,
			"lean": 0.0,
			"tuck": 0.0,
			"staff_angle": 0.0,
			"arc": 0.0,
		})
	return out


static func _walk_poses() -> Array:
	var out := []
	for i in 8:
		var t := float(i) / 8.0 * TAU
		var stride := sin(t)
		out.append({
			"bob": -int(round(abs(cos(t)) * 1.2)),
			"stride": stride,
			"arm": -stride * 0.5,
			"cloak": -stride * 1.5 + sin(t * 2.0 + 0.5) * 0.5,
			"lantern": sin(t * 2.0 + 0.8) * 1.8,
			"lean": 0.7,
			"tuck": 0.0,
			"staff_angle": -3.0,
			"arc": 0.0,
		})
	return out


static func _jump_poses() -> Array:
	return [
		{"bob": -1, "stride": 0.7, "arm": 0.5, "cloak": -2.4, "lantern": -2.0, "lean": 0.9, "tuck": 0.55, "staff_angle": 6.0, "arc": 0.0},
		{"bob": 0, "stride": 0.0, "arm": 0.3, "cloak": -1.6, "lantern": -0.8, "lean": 0.5, "tuck": 1.0, "staff_angle": 10.0, "arc": 0.0},
		{"bob": -1, "stride": -0.5, "arm": -0.2, "cloak": -2.8, "lantern": 1.8, "lean": 0.2, "tuck": 0.15, "staff_angle": -4.0, "arc": 0.0},
	]


static func _attack_poses() -> Array:
	return [
		{"bob": 0, "stride": 0.4, "arm": 0.0, "cloak": 0.6, "lantern": 0.6, "lean": -0.5, "tuck": 0.0, "staff_angle": -58.0, "arc": 0.0},
		{"bob": 0, "stride": 0.5, "arm": 0.0, "cloak": 0.9, "lantern": 0.2, "lean": 0.4, "tuck": 0.0, "staff_angle": -22.0, "arc": 0.25},
		{"bob": -1, "stride": 0.6, "arm": 0.0, "cloak": 1.4, "lantern": -0.6, "lean": 1.4, "tuck": 0.0, "staff_angle": 26.0, "arc": 0.7},
		{"bob": 0, "stride": 0.7, "arm": 0.0, "cloak": 1.8, "lantern": -1.4, "lean": 2.2, "tuck": 0.0, "staff_angle": 64.0, "arc": 1.0},
		{"bob": 0, "stride": 0.5, "arm": 0.0, "cloak": 1.2, "lantern": -0.8, "lean": 1.4, "tuck": 0.0, "staff_angle": 76.0, "arc": 0.45},
	]


static func _elder_idle_poses() -> Array:
	var out := []
	for i in 4:
		var t := float(i) / 4.0 * TAU
		out.append({
			"bob": int(round(sin(t) * 0.7)),
			"stride": 0.0,
			"arm": sin(t) * 0.15,
			"cloak": sin(t + 0.5) * 0.5,
			"lantern": sin(t + 1.0) * 0.6,
			"lean": 0.0,
			"tuck": 0.0,
			"staff_angle": 0.0,
			"arc": 0.0,
			"elder": true,
		})
	return out


# ---------------------------------------------------------------------------
# Drawing
# ---------------------------------------------------------------------------

static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		if yy < 0 or yy >= H:
			continue
		for xx in range(x, x + w):
			if xx < 0 or xx >= W:
				continue
			img.set_pixel(xx, yy, c)


static func _line(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color, th: int = 1) -> void:
	var dx: int = absi(x1 - x0)
	var dy: int = absi(y1 - y0)
	var steps := maxi(dx, dy)
	if steps == 0:
		_rect(img, x0, y0, th, th, c)
		return
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var x := int(round(lerpf(float(x0), float(x1), t)))
		var y := int(round(lerpf(float(y0), float(y1), t)))
		_rect(img, x - th / 2, y - th / 2, th, th, c)


static func _draw(p: Dictionary) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var bob: int = int(p.get("bob", 0))
	var stride: float = p.get("stride", 0.0)
	var arm_swing: float = p.get("arm", 0.0)
	var cloak: float = p.get("cloak", 0.0)
	var lantern: float = p.get("lantern", 0.0)
	var lean: float = p.get("lean", 0.0)
	var tuck: float = p.get("tuck", 0.0)
	var staff_angle: float = p.get("staff_angle", 0.0)
	var arc: float = p.get("arc", 0.0)
	var elder: bool = p.get("elder", false)

	var hip := 40 + bob
	var foot := 61
	var leg_lift := int(round(tuck * 4.0))
	var lean_i := int(round(lean * 0.5))
	var body_x := 31 + lean_i

	# scarf tail, behind
	var tail := 7 + int(round(abs(cloak) * 1.2)) + int(round(tuck * 3.0))
	var sway := int(round(cloak))
	_line(img, body_x - 4, 23 + bob, body_x - 4 - tail, 27 + bob + sway, SCARF_D, 2)
	_line(img, body_x - 3, 25 + bob, body_x - 3 - tail + 2, 31 + bob + sway, SCARF, 2)

	# back leg
	var back_x := body_x - 3 + int(round(stride * 3.0))
	_rect(img, back_x, hip, 4, 15 - leg_lift, TROUSER_D)
	_rect(img, back_x - 1, foot - 4 - leg_lift, 6, 4, BOOT_D)

	# back layer of the cloak
	for y in range(23 + bob, 47 + bob):
		var t := float(y - (23 + bob)) / 24.0
		var half := lerpf(6.0, 10.5, t)
		var cx := float(body_x) - cloak * 1.5 * t
		_rect(img, int(round(cx - half)), y, int(round(half * 2.0)), 1, CLOAK_D)

	# front leg
	var front_x := body_x + 1 - int(round(stride * 3.0))
	_rect(img, front_x, hip, 4, 15 - leg_lift, TROUSER)
	_rect(img, front_x - 1, foot - 4 - leg_lift, 7, 4, BOOT)
	_rect(img, front_x - 1, foot - 4 - leg_lift, 7, 1, BOOT.lightened(0.16))

	# torso
	var top := 23 + bob
	var hem := 46 + bob - int(round(tuck * 2.0))
	for y in range(top, hem):
		var t := float(y - top) / float(maxi(1, hem - top))
		var half := lerpf(5.5, 8.5, t)
		var cx := float(body_x) - cloak * 1.1 * t + lean * 0.3 * t
		var x0 := int(round(cx - half))
		var x1 := int(round(cx + half))
		var base := CLOAK_D.lerp(CLOAK_M, 0.3 + 0.5 * t)
		if elder:
			base = base.lerp(Color("3b3448"), 0.4)
		for x in range(x0, x1 + 1):
			if y == hem - 1 and x % 4 == 0:
				continue
			img.set_pixel(x, y, base)
		_rect(img, x1 - 2, y, 2, 1, CLOAK_L)
		if (y - top) % 5 == 0:
			_rect(img, x0 + 3, y, 1, 1, CLOAK_D)

	# tunic at the front
	for y in range(top + 6, hem - 5):
		_rect(img, body_x + 3, y, 3, 1, TUNIC if y < hem - 12 else TUNIC_L)
	# belt
	_rect(img, body_x - 4, top + 15, 12, 2, Color("3a2a20"))
	_rect(img, body_x + 4, top + 15, 2, 2, BAND)
	# collar / shoulder cape
	_rect(img, body_x - 6, top - 1, 13, 3, CLOAK_L)
	_rect(img, body_x - 5, top - 2, 11, 1, CLOAK_HL)
	_rect(img, body_x - 7, hem - 2, 15, 1, CLOAK_D)

	# head
	var hy := 12 + bob
	_rect(img, body_x - 2, 20 + bob, 4, 4, SKIN_D)
	_rect(img, body_x - 4, hy, 9, 9, SKIN)
	_rect(img, body_x - 5, hy + 1, 2, 8, HAIR)
	_rect(img, body_x - 4, hy - 1, 9, 2, HAIR)
	_rect(img, body_x + 4, hy + 2, 1, 3, SKIN_D)
	_rect(img, body_x + 3, hy + 3, 1, 2, OUTLINE)
	_rect(img, body_x + 4, hy + 6, 2, 1, SKIN_D)
	_rect(img, body_x + 2, hy + 7, 2, 1, Color("8a5a48"))
	if elder:
		_rect(img, body_x - 4, hy + 6, 9, 3, Color("c9c1b4"))

	# scarf
	_rect(img, body_x - 5, 20 + bob, 11, 3, SCARF)
	_rect(img, body_x - 4, 19 + bob, 9, 1, SCARF_D)

	# hat brim
	for i in 21:
		var xx := 21 + i
		var yy := 11 + bob
		if i == 0 or i == 20:
			yy += 1
		_rect(img, xx, yy, 1, 2, HAT)
	_rect(img, 23, 13 + bob, 17, 1, HAT.darkened(0.3))
	# hat crown
	for y in range(4 + bob, 11 + bob):
		var t := float(y - (4 + bob)) / 6.0
		var half := lerpf(3.0, 5.2, t)
		var cx := float(body_x) + 1.0
		_rect(img, int(round(cx - half)), y, int(round(half * 2.0)), 1, HAT_L)
	_rect(img, 27, 10 + bob, 11, 1, BAND)
	_rect(img, body_x + 2, 5 + bob, 1, 4, HAT.lightened(0.16))
	_rect(img, body_x - 3, hy + 1, 7, 1, HAT.darkened(0.35))

	# staff
	var hand_x := body_x + 8
	var hand_y := 33 + bob
	var a := deg_to_rad(staff_angle)
	var sx := sin(a)
	var sy := -cos(a)
	var tipx := hand_x + int(round(sx * 24.0))
	var tipy := hand_y + int(round(sy * 24.0))
	var botx := hand_x - int(round(sx * 8.0))
	var boty := hand_y - int(round(sy * 8.0))
	_line(img, botx, boty, tipx, tipy, WOOD, 2)
	_line(img, botx + 1, boty, tipx + 1, tipy, WOOD_L, 1)
	_rect(img, tipx, tipy - 1, 4, 1, WOOD)
	_rect(img, tipx + 3, tipy, 1, 2, WOOD)

	# lantern
	var lx := tipx + 4 + int(round(lantern * 2.0))
	var ly := tipy + 4 + int(round(abs(lantern) * 1.0))
	_line(img, tipx + 3, tipy + 1, lx + 2, ly, Color("2a2118"), 1)
	_rect(img, lx, ly, 5, 6, Color("b98a4c"))
	_rect(img, lx + 1, ly + 1, 3, 4, GLOW)

	# arm over the staff
	_line(img, body_x + 4, 25 + bob, hand_x, hand_y, CLOAK_L, 3)
	_rect(img, hand_x - 1, hand_y - 1, 3, 3, SKIN)
	_rect(img, hand_x - 1, hand_y - 1, 3, 1, SKIN_D)

	# outline
	_outline(img)

	# emissive core + halo
	_rect(img, lx + 1, ly + 1, 3, 4, GLOW)
	_rect(img, lx + 2, ly + 2, 1, 2, GLOW_HOT)
	for yy in range(ly - 2, ly + 9):
		for xx in range(lx - 3, lx + 8):
			if xx < 0 or xx >= W or yy < 0 or yy >= H:
				continue
			if img.get_pixel(xx, yy).a < 0.1:
				img.set_pixel(xx, yy, Color(1.0, 0.8, 0.45, 0.2))

	# attack arc
	if arc > 0.01:
		var cx := 36.0 + lean
		var cy := 28.0 + bob
		var r := 20.0
		var total := 34
		var n := int(float(total) * arc)
		for i in n:
			var ang: float = lerpf(-1.55, 0.95, float(i) / float(total))
			var x := int(round(cx + cos(ang) * r))
			var y := int(round(cy + sin(ang) * r))
			var alpha: float = 0.85 * (1.0 - absf(float(i) / float(maxi(1, n)) - 0.6))
			_rect(img, x, y - 1, 2, 3, Color(STEEL.r, STEEL.g, STEEL.b, clampf(alpha, 0.0, 0.85)))
			if i % 6 == 0:
				_rect(img, x + 1, y - 2, 1, 1, Color(1, 1, 1, 0.9))

	return img


static func _outline(img: Image) -> void:
	var copy: Image = img.duplicate()
	for y in H:
		for x in W:
			if copy.get_pixel(x, y).a > 0.35:
				continue
			var edge := false
			if x + 1 < W and copy.get_pixel(x + 1, y).a > 0.35:
				edge = true
			elif x - 1 >= 0 and copy.get_pixel(x - 1, y).a > 0.35:
				edge = true
			elif y + 1 < H and copy.get_pixel(x, y + 1).a > 0.35:
				edge = true
			elif y - 1 >= 0 and copy.get_pixel(x, y - 1).a > 0.35:
				edge = true
			if edge:
				img.set_pixel(x, y, OUTLINE)
