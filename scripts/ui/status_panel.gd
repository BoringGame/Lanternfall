class_name StatusPanel
extends Control
## Bottom-left player strip: portrait, name, HP bar/trail and stamina pips.

var font: Font
var font_bold: Font

var _panel: Control
var _portrait: HudDiamond
var _hp_bar: ProgressBar
var _hp_trail: ProgressBar
var _hp_value: Label
var _stamina_pips: Array[HudDiamond] = []


func setup(f: Font, fb: Font) -> void:
	font = f
	font_bold = fb
	name = "StatusLayer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func set_hud_visible(v: bool) -> void:
	_panel.visible = v


func update_for(host: Player) -> void:
	if host == null:
		return
	if _hp_trail and _hp_bar:
		_hp_trail.max_value = _hp_bar.max_value
		if _hp_trail.value > _hp_bar.value:
			_hp_trail.value = lerpf(_hp_trail.value, _hp_bar.value, 0.06)
		else:
			_hp_trail.value = _hp_bar.value
	for i in _stamina_pips.size():
		var sp: HudDiamond = _stamina_pips[i]
		sp.set_fill(Color(1.0, 0.78, 0.4, 0.95) if host.stamina >= float(i + 1) * 20.0 - 0.01 else Color(0.22, 0.22, 0.24, 0.9))


func on_health_changed(hp: int, max_hp: int) -> void:
	if _hp_bar:
		_hp_bar.max_value = max_hp
		var t := create_tween()
		t.tween_property(_hp_bar, "value", float(hp), 0.25)
	if _hp_trail:
		_hp_trail.max_value = max_hp
		if _hp_trail.value < float(hp):
			_hp_trail.value = float(hp)
	if _hp_value:
		_hp_value.text = "%d / %d" % [hp, max_hp]


func _build() -> void:
	_panel = Control.new()
	_panel.name = "StatusPanel"
	_panel.anchor_left = 0.0
	_panel.anchor_top = 1.0
	_panel.anchor_right = 0.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 40
	_panel.offset_top = -86
	_panel.offset_right = 360
	_panel.offset_bottom = -36
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)

	_portrait = HudDiamond.new()
	_portrait.name = "Portrait"
	_portrait.fill = Color(0.06, 0.045, 0.03, 0.65)
	_portrait.line = Color(1.0, 0.84, 0.54, 0.9)
	_portrait.line_width = 1.0
	_portrait.offset_left = 0
	_portrait.offset_top = 6
	_portrait.offset_right = 32
	_portrait.offset_bottom = 38
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_portrait)

	var initial := UIKit.label("落", 13, Color(0.98, 0.88, 0.66, 0.95), font, font_bold, true)
	initial.set_anchors_preset(Control.PRESET_FULL_RECT)
	initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait.add_child(initial)

	var name_label := UIKit.label("提 灯 人 · 阿 落", 13, Color(0.94, 0.86, 0.7, 0.95), font, font_bold, true)
	name_label.name = "PlayerName"
	name_label.offset_left = 44
	name_label.offset_top = 4
	name_label.offset_right = 220
	name_label.offset_bottom = 20
	_panel.add_child(name_label)

	_hp_value = UIKit.label("100 / 100", 10, Color(0.82, 0.75, 0.6, 0.8), font, font_bold)
	_hp_value.name = "HPValue"
	_hp_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hp_value.offset_left = 250
	_hp_value.offset_top = 6
	_hp_value.offset_right = 316
	_hp_value.offset_bottom = 18
	_panel.add_child(_hp_value)

	_hp_trail = ProgressBar.new()
	_hp_trail.name = "HPTrail"
	_hp_trail.offset_left = 44
	_hp_trail.offset_top = 24
	_hp_trail.offset_right = 316
	_hp_trail.offset_bottom = 28
	_hp_trail.max_value = 100
	_hp_trail.value = 100
	_hp_trail.show_percentage = false
	_hp_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tb := StyleBoxFlat.new()
	tb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	tb.set_corner_radius_all(0)
	var tf := StyleBoxFlat.new()
	tf.bg_color = Color(0.95, 0.42, 0.22, 0.55)
	tf.set_corner_radius_all(0)
	_hp_trail.add_theme_stylebox_override("background", tb)
	_hp_trail.add_theme_stylebox_override("fill", tf)
	_panel.add_child(_hp_trail)

	_hp_bar = ProgressBar.new()
	_hp_bar.name = "HPBar"
	_hp_bar.offset_left = 44
	_hp_bar.offset_top = 24
	_hp_bar.offset_right = 316
	_hp_bar.offset_bottom = 28
	_hp_bar.max_value = 100
	_hp_bar.value = 100
	_hp_bar.show_percentage = false
	_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.01, 0.015, 0.025, 0.16)
	bg.border_color = Color(0.95, 0.88, 0.72, 0.16)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(0)
	var fg := StyleBoxFlat.new()
	fg.bg_color = Color(1.0, 0.84, 0.56, 0.92)
	fg.set_corner_radius_all(0)
	_hp_bar.add_theme_stylebox_override("background", bg)
	_hp_bar.add_theme_stylebox_override("fill", fg)
	_panel.add_child(_hp_bar)

	var shine := ColorRect.new()
	shine.color = Color(1.0, 1.0, 1.0, 0.08)
	shine.position = Vector2(44, 24)
	shine.size = Vector2(272, 1)
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(shine)

	for i in 5:
		var sp := HudDiamond.new()
		sp.fill = Color(1.0, 0.78, 0.4, 0.9)
		sp.line = Color(1.0, 0.9, 0.7, 0.4)
		sp.offset_left = 44 + i * 12
		sp.offset_top = 32
		sp.offset_right = 51 + i * 12
		sp.offset_bottom = 39
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(sp)
		_stamina_pips.append(sp)
