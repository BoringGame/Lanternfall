class_name Art
extends RefCounted
## Procedural pixel-art texture factory for the HD-2D diorama.
## Everything here is deterministic: the same build always produces the same textures.

static var _cache: Dictionary[String, ImageTexture] = {}


static func hash2(x: int, y: int, seed: int) -> float:
	var h: int = x * 374761393 + y * 668265263 + seed * 144665
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0x7fffffff) / 2147483647.0


static func vnoise(x: float, y: float, period: int, seed: int) -> float:
	var xi := floori(x)
	var yi := floori(y)
	var tx := x - float(xi)
	var ty := y - float(yi)
	var sx := tx * tx * (3.0 - 2.0 * tx)
	var sy := ty * ty * (3.0 - 2.0 * ty)
	var x0 := posmod(xi, period)
	var x1 := posmod(xi + 1, period)
	var y0 := posmod(yi, period)
	var y1 := posmod(yi + 1, period)
	var a := hash2(x0, y0, seed)
	var b := hash2(x1, y0, seed)
	var c := hash2(x0, y1, seed)
	var d := hash2(x1, y1, seed)
	return lerp(lerp(a, b, sx), lerp(c, d, sx), sy)


static func fbm(u: float, v: float, base: int, seed: int, octaves: int = 4) -> float:
	var amp := 0.5
	var val := 0.0
	var norm := 0.0
	var freq := base
	for i in octaves:
		val += vnoise(u * float(freq), v * float(freq), freq, seed + i * 31) * amp
		norm += amp
		amp *= 0.5
		freq *= 2
	return val / max(norm, 0.0001)


static func _finish(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _pick(colors: Array, t: float) -> Color:
	var n := colors.size()
	var idx := clampi(int(t * float(n)), 0, n - 1)
	return colors[idx]


# ---------------------------------------------------------------------------
# Ground textures (32x32, tileable)
# ---------------------------------------------------------------------------

static func grass_tex() -> Texture2D:
	if _cache.has("grass"):
		return _cache["grass"]
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var pal := [Color("2d4a33"), Color("35583b"), Color("3d6443"), Color("48734b"), Color("5a8553"), Color("6d9459")]
	for y in s:
		for x in s:
			var u := float(x) / float(s)
			var v := float(y) / float(s)
			var n := fbm(u, v, 4, 11, 4)
			var fine := fbm(u, v, 16, 23, 2)
			var t := n * 0.78 + fine * 0.22
			var c: Color = _pick(pal, t)
			# scattered grass blades
			var blade := hash2(x, y, 71)
			if blade > 0.965:
				c = Color("7fa763")
			elif blade > 0.94:
				c = Color("4c7546")
			elif blade < 0.02:
				c = Color("23382a")
			img.set_pixel(x, y, c)
	_cache["grass"] = _finish(img)
	return _cache["grass"]


static func dirt_tex() -> Texture2D:
	if _cache.has("dirt"):
		return _cache["dirt"]
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var pal := [Color("3a2c21"), Color("453529"), Color("4f3d2f"), Color("5a4736"), Color("65513d"), Color("705c45")]
	for y in s:
		for x in s:
			var u := float(x) / float(s)
			var v := float(y) / float(s)
			var n := fbm(u, v, 4, 41, 4)
			var fine := fbm(u, v, 16, 53, 2)
			var c: Color = _pick(pal, n * 0.7 + fine * 0.3)
			# pebbles
			var p := hash2(x, y, 91)
			if p > 0.972:
				c = Color("7e7668")
			elif p > 0.955:
				c = Color("2b2119")
			img.set_pixel(x, y, c)
	_cache["dirt"] = _finish(img)
	return _cache["dirt"]


static func stone_tex() -> Texture2D:
	if _cache.has("stone"):
		return _cache["stone"]
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var seed := 133
	for y in s:
		for x in s:
			var row := int(y / 8)
			var off := 0 if row % 2 == 0 else 8
			var bx := int((x + off) / 16)
			var mortar := (y % 8 == 0) or ((x + off) % 16 == 0)
			var u := float(x) / float(s)
			var v := float(y) / float(s)
			var n := fbm(u, v, 8, seed + bx * 7 + row * 13, 3)
			var c := Color("4a4f58").lerp(Color("5e646e"), n)
			if mortar:
				c = Color("2a2d33")
			else:
				if hash2(x, y, 313) > 0.95:
					c = Color("6f7680")
				elif hash2(x, y, 317) < 0.035:
					c = Color("3a3e46")
			# moss between stones
			if mortar and hash2(x, y, 401) > 0.72:
				c = Color("3d5138")
			img.set_pixel(x, y, c)
	_cache["stone"] = _finish(img)
	return _cache["stone"]


static func rock_tex() -> Texture2D:
	if _cache.has("rock"):
		return _cache["rock"]
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var u := float(x) / float(s)
			var v := float(y) / float(s)
			var n := fbm(u, v, 4, 17, 4)
			var chip := fbm(u, v, 8, 37, 3)
			var moss := fbm(u, v, 4, 59, 3)
			var c := Color("2b3038").lerp(Color("525a64"), n * 0.85 + 0.1)
			# angular facets
			if chip > 0.62:
				c = c.lightened(0.10)
			elif chip < 0.30:
				c = c.darkened(0.28)
			# deep cracks
			var crack := absf(fbm(u, v, 6, 71, 2) - 0.5)
			if crack < 0.018:
				c = Color("1b1f25")
			# mossy ledges
			if moss > 0.63 and n > 0.45:
				c = c.lerp(Color("3d4b35"), 0.55)
			if hash2(x, y, 601) > 0.985:
				c = Color("727c88")
			img.set_pixel(x, y, c)
	_cache["rock"] = _finish(img)
	return _cache["rock"]


static func wood_tex() -> Texture2D:
	if _cache.has("wood"):
		return _cache["wood"]
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var plank := int(y / 8)
			var seam := (y % 8 == 0) or (y % 8 == 7 and hash2(x, 0, plank) > 0.7)
			var u := float(x) / float(s)
			var v := float(y) / float(s)
			var grain := sin((x * 0.55 + fbm(u, v, 4, 71 + plank, 2) * 9.0) * PI) * 0.5 + 0.5
			var c := Color("3a2a20").lerp(Color("5a4130"), grain * 0.8 + 0.1)
			if seam:
				c = Color("221812")
			if hash2(x, y, 811) > 0.985:
				c = Color("6d5138")
			img.set_pixel(x, y, c)
	_cache["wood"] = _finish(img)
	return _cache["wood"]


static func roof_tex() -> Texture2D:
	if _cache.has("roof"):
		return _cache["roof"]
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var row := int(y / 8)
			var off := 0 if row % 2 == 0 else 4
			var u := float(x) / float(s)
			var v := float(y) / float(s)
			var n := fbm(u, v, 8, 97 + row * 5, 3)
			var c := Color("2b3440").lerp(Color("3d4a5a"), n)
			# curved tile shading
			var tx := float((x + off) % 8) / 8.0
			var shade := sin(tx * PI)
			c = c.darkened(0.25 * (1.0 - shade))
			if y % 8 == 0:
				c = Color("1b222b")
			elif y % 8 == 7:
				c = c.lightened(0.10)
			img.set_pixel(x, y, c)
	_cache["roof"] = _finish(img)
	return _cache["roof"]


static func plaster_tex() -> Texture2D:
	if _cache.has("plaster"):
		return _cache["plaster"]
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var u := float(x) / float(s)
			var v := float(y) / float(s)
			var n := fbm(u, v, 4, 137, 3)
			var c := Color("8c8474").lerp(Color("a49b88"), n)
			if hash2(x, y, 911) > 0.97:
				c = c.darkened(0.12)
			if y > 27 and y < 30:
				c = Color("4a3b2c")
			img.set_pixel(x, y, c)
	_cache["plaster"] = _finish(img)
	return _cache["plaster"]


static func brick_tex() -> Texture2D:
	if _cache.has("brick"):
		return _cache["brick"]
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var row := int(y / 6)
			var off := 0 if row % 2 == 0 else 5
			var bx := int((x + off) / 10)
			var mortar := (y % 6 == 0) or ((x + off) % 10 == 0)
			var n := fbm(float(x) / 32.0, float(y) / 32.0, 8, 151 + bx * 3 + row * 7, 2)
			var c := Color("6a4034").lerp(Color("82513f"), n)
			if mortar:
				c = Color("3a2c27")
			img.set_pixel(x, y, c)
	_cache["brick"] = _finish(img)
	return _cache["brick"]


# ---------------------------------------------------------------------------
# Alpha textures
# ---------------------------------------------------------------------------

static func foliage_tex() -> Texture2D:
	if _cache.has("foliage"):
		return _cache["foliage"]
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var blobs := [
		Vector3(32, 36, 17), Vector3(21, 32, 13), Vector3(43, 30, 13),
		Vector3(28, 22, 12), Vector3(40, 42, 11), Vector3(33, 46, 10),
	]
	var pal := [Color("1a2b20"), Color("233a2a"), Color("2e4a32"), Color("3b5c3a"), Color("4b7044"), Color("628a51")]
	for y in s:
		for x in s:
			var u := float(x) / 64.0
			var v := float(y) / 64.0
			var m := -1.0
			for b in blobs:
				var bv: Vector3 = b
				var dx: float = (float(x) - bv.x) / bv.z
				var dy: float = (float(y) - bv.y) / bv.z
				var d: float = 1.0 - sqrt(dx * dx + dy * dy)
				m = maxf(m, d)
			var edge := fbm(u, v, 4, 211, 4)
			m += (edge - 0.5) * 0.65
			var hole := fbm(u, v, 8, 233, 3)
			if hole < 0.29:
				m -= (0.29 - hole) * 2.2
			var a := 1.0 if m > 0.02 else 0.0
			var shade: float = clamp((edge * 0.55 + (1.0 - v) * 0.45), 0.0, 1.0)
			var c: Color = _pick(pal, shade * 0.9 + 0.05)
			if m < 0.12:
				c = c.darkened(0.25)
			if m > 0.55 and edge > 0.55:
				c = c.lightened(0.12)
			if hash2(x, y, 251) > 0.94:
				c = c.lightened(0.16)
			c.a = a
			img.set_pixel(x, y, c)
	# a few thin branches poking out
	for i in 7:
		var bx := 20 + int(hash2(i, 5, 17) * 28.0)
		var by := 30 + int(hash2(i, 6, 19) * 22.0)
		var ang := hash2(i, 7, 23) * TAU
		var len := 8 + int(hash2(i, 8, 29) * 8.0)
		for k in len:
			var px := bx + int(cos(ang) * float(k))
			var py := by + int(sin(ang) * float(k) * 0.7)
			if px >= 2 and px < 62 and py >= 2 and py < 62:
				img.set_pixel(px, py, Color("2a2418"))
	_cache["foliage"] = _finish(img)
	return _cache["foliage"]


static func grass_blade_tex() -> Texture2D:
	if _cache.has("blade"):
		return _cache["blade"]
	var s := 32
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var pal := [Color("2c4a33"), Color("3a5c3d"), Color("4c7247"), Color("61915a")]
	for y in s:
		for x in s:
			img.set_pixel(x, y, Color(0, 0, 0, 0))
	for i in 9:
		var bx := 3 + i * 3 + int(hash2(i, 1, 7) * 2.0)
		var hgt := 10 + int(hash2(i, 2, 9) * 18.0)
		var lean := (hash2(i, 3, 11) - 0.5) * 2.0
		var c: Color = pal[1 + int(hash2(i, 4, 13) * 3.0)]
		for yy in hgt:
			var t := float(yy) / float(hgt)
			var px := bx + int(lean * t * t * 3.0)
			var py := s - 1 - yy
			if px >= 0 and px < s:
				var cc := c.darkened(0.15 + 0.2 * t)
				cc.a = 1.0 if yy < hgt - 2 else 0.0
				img.set_pixel(px, py, cc)
	_cache["blade"] = _finish(img)
	return _cache["blade"]


static func glow_tex() -> Texture2D:
	if _cache.has("glow"):
		return _cache["glow"]
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var dx := (float(x) - 31.5) / 31.5
			var dy := (float(y) - 31.5) / 31.5
			var r := sqrt(dx * dx + dy * dy)
			var a := pow(max(0.0, 1.0 - r), 2.6)
			img.set_pixel(x, y, Color(1.0, 0.78, 0.48, a))
	_cache["glow"] = _finish(img)
	return _cache["glow"]


static func fog_tex() -> Texture2D:
	if _cache.has("fog"):
		return _cache["fog"]
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var dx := (float(x) - 31.5) / 31.5
			var dy := (float(y) - 31.5) / 31.5
			var r := sqrt(dx * dx + dy * dy)
			var a := pow(max(0.0, 1.0 - r), 2.2)
			img.set_pixel(x, y, Color(0.62, 0.74, 0.95, a))
	_cache["fog"] = _finish(img)
	return _cache["fog"]


static func marker_tex() -> Texture2D:
	if _cache.has("marker"):
		return _cache["marker"]
	var w := 12
	var h := 16
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Color(0.80, 0.94, 1.0, 1.0)
	var o := Color(0.04, 0.10, 0.18, 0.85)
	for y in range(1, 14):
		for x in range(3, 9):
			img.set_pixel(x, y, o)
	for y in range(2, 10):
		for x in range(4, 8):
			img.set_pixel(x, y, c)
	for y in range(11, 14):
		for x in range(4, 8):
			img.set_pixel(x, y, c)
	_cache["marker"] = _finish(img)
	return _cache["marker"]


static func petal_tex() -> Texture2D:
	if _cache.has("petal"):
		return _cache["petal"]
	var s := 8
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in s:
		for x in s:
			var dx := (float(x) - 3.5) / 3.5
			var dy := (float(y) - 3.5) / 3.5
			var a := 1.0 if dx * dx + dy * dy * 1.6 < 0.85 else 0.0
			img.set_pixel(x, y, Color(0.92, 0.72, 0.62, a))
	_cache["petal"] = _finish(img)
	return _cache["petal"]


static func moon_tex() -> Texture2D:
	if _cache.has("moon"):
		return _cache["moon"]
	var s := 64
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var craters := [
		Vector2(26, 28), Vector2(38, 24), Vector2(33, 38), Vector2(24, 37),
		Vector2(41, 35), Vector2(30, 22), Vector2(20, 30), Vector2(42, 29),
		Vector2(36, 42),
	]
	for y in s:
		for x in s:
			var dx := (float(x) - 31.5) / 19.0
			var dy := (float(y) - 31.5) / 19.0
			var r := sqrt(dx * dx + dy * dy)
			if r > 1.02:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var n := fbm(float(x) / 64.0, float(y) / 64.0, 8, 777, 3)
			var c := Color("fff4d8").lerp(Color("ece2c8"), n * 0.45)
			for cr in craters:
				var cd: float = Vector2(float(x), float(y)).distance_to(cr)
				if cd < 2.6:
					c = c.lerp(Color("cfc4a8"), 0.55 * (1.0 - cd / 2.6))
			c = c.darkened(clampf(r * r * 0.28, 0.0, 0.3))
			var a := smoothstep(1.0, 0.93, r)
			c.a = a
			img.set_pixel(x, y, c)
	_cache["moon"] = _finish(img)
	return _cache["moon"]


# ---------------------------------------------------------------------------
# Materials
# ---------------------------------------------------------------------------

static func material(tex: Texture2D, tiles: float = 2.0, roughness: float = 0.92) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * (1.0 / tiles)
	m.roughness = roughness
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	return m


static func flat_material(color: Color, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


static func emissive_material(color: Color, energy: float = 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
