class_name WorldEdges
extends RefCounted
## Edge dressing and the far background used by the ending camera.
## Kept separate from Diorama so the core world builder stays readable.


static func build(w: Diorama) -> void:
	_build_edge_treatments(w)
	_build_ending_backdrop(w)


static func _build_edge_treatments(w: Diorama) -> void:
	var mist_mat := StandardMaterial3D.new()
	mist_mat.albedo_texture = Art.fog_tex()
	mist_mat.albedo_color = Color(0.58, 0.68, 0.86, 0.24)
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mist_mat.disable_receive_shadows = true

	# right end: rocks marking the cliff lip
	var ex := 103.2
	var pz := w.terrain.path_z(ex)
	var gy := w.terrain.ground_height(ex, pz)
	for i in 5:
		var bx := 103.8 + float(i % 2) * 0.5
		var bz := pz + (-1.0 if i % 2 == 0 else 1.0) * (5.0 + float(i) * 0.7)
		var by := w.terrain.ground_height(bx, bz)
		var sph := SphereMesh.new()
		sph.radius = 1.4 + float(i % 3) * 0.35
		sph.height = 2.6
		sph.radial_segments = 6
		sph.rings = 4
		var b := w._mi(w, sph, w.mat_rock, Vector3(bx, by + 1.0, bz), Vector3(0, float(i) * 63.0, 0), Vector3(1.2, 0.8, 1.1))
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# rocks below the lip so the terrain edge reads as a cliff face
	for i in 6:
		var cx := 104.2 + float(i % 3) * 0.7
		var cz := pz + (-4.0 + float(i) * 1.6)
		var sph2 := SphereMesh.new()
		sph2.radius = 2.2
		sph2.height = 4.0
		sph2.radial_segments = 6
		sph2.rings = 4
		var c := w._mi(w, sph2, w.mat_rock, Vector3(cx, gy - 2.2 - float(i % 3) * 1.3, cz), Vector3(0, float(i) * 41.0, 0), Vector3(1.3, 1.0, 1.6))
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	w._tree(ex - 1.0, pz - 7.2, 1.1)
	w._tree(ex - 1.0, pz + 7.4, 0.95)
	for i in 3:
		var q := QuadMesh.new()
		q.size = Vector2(13.0, 4.2)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mist_mat
		mi.position = Vector3(ex + 0.6 + float(i) * 0.45, gy - 0.35, pz)
		mi.rotation.y = PI * 0.5
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(mi)

	# left end: trees and a thick mist bank, no added rocks
	var lx := -41.8
	var lpz := w.terrain.path_z(lx)
	var lgy := w.terrain.ground_height(lx, lpz)
	w._tree(lx - 1.0, lpz - 7.0, 1.1)
	w._tree(lx - 1.0, lpz + 7.2, 0.95)
	for i in 2:
		var q2 := QuadMesh.new()
		q2.size = Vector2(12.0, 4.0)
		var mi2 := MeshInstance3D.new()
		mi2.mesh = q2
		mi2.material_override = mist_mat
		mi2.position = Vector3(lx - 1.4 + float(i) * 0.4, lgy - 0.3, lpz)
		mi2.rotation.y = PI * 0.5
		mi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(mi2)
	for i in 4:
		var q3 := QuadMesh.new()
		q3.size = Vector2(14.0, 6.0)
		var mi3 := MeshInstance3D.new()
		mi3.mesh = q3
		mi3.material_override = mist_mat
		mi3.position = Vector3(lx - 2.2 - float(i) * 0.45, lgy + 2.2, lpz + (-1.0 if i % 2 == 0 else 1.0) * 0.6)
		mi3.rotation.y = PI * 0.5
		mi3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.add_child(mi3)
	for i in 5:
		var fs := Sprite3D.new()
		fs.texture = Art.fog_tex()
		fs.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		fs.pixel_size = 0.06
		fs.modulate = Color(0.72, 0.8, 0.96, 0.22)
		fs.position = Vector3(-42.4 - float(i) * 0.7, lgy + 1.6, lpz + (-1.4 if i % 2 == 0 else 1.4))
		w.add_child(fs)
	for i in 10:
		var fs2 := Sprite3D.new()
		fs2.texture = Art.fog_tex()
		fs2.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		fs2.pixel_size = 0.1
		fs2.modulate = Color(0.78, 0.86, 1.0, 0.24)
		fs2.position = Vector3(-42.2 - float(i % 3) * 1.1, lgy + 0.8 + float(i % 3) * 1.0, lpz - 2.5 + float(i) * 0.6)
		w.add_child(fs2)


static func _build_ending_backdrop(w: Diorama) -> void:
	var fog := Art.fog_tex()
	for i in 22:
		var s := Sprite3D.new()
		s.texture = fog
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.pixel_size = 0.14
		s.scale = Vector3(2.2, 0.7, 1.0)
		s.modulate = Color(0.86, 0.81, 0.96, 0.17)
		var cx := 108.0 + w.rng.randf_range(0.0, 28.0)
		var cz := w.rng.randf_range(-22.0, 26.0)
		var cy := w.rng.randf_range(-1.0, 4.0)
		s.position = Vector3(cx, cy, cz)
		w.add_child(s)
	for i in 12:
		var near := Sprite3D.new()
		near.texture = fog
		near.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		near.pixel_size = 0.18
		near.scale = Vector3(3.0, 0.8, 1.0)
		near.modulate = Color(0.9, 0.83, 0.98, 0.2)
		near.position = Vector3(106.0 + w.rng.randf_range(0.0, 10.0), w.rng.randf_range(1.0, 4.0), w.rng.randf_range(4.0, 20.0))
		w.add_child(near)
	for i in 7:
		var edge := Sprite3D.new()
		edge.texture = fog
		edge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		edge.no_depth_test = true
		edge.render_priority = 1
		edge.pixel_size = 0.3
		edge.scale = Vector3(2.5, 1.0, 1.0)
		edge.modulate = Color(0.88, 0.82, 1.0, 0.16)
		edge.position = Vector3(108.0 + w.rng.randf_range(0.0, 10.0), w.rng.randf_range(0.0, 3.0), w.rng.randf_range(18.0, 26.0))
		w.add_child(edge)
