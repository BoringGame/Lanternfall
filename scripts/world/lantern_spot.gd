class_name LanternSpot
extends Node3D
## A roadside stone lantern. It starts dark and cold, with a faint blue wisp
## above it; the wanderer must press E to light it.

signal lit_up

var light: OmniLight3D
var glow: Sprite3D
var marker: Sprite3D
var box: MeshInstance3D
var cold_mat: Material
var warm_mat: Material
var lit := false
var _t := 0.0


func _ready() -> void:
	add_to_group("lanterns")
	_t = randf() * 4.0


func _process(delta: float) -> void:
	_t += delta
	if lit:
		if glow:
			glow.modulate.a = 0.58 + 0.10 * sin(_t * 2.4)
		return
	if marker and is_instance_valid(marker):
		marker.position.y = 1.95 + sin(_t * 2.1) * 0.08
		marker.modulate.a = 0.78 + 0.18 * sin(_t * 2.8)
	if glow:
		glow.modulate = Color(0.52, 0.70, 1.0, 0.20 + 0.08 * sin(_t * 2.4))


func light_up() -> void:
	if lit:
		return
	lit = true
	if box and warm_mat:
		box.material_override = warm_mat
	if marker and is_instance_valid(marker):
		var mt := create_tween()
		mt.tween_property(marker, "modulate:a", 0.0, 0.25)
		mt.tween_callback(marker.queue_free)
	if light:
		var t := create_tween()
		t.tween_property(light, "light_color", Color(1.0, 0.72, 0.42), 0.9)
		t.parallel().tween_property(light, "light_energy", 2.6, 0.9).set_trans(Tween.TRANS_SINE)
	if glow:
		var t2 := create_tween()
		t2.tween_property(glow, "modulate", Color(1.0, 0.76, 0.46, 0.70), 0.6)
	lit_up.emit()
