class_name SkillBar
extends HBoxContainer
## Bottom-right cooldown buttons for dash and the lantern burst.

var font: Font
var font_bold: Font
var audio: AudioDirector
var player: Player

var _btn_dash: Button
var _btn_burst: Button
var _burst_label: Label
var _cd_label: Label


func setup(f: Font, fb: Font, host: Player, a: AudioDirector) -> void:
	font = f
	font_bold = fb
	player = host
	audio = a
	name = "SkillRow"
	anchor_left = 1.0
	anchor_top = 1.0
	anchor_right = 1.0
	anchor_bottom = 1.0
	offset_left = -226
	offset_right = -40
	offset_top = -140
	offset_bottom = -36
	add_theme_constant_override("separation", 18)
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func update_for(host: Player) -> void:
	if host == null:
		return
	if _btn_burst:
		var ready := host.burst_cd <= 0.0
		_btn_burst.disabled = not ready
		_btn_burst.modulate.a = 1.0 if ready else 0.78
		var glyph := _btn_burst.get_node_or_null("Glyph") as Label
		if glyph:
			glyph.visible = ready
		if _cd_label:
			_cd_label.visible = not ready
			if not ready:
				_cd_label.text = "%.1f" % maxf(host.burst_cd, 0.0)
		if _burst_label:
			_burst_label.text = "Q"
	if _btn_dash:
		_btn_dash.disabled = host.stamina < host.dash_cost
		_btn_dash.modulate.a = 0.42 if _btn_dash.disabled else 1.0


func _build() -> void:
	_btn_dash = _skill_button("冲", "冲 刺", "SHIFT")
	_btn_dash.name = "DashButton"
	_btn_dash.pressed.connect(func() -> void:
		if player:
			player.try_dash()
	)
	add_child(_btn_dash)

	_btn_burst = _skill_button("爆", "灯 爆", "Q")
	_btn_burst.name = "BurstButton"
	_burst_label = _btn_burst.get_node_or_null("Key") as Label
	_cd_label = UIKit.label("", 12, Color(1.0, 0.86, 0.58, 0.95), font, font_bold, true)
	_cd_label.name = "Cooldown"
	_cd_label.position = Vector2(21, 2)
	_cd_label.size = Vector2(34, 34)
	_cd_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cd_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cd_label.visible = false
	_cd_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_burst.add_child(_cd_label)
	_btn_burst.pressed.connect(func() -> void:
		if player and player.burst_cd <= 0.0:
			player.burst()
	)
	add_child(_btn_burst)


func _skill_button(glyph: String, caption: String, key_text: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(76, 94)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var empty := StyleBoxEmpty.new()
		empty.set_content_margin_all(0)
		b.add_theme_stylebox_override(state, empty)
	b.set_meta("skill_lift", 0.0)
	b.set_meta("skill_hover", false)
	b.set_meta("skill_down", false)

	var dia := Panel.new()
	dia.name = "Diamond"
	dia.position = Vector2(21, 2)
	dia.size = Vector2(34, 34)
	dia.pivot_offset = Vector2(17, 17)
	dia.rotation_degrees = 45.0
	dia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.01, 0.013, 0.02, 0.32)
	sb.border_color = Color(0.95, 0.85, 0.66, 0.78)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(0, 2)
	dia.add_theme_stylebox_override("panel", sb)
	b.add_child(dia)

	var g := UIKit.label(glyph, 17, Color(0.98, 0.9, 0.74), font, font_bold, true)
	g.name = "Glyph"
	g.position = Vector2(21, 2)
	g.size = Vector2(34, 34)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(g)

	var cap := UIKit.label(caption, 11, Color(0.9, 0.84, 0.7, 0.9), font, font_bold)
	cap.name = "Caption"
	cap.position = Vector2(0, 38)
	cap.size = Vector2(76, 14)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cap)

	var key := UIKit.label(key_text, 9, Color(0.82, 0.76, 0.64, 0.7), font, font_bold)
	key.name = "Key"
	key.position = Vector2(0, 54)
	key.size = Vector2(76, 14)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(key)

	b.mouse_entered.connect(func() -> void:
		if b.disabled:
			return
		b.set_meta("skill_hover", true)
		_skill_sfx("move")
		_skill_lift_to(b, -2.0, 0.16, Tween.TRANS_CUBIC)
		_skill_glow(b, true)
	)
	b.mouse_exited.connect(func() -> void:
		b.set_meta("skill_hover", false)
		if not b.disabled and not bool(b.get_meta("skill_down", false)):
			_skill_lift_to(b, 0.0, 0.2, Tween.TRANS_CUBIC)
		_skill_glow(b, false)
	)
	b.button_down.connect(func() -> void:
		if b.disabled:
			return
		b.set_meta("skill_down", true)
		_skill_lift_to(b, 3.0, 0.05, Tween.TRANS_QUAD)
		_skill_glow(b, true)
	)
	b.button_up.connect(func() -> void:
		b.set_meta("skill_down", false)
		var target := -2.0 if bool(b.get_meta("skill_hover", false)) else 0.0
		_skill_lift_to(b, target, 0.3, Tween.TRANS_BACK)
	)
	return b


func _skill_lift_to(b: Button, target: float, dur: float, trans: Tween.TransitionType) -> void:
	if b.has_meta("skill_tween"):
		var old = b.get_meta("skill_tween")
		if old is Tween and old.is_valid():
			old.kill()
	var tw := b.create_tween()
	var start := float(b.get_meta("skill_lift", 0.0))
	tw.tween_method(func(v: float) -> void: _skill_apply_lift(b, v), start, target, dur).set_trans(trans).set_ease(Tween.EASE_OUT)
	b.set_meta("skill_tween", tw)


func _skill_apply_lift(b: Button, v: float) -> void:
	b.set_meta("skill_lift", v)
	for node_name in ["Diamond", "Glyph", "Cooldown"]:
		var c := b.get_node_or_null(node_name) as Control
		if c:
			c.position.y = 2.0 + v


func _skill_glow(b: Button, on: bool) -> void:
	var dia := b.get_node_or_null("Diamond") as Panel
	if dia:
		var sb := dia.get_theme_stylebox("panel") as StyleBoxFlat
		if sb:
			sb.border_color = Color(1.0, 0.86, 0.58, 0.95) if on else Color(0.95, 0.85, 0.66, 0.78)
	var g := b.get_node_or_null("Glyph") as Label
	if g:
		g.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78) if on else Color(0.98, 0.9, 0.74))


func _skill_sfx(kind: String) -> void:
	if audio and audio.has_method("play_ui_" + kind):
		audio.call("play_ui_" + kind)
