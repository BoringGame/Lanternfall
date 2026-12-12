class_name WorldCourt
extends RefCounted
## The lantern court beyond the boss: the long walkway, the moon gate and
## the sky moon that frames the ending approach.


static func build(w: Diorama) -> void:
	var root := Node3D.new()
	root.name = "ThirdArea"
	w.add_child(root)

	for i in 35:
		var x := 64.0 + float(i) * 1.22
		var pz := w.terrain.path_z(x)
		var gy := w.terrain.ground_height(x, pz)
		w._mi(root, w._box(Vector3(1.4, 0.12, 4.1)), w.mat_stone, Vector3(x, gy + 0.04, pz))

	var trng := RandomNumberGenerator.new()
	trng.seed = 771
	for i in 36:
		var x := trng.randf_range(64.0, 99.0)
		var pz := w.terrain.path_z(x)
		var z := pz + trng.randf_range(-1.9, 1.9)
		var gy := w.terrain.ground_height(x, z)
		var ww := 0.32 + trng.randf_range(0.0, 0.2)
		var mi := w._mi(root, w._box(Vector3(ww, 0.06, ww * 0.78)), w.mat_stone, Vector3(x, gy + 0.03, z))
		mi.rotation.y = trng.randf_range(0.0, TAU)

	var posts: Array[Vector3] = []
	var rx := 64.0
	while rx <= 97.5:
		var rz := w.terrain.path_z(rx) + 2.95
		var ry := w.terrain.ground_height(rx, rz)
		posts.append(Vector3(rx, ry, rz))
		w._mi(root, w._box(Vector3(0.16, 1.0, 0.16)), w.mat_wood, Vector3(rx, ry + 0.5, rz))
		w._mi(root, w._box(Vector3(0.26, 0.08, 0.26)), w.mat_dark, Vector3(rx, ry + 1.02, rz))
		rx += 2.6
	for i in posts.size() - 1:
		w._beam(posts[i] + Vector3(0, 0.84, 0), posts[i + 1] + Vector3(0, 0.84, 0), 0.09, w.mat_wood)
		w._beam(posts[i] + Vector3(0, 0.5, 0), posts[i + 1] + Vector3(0, 0.5, 0), 0.07, w.mat_wood)

	for i in 3:
		var lx := 66.0 + float(i) * 12.4
		w._build_lantern(lx, w.terrain.path_z(lx) + 2.6)

	for tx in [66.0, 74.0, 82.0, 90.0, 96.0]:
		var tz := w.terrain.path_z(tx) - trng.randf_range(6.5, 9.0)
		w._tree(tx, tz, trng.randf_range(0.85, 1.3))
	for i in 12:
		var rx2 := trng.randf_range(64.0, 98.0)
		var rz2 := w.terrain.path_z(rx2) + (1.0 if i % 2 == 0 else -1.0) * trng.randf_range(2.8, 5.2)
		var ry2 := w.terrain.ground_height(rx2, rz2)
		var s := trng.randf_range(0.4, 1.0)
		var sph := SphereMesh.new()
		sph.radius = 0.7
		sph.height = 1.1
		sph.radial_segments = 6
		sph.rings = 4
		var rmi := w._mi(root, sph, w.mat_rock, Vector3(rx2, ry2 + s * 0.18, rz2), Vector3(0, trng.randf_range(0, 360), 0), Vector3(s * 0.9, s * 0.6, s))
		rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_build_moon_gate(w, root)

	var mm := StandardMaterial3D.new()
	mm.albedo_texture = Art.glow_tex()
	mm.albedo_color = Color(0.78, 0.76, 0.8, 0.1)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mm.disable_receive_shadows = true
	for i in 5:
		var mx := 64.0 + float(i) * 7.5
		var mq := QuadMesh.new()
		mq.size = Vector2(13.0, 4.4)
		var mi := MeshInstance3D.new()
		mi.mesh = mq
		mi.material_override = mm
		mi.position = Vector3(mx, w.terrain.ground_height(mx, w.terrain.path_z(mx)) + 1.2, w.terrain.path_z(mx) + 2.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)

	var peak_moon := Sprite3D.new()
	peak_moon.texture = Art.moon_tex()
	peak_moon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	peak_moon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	peak_moon.shaded = false
	peak_moon.pixel_size = 0.075
	peak_moon.position = Vector3(101.0, 20.0, -58.0)
	peak_moon.modulate = Color(1.0, 0.92, 0.78, 1.0)
	w.add_child(peak_moon)

	var peak_halo := Sprite3D.new()
	peak_halo.texture = Art.glow_tex()
	peak_halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	peak_halo.shaded = false
	peak_halo.pixel_size = 0.2
	peak_halo.position = Vector3(101.0, 20.0, -57.5)
	peak_halo.modulate = Color(1.0, 0.82, 0.55, 0.24)
	var phm := StandardMaterial3D.new()
	phm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	phm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	phm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	phm.albedo_texture = Art.glow_tex()
	phm.albedo_color = Color(1.0, 0.82, 0.55, 0.26)
	phm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	phm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	peak_halo.material_override = phm
	w.add_child(peak_halo)


static func _build_moon_gate(w: Diorama, parent: Node3D) -> void:
	var gx := 99.2
	var pz := w.terrain.path_z(gx)
	var gy := w.terrain.ground_height(gx, pz)

	w._mi(parent, w._box(Vector3(3.6, 0.2, 7.0)), w.mat_stone, Vector3(gx, gy + 0.02, pz))
	w._mi(parent, w._box(Vector3(0.9, 0.14, 5.4)), w.mat_stone, Vector3(gx, gy + 0.12, pz))
	for s in [-3.2, 3.2]:
		w._mi(parent, w._box(Vector3(0.38, 5.3, 0.38)), w.mat_wood, Vector3(gx, gy + 2.65, pz + s))
	w._mi(parent, w._box(Vector3(0.7, 0.42, 7.0)), w.mat_dark, Vector3(gx, gy + 5.3, pz))
	w._mi(parent, w._box(Vector3(0.48, 0.2, 6.0)), w.mat_lacquer, Vector3(gx, gy + 5.0, pz))

	var ring := TorusMesh.new()
	ring.inner_radius = 2.15
	ring.outer_radius = 2.5
	ring.rings = 48
	ring.ring_segments = 10
	w._mi(parent, ring, w.mat_lacquer, Vector3(gx, gy + 2.75, pz), Vector3(0, 0, 90))

	var disc := CylinderMesh.new()
	disc.top_radius = 2.12
	disc.bottom_radius = 2.12
	disc.height = 0.08
	disc.radial_segments = 32
	var dm := Art.emissive_material(Color(1.0, 0.93, 0.78), 1.9)
	w._mi(parent, disc, dm, Vector3(gx + 0.55, gy + 2.75, pz), Vector3(0, 0, 90))
	var halo := Sprite3D.new()
	halo.texture = Art.glow_tex()
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.shaded = false
	halo.pixel_size = 0.105
	halo.position = Vector3(gx + 0.7, gy + 2.75, pz)
	halo.modulate = Color(1.0, 0.92, 0.72, 0.75)
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.albedo_texture = Art.glow_tex()
	hm.albedo_color = Color(1.0, 0.9, 0.68, 0.7)
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	halo.material_override = hm
	parent.add_child(halo)

	for lz in [-1.7, 0.0, 1.7]:
		w._mi(parent, w._box(Vector3(0.26, 0.34, 0.26)), w.mat_paper, Vector3(gx, gy + 4.85, pz + lz))
	var gl := Sprite3D.new()
	gl.texture = Art.glow_tex()
	gl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gl.pixel_size = 0.026
	gl.position = Vector3(gx, gy + 4.85, pz)
	gl.modulate = Color(1.0, 0.76, 0.44, 0.6)
	parent.add_child(gl)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.72, 0.4)
	light.light_energy = 2.6
	light.omni_range = 10.0
	light.omni_attenuation = 1.2
	light.position = Vector3(gx, gy + 4.5, pz)
	parent.add_child(light)

	var portal := Sprite3D.new()
	portal.texture = Art.glow_tex()
	portal.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	portal.shaded = false
	portal.pixel_size = 0.12
	portal.position = Vector3(gx + 0.95, gy + 2.75, pz)
	portal.modulate = Color(1.0, 0.92, 0.72, 0.8)
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pm.albedo_texture = Art.glow_tex()
	pm.albedo_color = Color(1.0, 0.88, 0.64, 0.7)
	pm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	portal.material_override = pm
	parent.add_child(portal)

	var pillar := Sprite3D.new()
	pillar.texture = Art.glow_tex()
	pillar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pillar.shaded = false
	pillar.pixel_size = 0.08
	pillar.scale = Vector3(1.3, 4.8, 1.0)
	pillar.position = Vector3(gx + 1.9, gy + 2.9, pz)
	pillar.modulate = Color(1.0, 0.88, 0.66, 0.45)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmat.albedo_texture = Art.glow_tex()
	pmat.albedo_color = Color(1.0, 0.82, 0.55, 0.3)
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	pillar.material_override = pmat
	parent.add_child(pillar)

	for i in 2:
		var veil := MeshInstance3D.new()
		var vq := QuadMesh.new()
		vq.size = Vector2(7.4, 6.4)
		veil.mesh = vq
		var vm := StandardMaterial3D.new()
		vm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		vm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		vm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		vm.albedo_texture = Art.glow_tex()
		vm.albedo_color = Color(1.0, 0.9, 0.7, 0.42 - float(i) * 0.12)
		vm.cull_mode = BaseMaterial3D.CULL_DISABLED
		vm.disable_receive_shadows = true
		veil.material_override = vm
		veil.position = Vector3(gx + 1.3 + float(i) * 0.55, gy + 2.8, pz)
		veil.rotation.y = PI * 0.5
		veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(veil)

	for i in 5:
		var s := Sprite3D.new()
		s.texture = Art.glow_tex()
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.02
		s.position = Vector3(gx + 0.8, gy + 0.35, pz - 2.0 + float(i) * 1.0)
		s.modulate = Color(1.0, 0.84, 0.58, 0.5)
		parent.add_child(s)
