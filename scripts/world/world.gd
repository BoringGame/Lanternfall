class_name Diorama
extends Node3D
## Builds the HD-2D diorama: railings, lanterns, torii, village, trees, grass,
## distant ridges and atmospheric particles.

var terrain: Terrain

var mat_wood: StandardMaterial3D
var mat_plaster: StandardMaterial3D
var mat_roof: StandardMaterial3D
var mat_stone: StandardMaterial3D
var mat_rock: StandardMaterial3D
var mat_brick: StandardMaterial3D
var mat_lacquer: StandardMaterial3D
var mat_dark: StandardMaterial3D
var mat_paper: StandardMaterial3D
var mat_window: StandardMaterial3D
var mat_foliage: StandardMaterial3D
var mat_foliage_dark: StandardMaterial3D
var mat_mountain: StandardMaterial3D
var mat_paper_cold: StandardMaterial3D

var seal_body: StaticBody3D
var seal_glows: Array[Sprite3D] = []
var seal_walls: Array[MeshInstance3D] = []
var seal_wall_mats: Array[ShaderMaterial] = []
var seal_ring: MeshInstance3D
var seal_ring_mat: StandardMaterial3D
var seal_light: OmniLight3D
var final_walls: Array[MeshInstance3D] = []
var final_wall_mats: Array[ShaderMaterial] = []
var final_ring: MeshInstance3D
var final_ring_mat: StandardMaterial3D
var final_light: OmniLight3D
var final_body: StaticBody3D
var final_glows: Array[Sprite3D] = []
var end_light: OmniLight3D
var end_halo: Sprite3D
var end_paper: Array[MeshInstance3D] = []
var end_glows: Array[Sprite3D] = []

var lanterns: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()


# ---------------------------------------------------------------------------
# Setup
# ---------------------------------------------------------------------------

func setup(t: Terrain) -> void:
	terrain = t
	rng.seed = 20261127
	_make_materials()
	_build_railings()
	_build_lanterns()
	_build_torii()
	_build_signpost()
	_build_village()
	_build_pagoda()
	_build_trees()
	_build_rocks()
	_build_grass()
	_build_ridges()
	_build_sky_props()
	_build_particles()
	WorldBoss.build(self)
	WorldCourt.build(self)
	WorldEdges.build(self)


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for i in lanterns.size():
		var l: Dictionary = lanterns[i]
		var light := l["light"] as OmniLight3D
		if light == null or not is_instance_valid(light):
			continue
		var ph: float = l["phase"]
		var flick := 0.86 + 0.14 * sin(t * 7.3 + ph) * sin(t * 2.1 + ph * 1.7)
		flick += 0.05 * sin(t * 17.0 + ph * 3.0)
		light.light_energy = l["energy"] * flick
		var sprite := l["glow"] as Sprite3D
		if sprite and is_instance_valid(sprite):
			sprite.modulate.a = 0.55 + 0.2 * flick
	for g in seal_glows:
		if is_instance_valid(g):
			g.modulate.a = 0.24 + 0.14 * sin(t * 2.1 + g.position.z * 0.7)


# ---------------------------------------------------------------------------
# Materials and primitives
# ---------------------------------------------------------------------------

func _make_materials() -> void:
	mat_wood = Art.material(Art.wood_tex(), 1.6, 0.85)
	mat_plaster = Art.material(Art.plaster_tex(), 2.4, 0.95)
	mat_roof = Art.material(Art.roof_tex(), 1.4, 0.8)
	mat_stone = Art.material(Art.stone_tex(), 2.2, 0.95)
	mat_rock = Art.material(Art.rock_tex(), 2.6, 0.95)
	mat_brick = Art.material(Art.brick_tex(), 2.0, 0.9)
	mat_lacquer = Art.flat_material(Color("7d2f26"), 0.55)
	mat_dark = Art.flat_material(Color("241b16"), 0.9)
	mat_window = Art.emissive_material(Color(1.0, 0.62, 0.30), 2.6)
	mat_paper = Art.emissive_material(Color(1.0, 0.70, 0.40), 2.2)
	mat_paper_cold = Art.flat_material(Color("33323e"), 0.78)
	mat_mountain = Art.flat_material(Color("1d2536"), 1.0)

	mat_foliage = StandardMaterial3D.new()
	mat_foliage.albedo_texture = Art.foliage_tex()
	mat_foliage.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	mat_foliage.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat_foliage.alpha_scissor_threshold = 0.5
	mat_foliage.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat_foliage.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat_foliage.roughness = 0.95
	mat_foliage.albedo_color = Color(0.92, 0.98, 0.88)

	mat_foliage_dark = mat_foliage.duplicate()
	mat_foliage_dark.albedo_color = Color(0.52, 0.62, 0.60)


func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


func _mi(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = scl
	parent.add_child(mi)
	return mi


func _beam(a: Vector3, b: Vector3, thickness: float, mat: Material) -> void:
	var mid := (a + b) * 0.5
	var dir := b - a
	var length := dir.length()
	if length < 0.001:
		return
	var mi := _mi(self, _box(Vector3(length, thickness, thickness)), mat, mid)
	mi.rotation.y = atan2(-dir.z, dir.x)


# ---------------------------------------------------------------------------
# Village and path
# ---------------------------------------------------------------------------

func _build_railings() -> void:
	var posts: Array[Vector3] = []
	var x := -42.0
	while x <= 42.0:
		var z := terrain.path_z(x) + 3.05
		var y := terrain.ground_height(x, z)
		var p := Vector3(x, y, z)
		posts.append(p)
		_mi(self, _box(Vector3(0.16, 1.0, 0.16)), mat_wood, p + Vector3(0, 0.5, 0))
		_mi(self, _box(Vector3(0.26, 0.08, 0.26)), mat_dark, p + Vector3(0, 1.02, 0))
		x += 2.6
	for i in posts.size() - 1:
		var a := posts[i]
		var b := posts[i + 1]
		_beam(a + Vector3(0, 0.84, 0), b + Vector3(0, 0.84, 0), 0.09, mat_wood)
		_beam(a + Vector3(0, 0.5, 0), b + Vector3(0, 0.5, 0), 0.07, mat_wood)


func _build_lanterns() -> void:
	# Keep only the camera-side row. The far-side decorative lamps cluttered
	# the top of the frame; the LanternSpots that must be lit are separate.
	for x in [-38.0, -22.8, -7.6, 7.6, 22.8, 38.0]:
		_build_lantern(x, terrain.path_z(x) + 3.05)


func _build_lantern(x: float, z: float) -> void:
	var y := terrain.ground_height(x, z)
	var root := Node3D.new()
	root.position = Vector3(x, y, z)
	add_child(root)

	_mi(root, _box(Vector3(0.5, 0.16, 0.5)), mat_stone, Vector3(0, 0.08, 0))
	var post := CylinderMesh.new()
	post.top_radius = 0.05
	post.bottom_radius = 0.08
	post.height = 1.9
	post.radial_segments = 6
	_mi(root, post, mat_dark, Vector3(0, 1.05, 0))
	_mi(root, _box(Vector3(0.7, 0.07, 0.07)), mat_dark, Vector3(0.28, 2.0, 0))
	_mi(root, _box(Vector3(0.06, 0.3, 0.06)), mat_dark, Vector3(0.58, 1.86, 0))

	var cage := _box(Vector3(0.36, 0.48, 0.36))
	_mi(root, cage, mat_paper, Vector3(0.58, 1.6, 0))
	var cap := CylinderMesh.new()
	cap.top_radius = 0.02
	cap.bottom_radius = 0.3
	cap.height = 0.16
	cap.radial_segments = 4
	_mi(root, cap, mat_dark, Vector3(0.58, 1.9, 0), Vector3(0, 45, 0))

	var light := OmniLight3D.new()
	light.position = Vector3(0.58, 1.6, 0)
	light.light_color = Color(1.0, 0.64, 0.34)
	light.light_energy = 3.4
	light.omni_range = 9.5
	light.omni_attenuation = 1.3
	light.shadow_enabled = false
	root.add_child(light)

	var glow := Sprite3D.new()
	glow.texture = Art.glow_tex()
	glow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	glow.shaded = false
	glow.no_depth_test = false
	glow.pixel_size = 0.045
	glow.position = Vector3(0.58, 1.62, 0)
	glow.modulate = Color(1.0, 0.75, 0.45, 0.7)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gm.albedo_texture = Art.glow_tex()
	gm.albedo_color = Color(1.0, 0.72, 0.4, 0.55)
	gm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	glow.material_override = gm
	root.add_child(glow)

	lanterns.append({
		"light": light,
		"glow": glow,
		"energy": 3.4,
		"phase": rng.randf() * 10.0,
	})


func _build_torii() -> void:
	var x := 1.5
	var pz := terrain.path_z(x)
	var zl := pz - 2.2
	var zr := pz + 2.2
	var yl := terrain.ground_height(x, zl)
	var yr := terrain.ground_height(x, zr)
	var root := Node3D.new()
	root.position = Vector3(x, 0, 0)
	add_child(root)

	for zpair in [[zl, yl], [zr, yr]]:
		var z: float = zpair[0]
		var y: float = zpair[1]
		var post := CylinderMesh.new()
		post.top_radius = 0.18
		post.bottom_radius = 0.24
		post.height = 4.4
		post.radial_segments = 8
		_mi(root, post, mat_lacquer, Vector3(0, y + 2.2, z))
		_mi(root, _box(Vector3(0.6, 0.18, 0.6)), mat_dark, Vector3(0, y + 0.09, z))

	var top_y := maxf(yl, yr) + 4.25
	_mi(root, _box(Vector3(0.55, 0.34, 5.6)), mat_lacquer, Vector3(0, top_y + 0.45, pz))
	_mi(root, _box(Vector3(0.85, 0.18, 6.2)), mat_dark, Vector3(0, top_y + 0.68, pz))
	_mi(root, _box(Vector3(0.4, 0.22, 4.6)), mat_lacquer, Vector3(0, top_y, pz))
	_mi(root, _box(Vector3(0.5, 0.9, 0.12)), mat_plaster, Vector3(0, top_y + 0.1, pz))

	# shimenawa rope and paper streamers
	_mi(root, _box(Vector3(0.26, 0.26, 4.8)), Art.flat_material(Color("8a7a52"), 0.9), Vector3(0, top_y - 0.35, pz))
	for i in 4:
		var sz := pz - 2.1 + float(i) * 1.4
		var shide := QuadMesh.new()
		shide.size = Vector2(0.28, 0.6)
		_mi(root, shide, Art.flat_material(Color("e8e0cc"), 0.9), Vector3(0, top_y - 0.75, sz))

	# hanging lanterns under the gate
	for i in 3:
		var lz := pz - 1.8 + float(i) * 1.8
		_mi(root, _box(Vector3(0.24, 0.32, 0.24)), mat_paper, Vector3(0, top_y - 0.1, lz))
		var gl := Sprite3D.new()
		gl.texture = Art.glow_tex()
		gl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		gl.pixel_size = 0.02
		gl.position = Vector3(0, top_y - 0.1, lz)
		gl.modulate = Color(1, 0.72, 0.42, 0.65)
		root.add_child(gl)
	var tl := OmniLight3D.new()
	tl.position = Vector3(0, top_y - 0.4, pz)
	tl.light_color = Color(1.0, 0.66, 0.36)
	tl.light_energy = 2.4
	tl.omni_range = 8.0
	root.add_child(tl)


func _build_signpost() -> void:
	var x := -19.5
	var z := terrain.path_z(x) + 2.35
	var y := terrain.ground_height(x, z)
	var root := Node3D.new()
	root.position = Vector3(x, y, z)
	root.rotation.y = -0.15
	add_child(root)
	_mi(root, _box(Vector3(0.12, 1.9, 0.12)), mat_wood, Vector3(0, 0.95, 0))
	_mi(root, _box(Vector3(0.9, 0.44, 0.07)), mat_wood, Vector3(0.1, 1.6, 0.02), Vector3(0, 0, -5))
	_mi(root, _box(Vector3(0.78, 0.06, 0.08)), mat_dark, Vector3(0.1, 1.7, 0.03), Vector3(0, 0, -5))
	_mi(root, _box(Vector3(0.6, 0.05, 0.08)), mat_dark, Vector3(0.1, 1.56, 0.03), Vector3(0, 0, -5))


func _build_village() -> void:
	var houses := [
		[-28.0, -7.6, 5.6, 3.0, 3.6, 0.0],
		[-19.5, -10.2, 4.8, 2.7, 3.3, 0.06],
		[-6.0, -8.3, 6.2, 3.3, 3.9, -0.05],
		[7.5, -7.1, 5.2, 2.9, 3.5, 0.04],
		[17.0, -9.9, 4.6, 2.6, 3.2, -0.06],
	]
	for i in houses.size():
		var hrow: Array = houses[i]
		var x: float = hrow[0]
		var z: float = terrain.path_z(x) + float(hrow[1])
		var w: float = hrow[2]
		var d: float = hrow[3]
		var hh: float = hrow[4]
		var rot: float = hrow[5]
		_house(x, z, w, d, hh, mat_plaster if i % 2 == 0 else mat_wood, false, rot)

	# a small shrine building between houses
	_house(3.5, terrain.path_z(3.5) - 7.6, 3.4, 2.6, 2.6, mat_brick, true, 0.0)

	_build_stairs()
	_build_string_lights()
	_build_well()
	_build_end_shrine()
	_build_cat()
	_build_props()
	_build_foreground()
	_build_path_stones()
	_build_mist()
	_build_spirit_lanterns()
	_build_seal()


func _house(x: float, z: float, w: float, d: float, h: float, wall: Material, shrine: bool = false, rot: float = 0.0) -> void:
	var y := terrain.ground_height(x, z)
	var root := Node3D.new()
	root.position = Vector3(x, y, z)
	root.rotation.y = rot
	add_child(root)

	_mi(root, _box(Vector3(w + 0.7, 0.8, d + 0.7)), mat_stone, Vector3(0, -0.25, 0))
	_mi(root, _box(Vector3(w, h, d)), wall, Vector3(0, h * 0.5 + 0.25, 0))
	# timber frame
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_mi(root, _box(Vector3(0.2, h, 0.2)), mat_dark, Vector3(sx * (w * 0.5 - 0.06), h * 0.5 + 0.25, sz * (d * 0.5 + 0.02) if sz > 0.0 else sz * (d * 0.5 - 0.06)))
	_mi(root, _box(Vector3(w, 0.12, 0.1)), mat_dark, Vector3(0, h * 0.62 + 0.25, d * 0.5 + 0.02))
	_mi(root, _box(Vector3(w + 0.04, 0.1, 0.12)), mat_dark, Vector3(0, 0.75, d * 0.5 + 0.03))
	# porch and step
	_mi(root, _box(Vector3(w * 0.55, 0.16, 1.1)), mat_wood, Vector3(0, 0.36, d * 0.5 + 0.55))
	_mi(root, _box(Vector3(1.5, 0.14, 0.45)), mat_stone, Vector3(0, 0.12, d * 0.5 + 1.05))

	# eaves slab
	_mi(root, _box(Vector3(w + 1.5, 0.14, d + 1.5)), mat_dark, Vector3(0, h + 0.28, 0))
	_mi(root, _box(Vector3(w + 1.6, 0.1, 0.12)), mat_wood, Vector3(0, h + 0.24, d * 0.5 + 0.74))

	var roof := PrismMesh.new()
	roof.size = Vector3(d + 1.8, 1.75, w + 1.8)
	_mi(root, roof, mat_roof, Vector3(0, h + 1.25, 0), Vector3(0, 90, 0))

	# ridge beam
	_mi(root, _box(Vector3(w + 1.6, 0.12, 0.16)), mat_dark, Vector3(0, h + 2.1, 0))

	# door
	var door := QuadMesh.new()
	door.size = Vector2(1.05, 1.7)
	_mi(root, door, mat_dark, Vector3(0, 1.1, d * 0.5 + 0.02))
	# warm windows
	for sx in [-1.0, 1.0]:
		var win := QuadMesh.new()
		win.size = Vector2(0.85, 0.62)
		_mi(root, win, mat_window, Vector3(sx * w * 0.26, h * 0.62 + 0.3, d * 0.5 + 0.03))

	var light := OmniLight3D.new()
	light.position = Vector3(0, 1.8, d * 0.5 + 1.1)
	light.light_color = Color(1.0, 0.63, 0.32)
	light.light_energy = 2.8 if shrine else 2.4
	light.omni_range = 8.5
	light.omni_attenuation = 1.4
	light.shadow_enabled = false
	root.add_child(light)

	# hanging lanterns by the door
	for sx in [-1.0, 1.0]:
		var l := _box(Vector3(0.2, 0.28, 0.2))
		_mi(root, l, mat_paper, Vector3(sx * 0.85, 1.95, d * 0.5 + 0.25))
		var gl := Sprite3D.new()
		gl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		gl.pixel_size = 0.02
		gl.position = Vector3(sx * 0.85, 1.95, d * 0.5 + 0.3)
		gl.texture = Art.glow_tex()
		gl.modulate = Color(1, 0.72, 0.42, 0.55)
		root.add_child(gl)

	if not shrine:
		# chimney
		_mi(root, _box(Vector3(0.45, 1.6, 0.45)), mat_stone, Vector3(w * 0.28, h + 0.8, -d * 0.2))
		_add_smoke(root, Vector3(w * 0.28, h + 1.7, -d * 0.2))


func _build_stairs() -> void:
	var x := -12.5
	var pz := terrain.path_z(x)
	for i in 8:
		var z := pz - 2.55 - float(i) * 0.5
		var y := 0.15 + float(i) * 0.3
		_mi(self, _box(Vector3(2.9, 0.4, 0.66)), mat_stone, Vector3(x, y, z))
	# two lantern posts at the foot of the stairs
	for side in [-1.0, 1.0]:
		var px: float = x + float(side) * 1.9
		var pzz := pz - 2.4
		var gy := terrain.ground_height(px, pzz)
		_mi(self, _box(Vector3(0.14, 1.7, 0.14)), mat_dark, Vector3(px, gy + 0.85, pzz))
		_mi(self, _box(Vector3(0.26, 0.34, 0.26)), mat_paper, Vector3(px, gy + 1.8, pzz))
		var l := OmniLight3D.new()
		l.position = Vector3(px, gy + 1.8, pzz)
		l.light_color = Color(1.0, 0.66, 0.36)
		l.light_energy = 2.0
		l.omni_range = 6.0
		add_child(l)


func _build_string_lights() -> void:
	var x0 := -15.5
	var x1 := -2.5
	var z0 := terrain.path_z(x0) - 5.4
	var z1 := terrain.path_z(x1) - 5.4
	var g0 := terrain.ground_height(x0, z0)
	var g1 := terrain.ground_height(x1, z1)
	var y0 := g0 + 4.4
	var y1 := g1 + 4.4
	_mi(self, _box(Vector3(0.15, 4.6, 0.15)), mat_wood, Vector3(x0, g0 + 2.3, z0))
	_mi(self, _box(Vector3(0.15, 4.6, 0.15)), mat_wood, Vector3(x1, g1 + 2.3, z1))
	_mi(self, _box(Vector3(0.3, 0.1, 0.3)), mat_dark, Vector3(x0, g0 + 4.6, z0))
	_mi(self, _box(Vector3(0.3, 0.1, 0.3)), mat_dark, Vector3(x1, g1 + 4.6, z1))

	var n := 10
	var prev := Vector3(x0, y0, z0)
	for i in range(1, n + 1):
		var t := float(i) / float(n)
		var pos := Vector3(lerpf(x0, x1, t), lerpf(y0, y1, t) - 0.85 * sin(t * PI), lerpf(z0, z1, t))
		_beam(prev, pos, 0.035, mat_dark)
		if i < n:
			_mi(self, _box(Vector3(0.26, 0.32, 0.26)), mat_paper, pos + Vector3(0, -0.18, 0))
			var gl := Sprite3D.new()
			gl.texture = Art.glow_tex()
			gl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			gl.pixel_size = 0.018
			gl.position = pos + Vector3(0, -0.18, 0)
			gl.modulate = Color(1, 0.74, 0.44, 0.6)
			add_child(gl)
		prev = pos


func _build_well() -> void:
	var x := 1.5
	var z := terrain.path_z(x) - 8.6
	var y := terrain.ground_height(x, z)
	var root := Node3D.new()
	root.position = Vector3(x, y, z)
	add_child(root)
	var ring := CylinderMesh.new()
	ring.top_radius = 1.05
	ring.bottom_radius = 1.15
	ring.height = 0.9
	ring.radial_segments = 10
	_mi(root, ring, mat_stone, Vector3(0, 0.35, 0))
	_mi(root, _box(Vector3(0.14, 2.2, 0.14)), mat_wood, Vector3(-0.8, 1.1, 0))
	_mi(root, _box(Vector3(0.14, 2.2, 0.14)), mat_wood, Vector3(0.8, 1.1, 0))
	var roof := PrismMesh.new()
	roof.size = Vector3(2.4, 0.7, 1.8)
	_mi(root, roof, mat_roof, Vector3(0, 2.35, 0), Vector3(0, 90, 0))
	_mi(root, _box(Vector3(0.05, 1.1, 0.05)), mat_dark, Vector3(0, 1.75, 0))
	_mi(root, _box(Vector3(0.34, 0.3, 0.34)), mat_wood, Vector3(0, 1.15, 0))


func _add_smoke(parent: Node3D, pos: Vector3) -> void:
	var p := GPUParticles3D.new()
	p.amount = 18
	p.lifetime = 5.0
	p.preprocess = 3.0
	p.position = pos
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.2
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 18.0
	pm.initial_velocity_min = 0.25
	pm.initial_velocity_max = 0.6
	pm.gravity = Vector3(0.05, 0.12, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.2
	pm.color = Color(0.55, 0.58, 0.66, 0.22)
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Art.glow_tex()
	mat.albedo_color = Color(0.6, 0.63, 0.72, 0.2)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = mat
	p.draw_pass_1 = quad
	parent.add_child(p)


func _build_props() -> void:
	var spots := [-13.0, -5.5, 4.0, 11.5, 19.0, 27.0]
	for i in spots.size():
		var x: float = spots[i]
		var pz := terrain.path_z(x)
		var z := pz - 6.2 + (0.8 if i % 2 == 0 else -0.3)
		var gy := terrain.ground_height(x, z)
		if i % 3 == 0:
			var barrel := CylinderMesh.new()
			barrel.top_radius = 0.34
			barrel.bottom_radius = 0.30
			barrel.height = 0.8
			barrel.radial_segments = 10
			_mi(self, barrel, mat_wood, Vector3(x, gy + 0.4, z))
			_mi(self, _box(Vector3(0.72, 0.06, 0.72)), mat_dark, Vector3(x, gy + 0.78, z))
		else:
			var s := 0.55 + float(i % 3) * 0.12
			_mi(self, _box(Vector3(s, s, s)), mat_wood, Vector3(x, gy + s * 0.5, z))
			_mi(self, _box(Vector3(s * 1.04, 0.05, s * 1.04)), mat_dark, Vector3(x, gy + s * 0.97, z))
	_scheduled_light()


func _scheduled_light() -> void:
	var l := OmniLight3D.new()
	l.position = Vector3(6, 3.2, terrain.path_z(6) + 4.0)
	l.light_color = Color(1.0, 0.78, 0.5)
	l.light_energy = 1.4
	l.omni_range = 9.0
	add_child(l)


func _build_spirit_lanterns() -> void:
	var xs: Array[float] = [-20.6, -5.0, 6.5, 25.0]
	var area := Content.area("mistbound_pass")
	if area and not area.spirit_lantern_xs.is_empty():
		xs = area.spirit_lantern_xs
	for x in xs:
		var pz := terrain.path_z(x)
		var z := pz - 2.8
		var gy := terrain.ground_height(x, z)
		var spot := LanternSpot.new()
		spot.position = Vector3(x, gy, z)
		spot.scale = Vector3.ONE * 1.35
		add_child(spot)
		_mi(spot, _box(Vector3(0.16, 0.9, 0.16)), mat_stone, Vector3(0, 0.45, 0))
		_mi(spot, _box(Vector3(0.34, 0.13, 0.34)), mat_stone, Vector3(0, 0.95, 0))
		var box := _mi(spot, _box(Vector3(0.24, 0.26, 0.24)), mat_paper_cold, Vector3(0, 1.14, 0))
		spot.box = box
		spot.cold_mat = mat_paper_cold
		spot.warm_mat = mat_paper
		_mi(spot, _box(Vector3(0.4, 0.1, 0.4)), mat_stone, Vector3(0, 1.32, 0))
		var l := OmniLight3D.new()
		l.position = Vector3(0, 1.2, 0)
		l.light_color = Color(0.56, 0.72, 1.0)
		l.light_energy = 1.1
		l.omni_range = 6.5
		spot.add_child(l)
		spot.light = l
		var g := Sprite3D.new()
		g.texture = Art.glow_tex()
		g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		g.pixel_size = 0.022
		g.position = Vector3(0, 1.14, 0)
		g.modulate = Color(0.52, 0.70, 1.0, 0.26)
		g.visible = true
		spot.add_child(g)
		spot.glow = g
		var m := Sprite3D.new()
		m.texture = Art.marker_tex()
		m.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		m.pixel_size = 0.028
		m.position = Vector3(0, 1.95, 0)
		m.modulate = Color(1, 1, 1, 0.9)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spot.add_child(m)
		spot.marker = m


func _build_mist() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Art.glow_tex()
	mat.albedo_color = Color(0.72, 0.8, 0.95, 0.10)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_receive_shadows = true
	for i in 6:
		var x := -36.0 + float(i) * 13.0
		var q := QuadMesh.new()
		q.size = Vector2(26.0, 5.0)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat
		mi.position = Vector3(x, 1.1 + float(i % 3) * 0.6, terrain.path_z(x) - 2.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _build_path_stones() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	for i in 46:
		var x := -38.0 + float(i) * 1.65 + rng.randf_range(-0.4, 0.4)
		var pz := terrain.path_z(x)
		var z := pz + rng.randf_range(-1.9, 1.9)
		var gy := terrain.ground_height(x, z)
		var w := 0.34 + rng.randf_range(0.0, 0.22)
		var b := _box(Vector3(w, 0.07, w * 0.78))
		var mi := _mi(self, b, mat_stone, Vector3(x, gy + 0.035, z))
		mi.rotation.y = rng.randf_range(0.0, TAU)


func _build_foreground() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Art.grass_blade_tex()
	mat.albedo_color = Color(0.055, 0.06, 0.11, 1.0)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.35
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_receive_shadows = true
	for i in 13:
		var x := -40.0 + float(i) * 6.6
		var fz := terrain.path_z(x) + 7.2
		var fy := terrain.ground_height(x, fz)
		var q := QuadMesh.new()
		q.size = Vector2(3.8, 2.4)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat
		mi.position = Vector3(x + 1.2, fy + 1.2, fz)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _build_cat() -> void:
	var cx := 9.4
	var cz := terrain.path_z(cx) + 1.7
	var cy := terrain.ground_height(cx, cz)
	var s := AnimatedSprite3D.new()
	s.sprite_frames = CharacterArt.build_cat()
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.pixel_size = 0.018
	s.position = Vector3(cx, cy + 0.52, cz)
	s.play("idle")
	add_child(s)


# ---------------------------------------------------------------------------
# Seal and ending
# ---------------------------------------------------------------------------

func _build_end_shrine() -> void:
	var x := 35.0
	var pz := terrain.path_z(x)
	var y0 := terrain.ground_height(x, pz)
	var root := Node3D.new()
	root.position = Vector3(x, 0, pz)
	add_child(root)
	for zz in [-1.95, 1.95]:
		var zz_f: float = zz
		var gy := terrain.ground_height(x, pz + zz_f)
		var post := CylinderMesh.new()
		post.top_radius = 0.2
		post.bottom_radius = 0.26
		post.height = 5.2
		post.radial_segments = 8
		_mi(root, post, mat_lacquer, Vector3(0, gy + 2.6, zz_f))
	_mi(root, _box(Vector3(0.6, 0.38, 5.6)), mat_lacquer, Vector3(0, y0 + 5.3, 0))
	_mi(root, _box(Vector3(0.95, 0.2, 6.4)), mat_dark, Vector3(0, y0 + 5.56, 0))
	_mi(root, _box(Vector3(0.3, 0.3, 4.4)), mat_dark, Vector3(0, y0 + 4.9, 0))
	for i in 5:
		var lz := -1.8 + float(i) * 0.9
		var box := _mi(root, _box(Vector3(0.28, 0.4, 0.28)), mat_paper_cold, Vector3(0, y0 + 4.55, lz))
		end_paper.append(box)
		var gl := Sprite3D.new()
		gl.texture = Art.glow_tex()
		gl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		gl.pixel_size = 0.024
		gl.position = Vector3(0, y0 + 4.55, lz)
		gl.modulate = Color(1, 0.74, 0.44, 0.0)
		root.add_child(gl)
		end_glows.append(gl)
	var az := pz - 2.6
	var ay := terrain.ground_height(x, az)
	_mi(root, _box(Vector3(2.0, 0.9, 1.3)), mat_stone, Vector3(0, ay + 0.45, -2.6))
	_mi(root, _box(Vector3(1.1, 0.5, 0.9)), mat_stone, Vector3(0, ay + 1.1, -2.6))
	var big := OmniLight3D.new()
	big.position = Vector3(0, y0 + 1.8, 0)
	big.light_color = Color(1.0, 0.72, 0.42)
	big.light_energy = 0.0
	big.omni_range = 13.0
	root.add_child(big)
	end_light = big
	var halo := Sprite3D.new()
	halo.texture = Art.glow_tex()
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.pixel_size = 0.05
	halo.position = Vector3(0, y0 + 2.4, 0)
	halo.modulate = Color(1, 0.76, 0.46, 0.55)
	halo.visible = false
	root.add_child(halo)
	end_halo = halo


func pulse_final() -> void:
	if final_light:
		var lt := final_light
		var tw := create_tween()
		tw.tween_property(lt, "light_energy", 3.8, 0.18)
		tw.tween_property(lt, "light_energy", 1.4, 0.75)
	if final_ring_mat:
		var rm := final_ring_mat
		var rt := create_tween()
		rt.tween_property(rm, "albedo_color:a", 0.95, 0.18)
		rt.tween_property(rm, "albedo_color:a", 0.5, 0.75)


func open_final() -> void:
	if final_body and is_instance_valid(final_body):
		final_body.queue_free()
	final_body = null
	for i in final_walls.size():
		var mat := final_wall_mats[i]
		var wall := final_walls[i]
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.9)
		tw.tween_callback(wall.queue_free)
	final_walls.clear()
	final_wall_mats.clear()
	if final_ring_mat:
		var frm := final_ring_mat
		var frn := final_ring
		var frt := create_tween()
		frt.tween_property(frm, "albedo_color:a", 0.0, 0.9)
		frt.tween_callback(frn.queue_free)
		final_ring_mat = null
		final_ring = null
	if final_light:
		var flt := final_light
		var flt_tw := create_tween()
		flt_tw.tween_property(flt, "light_energy", 0.0, 0.9)
		flt_tw.tween_callback(flt.queue_free)
		final_light = null
	for g in final_glows:
		if is_instance_valid(g):
			var t := create_tween()
			t.tween_property(g, "modulate:a", 0.0, 1.2)
			t.tween_callback(g.queue_free)
	final_glows.clear()


func _build_seal() -> void:
	var x := 33.7
	var pz := terrain.path_z(x)
	var gy := terrain.ground_height(x, pz)
	seal_body = StaticBody3D.new()
	seal_body.name = "Seal"
	seal_body.position = Vector3(x, gy + 2.2, pz)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.7, 5.0, 8.0)
	col.shape = shape
	seal_body.add_child(col)
	add_child(seal_body)

	# the barrier itself: layered fog curtains with a cold seal ring
	var shader: Shader = load("res://shaders/seal.gdshader")
	for i in 2:
		var q := QuadMesh.new()
		q.size = Vector2(9.2, 6.2)
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("tint", Color(0.52, 0.7, 1.0, 0.5 if i == 0 else 0.36))
		mat.set_shader_parameter("fade", 1.0)
		var wall := MeshInstance3D.new()
		wall.mesh = q
		wall.material_override = mat
		wall.position = Vector3(x + (0.09 if i == 0 else -0.06), gy + 2.9, pz)
		wall.rotation.y = PI * 0.5
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(wall)
		seal_walls.append(wall)
		seal_wall_mats.append(mat)

	var ring := TorusMesh.new()
	ring.inner_radius = 0.62
	ring.outer_radius = 0.76
	ring.rings = 48
	ring.ring_segments = 10
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.albedo_color = Color(0.46, 0.66, 1.0, 0.52)
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	seal_ring = _mi(self, ring, rmat, Vector3(x, gy + 3.1, pz), Vector3(0, 0, 90))
	seal_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	seal_ring_mat = rmat

	seal_light = OmniLight3D.new()
	seal_light.light_color = Color(0.55, 0.72, 1.0)
	seal_light.light_energy = 1.6
	seal_light.omni_range = 7.0
	seal_light.position = Vector3(x, gy + 2.6, pz)
	add_child(seal_light)

	for i in 7:
		var g := Sprite3D.new()
		g.texture = Art.glow_tex()
		g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		g.pixel_size = 0.03
		g.position = Vector3(x, gy + 0.5 + float(i % 4) * 0.62, pz - 2.6 + float(i) * 0.86)
		g.modulate = Color(0.52, 0.7, 1.0, 0.2)
		add_child(g)
		seal_glows.append(g)


func open_gate() -> void:
	if seal_body and is_instance_valid(seal_body):
		seal_body.queue_free()
	seal_body = null
	for i in seal_walls.size():
		var mat := seal_wall_mats[i]
		var wall := seal_walls[i]
		var tw := create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("fade", v), 1.0, 0.0, 0.9)
		tw.tween_callback(wall.queue_free)
	seal_walls.clear()
	seal_wall_mats.clear()
	if seal_ring_mat:
		var rm := seal_ring_mat
		var rn := seal_ring
		var rt := create_tween()
		rt.tween_property(rm, "albedo_color:a", 0.0, 0.9)
		rt.tween_callback(rn.queue_free)
		seal_ring_mat = null
		seal_ring = null
	if seal_light:
		var lt := seal_light
		var lt_tw := create_tween()
		lt_tw.tween_property(lt, "light_energy", 0.0, 0.9)
		lt_tw.tween_callback(lt.queue_free)
		seal_light = null
	for g in seal_glows:
		if is_instance_valid(g):
			var t := create_tween()
			t.tween_property(g, "modulate:a", 0.0, 0.9)
			t.tween_callback(g.queue_free)
	seal_glows.clear()
	for b in end_paper:
		if is_instance_valid(b):
			b.material_override = mat_paper
	for g in end_glows:
		if is_instance_valid(g):
			var t2 := create_tween()
			t2.tween_property(g, "modulate:a", 0.78, 1.2)
	if end_light and is_instance_valid(end_light):
		var t3 := create_tween()
		t3.tween_property(end_light, "light_energy", 5.2, 1.4).set_trans(Tween.TRANS_SINE)
	if end_halo and is_instance_valid(end_halo):
		end_halo.visible = true
		end_halo.modulate.a = 0.0
		var t4 := create_tween()
		t4.tween_property(end_halo, "modulate:a", 0.62, 1.4)


# ---------------------------------------------------------------------------
# Background
# ---------------------------------------------------------------------------

func _build_pagoda() -> void:
	var x := 27.0
	var z := terrain.path_z(x) - 28.0
	var y := terrain.ground_height(x, z)
	var root := Node3D.new()
	root.position = Vector3(x, y, z)
	root.scale = Vector3.ONE * 0.6
	add_child(root)
	_mi(root, _box(Vector3(7.5, 2.0, 7.5)), mat_stone, Vector3(0, 0.4, 0))
	var y0 := 1.4
	for i in 5:
		var w := 5.2 - float(i) * 0.7
		var hh := 1.5
		_mi(root, _box(Vector3(w, hh, w)), mat_wood if i % 2 == 0 else mat_plaster, Vector3(0, y0 + hh * 0.5, 0))
		var win := QuadMesh.new()
		win.size = Vector2(w * 0.4, 0.45)
		_mi(root, win, mat_window, Vector3(0, y0 + hh * 0.55, w * 0.5 + 0.02))
		var roof := CylinderMesh.new()
		roof.top_radius = 0.02
		roof.bottom_radius = w * 0.95 + 0.9
		roof.height = 0.75
		roof.radial_segments = 4
		roof.rings = 1
		_mi(root, roof, mat_roof, Vector3(0, y0 + hh + 0.3, 0), Vector3(0, 45, 0))
		y0 += hh + 0.55
	# finial
	var spike := CylinderMesh.new()
	spike.top_radius = 0.02
	spike.bottom_radius = 0.1
	spike.height = 2.0
	spike.radial_segments = 4
	_mi(root, spike, mat_lacquer, Vector3(0, y0 + 0.8, 0))
	var light := OmniLight3D.new()
	light.position = Vector3(0, 3.0, 0)
	light.light_color = Color(1.0, 0.6, 0.3)
	light.light_energy = 2.2
	light.omni_range = 9.0
	root.add_child(light)


func _build_trees() -> void:
	var spots: Array[Vector2] = []
	for i in 26:
		var x := rng.randf_range(-40.0, 40.0)
		var off := rng.randf_range(-14.5, -7.2)
		var z := terrain.path_z(x) + off
		spots.append(Vector2(x, z))
	# forest on the ridge behind the village
	for i in 12:
		var x := rng.randf_range(-44.0, 44.0)
		var off := rng.randf_range(-30.0, -22.0)
		var z := terrain.path_z(x) + off
		spots.append(Vector2(x, z))
	# a few trees closer to the path edges
	for i in 6:
		var x := rng.randf_range(-34.0, 34.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var z := terrain.path_z(x) + side * rng.randf_range(3.4, 4.6)
		spots.append(Vector2(x, z))
	# extend the same forest and path-edge trees into the open left shoulder
	for i in 16:
		var x := rng.randf_range(-52.0, -41.0)
		var off := rng.randf_range(-14.5, -7.2)
		var z := terrain.path_z(x) + off
		spots.append(Vector2(x, z))
	for i in 7:
		var x := rng.randf_range(-52.0, -41.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var z := terrain.path_z(x) + side * rng.randf_range(3.4, 4.6)
		spots.append(Vector2(x, z))
	for s in spots:
		if terrain.slope(s.x, s.y) > 1.35:
			continue
		var dpath: float = s.y - terrain.path_z(s.x)
		if dpath > -12.0 and s.x > -33.0 and s.x < 22.0:
			continue
		var far := dpath < -17.0
		var sc := rng.randf_range(0.45, 0.65) if far else rng.randf_range(0.85, 1.35)
		_tree(s.x, s.y, sc)


func _tree(x: float, z: float, s: float) -> void:
	var y := terrain.ground_height(x, z)
	var root := Node3D.new()
	root.position = Vector3(x, y, z)
	root.scale = Vector3.ONE * s
	add_child(root)
	root.add_to_group("camera_occluders")

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.12
	trunk.bottom_radius = 0.24
	trunk.height = 3.1
	trunk.radial_segments = 6
	var trunk_mi := _mi(root, trunk, mat_wood, Vector3(0, 1.55, 0))
	trunk_mi.visibility_range_end = 130.0

	var layers := [
		[Vector2(4.9, 4.6), Vector3(0.0, 4.4, 0.0), mat_foliage],
		[Vector2(3.7, 3.6), Vector3(0.95, 4.9, -0.2), mat_foliage_dark],
		[Vector2(3.2, 3.0), Vector3(-1.05, 3.6, 0.15), mat_foliage_dark],
	]
	for l in layers:
		var sz: Vector2 = l[0]
		var off: Vector3 = l[1]
		var mt: Material = l[2]
		var quad := QuadMesh.new()
		quad.size = sz
		var lm := _mi(root, quad, mt, off)
		lm.visibility_range_end = 130.0


func _build_rocks() -> void:
	for i in 46:
		var x := rng.randf_range(-43.0, 43.0)
		var side := 1.0 if i % 2 == 0 else -1.0
		var z := terrain.path_z(x) + side * rng.randf_range(2.6, 5.5)
		var y := terrain.ground_height(x, z)
		var s := rng.randf_range(0.35, 1.15)
		var sph := SphereMesh.new()
		sph.radius = 0.7
		sph.height = 1.1
		sph.radial_segments = 6
		sph.rings = 4
		var mi := _mi(self, sph, mat_rock, Vector3(x, y + s * 0.18, z), Vector3(0, rng.randf_range(0, 360), 0), Vector3(s * rng.randf_range(0.8, 1.4), s * rng.randf_range(0.55, 0.9), s))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.visibility_range_end = 110.0
		mi.add_to_group("camera_occluders")


func _build_grass() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 0.95)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad

	var xforms: Array[Transform3D] = []
	var cols: Array[Color] = []
	var tries := 0
	while xforms.size() < 6200 and tries < 38000:
		tries += 1
		var x := rng.randf_range(-54.0, 104.0)
		var z := terrain.path_z(x) + rng.randf_range(-8.0, 5.0)
		if abs(z - terrain.path_z(x)) < 2.1:
			continue
		if terrain.slope(x, z) > 0.95:
			continue
		var y := terrain.ground_height(x, z)
		var s := rng.randf_range(0.55, 1.35)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s))
		xforms.append(Transform3D(basis, Vector3(x, y + 0.45 * s, z)))
		var c := 0.8 + rng.randf() * 0.4
		cols.append(Color(c, c * rng.randf_range(0.95, 1.1), c * 0.9))

	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, cols[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/grass.gdshader")
	mat.set_shader_parameter("tex", Art.grass_blade_tex())
	mat.set_shader_parameter("tint", Color(0.95, 1.0, 0.9))
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 95.0
	add_child(mmi)


func _build_ridges() -> void:
	var data := [
		[-58.0, -62.0, 26.0, 34.0],
		[-24.0, -78.0, 34.0, 46.0],
		[12.0, -70.0, 30.0, 40.0],
		[44.0, -84.0, 38.0, 52.0],
		[74.0, -66.0, 26.0, 36.0],
		[118.0, 10.0, 22.0, 26.0],
		[134.0, -18.0, 26.0, 32.0],
		[240.0, -160.0, 58.0, 48.0],
		[320.0, -140.0, 78.0, 62.0],
	]
	for d in data:
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.5
		cyl.bottom_radius = d[2]
		cyl.height = d[3]
		cyl.radial_segments = 7
		cyl.rings = 2
		var base := -22.0
		var mi := _mi(self, cyl, mat_mountain, Vector3(d[0], base + d[3] * 0.5, d[1]), Vector3(0, rng.randf_range(0, 360), 0))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_sky_props() -> void:
	var moon := Sprite3D.new()
	moon.texture = Art.moon_tex()
	moon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	moon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	moon.shaded = false
	moon.pixel_size = 0.085
	moon.position = Vector3(0.0, 18.0, -60.0)
	moon.modulate = Color(1.0, 0.97, 0.88, 1.0)
	add_child(moon)

	var halo := Sprite3D.new()
	halo.texture = Art.glow_tex()
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.pixel_size = 0.22
	halo.position = Vector3(0.0, 18.0, -59.5)
	halo.modulate = Color(0.72, 0.82, 1.0, 0.28)
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.albedo_texture = Art.glow_tex()
	hm.albedo_color = Color(0.7, 0.8, 1.0, 0.3)
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo.material_override = hm
	add_child(halo)


func _build_particles() -> void:
	# fireflies drifting along the path
	var fireflies := GPUParticles3D.new()
	fireflies.amount = 90
	fireflies.lifetime = 14.0
	fireflies.preprocess = 8.0
	fireflies.position = Vector3(28, 2.2, 0)
	fireflies.visibility_aabb = AABB(Vector3(-54, -6, -12), Vector3(108, 12, 24))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(72.0, 1.6, 7.0)
	pm.direction = Vector3(0, 0.3, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.45
	pm.gravity = Vector3(0.02, 0.03, 0)
	pm.scale_min = 0.045
	pm.scale_max = 0.12
	pm.color = Color(1.0, 0.78, 0.42, 0.72)
	fireflies.process_material = pm
	var fq := QuadMesh.new()
	fq.size = Vector2(0.6, 0.6)
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = Art.glow_tex()
	fm.albedo_color = Color(1.0, 0.8, 0.45, 0.9)
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	fq.material = fm
	fireflies.draw_pass_1 = fq
	add_child(fireflies)

	# drifting petals
	var petals := GPUParticles3D.new()
	petals.amount = 130
	petals.lifetime = 14.0
	petals.preprocess = 10.0
	petals.position = Vector3(28, 7.0, 0)
	petals.visibility_aabb = AABB(Vector3(-54, -14, -16), Vector3(108, 28, 32))
	var pp := ParticleProcessMaterial.new()
	pp.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pp.emission_box_extents = Vector3(72.0, 4.0, 8.0)
	pp.direction = Vector3(0.2, -1, 0)
	pp.spread = 30.0
	pp.initial_velocity_min = 0.2
	pp.initial_velocity_max = 0.7
	pp.gravity = Vector3(0.12, -0.28, 0)
	pp.scale_min = 0.4
	pp.scale_max = 0.9
	pp.color = Color(0.95, 0.78, 0.68, 0.9)
	petals.process_material = pp
	var pq := QuadMesh.new()
	pq.size = Vector2(0.16, 0.16)
	var pmm := StandardMaterial3D.new()
	pmm.albedo_texture = Art.petal_tex()
	pmm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pmm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pq.material = pmm
	petals.draw_pass_1 = pq
	add_child(petals)
