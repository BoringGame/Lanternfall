class_name EndScreen
extends Control
## Ending card and the moon-gate choice. HUD owns `ended` / `choice_open`;
## this screen owns the visuals and the 6-second reveal sequence.

signal ending_picked(id: String)
signal restart_requested

var font: Font
var font_bold: Font

var _end_root: Control
var _end_title: Label
var _end_body: Label
var _choice_root: Control
var _seq_tween: Tween
var _end_tween: Tween
var _seq_started := false


func setup(f: Font, fb: Font) -> void:
	font = f
	font_bold = fb
	name = "EndScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_end()
	_build_choice()


func play(choice: String) -> void:
	if _seq_started:
		return
	_seq_started = true
	if choice == "stay":
		_end_title.text = "灯  留  山  上"
		_end_body.text = "灯被留在月门上。山道从此不再暗。"
	else:
		_end_title.text = "提  灯  出  山"
		_end_body.text = "你提着灯走进山外。身后的山道，慢慢暗了下去。"
	_seq_tween = create_tween()
	_seq_tween.tween_interval(6.0)
	_seq_tween.tween_callback(_reveal)


func show_choice() -> void:
	_choice_root.visible = true
	_choice_root.modulate.a = 0.0
	create_tween().tween_property(_choice_root, "modulate:a", 1.0, 0.3).set_trans(Tween.TRANS_SINE)


func hide_choice() -> void:
	_choice_root.visible = false


func reset() -> void:
	_seq_started = false
	if _seq_tween and _seq_tween.is_valid():
		_seq_tween.kill()
	if _end_tween and _end_tween.is_valid():
		_end_tween.kill()
	_end_root.visible = false
	_end_root.modulate.a = 0.0
	_choice_root.visible = false
	_choice_root.modulate.a = 0.0


func _reveal() -> void:
	_end_root.visible = true
	_end_root.modulate.a = 0.0
	_end_tween = create_tween()
	_end_tween.tween_property(_end_root, "modulate:a", 1.0, 2.4).set_trans(Tween.TRANS_SINE)


func _build_end() -> void:
	_end_root = Control.new()
	_end_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_root.visible = false
	_end_root.modulate.a = 0.0
	add_child(_end_root)

	var bg := ColorRect.new()
	bg.color = Color(0.008, 0.011, 0.02, 0.9)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_root.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_root.add_child(cc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.add_child(vb)

	var cap := UIKit.label("演 示 结 束", 12, Color(0.7, 0.64, 0.55, 0.9), font, font_bold)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(cap)

	vb.add_child(UIKit.spacer(8))

	_end_title = UIKit.label("灯  已  点  亮", 56, Color(0.98, 0.86, 0.62), font, font_bold, true)
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_constant_override("outline_size", 0)
	vb.add_child(_end_title)

	var divider := ColorRect.new()
	divider.color = Color(0.88, 0.84, 0.76, 0.4)
	divider.custom_minimum_size = Vector2(300, 1)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(divider)

	vb.add_child(UIKit.spacer(8))

	_end_body = UIKit.label("守雾者散了，月门后的路通向了夜外。", 18, Color(0.85, 0.82, 0.78, 0.95), font, font_bold)
	_end_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_end_body)

	vb.add_child(UIKit.spacer(44))

	var t3 := UIKit.label("— 灯落 · Lanternfall —", 13, Color(0.7, 0.64, 0.55, 0.85), font, font_bold)
	t3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t3)

	vb.add_child(UIKit.spacer(18))

	vb.add_child(_button("回 到 山 脚", func() -> void: restart_requested.emit()))


func _build_choice() -> void:
	_choice_root = Control.new()
	_choice_root.name = "EndingChoice"
	_choice_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_choice_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_choice_root.process_mode = Node.PROCESS_MODE_ALWAYS
	_choice_root.visible = false
	add_child(_choice_root)

	var dim := ColorRect.new()
	dim.color = Color(0.006, 0.009, 0.018, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_choice_root.add_child(dim)

	var cc := CenterContainer.new()
	cc.name = "Center"
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choice_root.add_child(cc)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(640, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.012, 0.016, 0.026, 0.94)
	sb.border_color = Color(0.9, 0.86, 0.78, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.set_content_margin_all(38)
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)

	var vb := VBoxContainer.new()
	vb.name = "VBox"
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var cap := UIKit.label("月 门 · 灯 之 归 处", 12, Color(0.7, 0.64, 0.55, 0.9), font, font_bold)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(cap)

	var title := UIKit.label("灯 要 去 哪 里", 40, Color(0.98, 0.86, 0.62), font, font_bold, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var body := UIKit.label("月门已经亮了。\n这盏灯，你要留在山上，还是提着它出山？", 18, Color(0.9, 0.87, 0.82, 0.95), font, font_bold)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(560, 0)
	vb.add_child(body)

	vb.add_child(UIKit.spacer(10))

	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)

	var stay := _button("留 灯 · 山 道 长 明", func() -> void: ending_picked.emit("stay"))
	stay.name = "Stay"
	stay.custom_minimum_size = Vector2(250, 46)
	row.add_child(stay)

	var leave := _button("提 灯 · 山 外 有 路", func() -> void: ending_picked.emit("leave"))
	leave.name = "Leave"
	leave.custom_minimum_size = Vector2(250, 46)
	row.add_child(leave)


func _button(text: String, cb: Callable) -> UIButton:
	var b := UIButton.new()
	b.face_font = font
	b.face_font_bold = font_bold
	b.font_size = 17
	b.custom_minimum_size = Vector2(200, 48)
	b.setup(text, "", "", false)
	b.pressed.connect(cb)
	return b
