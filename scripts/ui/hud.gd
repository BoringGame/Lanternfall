class_name HUD
extends Control
## Title card, dialogue, interaction prompt, health bar and toasts.


signal restart_requested(full_reset: bool)
signal shrine_interact
signal load_requested
signal ending_chosen(id: String)

var player: Player
var terrain: Terrain
var diorama: Diorama
var audio: AudioDirector
var pause_menu: PauseMenu

var ui_font: Font
var ui_font_bold: Font

var title: TitleScreen
var title_started := false

var dialogue: DialogueBox
var _dialogue_open := false
var _hud_visible := true


var prompt_ui: InteractionPrompt
var status_ui: StatusPanel
var objective_ui: ObjectivePanel
var skill_bar: SkillBar
var flash_ui: HudFlash
var toast: HudToast

var enemy_ui: EnemyBar
var boss_defeated := false

var end_screen: EndScreen
var death_screen: DeathScreen
var choice_open := false
var ending_choice := ""
var ended := false
var dead := false
var _obj_t := 0.0
var _seal_hint := false
var shrine_active := false
var shrine_pos := Vector3.ZERO
var has_save := false

var _t := 0.0
var _hud_fade := 1.0
var _combat_hold := 0.0
var _fade_targets: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(_fit_to_viewport)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS


func _fit_to_viewport() -> void:
	size = get_viewport_rect().size


func setup(p: Player, t: Terrain, d: Diorama) -> void:
	player = p
	terrain = t
	diorama = d

	ui_font = load("res://assets/fonts/NotoSansSC-Regular.otf")
	ui_font_bold = load("res://assets/fonts/NotoSansSC-Bold.tres")
	if ui_font == null:
		ui_font = ThemeDB.fallback_font
	if ui_font_bold == null:
		ui_font_bold = ui_font
	_boost_font_oversampling(ui_font)
	_boost_font_oversampling(ui_font_bold)

	var theme := Theme.new()
	theme.default_font = ui_font
	theme.default_font_size = 20
	self.theme = theme

	flash_ui = HudFlash.new()
	add_child(flash_ui)
	flash_ui.setup()
	_build_hud()
	title = TitleScreen.new()
	add_child(title)
	title.setup(ui_font, ui_font_bold)
	title.start_requested.connect(_on_title_start)
	title.continue_requested.connect(_on_title_continue)
	title.update_save_hint(has_save)
	if not title_started:
		_set_game_hud_visible(false)
	dialogue = DialogueBox.new()
	add_child(dialogue)
	dialogue.setup(ui_font, ui_font_bold, audio)
	dialogue.closed.connect(_on_dialogue_closed)
	dialogue.faded_out.connect(_on_dialogue_hidden)
	toast = HudToast.new()
	add_child(toast)
	toast.setup(ui_font, ui_font_bold)
	enemy_ui = EnemyBar.new()
	add_child(enemy_ui)
	enemy_ui.setup(ui_font, ui_font_bold)
	end_screen = EndScreen.new()
	add_child(end_screen)
	end_screen.setup(ui_font, ui_font_bold)
	end_screen.ending_picked.connect(_pick_ending)
	end_screen.restart_requested.connect(func() -> void: restart(true))
	death_screen = DeathScreen.new()
	add_child(death_screen)
	death_screen.setup(ui_font, ui_font_bold)
	death_screen.restart_requested.connect(func() -> void: restart(false))

	player.health_changed.connect(_on_health_changed)
	player.damaged.connect(_on_damaged)
	player.attacked.connect(_on_player_attacked_ui)
	_on_health_changed(player.hp, player.max_hp)
	# Keep the character still under the title card: no walking, jumping or
	# attacking while the menu is up.
	if not title_started:
		player.can_move = false
	_fade_targets = [objective_ui, status_ui, skill_bar]


func _boost_font_oversampling(font: Font) -> void:
	if font is FontVariation:
		_boost_font_oversampling((font as FontVariation).base_font)
		return
	var ff := font as FontFile
	if ff:
		ff.oversampling = 2.0


# ---------------------------------------------------------------------------
# Build helpers
# ---------------------------------------------------------------------------

func _build_hud() -> void:
	objective_ui = ObjectivePanel.new()
	add_child(objective_ui)
	objective_ui.setup(ui_font, ui_font_bold)

	status_ui = StatusPanel.new()
	add_child(status_ui)
	status_ui.setup(ui_font, ui_font_bold)

	skill_bar = SkillBar.new()
	add_child(skill_bar)
	skill_bar.setup(ui_font, ui_font_bold, player, audio)
	skill_bar.visible = false

	prompt_ui = InteractionPrompt.new()
	add_child(prompt_ui)
	prompt_ui.setup(ui_font, ui_font_bold)
	prompt_ui.shrine_requested.connect(func() -> void: shrine_interact.emit())
	prompt_ui.npc_requested.connect(func(npc: NPC) -> void: start_dialogue(npc.display_name, npc.lines))
	prompt_ui.lantern_requested.connect(func(spot: LanternSpot) -> void: spot.light_up())


# ---------------------------------------------------------------------------
# Enemy bar
# ---------------------------------------------------------------------------

func hide_enemy_bar() -> void:
	if enemy_ui:
		enemy_ui.hide_bar()


func _update_enemy() -> void:
	if enemy_ui == null:
		return
	if enemy_ui.update_for(player, title_started and not dead and not ended):
		_combat_hold = maxf(_combat_hold, 2.0)


# ---------------------------------------------------------------------------
# Ending
# ---------------------------------------------------------------------------

# ---------------------------------------------------------------------------
# Ending choice
# ---------------------------------------------------------------------------

func show_ending_choice() -> void:
	if choice_open or ending_choice != "" or end_screen == null:
		return
	choice_open = true
	end_screen.show_choice()
	get_tree().paused = true
	if player:
		player.can_move = false


func _pick_ending(id: String) -> void:
	if not choice_open:
		return
	choice_open = false
	ending_choice = id
	if end_screen:
		end_screen.hide_choice()
	get_tree().paused = false
	if player:
		player.can_move = true
	ending_chosen.emit(id)


func is_choice_open() -> bool:
	return choice_open


# ---------------------------------------------------------------------------
# Death
# ---------------------------------------------------------------------------

func show_death() -> void:
	if dead or ended:
		return
	dead = true
	if player:
		player.can_move = false
	if death_screen:
		death_screen.show_screen()


# ---------------------------------------------------------------------------
# Input and restart
# ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not title_started:
		return
	if not (ended or dead):
		return
	var restart_pressed: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_A:
		restart_pressed = true
	if restart_pressed:
		if ended:
			restart(true)
		elif dead:
			restart(false)


func restart(full_reset: bool = false, emit_signal: bool = true) -> void:
	ended = false
	dead = false
	if end_screen:
		end_screen.reset()
	if death_screen:
		death_screen.clear()
	get_tree().paused = false
	choice_open = false
	if flash_ui:
		flash_ui.reset()
	if _dialogue_open:
		_dialogue_open = false
		Engine.set_meta("lanternfall_dialogue_safe", false)
		if dialogue:
			dialogue.reset()
		if audio:
			audio.duck(false)
	if full_reset:
		Engine.set_meta("lanternfall_dialogue_safe", false)
		boss_defeated = false
		_seal_hint = false
		if prompt_ui:
			prompt_ui.talked = 0
		if objective_ui:
			objective_ui.reset_area()
		ending_choice = ""
	if toast:
		toast.clear()
	if enemy_ui:
		enemy_ui.hide_bar()
	if prompt_ui:
		prompt_ui.hide_prompt()
	if title_started:
		_set_game_hud_visible(true)
	if emit_signal:
		restart_requested.emit(full_reset)


func _update_end() -> void:
	if ended or player == null:
		return
	if player.global_position.x > 105.0 and boss_defeated:
		ended = true
		player.can_move = false
		for e in get_tree().get_nodes_in_group("enemies"):
			e.queue_free()
		for e in get_tree().get_nodes_in_group("ranged"):
			e.queue_free()
		if ending_choice == "":
			ending_choice = "leave"
		if end_screen:
			end_screen.play(ending_choice)
		_set_game_hud_visible(false)
		if toast:
			toast.clear()
		if prompt_ui:
			prompt_ui.hide_prompt()


func flash_burst() -> void:
	if flash_ui:
		flash_ui.flash_burst()


# ---------------------------------------------------------------------------
# Per-frame update
# ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_update_hud_fade(delta)
	if player:
		if status_ui:
			status_ui.update_for(player)
		if skill_bar:
			skill_bar.update_for(player)
	if player and objective_ui:
		if objective_ui.update_area(player.global_position.x) and title_started and not ended:
			show_toast("山门后的风，是暖的。")
	if skill_bar:
		skill_bar.visible = _hud_visible and title_started and not _dialogue_open and not ended and not dead and not DisplayServer.is_touchscreen_available()
	if status_ui:
		status_ui.set_hud_visible(_hud_visible and title_started and not _dialogue_open and not ended and not dead)
	if objective_ui:
		objective_ui.set_hud_visible(_hud_visible and title_started and not _dialogue_open and not ended and not dead)
	_update_enemy()
	_update_end()

	if title_started:
		_obj_t -= delta
		if _obj_t <= 0.0:
			_obj_t = 0.25
			refresh_objective()

	if _dialogue_open:
		return

	if prompt_ui:
		prompt_ui.update_for(player, title_started and not dead and not ended, shrine_active, shrine_pos)
		if prompt_ui.visible and Input.is_action_just_pressed("interact"):
			prompt_ui.try_interact()
	if not ended and not dead and player and objective_ui and player.global_position.x > 32.2 and objective_ui.lantern_lit < objective_ui.lantern_total and not _seal_hint:
		_seal_hint = true
		show_toast("山门被雾封着。点亮山道四盏石灯。")


# ---------------------------------------------------------------------------
# Title flow
# ---------------------------------------------------------------------------

func _on_title_start() -> void:
	if title_started:
		return
	title_started = true
	if player:
		player.can_move = true
	_combat_hold = 3.0
	_hud_fade = 1.0
	if not ended:
		_set_game_hud_visible(true)
		refresh_objective()


func _on_title_continue() -> void:
	_on_title_start()
	load_requested.emit()


# ---------------------------------------------------------------------------
# Objective
# ---------------------------------------------------------------------------

func refresh_objective() -> void:
	if objective_ui == null or player == null:
		return
	if objective_ui.refresh(boss_defeated):
		_combat_hold = maxf(_combat_hold, 2.5)



func update_save_hint(has: bool) -> void:
	has_save = has
	if title:
		title.update_save_hint(has)


## The pause menu owns a full-screen dim; the in-game HUD should not show
## through it. Restore only when the run is actually in play.
func set_pause_cover(on: bool) -> void:
	if on:
		_set_game_hud_visible(false)
		if dialogue:
			dialogue.visible = false
		if toast:
			toast.clear()
	else:
		var show := title_started and not ended and not dead and not _dialogue_open
		_set_game_hud_visible(show)
		_combat_hold = maxf(_combat_hold, 2.0)
		if dialogue:
			dialogue.visible = _dialogue_open


func _set_game_hud_visible(v: bool) -> void:
	_hud_visible = v
	if status_ui:
		status_ui.set_hud_visible(v)
	if skill_bar:
		skill_bar.visible = v
	if objective_ui:
		objective_ui.set_hud_visible(v)
	if not v:
		if prompt_ui:
			prompt_ui.hide_prompt()
		if enemy_ui:
			enemy_ui.visible = false


func _set_area_visible(v: bool) -> void:
	if objective_ui:
		objective_ui.set_area_visible(v)


# ---------------------------------------------------------------------------
# Interaction
# ---------------------------------------------------------------------------

func start_dialogue(speaker: String, lines: Array[String], on_done: Callable = Callable()) -> void:
	if lines.is_empty():
		return
	_dialogue_open = true
	Engine.set_meta("lanternfall_dialogue_safe", true)
	player.can_move = false
	if prompt_ui:
		prompt_ui.hide_prompt()
	_set_area_visible(false)
	if audio:
		audio.duck(true)
	dialogue.start(speaker, lines, on_done)


func _on_dialogue_closed() -> void:
	_dialogue_open = false
	Engine.set_meta("lanternfall_dialogue_safe", false)
	if audio:
		audio.duck(false)


func _on_dialogue_hidden() -> void:
	_set_area_visible(_hud_visible)
	if player:
		player.can_move = true


func is_dialogue_open() -> bool:
	return _dialogue_open


func _update_hud_fade(delta: float) -> void:
	_combat_hold = maxf(0.0, _combat_hold - delta)
	var want := 1.0
	var calm := title_started and not ended and not dead and not _dialogue_open
	if calm and _combat_hold <= 0.0:
		want = 0.55
	_hud_fade = lerpf(_hud_fade, want, 1.0 - exp(-3.5 * delta))
	for n in _fade_targets:
		if is_instance_valid(n):
			n.modulate.a = _hud_fade


# ---------------------------------------------------------------------------
# Player events
# ---------------------------------------------------------------------------

func _on_player_attacked_ui() -> void:
	_combat_hold = maxf(_combat_hold, 3.0)


func _on_health_changed(hp: int, max_hp: int) -> void:
	if status_ui:
		status_ui.on_health_changed(hp, max_hp)


func _on_damaged(amount: int) -> void:
	_combat_hold = maxf(_combat_hold, 5.0)
	if flash_ui:
		flash_ui.flash_hurt()


func show_toast(text: String) -> void:
	if toast:
		toast.show_text(text)
