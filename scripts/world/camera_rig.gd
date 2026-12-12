class_name CameraRig
extends Node3D
## Cinematic HD-2D camera: a three-quarter view with tilt-shift depth of field,
## smoothed follow, and a whisper of handheld drift.

const SOFT_MIN_X := -43.0

var cam: Camera3D
var target: Node3D

var offset := Vector3(-5.2, 2.2, 17.9)
var look_height := 2.6
var follow_sharpness := 3.2

var shake := 0.0
var ending := false
var ending_t := 0.0
var _look_point := Vector3.ZERO
var _cur_pos := Vector3.ZERO
var _t := 0.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.name = "Camera"
	cam.fov = 40.0
	cam.near = 0.08
	cam.far = 320.0
	cam.keep_aspect = Camera3D.KEEP_HEIGHT

	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 30.0
	attrs.dof_blur_far_transition = 20.0
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = 18.0
	attrs.dof_blur_near_transition = 5.0
	attrs.dof_blur_amount = 0.12
	cam.attributes = attrs

	add_child(cam)
	cam.current = true


func snap_to_target() -> void:
	if target == null:
		return
	_cur_pos = _desired_pos()
	_look_point = _desired_look()
	cam.global_position = _cur_pos
	cam.look_at(_look_point, Vector3.UP)


func set_ending(on: bool) -> void:
	ending = on
	ending_t = 0.0
	if cam:
		cam.fov = 40.0 if not on else 42.0


func _desired_pos() -> Vector3:
	if target == null:
		return offset
	var p := target.global_position
	var lift := clampf((p.x - 35.0) / 8.0, 0.0, 1.0)
	if ending:
		var t := clampf(ending_t / 4.2, 0.0, 1.0)
		var side := lerpf(offset.x, -8.8, t) + sin(_t * 0.17) * 0.18
		var back := lerpf(offset.z, 25.5, t)
		var climb := lerpf(offset.y, 4.6, t)
		return Vector3(p.x + side, look_height + climb + p.y * 0.12 + 2.0 * t, back)
	var want := Vector3(p.x + offset.x, look_height + offset.y + p.y * 0.12 + lift * 3.8, offset.z)
	if want.x < SOFT_MIN_X:
		want.x = SOFT_MIN_X + (want.x - SOFT_MIN_X) * 0.5
	return want


func _desired_look() -> Vector3:
	if target == null:
		return Vector3(0, look_height, 0)
	var p := target.global_position
	var lift := clampf((p.x - 35.0) / 8.0, 0.0, 1.0)
	if ending:
		var t := clampf(ending_t / 4.2, 0.0, 1.0)
		return Vector3(p.x - 2.2 * t, look_height + p.y * 0.35 + 3.0 + 2.0 * t, 0.0)
	return Vector3(p.x, look_height + p.y * 0.35 + lift * 1.0, 0.0)


func _process(delta: float) -> void:
	_t += delta
	if target == null:
		return
	if ending:
		ending_t += delta
		if cam:
			cam.fov = lerpf(cam.fov, 46.0, clampf(delta * 2.0, 0.0, 1.0))
	var want := _desired_pos()
	var look := _desired_look()

	# handheld drift
	want += Vector3(sin(_t * 0.31) * 0.16 + sin(_t * 0.73 + 1.2) * 0.05, sin(_t * 0.47 + 0.6) * 0.09, 0.0)
	look += Vector3(sin(_t * 0.23) * 0.08, sin(_t * 0.37) * 0.05, 0.0)

	var k := 1.0 - exp(-follow_sharpness * delta)
	_cur_pos = _cur_pos.lerp(want, k)
	_look_point = _look_point.lerp(look, k)

	if shake > 0.001:
		shake = maxf(0.0, shake - delta * 1.6)
		var s := shake * shake
		_cur_pos += Vector3(sin(_t * 53.0) * s * 0.5, sin(_t * 61.0 + 1.0) * s * 0.35, 0)

	cam.global_position = _cur_pos
	cam.look_at(_look_point, Vector3.UP)
	_update_occlusion()


func punch(amount: float) -> void:
	if not Settings.get_shake():
		return
	shake = maxf(shake, amount)


func _update_occlusion() -> void:
	if cam == null or target == null:
		return
	var a := Vector2(cam.global_position.x, cam.global_position.z)
	var b := Vector2(target.global_position.x, target.global_position.z)
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 0.01:
		return
	for n in get_tree().get_nodes_in_group("camera_occluders"):
		if n == null or not is_instance_valid(n):
			continue
		var p := Vector2(n.global_position.x, n.global_position.z)
		var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
		var dist := (p - (a + ab * t)).length()
		var fade := 0.0
		if t > 0.12 and t < 0.94:
			fade = clampf(1.0 - dist / 2.4, 0.0, 1.0) * 0.55
		_apply_occlusion(n, fade)


func _apply_occlusion(n: Node, fade: float) -> void:
	if n is GeometryInstance3D:
		n.transparency = lerpf(n.transparency, fade, 0.18)
	for c in n.get_children():
		if c is GeometryInstance3D:
			c.transparency = lerpf(c.transparency, fade, 0.18)
