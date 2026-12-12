class_name DialogueBox
extends Control
## Bottom-screen dialogue panel: speaker, typewriter body, continue marker and
## click / key advance. HUD owns the run state; this node owns only the panel.

signal closed
signal faded_out

var font: Font
var font_bold: Font
var audio: AudioDirector

var _panel: PanelContainer
var _name_label: Label
var _text_label: Label
var _continue_label: Label
var _lines: Array[String] = []
var _line_index := -1
var _typing := false
var _chars := 0.0
var _line_speed := 32.0
var _input_guard := 0.0
var _on_done: Callable
var _open := false


func setup(f: Font, fb: Font, a: AudioDirector) -> void:
	font = f
	font_bold = fb
	audio = a
	name = "Dialogue"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	modulate.a = 0.0
	_build()


func _process(delta: float) -> void:
	if not _open:
		return
	if _typing:
		_chars += _line_speed * delta
		_text_label.visible_characters = int(_chars)
		if _chars >= float(_text_label.text.length()):
			_finish_typing()
	if _input_guard > 0.0:
		_input_guard = maxf(0.0, _input_guard - delta)
		return
	if Input.is_action_just_pressed("ui_cancel"):
		close()
		return
	if Input.is_action_just_pressed("advance") or Input.is_action_just_pressed("interact"):
		if audio:
			audio.play_ui_accept()
		advance()


func is_open() -> bool:
	return _open


func reset() -> void:
	_open = false
	_typing = false
	_input_guard = 0.0
	visible = false
	modulate.a = 0.0
	_on_done = Callable()


func start(speaker: String, lines: Array[String], on_done: Callable = Callable()) -> void:
	if lines.is_empty():
		return
	_on_done = on_done
	_lines = lines
	_line_index = -1
	_open = true
	_input_guard = 0.25
	visible = true
	_name_label.text = "◆  " + speaker
	_text_label.text = ""
	_continue_label.visible = false
	var t := create_tween()
	t.tween_property(self, "modulate:a", 1.0, 0.22)
	advance()


func advance() -> void:
	if _typing:
		_finish_typing()
		return
	_line_index += 1
	if _line_index >= _lines.size():
		close()
		return
	_show_line(_lines[_line_index])


func close() -> void:
	if not _open:
		return
	_open = false
	_typing = false
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_callback(_finish_close)
	if _on_done.is_valid():
		_on_done.call()
	closed.emit()


func _finish_close() -> void:
	visible = false
	faded_out.emit()


func _show_line(line: String) -> void:
	_text_label.text = line
	_text_label.visible_characters = 0
	_chars = 0.0
	_typing = true
	_continue_label.visible = false


func _finish_typing() -> void:
	_typing = false
	_text_label.visible_characters = -1
	_continue_label.visible = true


func _on_panel_input(event: InputEvent) -> void:
	if not _open or _input_guard > 0.0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_panel.accept_event()
		if audio:
			audio.play_ui_accept()
		advance()


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.anchor_left = 0.0
	_panel.anchor_right = 1.0
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = 120
	_panel.offset_right = -120
	_panel.offset_top = -224
	_panel.offset_bottom = -54
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_panel.gui_input.connect(_on_panel_input)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.006, 0.009, 0.014, 0.9)
	sb.border_color = Color(0.95, 0.84, 0.6, 0.35)
	sb.set_border_width_all(0)
	sb.border_width_left = 2
	sb.set_corner_radius_all(2)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 16
	sb.shadow_offset = Vector2(0, 6)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 18
	sb.content_margin_bottom = 14
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 8)
	_panel.add_child(vb)

	vb.add_child(UIKit.rule(44, 1, Color(1.0, 0.82, 0.5, 0.4)))
	vb.add_child(UIKit.spacer(4))

	_name_label = UIKit.label("守 灯 人", 14, Color(0.98, 0.8, 0.48), font, font_bold, true)
	vb.add_child(_name_label)

	_text_label = UIKit.label("", 19, Color(0.94, 0.93, 0.9), font, font_bold)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.custom_minimum_size = Vector2(0, 80)
	_text_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text_label.add_theme_constant_override("line_spacing", 9)
	vb.add_child(_text_label)

	_continue_label = UIKit.label("空格 / E  继续  ▸", 13, Color(0.72, 0.66, 0.55, 0.9), font, font_bold)
	_continue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_continue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_continue_label.visible = false
	vb.add_child(_continue_label)
