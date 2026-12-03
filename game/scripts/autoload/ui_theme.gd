extends Node
## Visual theme shared by every screen, plus small factories for common widgets.
## Colors follow docs/arte.md: cyan = true knowledge, magenta = corruption.

const CYAN := Color("3ff0e0")
const CYAN_DIM := Color("1f7f78")
const MAGENTA := Color("ff3d8b")
const INK := Color("e9eef2")
const MUTED := Color("a7b5c2")
const PANEL_BG := Color(0.035, 0.06, 0.085, 0.9)
const PANEL_EDGE := Color("2b4152")
const BUTTON_BG := Color("101a24")
const BUTTON_HOVER := Color("16283a")

var title_font: Font
var body_font: Font
var body_bold: Font
var theme: Theme


func _ready() -> void:
	title_font = _weighted(load("res://assets/fonts/Cinzel.ttf"), 700)
	body_font = load("res://assets/fonts/AtkinsonHyperlegible-Regular.ttf")
	body_bold = load("res://assets/fonts/AtkinsonHyperlegible-Bold.ttf")
	theme = _build_theme()
	get_tree().root.theme = theme


func _weighted(base: Font, weight: int) -> Font:
	var font := FontVariation.new()
	font.base_font = base
	var wght := TextServerManager.get_primary_interface().name_to_tag("wght")
	font.variation_opentype = {wght: weight}
	return font


func _box(bg: Color, border: Color, border_width := 1, radius := 4, margin := 12.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin * 0.6
	sb.content_margin_bottom = margin * 0.6
	return sb


func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font
	t.default_font_size = 20

	t.set_color("font_color", "Label", INK)

	# Buttons: dark metal with a cyan edge on hover/focus.
	t.set_font("font", "Button", title_font)
	t.set_font_size("font_size", "Button", 22)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", CYAN)
	t.set_color("font_focus_color", "Button", CYAN)
	t.set_color("font_pressed_color", "Button", CYAN)
	t.set_color("font_disabled_color", "Button", Color(MUTED, 0.5))
	t.set_stylebox("normal", "Button", _box(BUTTON_BG, PANEL_EDGE, 1, 4, 18))
	t.set_stylebox("hover", "Button", _box(BUTTON_HOVER, CYAN, 1, 4, 18))
	t.set_stylebox("pressed", "Button", _box(BUTTON_HOVER, CYAN, 2, 4, 18))
	t.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), CYAN, 2, 4, 18))
	t.set_stylebox("disabled", "Button", _box(Color(BUTTON_BG, 0.6), Color(PANEL_EDGE, 0.5), 1, 4, 18))

	# Primary action (cyan fill) and dangerous action (magenta edge).
	t.set_type_variation("PrimaryButton", "Button")
	t.set_color("font_color", "PrimaryButton", Color("061114"))
	t.set_color("font_hover_color", "PrimaryButton", Color("061114"))
	t.set_color("font_focus_color", "PrimaryButton", Color("061114"))
	t.set_color("font_pressed_color", "PrimaryButton", Color("061114"))
	t.set_stylebox("normal", "PrimaryButton", _box(CYAN_DIM.lerp(CYAN, 0.75), CYAN, 1, 4, 18))
	t.set_stylebox("hover", "PrimaryButton", _box(CYAN, Color.WHITE, 1, 4, 18))
	t.set_stylebox("pressed", "PrimaryButton", _box(CYAN_DIM.lerp(CYAN, 0.5), Color.WHITE, 2, 4, 18))

	t.set_type_variation("DangerButton", "Button")
	t.set_color("font_hover_color", "DangerButton", MAGENTA)
	t.set_color("font_focus_color", "DangerButton", MAGENTA)
	t.set_color("font_pressed_color", "DangerButton", MAGENTA)
	t.set_stylebox("hover", "DangerButton", _box(BUTTON_HOVER, MAGENTA, 1, 4, 18))
	t.set_stylebox("pressed", "DangerButton", _box(BUTTON_HOVER, MAGENTA, 2, 4, 18))
	t.set_stylebox("focus", "DangerButton", _box(Color(0, 0, 0, 0), MAGENTA, 2, 4, 18))

	# Small square buttons (attribute +/-).
	t.set_type_variation("SmallButton", "Button")
	t.set_font("font", "SmallButton", body_bold)
	t.set_font_size("font_size", "SmallButton", 22)
	t.set_stylebox("normal", "SmallButton", _box(BUTTON_BG, PANEL_EDGE, 1, 4, 10))
	t.set_stylebox("hover", "SmallButton", _box(BUTTON_HOVER, CYAN, 1, 4, 10))
	t.set_stylebox("pressed", "SmallButton", _box(BUTTON_HOVER, CYAN, 2, 4, 10))
	t.set_stylebox("disabled", "SmallButton", _box(Color(BUTTON_BG, 0.5), Color(PANEL_EDGE, 0.4), 1, 4, 10))

	# Choice chips (appearance options): highlighted while selected.
	t.set_type_variation("ChipButton", "Button")
	t.set_font("font", "ChipButton", body_font)
	t.set_font_size("font_size", "ChipButton", 17)
	t.set_stylebox("normal", "ChipButton", _box(BUTTON_BG, PANEL_EDGE, 1, 14, 12))
	t.set_stylebox("hover", "ChipButton", _box(BUTTON_HOVER, CYAN, 1, 14, 12))
	t.set_stylebox("pressed", "ChipButton", _box(Color("12343a"), CYAN, 2, 14, 12))

	# Panels.
	t.set_stylebox("panel", "PanelContainer", _box(PANEL_BG, PANEL_EDGE, 1, 6, 22))
	t.set_type_variation("GlowPanel", "PanelContainer")
	var glow := _box(PANEL_BG, CYAN, 1, 6, 22)
	glow.shadow_color = Color(CYAN, 0.18)
	glow.shadow_size = 14
	t.set_stylebox("panel", "GlowPanel", glow)

	# Text input.
	t.set_stylebox("normal", "LineEdit", _box(Color("0a131b"), PANEL_EDGE, 1, 4, 12))
	t.set_stylebox("focus", "LineEdit", _box(Color(0, 0, 0, 0), CYAN, 2, 4, 12))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", CYAN)
	t.set_font_size("font_size", "LineEdit", 22)

	# Label variations.
	t.set_type_variation("TitleLabel", "Label")
	t.set_font("font", "TitleLabel", title_font)
	t.set_font_size("font_size", "TitleLabel", 40)
	t.set_type_variation("HeadingLabel", "Label")
	t.set_font("font", "HeadingLabel", title_font)
	t.set_font_size("font_size", "HeadingLabel", 24)
	t.set_type_variation("MutedLabel", "Label")
	t.set_color("font_color", "MutedLabel", MUTED)
	t.set_font_size("font_size", "MutedLabel", 17)
	t.set_type_variation("AccentLabel", "Label")
	t.set_font("font", "AccentLabel", body_bold)
	t.set_color("font_color", "AccentLabel", CYAN)
	return t


# ---------- Factories ----------

## Fills `parent` with a painting (cropped to cover) and a dark overlay on top.
func add_background(parent: Control, texture_path: String, dim := 0.0) -> void:
	var tex := TextureRect.new()
	tex.texture = load(texture_path)
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(tex)
	if dim > 0.0:
		var shade := ColorRect.new()
		shade.color = Color(0.02, 0.04, 0.06, dim)
		shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		parent.add_child(shade)


func label(text: String, variation := "", font_size := 0) -> Label:
	var l := Label.new()
	l.text = text
	if variation != "":
		l.theme_type_variation = variation
	if font_size > 0:
		l.add_theme_font_size_override("font_size", font_size)
	return l


func wrapped_label(text: String, variation := "", font_size := 0) -> Label:
	var l := label(text, variation, font_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func button(text: String, variation := "", min_width := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	if variation != "":
		b.theme_type_variation = variation
	b.custom_minimum_size = Vector2(min_width, 52)
	return b


## Full-screen dimmed layer with a centered panel, used for dialogs (options, confirm).
func modal(parent: Control) -> Dictionary:
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.set_meta("modal", true)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.theme_type_variation = "GlowPanel"
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	parent.add_child(layer)
	return {"layer": layer, "box": box}
