class_name TitleScreen
extends Control
## Full-screen title card over the live diorama: wordmark, main menu and the
## build / live readouts. Emits intent only; HUD owns the run state.

signal start_requested
signal continue_requested

var font: Font
var font_bold: Font
var has_save := false
var started := false

var _time := 0.0
var _content: Control
var _menu: VBoxContainer
var _start_btn: UIButton
var _continue_btn: UIButton
var _quit_btn: UIButton
var _live: Label


func setup(f: Font, fb: Font) -> void:
	font = f
	font_bold = fb
	name = "Title"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	call_deferred("focus_default")


func _process(delta: float) -> void:
	if started or not visible:
		return
	_time += delta
	if has_save and Settings.save_ui_enabled and Input.is_action_just_pressed("load_game"):
		_continue_pressed()
		return
	if _live:
		_live.modulate.a = 0.55 + 0.45 * (0.5 + 0.5 * sin(_time * 3.0))


func update_save_hint(has: bool) -> void:
	has_save = has
	if _continue_btn:
		_continue_btn.visible = has
		_continue_btn.disabled = not Settings.save_ui_enabled
	if has and not started:
		call_deferred("focus_default")


func focus_default() -> void:
	if started or not visible:
		return
	var target: UIButton = _continue_btn if has_save and Settings.save_ui_enabled else _start_btn
	if target and is_instance_valid(target) and target.visible:
		target.grab_focus()


func _build() -> void:
	# The 3D diorama stays alive behind everything: only a soft shade and a
	# cinematic letterbox separate it from the menu.
	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.007, 0.014, 0.3)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	add_child(UIKit.fade_rect(true, 0, 0.94))
	add_child(UIKit.fade_rect(false, 2, 0.55))
	add_child(UIKit.fade_rect(false, 3, 0.72))

	var bars: Array[ColorRect] = UIKit.letterbox(self, 52.0, Color(0.004, 0.006, 0.011, 0.95))
	UIKit.bar_edge(self, 52.0, Color(0.92, 0.82, 0.6, 0.16))
	UIKit.bar_edge(self, -52.0, Color(0.92, 0.82, 0.6, 0.16))
	if bars.size() == 2:
		bars[0].mouse_filter = Control.MOUSE_FILTER_IGNORE

	var top_left := UIKit.label("L A N T E R N F A L L", 10, Color(0.72, 0.67, 0.56, 0.8), font, font_bold)
	top_left.offset_left = 108
	top_left.offset_top = 19
	top_left.offset_right = 500
	top_left.offset_bottom = 35
	add_child(top_left)
	var top_right := UIKit.label("H D - 2 D   D I O R A M A", 10, Color(0.72, 0.67, 0.56, 0.55), font, font_bold)
	top_right.anchor_left = 1.0
	top_right.anchor_right = 1.0
	top_right.offset_left = -500
	top_right.offset_right = -108
	top_right.offset_top = 19
	top_right.offset_bottom = 35
	top_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(top_right)

	_content = Control.new()
	_content.name = "TitleContent"
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)

	# left: wordmark
	var left := VBoxContainer.new()
	left.anchor_top = 0.5
	left.anchor_bottom = 0.5
	left.offset_left = 108.0
	left.offset_right = 780.0
	left.offset_top = -238.0
	left.offset_bottom = 238.0
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 0)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(left)

	left.add_child(UIKit.label("雾 隐 山 道  ·  灯 落 之 夜", 12, Color(0.78, 0.72, 0.6, 0.85), font, font_bold))
	left.add_child(UIKit.spacer(10))

	var logo := UIKit.label("灯  落", 108, Color(0.97, 0.89, 0.72), font, font_bold, true)
	logo.add_theme_constant_override("outline_size", 0)
	logo.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	logo.add_theme_constant_override("shadow_offset_x", 0)
	logo.add_theme_constant_override("shadow_offset_y", 5)
	left.add_child(logo)

	var subtitle := UIKit.label("L A N T E R N F A L L", 15, Color(0.8, 0.73, 0.6, 0.9), font, font_bold)
	subtitle.add_theme_constant_override("outline_size", 0)
	left.add_child(subtitle)
	left.add_child(UIKit.spacer(24))

	var rule_row := HBoxContainer.new()
	rule_row.add_theme_constant_override("separation", 0)
	rule_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_row.add_child(UIKit.rule(56, 2, Color(1.0, 0.82, 0.5, 0.85)))
	rule_row.add_child(UIKit.rule(260, 1, Color(0.9, 0.84, 0.72, 0.26)))
	left.add_child(rule_row)
	left.add_child(UIKit.spacer(22))

	var tagline := UIKit.label("夜 行 者 的 灯 ， 照 见 山 中 旧 事", 18, Color(0.88, 0.83, 0.75, 0.95), font, font_bold)
	tagline.add_theme_constant_override("outline_size", 3)
	left.add_child(tagline)
	left.add_child(UIKit.spacer(8))
	var note := UIKit.label("一 盏 灯 ， 一 条 山 路 ， 一 夜 未 尽 。", 12, Color(0.68, 0.63, 0.54, 0.8), font, font_bold)
	note.add_theme_constant_override("outline_size", 2)
	left.add_child(note)

	# right: menu
	var right := VBoxContainer.new()
	right.name = "Menu"
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_top = 0.5
	right.anchor_bottom = 0.5
	right.offset_left = -486.0
	right.offset_right = -108.0
	right.offset_top = -232.0
	right.offset_bottom = 232.0
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 10)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(right)
	_menu = right

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 9)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(UIKit.label("◆", 10, Color(1.0, 0.82, 0.5, 0.9), font, font_bold))
	head.add_child(UIKit.label("选  择  去  路", 12, Color(0.78, 0.72, 0.6, 0.75), font, font_bold))
	right.add_child(head)

	_start_btn = _title_button("开  始  灯  路", "NEW", "", true)
	_start_btn.name = "Start"
	_start_btn.pressed.connect(_start_pressed)
	right.add_child(_start_btn)

	_continue_btn = _title_button("续  行  灯  路", "LOAD", "", false)
	_continue_btn.name = "Continue"
	_continue_btn.visible = has_save
	_continue_btn.disabled = not Settings.save_ui_enabled
	_continue_btn.pressed.connect(_continue_pressed)
	right.add_child(_continue_btn)

	_quit_btn = _title_button("退  出  游  戏", "QUIT", "", false)
	_quit_btn.name = "Quit"
	_quit_btn.pressed.connect(func() -> void: get_tree().quit())
	right.add_child(_quit_btn)

	right.add_child(UIKit.spacer(10))
	right.add_child(UIKit.label("↑ ↓  选 择        Enter  确 认", 11, Color(0.64, 0.6, 0.52, 0.8), font, font_bold))

	# bottom strip
	var ver := UIKit.label("BUILD 0.9  ·  LANTERNFALL", 10, Color(0.6, 0.56, 0.5, 0.72), font, font_bold)
	ver.anchor_top = 1.0
	ver.anchor_bottom = 1.0
	ver.offset_left = 108
	ver.offset_right = 520
	ver.offset_top = -37
	ver.offset_bottom = -21
	add_child(ver)
	_live = UIKit.label("●  实 时 演 算", 10, Color(0.95, 0.74, 0.42, 0.9), font, font_bold)
	_live.anchor_left = 1.0
	_live.anchor_right = 1.0
	_live.anchor_top = 1.0
	_live.anchor_bottom = 1.0
	_live.offset_left = -520
	_live.offset_right = -108
	_live.offset_top = -37
	_live.offset_bottom = -21
	_live.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_live)


func _title_button(text: String, hint: String, glyph: String, primary: bool) -> UIButton:
	var b := UIButton.new()
	b.face_font = font
	b.face_font_bold = font_bold
	b.font_size = 19
	b.custom_minimum_size = Vector2(0, 58)
	b.setup(text, hint, glyph, primary)
	return b


func _start_pressed() -> void:
	if started:
		return
	started = true
	_time = 0.0
	start_requested.emit()
	_dismiss()


func _continue_pressed() -> void:
	if started or not Settings.save_ui_enabled or not has_save:
		return
	started = true
	_time = 0.0
	continue_requested.emit()
	_dismiss()


func _dismiss() -> void:
	get_viewport().gui_release_focus()
	for b in [_start_btn, _continue_btn, _quit_btn]:
		if b and is_instance_valid(b):
			b.disabled = true
	# The menu should get out of the way first; only the wordmark keeps fading.
	if _menu:
		var mt := create_tween()
		mt.tween_property(_menu, "modulate:a", 0.0, 0.15).set_trans(Tween.TRANS_SINE)
		mt.parallel().tween_property(_menu, "position:x", _menu.position.x + 18.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		mt.tween_callback(func() -> void: _menu.visible = false)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void: visible = false)
