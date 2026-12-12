class_name InputSetup
extends RefCounted
## Registers every keyboard, mouse and gamepad action the game uses.
## Called once from Main._ready so the project needs no InputMap entries.


static func register_all() -> void:
	_action("move_left", [KEY_A, KEY_LEFT])
	_action("move_right", [KEY_D, KEY_RIGHT])
	_action("move_up", [KEY_W, KEY_UP])
	_action("move_down", [KEY_S, KEY_DOWN])
	_action("jump", [KEY_SPACE])
	_action("interact", [KEY_E, KEY_ENTER])
	_action("attack", [KEY_J])
	_mouse_action("attack", MOUSE_BUTTON_LEFT)
	_action("dash", [KEY_SHIFT])
	_action("burst", [KEY_Q])
	_action("load_game", [KEY_L])
	_action("advance", [KEY_SPACE, KEY_E, KEY_ENTER])

	# Gamepad: left stick or D-pad moves, A jumps, X attacks, B / RB dashes,
	# Y talks, LB casts the lantern burst, Back loads from the title screen.
	_joy_button("move_left", [JOY_BUTTON_DPAD_LEFT])
	_joy_button("move_right", [JOY_BUTTON_DPAD_RIGHT])
	_joy_button("move_up", [JOY_BUTTON_DPAD_UP])
	_joy_button("move_down", [JOY_BUTTON_DPAD_DOWN])
	_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_joy_axis("move_up", JOY_AXIS_LEFT_Y, -1.0)
	_joy_axis("move_down", JOY_AXIS_LEFT_Y, 1.0)
	_joy_button("jump", [JOY_BUTTON_A])
	_joy_button("attack", [JOY_BUTTON_X])
	_joy_button("dash", [JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER])
	_joy_button("interact", [JOY_BUTTON_Y])
	_joy_button("advance", [JOY_BUTTON_A, JOY_BUTTON_Y])
	_joy_button("burst", [JOY_BUTTON_LEFT_SHOULDER])
	_joy_button("load_game", [JOY_BUTTON_BACK])

	# Menu focus navigation, so the pause panel is usable on a pad alone.
	_joy_button("ui_accept", [JOY_BUTTON_A])
	_joy_button("ui_left", [JOY_BUTTON_DPAD_LEFT])
	_joy_button("ui_right", [JOY_BUTTON_DPAD_RIGHT])
	_joy_button("ui_up", [JOY_BUTTON_DPAD_UP])
	_joy_button("ui_down", [JOY_BUTTON_DPAD_DOWN])
	_joy_axis("ui_left", JOY_AXIS_LEFT_X, -1.0)
	_joy_axis("ui_right", JOY_AXIS_LEFT_X, 1.0)
	_joy_axis("ui_up", JOY_AXIS_LEFT_Y, -1.0)
	_joy_axis("ui_down", JOY_AXIS_LEFT_Y, 1.0)


static func _action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action_name, ev)


static func _mouse_action(action_name: String, button: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action_name, ev):
		InputMap.action_add_event(action_name, ev)


static func _joy_button(action_name: String, buttons: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for b in buttons:
		var ev := InputEventJoypadButton.new()
		ev.button_index = b
		ev.pressed = true
		InputMap.action_add_event(action_name, ev)


static func _joy_axis(action_name: String, axis: JoyAxis, value: float) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var ev := InputEventJoypadMotion.new()
	ev.axis = axis
	ev.axis_value = value
	InputMap.action_add_event(action_name, ev)
