class_name UIButton
extends Button
## A console-style slab button: a raised face resting on a recessed base.
## The face lifts on hover / focus, sinks into the base while pressed and
## springs back with a little overshoot on release. Hover and accept sounds
## come from the AudioDirector in the "audio" group, so menus sound alive
## without every screen wiring its own players.

var label_text := ""
var hint_text := ""
var glyph_text := ""
var primary := false

var face_font: Font
var face_font_bold: Font
var font_size := 19
var hint_size := 11
var accent := Color(1.0, 0.82, 0.5)

var _built := false
var _lift: Control
var _face: Panel
var _face_sb: StyleBoxFlat
var _base: Panel
var _base_sb: StyleBoxFlat
var _bar: ColorRect
var _glyph: Label
var _label: Label
var _hint: Label
var _tween: Tween
var _hovered := false
var _pressing := false
var _was_disabled := false
var _t := 0.0

const FACE_H := 6.0


func _ready() -> void:
	if not _built:
		_build()
	_was_disabled = disabled
	_apply_texts()
	_refresh_style()
	if focus_mode == Control.FOCUS_NONE:
		focus_mode = Control.FOCUS_ALL
	if custom_minimum_size.y <= 0.0:
		custom_minimum_size = Vector2(0, 56)
	mouse_entered.connect(_on_hover_in)
	mouse_exited.connect(_on_hover_out)
	focus_entered.connect(_on_focus_in)
	focus_exited.connect(_on_focus_out)
	button_down.connect(_on_down)
	button_up.connect(_on_up)


func setup(text_value: String, hint: String = "", glyph: String = "", is_primary: bool = false) -> void:
	label_text = text_value
	hint_text = hint
	glyph_text = glyph
	primary = is_primary
	if _built:
		_apply_texts()
		_refresh_style()


func set_label(value: String) -> void:
	label_text = value
	if _label:
		_label.text = value


func set_hint(value: String) -> void:
	hint_text = value
	if _hint:
		_hint.text = value
		_hint.visible = value != ""


func set_glyph(value: String) -> void:
	glyph_text = value
	if _glyph:
		_glyph.text = value
		_glyph.visible = value != ""


func _build() -> void:
	_built = true
	text = ""
	flat = true
	clip_contents = false
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	# Hide the stock theme skin entirely; the face / base panels do the drawing.
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var empty := StyleBoxEmpty.new()
		empty.set_content_margin_all(0.0)
		add_theme_stylebox_override(state, empty)
	add_theme_color_override("font_color", Color(0.0, 0.0, 0.0, 0.0))

	_base = Panel.new()
	_base.name = "Base"
	_base.set_anchors_preset(Control.PRESET_FULL_RECT)
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_base_sb = StyleBoxFlat.new()
	_base_sb.bg_color = Color(0.006, 0.008, 0.013, 0.95)
	_base_sb.border_color = Color(0.46, 0.4, 0.3, 0.4)
	_base_sb.set_border_width_all(1)
	_base_sb.set_corner_radius_all(2)
	_base_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.6)
	_base_sb.shadow_size = 12
	_base_sb.shadow_offset = Vector2(0, 7)
	_base.add_theme_stylebox_override("panel", _base_sb)
	add_child(_base)

	_lift = Control.new()
	_lift.name = "Lift"
	_lift.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lift.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lift)

	_face = Panel.new()
	_face.name = "Face"
	_face.anchor_right = 1.0
	_face.anchor_bottom = 1.0
	_face.offset_bottom = -FACE_H
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face_sb = StyleBoxFlat.new()
	_face_sb.bg_color = Color(0.05, 0.055, 0.07, 0.95)
	_face_sb.border_color = Color(0.62, 0.56, 0.45, 0.45)
	_face_sb.set_border_width_all(1)
	_face_sb.set_corner_radius_all(2)
	_face_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_face_sb.shadow_size = 5
	_face_sb.shadow_offset = Vector2(0, 3)
	_face.add_theme_stylebox_override("panel", _face_sb)
	_lift.add_child(_face)

	var margin := MarginContainer.new()
	margin.name = "Content"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 2)
	margin.add_theme_constant_override("margin_bottom", 0)
	_face.add_child(margin)

	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	_bar = ColorRect.new()
	_bar.name = "Bar"
	_bar.color = Color(accent.r, accent.g, accent.b, 0.0)
	_bar.custom_minimum_size = Vector2(3, 22)
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_bar)

	_glyph = Label.new()
	_glyph.name = "Glyph"
	_glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_glyph.custom_minimum_size = Vector2(22, 0)
	_glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if face_font_bold:
		_glyph.add_theme_font_override("font", face_font_bold)
	_glyph.add_theme_font_size_override("font_size", maxi(12, font_size - 2))
	_glyph.add_theme_color_override("font_color", accent)
	row.add_child(_glyph)

	_label = Label.new()
	_label.name = "Label"
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if face_font_bold if primary and face_font_bold else face_font:
		_label.add_theme_font_override("font", face_font_bold if primary and face_font_bold else face_font)
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", Color(0.93, 0.89, 0.82))
	_label.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.75))
	_label.add_theme_constant_override("outline_size", 2)
	row.add_child(_label)

	_hint = Label.new()
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if face_font:
		_hint.add_theme_font_override("font", face_font)
	_hint.add_theme_font_size_override("font_size", hint_size)
	_hint.add_theme_color_override("font_color", Color(0.68, 0.63, 0.53, 0.85))
	row.add_child(_hint)

	_apply_texts()


func _apply_texts() -> void:
	if _label:
		_label.text = label_text
	if _glyph:
		_glyph.text = glyph_text
		_glyph.visible = glyph_text != ""
	if _hint:
		_hint.text = hint_text
		_hint.visible = hint_text != ""


func _on_hover_in() -> void:
	_hovered = true
	if disabled:
		return
	_play_ui("move")
	if focus_mode != Control.FOCUS_NONE and not has_focus():
		grab_focus()
	if not _pressing:
		_animate_to(-2.0, 0.16, Tween.TRANS_CUBIC)
	_refresh_style()


func _on_hover_out() -> void:
	_hovered = false
	if not _pressing and not has_focus():
		_animate_to(0.0, 0.2, Tween.TRANS_CUBIC)
	_refresh_style()


func _on_focus_in() -> void:
	if _hovered:
		_refresh_style()
		return
	if not disabled:
		_play_ui("move")
		if not _pressing:
			_animate_to(-2.0, 0.16, Tween.TRANS_CUBIC)
	_refresh_style()


func _on_focus_out() -> void:
	if not _hovered and not _pressing:
		_animate_to(0.0, 0.18, Tween.TRANS_CUBIC)
	_refresh_style()


func _on_down() -> void:
	if disabled:
		return
	_pressing = true
	_play_ui("accept")
	_animate_to(5.0, 0.045, Tween.TRANS_QUAD)
	_refresh_style()


func _on_up() -> void:
	_pressing = false
	var target := -2.0 if (_hovered or has_focus()) else 0.0
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_lift, "position:y", target, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh_style()


func _animate_to(y: float, dur: float, trans: Tween.TransitionType) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_lift, "position:y", y, dur).set_trans(trans).set_ease(Tween.EASE_OUT)


func _refresh_style() -> void:
	if not _built:
		return
	var active := (_hovered or has_focus()) and not disabled

	var face_bg := Color(0.05, 0.055, 0.07, 0.95)
	var border := Color(0.62, 0.56, 0.45, 0.45)
	var base_border := Color(0.46, 0.4, 0.3, 0.4)
	var label_color := Color(0.93, 0.89, 0.82)

	if primary:
		face_bg = Color(0.155, 0.11, 0.052, 0.96)
		border = Color(1.0, 0.82, 0.5, 0.72)
		base_border = Color(1.0, 0.8, 0.45, 0.28)
		label_color = Color(1.0, 0.9, 0.7)

	if active:
		face_bg = face_bg.lightened(0.1)
		border = Color(1.0, 0.86, 0.58, 0.95)
		base_border = Color(1.0, 0.8, 0.45, 0.65)
		label_color = Color(1.0, 0.87, 0.57)

	if _pressing:
		face_bg = face_bg.darkened(0.28)
		border = Color(1.0, 0.9, 0.66, 1.0)
		label_color = Color(1.0, 0.94, 0.78)

	if disabled:
		face_bg = Color(0.035, 0.037, 0.045, 0.75)
		border = Color(0.44, 0.41, 0.36, 0.28)
		base_border = Color(0.36, 0.33, 0.28, 0.22)
		label_color = Color(0.52, 0.5, 0.46, 0.8)

	_face_sb.bg_color = face_bg
	_face_sb.border_color = border
	_base_sb.border_color = base_border
	_label.add_theme_color_override("font_color", label_color)
	_glyph.add_theme_color_override("font_color", Color(1.0, 0.84, 0.52, 1.0) if active else Color(accent.r, accent.g, accent.b, 0.82))
	_hint.add_theme_color_override("font_color", Color(1.0, 0.84, 0.52, 0.9) if active else Color(0.68, 0.63, 0.53, 0.85))
	_bar.color = Color(1.0, 0.86, 0.56, 1.0) if _pressing else Color(accent.r, accent.g, accent.b, 1.0 if active else 0.0)


func _process(delta: float) -> void:
	if not _built:
		return
	if disabled != _was_disabled:
		_was_disabled = disabled
		if disabled:
			_pressing = false
			_hovered = false
			_animate_to(0.0, 0.1, Tween.TRANS_QUAD)
		_refresh_style()
	if primary and not disabled and not _hovered and not has_focus() and _base_sb:
		_t += delta
		_base_sb.border_color = Color(1.0, 0.8, 0.45, 0.2 + 0.14 * (0.5 + 0.5 * sin(_t * 2.2)))


func _play_ui(kind: String) -> void:
	if not is_inside_tree():
		return
	var director := get_tree().get_first_node_in_group("audio")
	if director and director.has_method("play_ui_" + kind):
		director.call("play_ui_" + kind)
