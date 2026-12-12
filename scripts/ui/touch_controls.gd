class_name TouchControls
extends Control
## On-screen joystick + action buttons for touch devices (and F1 to preview on desktop).

var hud: HUD

var _font: Font
var _shown := false
var _base_visible := false
var _stick: Stick


## The draggable joystick knob.
class Stick:
	extends Control

	var owner_controls: TouchControls
	var radius := 88.0
	var knob_r := 36.0
	var touching := false
	var index := -1
	var center := Vector2.ZERO
	var knob := Vector2.ZERO


	func _ready() -> void:
		custom_minimum_size = Vector2(radius * 2.0 + 44.0, radius * 2.0 + 44.0)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_STOP
		center = size * 0.5
		knob = center


	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			if event.pressed and not touching and event.position.distance_to(center) < radius * 1.7:
				touching = true
				index = event.index
				knob = event.position
				_update()
				accept_event()
			elif not event.pressed and touching and event.index == index:
				_release()
				accept_event()
		elif event is InputEventScreenDrag and touching and event.index == index:
			knob = event.position
			_update()
			accept_event()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				touching = true
				knob = event.position
				_update()
			else:
				_release()
			accept_event()
		elif event is InputEventMouseMotion and touching:
			knob = event.position
			_update()


	func _release() -> void:
		touching = false
		index = -1
		knob = center
		queue_redraw()
		if owner_controls:
			owner_controls._set_move(Vector2.ZERO)


	func _update() -> void:
		var v := knob - center
		if v.length() > radius:
			v = v.normalized() * radius
		knob = center + v
		queue_redraw()
		if owner_controls:
			owner_controls._set_move(v / radius)


	func _draw() -> void:
		draw_circle(center, radius + 10.0, Color(0.02, 0.03, 0.05, 0.30))
		draw_circle(center, radius, Color(0.9, 0.88, 0.8, 0.07))
		draw_arc(center, radius, 0.0, TAU, 48, Color(0.92, 0.85, 0.68, 0.38), 2.0, true)
		draw_circle(knob, knob_r, Color(0.95, 0.88, 0.68, 0.42))
		draw_arc(knob, knob_r, 0.0, TAU, 32, Color(1.0, 0.95, 0.82, 0.6), 2.0, true)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(_fit)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load("res://assets/fonts/NotoSansSC-Bold.tres")
	_base_visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	_build()
	visible = _base_visible


func _fit() -> void:
	size = get_viewport_rect().size


func _process(_delta: float) -> void:
	if not _base_visible:
		return
	var hide := false
	if hud:
		if not hud.title_started:
			hide = true
		if hud.is_dialogue_open() or hud.ended or hud.dead:
			hide = true
		if hud.pause_menu and hud.pause_menu.is_open():
			hide = true
	visible = not hide
	if hide and _stick and _stick.touching:
		_stick._release()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		_base_visible = not _base_visible
		visible = _base_visible
		if not _base_visible:
			_release_all()


func _build() -> void:
	_stick = Stick.new()
	_stick.name = "Stick"
	_stick.owner_controls = self
	_stick.position = Vector2(64, 900 - 336)
	add_child(_stick)

	_action_button("攻", "attack", Vector2(1600 - 214, 900 - 214), 132).name = "AttackBtn"
	_action_button("跳", "jump", Vector2(1600 - 366, 900 - 214), 112).name = "JumpBtn"
	_action_button("闪", "dash", Vector2(1600 - 176, 900 - 372), 96).name = "DashBtn"
	_action_button("E", "interact", Vector2(1600 - 372, 900 - 372), 96).name = "InteractBtn"

	var pause := _round_button("Ⅱ")
	pause.name = "PauseBtn"
	pause.position = Vector2(1600 - 78, 12)
	pause.pressed.connect(func() -> void:
		if hud and hud.pause_menu:
			hud.pause_menu.open()
	)
	add_child(pause)


func _action_button(text: String, action: String, pos: Vector2, sz: int) -> Button:
	var b := _round_button(text)
	b.position = pos
	b.size = Vector2(sz, sz)
	b.button_down.connect(func() -> void: Input.action_press(action))
	b.button_up.connect(func() -> void: Input.action_release(action))
	add_child(b)
	return b


func _round_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(56, 56)
	b.text = text
	if _font:
		b.add_theme_font_override("font", _font)
		b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color(0.98, 0.92, 0.78))
	b.add_theme_color_override("font_pressed_color", Color(1, 0.84, 0.5))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.025, 0.04, 0.45)
	sb.border_color = Color(0.93, 0.91, 0.86, 0.6)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(48)
	b.add_theme_stylebox_override("normal", sb)
	var sbp := sb.duplicate() as StyleBoxFlat
	sbp.bg_color = Color(0.35, 0.26, 0.16, 0.7)
	sbp.border_color = Color(1.0, 0.86, 0.55, 0.9)
	b.add_theme_stylebox_override("pressed", sbp)
	b.add_theme_stylebox_override("hover", sbp)
	return b


func _set_move(v: Vector2) -> void:
	var dead := 0.28
	var right := v.x > dead
	var left := v.x < -dead
	var down := v.y > dead
	var up := v.y < -dead
	_hold("move_right", right)
	_hold("move_left", left)
	_hold("move_down", down)
	_hold("move_up", up)


var _held := {}


func _hold(action: String, on: bool) -> void:
	if _held.get(action, false) == on:
		return
	_held[action] = on
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)


func _release_all() -> void:
	for a in ["move_right", "move_left", "move_up", "move_down"]:
		Input.action_release(a)
		_held[a] = false
