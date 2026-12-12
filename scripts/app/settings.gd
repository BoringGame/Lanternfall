extends Node
## Player-facing options persisted to user://settings.cfg.
## Autoloaded as `Settings` so any scene can read volumes, fullscreen and shake.

const PATH := "user://settings.cfg"
const BUSES: Array[String] = ["Master", "Music", "SFX", "Voice"]

var volumes: Dictionary[String, float] = {
	"Master": 0.85,
	"Music": 0.8,
	"SFX": 0.9,
	"Voice": 0.9,
}
var fullscreen := false
var shake_enabled := true

## Temporary switch: turn this back on when the save format is settled.
## It gates the title "continue" entry and the pause menu save / load buttons.
var save_ui_enabled := false

var _save_timer: Timer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load()
	_save_timer = Timer.new()
	_save_timer.name = "SaveTimer"
	_save_timer.wait_time = 0.4
	_save_timer.one_shot = true
	_save_timer.timeout.connect(save_now)
	add_child(_save_timer)
	apply_all()
	# The window may not exist yet on the very first frame.
	call_deferred("_apply_window")


func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	for bus in BUSES:
		volumes[bus] = clampf(float(cfg.get_value("audio", bus, volumes[bus])), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("video", "fullscreen", false))
	shake_enabled = bool(cfg.get_value("game", "shake", true))


func apply_all() -> void:
	for bus in BUSES:
		_apply_bus(bus)
	_apply_window()


func _apply_bus(bus: String) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx < 0:
		return
	var v := get_volume(bus)
	AudioServer.set_bus_mute(idx, v <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001)))


func get_volume(bus: String) -> float:
	return float(volumes.get(bus, 1.0))


func set_volume(bus: String, v: float) -> void:
	volumes[bus] = clampf(v, 0.0, 1.0)
	_apply_bus(bus)
	_save_timer.start()


## Volume of a bus in dB, for code that needs to duck relative to the user setting.
func get_bus_db(bus: String) -> float:
	return linear_to_db(maxf(get_volume(bus), 0.001))


func get_fullscreen() -> bool:
	return fullscreen


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_window()
	_save_timer.start()


func _apply_window() -> void:
	if OS.has_feature("mobile"):
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func get_shake() -> bool:
	return shake_enabled


func set_shake(on: bool) -> void:
	shake_enabled = on
	_save_timer.start()


func save_now() -> void:
	var cfg := ConfigFile.new()
	for bus in BUSES:
		cfg.set_value("audio", bus, volumes[bus])
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("game", "shake", shake_enabled)
	cfg.save(PATH)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_now()
