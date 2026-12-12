class_name InteractionPrompt
extends Control
## Floating "press E" prompt above the player: shrine, villager or lantern.

signal shrine_requested
signal npc_requested(npc: NPC)
signal lantern_requested(spot: LanternSpot)

var font: Font
var font_bold: Font

var _label: Label
var _npc: NPC
var _lantern: LanternSpot
var _shrine := false
var talked := 0


func setup(f: Font, fb: Font) -> void:
	font = f
	font_bold = fb
	name = "PromptRoot"
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -206
	offset_bottom = -150
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_build()


func hide_prompt() -> void:
	visible = false
	_npc = null
	_lantern = null
	_shrine = false


func update_for(host: Player, active: bool, shrine_active: bool, shrine_pos: Vector3) -> void:
	if not active or host == null:
		hide_prompt()
		return
	_npc = null
	_lantern = null
	_shrine = false
	var best: NPC = null
	var best_d := 3.0
	for n in get_tree().get_nodes_in_group("npcs"):
		var npc := n as NPC
		if npc == null:
			continue
		var d := npc.global_position.distance_to(host.global_position)
		if d < best_d:
			best_d = d
			best = npc
	var shrine_d := 999.0
	if shrine_active:
		shrine_d = host.global_position.distance_to(shrine_pos)
	if shrine_active and shrine_d < 2.4 and (best == null or shrine_d < best_d - 0.35):
		_shrine = true
		visible = true
		_label.text = "石 灯 · 歇 一 会 儿"
		return
	if best:
		_npc = best
		visible = true
		_label.text = "与 %s 交 谈" % best.prompt_text
		return
	var spot: LanternSpot = null
	var spot_score := 999.0
	for n in get_tree().get_nodes_in_group("lanterns"):
		var ls := n as LanternSpot
		if ls == null or ls.lit:
			continue
		var d: Vector3 = ls.global_position - host.global_position
		if absf(d.x) < 2.9 and absf(d.z) < 3.9:
			var score := absf(d.x) + absf(d.z) * 0.4
			if score < spot_score:
				spot_score = score
				spot = ls
	if spot:
		_lantern = spot
		visible = true
		_label.text = "点 亮 石 灯"
	else:
		visible = false


func try_interact() -> bool:
	if not visible:
		return false
	if _shrine:
		shrine_requested.emit()
	elif _npc:
		_npc_requested(_npc)
	elif _lantern:
		lantern_requested.emit(_lantern)
	else:
		return false
	hide_prompt()
	return true


func _npc_requested(npc: NPC) -> void:
	talked += 1
	npc_requested.emit(npc)


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(row)

	var mark := UIKit.label("◇", 13, Color(1.0, 0.82, 0.5, 0.85), font, font_bold)
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(mark)

	var cap := PanelContainer.new()
	cap.custom_minimum_size = Vector2(30, 24)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.01, 0.013, 0.02, 0.72)
	sb.border_color = Color(0.95, 0.86, 0.66, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	cap.add_theme_stylebox_override("panel", sb)
	var key := UIKit.label("E", 12, Color(0.98, 0.9, 0.74), font, font_bold, true)
	key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap.add_child(key)
	row.add_child(cap)

	_label = UIKit.label("点 亮 石 灯", 18, Color(0.98, 0.9, 0.74), font, font_bold, true)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_label)
