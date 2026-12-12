class_name DeathScreen
extends Control
## The "lamp went out" overlay and its respawn button.

signal restart_requested

var font: Font
var font_bold: Font

var _bg: ColorRect
var _fade: Tween


func setup(f: Font, fb: Font) -> void:
	font = f
	font_bold = fb
	name = "DeathScreen"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()


func show_screen() -> void:
	visible = true
	if _fade and _fade.is_valid():
		_fade.kill()
	_bg.color.a = 0.0
	_fade = create_tween()
	_fade.tween_property(_bg, "color:a", 0.93, 1.1)


func clear() -> void:
	if _fade and _fade.is_valid():
		_fade.kill()
	visible = false
	_bg.color.a = 0.0


func _build() -> void:
	_bg = ColorRect.new()
	_bg.color = Color(0.006, 0.007, 0.012, 0.0)
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	var cc := CenterContainer.new()
	cc.name = "Center"
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cc)

	var vb := VBoxContainer.new()
	vb.name = "VBox"
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	cc.add_child(vb)

	var cap := UIKit.label("灯 灭", 12, Color(0.66, 0.58, 0.5, 0.9), font, font_bold)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(cap)

	var t1 := UIKit.label("灯  灭  了", 48, Color(0.86, 0.56, 0.42), font, font_bold, true)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.add_theme_constant_override("outline_size", 0)
	vb.add_child(t1)

	var divider := ColorRect.new()
	divider.color = Color(0.8, 0.7, 0.6, 0.35)
	divider.custom_minimum_size = Vector2(260, 1)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(divider)

	var t2 := UIKit.label("山雾合拢，路暂时看不见了。", 17, Color(0.72, 0.68, 0.62, 0.9), font, font_bold)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t2)

	vb.add_child(UIKit.spacer(34))

	var t3 := UIKit.label("按 R  重 新 点 灯", 14, Color(0.6, 0.53, 0.44, 0.95), font, font_bold)
	t3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t3)

	vb.add_child(UIKit.spacer(8))

	var rb := UIButton.new()
	rb.name = "RespawnBtn"
	rb.face_font = font
	rb.face_font_bold = font_bold
	rb.font_size = 17
	rb.custom_minimum_size = Vector2(200, 48)
	rb.setup("重 新 点 灯", "", "", false)
	rb.pressed.connect(func() -> void: restart_requested.emit())
	vb.add_child(rb)
