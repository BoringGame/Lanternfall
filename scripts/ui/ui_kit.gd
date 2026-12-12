class_name UIKit
extends RefCounted
## Shared look for the redesigned menus: ink panels, ember accents, thin
## hairlines and the soft shade that lets a live 3D scene sit behind the UI
## without swallowing it.

const INK := Color(0.008, 0.011, 0.018)
const PAPER := Color(0.95, 0.91, 0.84)
const EMBER := Color(1.0, 0.82, 0.5)
const MUTED := Color(0.7, 0.65, 0.56, 0.88)
const HAIR := Color(0.85, 0.79, 0.67, 0.26)
const SHADE := Color(0.004, 0.006, 0.012)


static func label(text: String, size: int, color: Color, font: Font, font_bold: Font, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.04, 0.9))
	var outline := 2
	if size >= 24:
		outline = 5
	elif size >= 16:
		outline = 3
	l.add_theme_constant_override("outline_size", outline)
	if bold:
		l.add_theme_font_override("font", font_bold)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel_style(bg: Color, border: Color = HAIR, width: int = 1, radius: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	return sb


static func glow_panel(bg: Color, border: Color = HAIR, radius: int = 2) -> StyleBoxFlat:
	var sb := panel_style(bg, border, 1, radius)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = 18
	sb.shadow_offset = Vector2(0, 10)
	return sb


static func rule(w: float, h: float, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(w, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func hspacer(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A full-rect gradient rectangle used to darken one edge of the screen.
## side: 0 = left, 1 = right, 2 = top, 3 = bottom.
static func fade_rect(horizontal: bool, side: int, alpha: float) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([
		Color(SHADE.r, SHADE.g, SHADE.b, alpha),
		Color(SHADE.r, SHADE.g, SHADE.b, 0.0),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 8
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(1.0, 0.0) if horizontal else Vector2(0.0, 1.0)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if side == 1:
		tr.flip_h = true
	elif side == 3:
		tr.flip_v = true
	return tr


## Cinematic top and bottom bars. Returns [top, bottom] so callers can animate.
static func letterbox(root: Control, thickness: float, color: Color) -> Array[ColorRect]:
	var top := ColorRect.new()
	top.color = color
	top.anchor_right = 1.0
	top.offset_bottom = thickness
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)

	var bottom := ColorRect.new()
	bottom.color = color
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.anchor_right = 1.0
	bottom.offset_top = -thickness
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bottom)
	return [top, bottom] as Array[ColorRect]


## Hairline under / over a letterbox bar.
static func bar_edge(root: Control, y: float, color: Color) -> ColorRect:
	var hair := ColorRect.new()
	hair.color = color
	hair.anchor_right = 1.0
	if y >= 0.0:
		hair.offset_top = y
		hair.offset_bottom = y + 1.0
	else:
		hair.anchor_top = 1.0
		hair.anchor_bottom = 1.0
		hair.offset_top = y - 1.0
		hair.offset_bottom = y
	hair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hair)
	return hair
