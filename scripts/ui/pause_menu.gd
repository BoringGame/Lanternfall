class_name PauseMenu
extends Control
## The pause panel opened with ESC or the touch pause button.
## A console-style vertical system menu over the live scene: slab buttons
## with depth and rebound, plus soft sounds for hover, accept and back.

signal save_requested
signal load_requested

var hud: HUD
var audio: AudioDirector

var _open := false
var _font: Font
var _font_bold: Font
var _master_slider: HSlider
var _music_slider: HSlider
var _sfx_slider: HSlider
var _fs_btn: UIButton
var _shake_btn: UIButton
var _save_btn: UIButton
var _load_btn: UIButton
var _resume_btn: UIButton
var _content: Control
var _area_label: Label
var _slider_values: Dictionary[String, Label] = {}
var _last_tick_ms := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(_fit)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_font = load("res://assets/fonts/NotoSansSC-Regular.otf")
	_font_bold = load("res://assets/fonts/NotoSansSC-Bold.tres")
	_boost_font_oversampling(_font)
	_boost_font_oversampling(_font_bold)
	_build()


func _boost_font_oversampling(font: Font) -> void:
	if font is FontVariation:
		_boost_font_oversampling((font as FontVariation).base_font)
		return
	var ff := font as FontFile
	if ff:
		ff.oversampling = 2.0


func open() -> void:
	if _open:
		return
	_open = true
	visible = true
	modulate.a = 0.0
	_refresh_controls()
	_refresh_area()
	get_tree().paused = true
	if audio:
		audio.duck(true)
	if hud:
		hud.set_pause_cover(true)
	var t := create_tween().set_parallel(true)
	t.tween_property(self, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE)
	if _content:
		_content.position = Vector2(0, 12)
		t.tween_property(_content, "position:y", 0.0, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_play_ui("move")
	call_deferred("_focus_default")


func close() -> void:
	if not _open:
		return
	_open = false
	_play_ui("back")
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.13).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void:
		if _open:
			return
		visible = false
		get_tree().paused = false
		if audio:
			audio.duck(false)
		if hud:
			hud.set_pause_cover(false)
		Settings.save_now()
		if is_inside_tree():
			get_viewport().gui_release_focus()
	)


func is_open() -> bool:
	return _open


func _fit() -> void:
	size = get_viewport_rect().size


func _unhandled_input(event: InputEvent) -> void:
	if hud and (not hud.title_started or hud.choice_open or hud.is_dialogue_open()):
		return
	var esc := false
	var start_like := false
	var back := false
	if event is InputEventKey and event.pressed and not event.echo:
		esc = event.keycode == KEY_ESCAPE
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == JOY_BUTTON_START or event.button_index == JOY_BUTTON_BACK:
			start_like = true
		elif event.button_index == JOY_BUTTON_B:
			back = true
	if _open:
		if esc or start_like or back:
			close()
			get_viewport().set_input_as_handled()
	else:
		if esc or start_like:
			open()
			get_viewport().set_input_as_handled()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.004, 0.006, 0.012, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	add_child(UIKit.fade_rect(true, 0, 0.94))
	add_child(UIKit.fade_rect(true, 1, 0.74))
	add_child(UIKit.fade_rect(false, 2, 0.6))
	add_child(UIKit.fade_rect(false, 3, 0.7))

	UIKit.letterbox(self, 44.0, Color(0.004, 0.006, 0.011, 0.92))
	UIKit.bar_edge(self, 44.0, Color(0.92, 0.82, 0.6, 0.14))
	UIKit.bar_edge(self, -44.0, Color(0.92, 0.82, 0.6, 0.14))

	var bar_left := _label("P A U S E D", 10, Color(0.72, 0.67, 0.56, 0.8))
	bar_left.offset_left = 108
	bar_left.offset_top = 15
	bar_left.offset_right = 420
	bar_left.offset_bottom = 31
	add_child(bar_left)
	var bar_right := _label("灯 落  ·  L A N T E R N F A L L", 10, Color(0.72, 0.67, 0.56, 0.55))
	bar_right.anchor_left = 1.0
	bar_right.anchor_right = 1.0
	bar_right.offset_left = -520
	bar_right.offset_right = -108
	bar_right.offset_top = 15
	bar_right.offset_bottom = 31
	bar_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(bar_right)

	_content = Control.new()
	_content.name = "Content"
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)

	# ---- left: wordmark -----------------------------------------------------
	var left := VBoxContainer.new()
	left.anchor_top = 0.5
	left.anchor_bottom = 0.5
	left.offset_left = 108.0
	left.offset_right = 620.0
	left.offset_top = -258.0
	left.offset_bottom = 258.0
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 0)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(left)

	left.add_child(_label("P A U S E D  ·  夜 行 暂 歇", 11, Color(0.72, 0.67, 0.56, 0.8)))
	left.add_child(UIKit.spacer(10))

	var big := _label("暂  停", 64, Color(0.97, 0.89, 0.72), true)
	big.add_theme_constant_override("outline_size", 0)
	big.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.5))
	big.add_theme_constant_override("shadow_offset_x", 0)
	big.add_theme_constant_override("shadow_offset_y", 4)
	left.add_child(big)
	left.add_child(UIKit.spacer(16))

	var rule_row := HBoxContainer.new()
	rule_row.add_theme_constant_override("separation", 0)
	rule_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule_row.add_child(UIKit.rule(52, 2, Color(1.0, 0.82, 0.5, 0.85)))
	rule_row.add_child(UIKit.rule(220, 1, Color(0.9, 0.84, 0.72, 0.24)))
	left.add_child(rule_row)
	left.add_child(UIKit.spacer(20))

	_area_label = _label("雾 隐 山 道", 17, Color(0.9, 0.84, 0.72))
	left.add_child(_area_label)
	left.add_child(UIKit.spacer(6))
	left.add_child(_label("夜 行 者 的 灯 ， 暂 且 搁 下 。", 12, Color(0.68, 0.63, 0.54, 0.85)))
	left.add_child(UIKit.spacer(36))
	left.add_child(_label("WASD 移动   ·   空格 跳跃   ·   J 攻击", 11, Color(0.64, 0.6, 0.53, 0.7)))
	left.add_child(UIKit.spacer(5))
	left.add_child(_label("Q 灯爆   ·   Shift 冲刺   ·   E 交谈", 11, Color(0.64, 0.6, 0.53, 0.7)))

	# ---- right: system column ----------------------------------------------
	var vhair := ColorRect.new()
	vhair.color = Color(0.86, 0.8, 0.68, 0.14)
	vhair.anchor_left = 1.0
	vhair.anchor_right = 1.0
	vhair.anchor_top = 0.0
	vhair.anchor_bottom = 1.0
	vhair.offset_left = -700.0
	vhair.offset_right = -699.0
	vhair.offset_top = 104.0
	vhair.offset_bottom = -104.0
	vhair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(vhair)

	var right := VBoxContainer.new()
	right.name = "System"
	right.anchor_left = 1.0
	right.anchor_right = 1.0
	right.anchor_top = 0.5
	right.anchor_bottom = 0.5
	right.offset_left = -660.0
	right.offset_right = -108.0
	right.offset_top = -332.0
	right.offset_bottom = 332.0
	right.add_theme_constant_override("separation", 8)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(right)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_label("S Y S T E M  ·  系 统", 11, Color(0.72, 0.67, 0.56, 0.78)))
	var head_line := ColorRect.new()
	head_line.color = Color(0.85, 0.79, 0.67, 0.16)
	head_line.custom_minimum_size = Vector2(0, 1)
	head_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(head_line)
	head.add_child(_label("ESC", 10, Color(0.64, 0.6, 0.52, 0.7)))
	right.add_child(head)

	_resume_btn = _button("继  续  游  戏", "RESUME", "返", true, 54.0)
	_resume_btn.name = "Resume"
	_resume_btn.pressed.connect(close)
	right.add_child(_resume_btn)

	right.add_child(UIKit.spacer(4))
	right.add_child(_section_label("音  频   AUDIO"))
	_master_slider = _slider_row(right, "主 音 量", "Master")
	_music_slider = _slider_row(right, "音  乐", "Music")
	_sfx_slider = _slider_row(right, "音  效", "SFX")

	right.add_child(UIKit.spacer(4))
	right.add_child(_section_label("画  面   DISPLAY"))
	if not OS.has_feature("mobile"):
		_fs_btn = _button("全  屏", "开", "屏", false, 46.0)
		_fs_btn.name = "Fullscreen"
		_fs_btn.pressed.connect(_toggle_fullscreen)
		right.add_child(_fs_btn)
	_shake_btn = _button("镜 头 震 动", "开", "震", false, 46.0)
	_shake_btn.name = "Shake"
	_shake_btn.pressed.connect(_toggle_shake)
	right.add_child(_shake_btn)

	right.add_child(UIKit.spacer(4))
	right.add_child(_section_label("灯  路   PROGRESS"))
	var file_row := HBoxContainer.new()
	file_row.name = "FileRow"
	file_row.add_theme_constant_override("separation", 12)
	file_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(file_row)
	var save := _button("保 存 进 度", "SAVE", "记", false, 46.0)
	save.name = "Save"
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.disabled = not Settings.save_ui_enabled
	_save_btn = save
	save.pressed.connect(func() -> void:
		close()
		save_requested.emit()
	)
	file_row.add_child(save)
	var load := _button("载 入 存 档", "LOAD", "启", false, 46.0)
	load.name = "Load"
	load.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	load.disabled = not Settings.save_ui_enabled
	_load_btn = load
	load.pressed.connect(func() -> void:
		close()
		load_requested.emit()
	)
	file_row.add_child(load)

	right.add_child(UIKit.spacer(4))
	var act_row := HBoxContainer.new()
	act_row.name = "Actions"
	act_row.add_theme_constant_override("separation", 12)
	act_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(act_row)
	var restart := _button("回 到 山 脚", "RESTART", "山", false, 46.0)
	restart.name = "Restart"
	restart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restart.pressed.connect(_on_restart)
	act_row.add_child(restart)
	var quit := _button("退 出 游 戏", "QUIT", "出", false, 46.0)
	quit.name = "Quit"
	quit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit.pressed.connect(func() -> void: get_tree().quit())
	act_row.add_child(quit)

	right.add_child(UIKit.spacer(2))
	right.add_child(_label("ESC 返 回   ·   左 右 调 整", 10, Color(0.6, 0.56, 0.5, 0.7)))


func _slider_row(parent: VBoxContainer, text: String, bus: String) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.custom_minimum_size = Vector2(0, 42)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)

	var lab := _label(text, 14, Color(0.86, 0.81, 0.72))
	lab.custom_minimum_size = Vector2(92, 0)
	lab.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lab)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(280, 36)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_ALL
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var track := StyleBoxLine.new()
	track.color = Color(0.32, 0.31, 0.33, 0.85)
	track.thickness = 2
	var fill := StyleBoxLine.new()
	fill.color = Color(1.0, 0.82, 0.5, 0.9)
	fill.thickness = 2
	var empty := StyleBoxEmpty.new()
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.add_theme_stylebox_override("focus", empty)
	var dot := _diamond_texture(16, Color(1.0, 0.87, 0.6))
	slider.add_theme_icon_override("grabber", dot)
	slider.add_theme_icon_override("grabber_highlight", dot)
	slider.add_theme_icon_override("grabber_disabled", dot)

	var val := _label("", 11, Color(0.68, 0.63, 0.53, 0.85))
	val.custom_minimum_size = Vector2(42, 0)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(val)
	_slider_values[bus] = val

	slider.value = Settings.get_volume(bus)
	val.text = "%d%%" % int(round(slider.value * 100.0))
	slider.value_changed.connect(func(v: float) -> void:
		Settings.set_volume(bus, v)
		val.text = "%d%%" % int(round(v * 100.0))
		_slider_tick()
	)
	slider.focus_entered.connect(func() -> void:
		lab.add_theme_color_override("font_color", Color(1.0, 0.86, 0.58))
		val.add_theme_color_override("font_color", Color(1.0, 0.86, 0.58))
		_play_ui("move")
	)
	slider.focus_exited.connect(func() -> void:
		lab.add_theme_color_override("font_color", Color(0.86, 0.81, 0.72))
		val.add_theme_color_override("font_color", Color(0.68, 0.63, 0.53, 0.85))
	)
	return slider


func _slider_tick() -> void:
	var ms := Time.get_ticks_msec()
	if ms - _last_tick_ms < 55:
		return
	_last_tick_ms = ms
	_play_ui("move")


func _section_label(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_label(text, 10, Color(0.72, 0.67, 0.56, 0.72)))
	var line := ColorRect.new()
	line.color = Color(0.85, 0.79, 0.67, 0.14)
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	return row


func _button(text: String, hint: String, glyph: String, primary: bool, height: float = 48.0) -> UIButton:
	var b := UIButton.new()
	b.face_font = _font
	b.face_font_bold = _font_bold
	b.font_size = 16
	b.hint_size = 10
	b.custom_minimum_size = Vector2(0, height)
	b.setup(text, hint, glyph, primary)
	return b


func _toggle_fullscreen() -> void:
	Settings.set_fullscreen(not Settings.get_fullscreen())
	_refresh_controls()


func _toggle_shake() -> void:
	Settings.set_shake(not Settings.get_shake())
	_refresh_controls()


func _refresh_controls() -> void:
	if _master_slider:
		_master_slider.set_value_no_signal(Settings.get_volume("Master"))
	if _music_slider:
		_music_slider.set_value_no_signal(Settings.get_volume("Music"))
	if _sfx_slider:
		_sfx_slider.set_value_no_signal(Settings.get_volume("SFX"))
	for bus in _slider_values:
		var val: Label = _slider_values[bus]
		if is_instance_valid(val):
			val.text = "%d%%" % int(round(Settings.get_volume(str(bus)) * 100.0))
	if _fs_btn:
		_fs_btn.set_hint("开" if Settings.get_fullscreen() else "关")
	if _shake_btn:
		_shake_btn.set_hint("开" if Settings.get_shake() else "关")
	if _save_btn:
		_save_btn.disabled = not Settings.save_ui_enabled
		_save_btn.set_hint("SAVE")
	if _load_btn:
		_load_btn.disabled = not Settings.save_ui_enabled
		_load_btn.set_hint("LOAD")


func _refresh_area() -> void:
	if _area_label == null:
		return
	if hud and hud.area_label:
		_area_label.text = hud.area_label.text
	else:
		_area_label.text = "雾 隐 山 道"


func _focus_default() -> void:
	if _resume_btn and is_instance_valid(_resume_btn) and _resume_btn.is_visible_in_tree():
		_resume_btn.grab_focus()


func _play_ui(kind: String) -> void:
	var director: Node = audio if audio else null
	if director == null:
		director = get_tree().get_first_node_in_group("audio")
	if director and director.has_method("play_ui_" + kind):
		director.call("play_ui_" + kind)


func _on_restart() -> void:
	close()
	if hud:
		hud.restart(true)


func _label(text: String, size: int, color: Color, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font_bold if bold and _font_bold else _font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.7))
	var outline := 0
	if size >= 40:
		outline = 0
	elif size >= 16:
		outline = 3
	else:
		outline = 2
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _diamond_texture(size_px: int, c: Color) -> ImageTexture:
	var img := Image.create_empty(size_px, size_px, false, Image.FORMAT_RGBA8)
	var ctr := Vector2(float(size_px) * 0.5, float(size_px) * 0.5)
	var r := float(size_px) * 0.5 - 1.0
	for y in size_px:
		for x in size_px:
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var d := absf(p.x - ctr.x) + absf(p.y - ctr.y)
			var a := clampf(r - d + 1.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(c.r, c.g, c.b, c.a * a))
	return ImageTexture.create_from_image(img)
