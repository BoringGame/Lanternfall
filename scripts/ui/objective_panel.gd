class_name ObjectivePanel
extends Control
## Top-left area name and top-right lantern objective with its four pips.

var font: Font
var font_bold: Font

var lantern_lit := 0
var lantern_total := 0

var _plate: Control
var _box: VBoxContainer
var _area_label: Label
var _panel: Control
var _count: Label
var _objective: Label
var _pips: Array[HudDiamond] = []
var _area_toast_done := false


func setup(f: Font, fb: Font) -> void:
	font = f
	font_bold = fb
	name = "ObjectiveLayer"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func set_hud_visible(v: bool) -> void:
	_plate.visible = v
	_box.visible = v
	_panel.visible = v
	_objective.visible = v
	_count.visible = v
	for p in _pips:
		if is_instance_valid(p):
			p.visible = v


func set_area_visible(v: bool) -> void:
	_box.visible = v
	_plate.visible = v


func reset_area() -> void:
	_area_toast_done = false


func update_area(x: float) -> bool:
	_area_label.text = "灯 庭 · 月 门" if x > 63.8 else "雾 隐 山 道"
	if not _area_toast_done and x > 64.0:
		_area_toast_done = true
		return true
	return false


## Recomputes the lantern count. Returns true when the lit count changed.
func refresh(boss_defeated: bool) -> bool:
	var lit := 0
	var total := 0
	for n in get_tree().get_nodes_in_group("lanterns"):
		var ls := n as LanternSpot
		if ls == null:
			continue
		total += 1
		if ls.lit:
			lit += 1
	if boss_defeated:
		_count.text = ""
		_objective.text = "穿 过 月 门"
	elif total == 0:
		_count.text = ""
		_objective.text = ""
	elif lit >= total:
		_count.text = "%d / %d" % [lit, total]
		_objective.text = "山 门 已 开"
	else:
		_count.text = "%d / %d" % [lit, total]
		_objective.text = "点 亮 石 灯"
	var changed := lit != lantern_lit
	lantern_lit = lit
	lantern_total = total
	for i in _pips.size():
		if is_instance_valid(_pips[i]):
			_pips[i].set_fill(Color(1.0, 0.82, 0.45) if i < lit else Color(0.34, 0.32, 0.3, 0.85))
	return changed


func _build() -> void:
	_plate = Control.new()
	_plate.name = "AreaPlate"
	_plate.offset_right = 470
	_plate.offset_bottom = 150
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_plate)
	var accent := ColorRect.new()
	accent.color = Color(1.0, 0.82, 0.5, 0.85)
	accent.position = Vector2(38, 30)
	accent.size = Vector2(2, 54)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(accent)

	_box = VBoxContainer.new()
	_box.name = "AreaBox"
	_box.offset_left = 56
	_box.offset_top = 30
	_box.offset_right = 480
	_box.offset_bottom = 116
	_box.add_theme_constant_override("separation", 2)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)

	_area_label = UIKit.label("雾 隐 山 道", 22, Color(0.95, 0.86, 0.7), font, font_bold, true)
	_box.add_child(_area_label)
	_box.add_child(UIKit.label("MISTBOUND PASS  ·  灯 落 之 夜", 9, Color(0.78, 0.72, 0.62, 0.72), font, font_bold))

	var line := ColorRect.new()
	line.color = Color(0.92, 0.82, 0.62, 0.42)
	line.custom_minimum_size = Vector2(80, 1)
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_box.add_child(line)

	_panel = Control.new()
	_panel.name = "ObjectivePanel"
	_panel.anchor_left = 1.0
	_panel.anchor_top = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 0.0
	_panel.offset_left = -390
	_panel.offset_top = 24
	_panel.offset_right = -40
	_panel.offset_bottom = 56
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)

	var row := HBoxContainer.new()
	row.name = "Row"
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_top = 2
	row.offset_bottom = -2
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)

	_count = UIKit.label("0 / 4", 16, Color(1.0, 0.85, 0.58), font, font_bold, true)
	_count.name = "ObjectiveCount"
	_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_count)

	var divider := ColorRect.new()
	divider.color = Color(1.0, 0.82, 0.5, 0.32)
	divider.custom_minimum_size = Vector2(1, 14)
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(divider)

	_objective = UIKit.label("点 亮 石 灯", 12, Color(0.94, 0.88, 0.76, 0.95), font, font_bold)
	_objective.name = "Objective"
	_objective.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_objective.visible = false
	row.add_child(_objective)

	for i in 4:
		var pip := HudDiamond.new()
		pip.fill = Color(0.3, 0.29, 0.28, 0.8)
		pip.line = Color(0.95, 0.9, 0.8, 0.5)
		pip.custom_minimum_size = Vector2(9, 9)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip.visible = false
		row.add_child(pip)
		_pips.append(pip)
