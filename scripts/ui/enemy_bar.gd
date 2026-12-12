class_name EnemyBar
extends Control
## Top-of-screen boss bar: name, subtitle and a slow-draining health trail.

var font: Font
var font_bold: Font

var _name: Label
var _sub: Label
var _bar: ProgressBar
var _trail: ProgressBar


func setup(f: Font, fb: Font) -> void:
	font = f
	font_bold = fb
	name = "EnemyRoot"
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_top = 24
	offset_bottom = 86
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()


func hide_bar() -> void:
	visible = false
	if _bar:
		_bar.value = _bar.max_value
	if _trail:
		_trail.max_value = _bar.max_value
		_trail.value = _bar.max_value


## Updates the bar for the living boss in range. Returns true when it engaged,
## so the HUD can keep its combat fade alive.
func update_for(host: Player, active: bool) -> bool:
	if _bar == null or host == null:
		return false
	if not active:
		visible = false
		return false
	var hostiles := get_tree().get_nodes_in_group("enemies")
	hostiles.append_array(get_tree().get_nodes_in_group("ranged"))
	var boss: Node = null
	for n in hostiles:
		if n == null or not is_instance_valid(n):
			continue
		if n.get("dead") == true:
			continue
		if n.get("is_boss") == true:
			boss = n
			break
	if boss == null:
		visible = false
		return false
	var ed: float = boss.global_position.distance_to(host.global_position)
	visible = ed < 26.0
	if not visible:
		return false
	var nm = boss.get("display_name")
	_name.text = str(nm) if nm != null else "守 雾 者"
	var sm = boss.get("subtitle")
	_sub.text = str(sm) if sm != null else ""
	_sub.visible = _sub.text != ""
	_bar.max_value = boss.get("max_hp")
	var target := float(boss.get("hp"))
	_bar.value = lerpf(_bar.value, target, 0.18)
	_trail.max_value = _bar.max_value
	if _trail.value < _bar.value:
		_trail.value = _bar.value
	else:
		_trail.value = lerpf(_trail.value, _bar.value, 0.05)
	return true


func _build() -> void:
	var cc := CenterContainer.new()
	cc.name = "NameRow"
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.offset_bottom = -30
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(row)

	row.add_child(UIKit.label("◆", 10, Color(1.0, 0.82, 0.5, 0.9), font, font_bold))

	_name = UIKit.label("守 雾 者", 20, Color(0.96, 0.93, 0.86), font, font_bold, true)
	_name.name = "EnemyName"
	row.add_child(_name)

	_sub = UIKit.label("", 12, Color(0.82, 0.79, 0.72, 0.9), font, font_bold)
	_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_sub)

	_trail = ProgressBar.new()
	_trail.anchor_left = 0.5
	_trail.anchor_right = 0.5
	_trail.anchor_top = 1.0
	_trail.anchor_bottom = 1.0
	_trail.offset_left = -280
	_trail.offset_right = 280
	_trail.offset_top = -22
	_trail.offset_bottom = -18
	_trail.max_value = 90
	_trail.value = 90
	_trail.show_percentage = false
	_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color(1, 1, 1, 0.0)
	tb.set_corner_radius_all(0)
	var tf := StyleBoxFlat.new()
	tf.bg_color = Color(0.95, 0.42, 0.22, 0.7)
	tf.set_corner_radius_all(0)
	_trail.add_theme_stylebox_override("background", tb)
	_trail.add_theme_stylebox_override("fill", tf)
	add_child(_trail)

	_bar = ProgressBar.new()
	_bar.anchor_left = 0.5
	_bar.anchor_right = 0.5
	_bar.anchor_top = 1.0
	_bar.anchor_bottom = 1.0
	_bar.offset_left = -280
	_bar.offset_right = 280
	_bar.offset_top = -22
	_bar.offset_bottom = -18
	_bar.max_value = 90
	_bar.value = 90
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.008, 0.011, 0.018, 0.14)
	bg.set_corner_radius_all(0)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(1.0, 0.84, 0.56, 0.94)
	fg.set_corner_radius_all(0)
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fg)
	add_child(_bar)

	for side in [-1.0, 1.0]:
		var cap_rect := ColorRect.new()
		cap_rect.color = Color(1.0, 0.82, 0.5, 0.7)
		cap_rect.anchor_left = 0.5
		cap_rect.anchor_right = 0.5
		cap_rect.anchor_top = 1.0
		cap_rect.anchor_bottom = 1.0
		cap_rect.offset_left = side * 284.0 - (1.5 if side < 0.0 else -1.5)
		cap_rect.offset_right = cap_rect.offset_left + 3.0
		cap_rect.offset_top = -24.0
		cap_rect.offset_bottom = -16.0
		cap_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(cap_rect)
