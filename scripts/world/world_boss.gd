class_name WorldBoss
extends RefCounted
## The stair climb, the boss arena, its fences and the final seal.


static func build(w: Diorama) -> void:
	var root := Node3D.new()
	root.name = "SecondArea"
	w.add_child(root)

	# stone stairs climbing out of the gate
	for i in 24:
		var x := 36.6 + float(i) * 0.55
		var pz := w.terrain.path_z(x)
		var gy := w.terrain.ground_height(x, pz)
		w._mi(root, w._box(Vector3(0.58, 0.14, 3.6)), w.mat_stone, Vector3(x, gy + 0.05, pz))
		if i % 4 == 0:
			w._mi(root, w._box(Vector3(0.5, 0.44, 0.55)), w.mat_rock, Vector3(x, gy + 0.16, pz + 2.0))
			w._mi(root, w._box(Vector3(0.5, 0.44, 0.55)), w.mat_rock, Vector3(x, gy + 0.16, pz - 2.0))

	# cold lanterns along the climb
	for i in 4:
		var x := 38.2 + float(i) * 2.7
		var pz := w.terrain.path_z(x)
		var side := 1.0 if i % 2 == 0 else -1.0
		var lz := pz + side * 2.1
		var ly := w.terrain.ground_height(x, lz)
		w._mi(root, w._box(Vector3(0.2, 1.5, 0.2)), w.mat_stone, Vector3(x, ly + 0.75, lz))
		w._mi(root, w._box(Vector3(0.32, 0.4, 0.32)), w.mat_paper_cold, Vector3(x, ly + 1.6, lz))
		var li := OmniLight3D.new()
		li.light_color = Color(0.55, 0.72, 1.0)
		li.light_energy = 1.2
		li.omni_range = 5.2
		li.position = Vector3(x, ly + 1.7, lz)
		root.add_child(li)
		var g := Sprite3D.new()
		g.texture = Art.glow_tex()
		g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		g.pixel_size = 0.018
		g.modulate = Color(0.6, 0.78, 1.0, 0.32)
		g.position = li.position
		root.add_child(g)

	# stone arch at the top of the stairs
	var ax := 48.8
	var apz := w.terrain.path_z(ax)
	var agy := w.terrain.ground_height(ax, apz)
	for s in [-2.35, 2.35]:
		w._mi(root, w._box(Vector3(0.5, 4.2, 0.5)), w.mat_stone, Vector3(ax, agy + 2.1, apz + s))
	w._mi(root, w._box(Vector3(0.72, 0.46, 5.5)), w.mat_stone, Vector3(ax, agy + 4.4, apz))
	w._mi(root, w._box(Vector3(0.86, 0.12, 5.8)), w.mat_dark, Vector3(ax, agy + 4.69, apz))

	# wooden railing along the cliff side of the climb
	var posts: Array[Vector3] = []
	var rx := 36.0
	while rx <= 63.3:
		var rz := w.terrain.path_z(rx) + 3.05
		var ry := w.terrain.ground_height(rx, rz)
		posts.append(Vector3(rx, ry, rz))
		w._mi(root, w._box(Vector3(0.16, 1.0, 0.16)), w.mat_wood, Vector3(rx, ry + 0.5, rz))
		w._mi(root, w._box(Vector3(0.26, 0.08, 0.26)), w.mat_dark, Vector3(rx, ry + 1.02, rz))
		rx += 2.4
	for i in posts.size() - 1:
		w._beam(posts[i] + Vector3(0, 0.84, 0), posts[i + 1] + Vector3(0, 0.84, 0), 0.09, w.mat_wood)
		w._beam(posts[i] + Vector3(0, 0.5, 0), posts[i + 1] + Vector3(0, 0.5, 0), 0.07, w.mat_wood)

	# low wooden fence on the far edge of the boss lane
	var fposts: Array[Vector3] = []
	var fpx := 50.0
	while fpx <= 63.3:
		var fpz := w.terrain.path_z(fpx) - 2.95
		var fpy := w.terrain.ground_height(fpx, fpz)
		fposts.append(Vector3(fpx, fpy, fpz))
		w._mi(root, w._box(Vector3(0.16, 1.0, 0.16)), w.mat_wood, Vector3(fpx, fpy + 0.5, fpz))
		w._mi(root, w._box(Vector3(0.26, 0.08, 0.26)), w.mat_dark, Vector3(fpx, fpy + 1.02, fpz))
		fpx += 2.4
	for i in fposts.size() - 1:
		w._beam(fposts[i] + Vector3(0, 0.84, 0), fposts[i + 1] + Vector3(0, 0.84, 0), 0.09, w.mat_wood)
		w._beam(fposts[i] + Vector3(0, 0.5, 0), fposts[i + 1] + Vector3(0, 0.5, 0), 0.07, w.mat_wood)

	# low foreground grass on the cliff lip
	var gmat := StandardMaterial3D.new()
	gmat.albedo_texture = Art.grass_blade_tex()
	gmat.albedo_color = Color(0.07, 0.08, 0.13, 1.0)
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	gmat.alpha_scissor_threshold = 0.35
	gmat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.disable_receive_shadows = true
	for i in 14:
		var gx := 36.2 + float(i) * 1.0
		var gz := w.terrain.path_z(gx) + 3.3
		var gy2 := w.terrain.ground_height(gx, gz)
		var q := QuadMesh.new()
		q.size = Vector2(1.3, 0.8 + float(i % 3) * 0.2)
		var gm := MeshInstance3D.new()
		gm.mesh = q
		gm.material_override = gmat
		gm.position = Vector3(gx, gy2 + 0.36, gz)
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gm)

	# mist bands hanging over the stairs
	var mm := StandardMaterial3D.new()
	mm.albedo_texture = Art.glow_tex()
	mm.albedo_color = Color(0.7, 0.8, 1.0, 0.12)
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mm.disable_receive_shadows = true
	for i in 4:
		var mx := 37.5 + float(i) * 4.0
		var mq := QuadMesh.new()
		mq.size = Vector2(13.0, 4.6)
		var mi := MeshInstance3D.new()
		mi.mesh = mq
		mi.material_override = mm
		mi.position = Vector3(mx, w.terrain.ground_height(mx, w.terrain.path_z(mx)) + 1.3, w.terrain.path_z(mx) + 2.2)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)

	# thick mist hanging over the cliff below the stairs
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = Art.glow_tex()
	fm.albedo_color = Color(0.6, 0.71, 0.95, 0.3)
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.disable_receive_shadows = true
	for i in 6:
		var fx2 := 35.0 + float(i) * 3.4
		var fq := QuadMesh.new()
		fq.size = Vector2(11.0, 6.2)
		var fmi := MeshInstance3D.new()
		fmi.mesh = fq
		fmi.material_override = fm
		fmi.position = Vector3(fx2, w.terrain.ground_height(fx2, w.terrain.path_z(fx2)) - 0.9, w.terrain.path_z(fx2) + 4.4)
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fmi)

	# continuous catch floor under the approach, below the walkable path
	var min_y := 1e9
	for i in 23:
		var sx := 45.0 + float(i)
		var sz := w.terrain.path_z(sx)
		min_y = minf(min_y, w.terrain.ground_height(sx, sz))
	var floor_y := min_y - 0.5
	var catch := StaticBody3D.new()
	catch.name = "BossApproachFloor"
	catch.position = Vector3(56.0, floor_y - 0.3, -1.0)
	var ccol := CollisionShape3D.new()
	var cshape := BoxShape3D.new()
	cshape.size = Vector3(22.0, 0.6, 9.0)
	ccol.shape = cshape
	catch.add_child(ccol)
	root.add_child(catch)

	# final fog seal past the arena
	var fx := 63.5
	var fpz := w.terrain.path_z(fx)
	var fgy := w.terrain.ground_height(fx, fpz)
	w.final_body = StaticBody3D.new()
	w.final_body.name = "FinalSeal"
	w.final_body.position = Vector3(fx, fgy + 2.2, fpz)
	var fcol := CollisionShape3D.new()
	var fshape := BoxShape3D.new()
	fshape.size = Vector3(0.7, 5.0, 9.0)
	fcol.shape = fshape
	w.final_body.add_child(fcol)
	w.add_child(w.final_body)
	var fshader: Shader = load("res://shaders/seal.gdshader")
	for i in 2:
		var q := QuadMesh.new()
		q.size = Vector2(9.2, 6.2)
		var mat := ShaderMaterial.new()
		mat.shader = fshader
		mat.set_shader_parameter("tint", Color(0.5, 0.62, 1.0, 0.42 if i == 0 else 0.3))
		mat.set_shader_parameter("fade", 1.0)
		var wall := MeshInstance3D.new()
		wall.mesh = q
		wall.material_override = mat
		wall.position = Vector3(fx + (0.08 if i == 0 else -0.06), fgy + 2.9, fpz)
		wall.rotation.y = PI * 0.5
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(wall)
		w.final_walls.append(wall)
		w.final_wall_mats.append(mat)

	var fring := TorusMesh.new()
	fring.inner_radius = 0.7
	fring.outer_radius = 0.85
	fring.rings = 48
	fring.ring_segments = 10
	var frmat := StandardMaterial3D.new()
	frmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	frmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	frmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	frmat.albedo_color = Color(0.55, 0.48, 1.0, 0.5)
	frmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	frmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	w.final_ring = w._mi(w, fring, frmat, Vector3(fx, fgy + 3.1, fpz), Vector3(0, 0, 90))
	w.final_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.final_ring_mat = frmat

	w.final_light = OmniLight3D.new()
	w.final_light.light_color = Color(0.45, 0.42, 1.0)
	w.final_light.light_energy = 1.4
	w.final_light.omni_range = 7.0
	w.final_light.position = Vector3(fx, fgy + 2.6, fpz)
	w.add_child(w.final_light)

	for i in 8:
		var g := Sprite3D.new()
		g.texture = Art.glow_tex()
		g.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		g.pixel_size = 0.03
		g.position = Vector3(fx, fgy + 0.5 + float(i % 4) * 0.7, fpz - 2.8 + float(i) * 0.8)
		g.modulate = Color(0.58, 0.66, 1.0, 0.28)
		w.add_child(g)
		w.final_glows.append(g)
