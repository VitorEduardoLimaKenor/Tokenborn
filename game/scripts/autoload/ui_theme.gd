extends Node
## Visual theme shared by every screen, plus small factories for common widgets.
## Colors follow docs/arte.md: cyan = true knowledge, magenta = corruption.

const CYAN := Color("3ff0e0")
const CYAN_DIM := Color("1f7f78")
const MAGENTA := Color("ff3d8b")
const INK := Color("e9eef2")
const MUTED := Color("a7b5c2")
const PANEL_EDGE := Color("2b4152")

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


## 9-slice metal frame from assets/ui (see tools/generate_ui_frames.py).
func _frame(file: String, edge: float, pad_x: float, pad_y: float, alpha := 1.0) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/%s.png" % file)
	sb.texture_margin_left = edge
	sb.texture_margin_right = edge
	sb.texture_margin_top = edge
	sb.texture_margin_bottom = edge
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.modulate_color = Color(1, 1, 1, alpha)
	return sb


func _set_button_frames(t: Theme, type: String, normal: String, hover: String, pressed: String,
		edge := 16.0, pad_x := 22.0, pad_y := 8.0) -> void:
	t.set_stylebox("normal", type, _frame(normal, edge, pad_x, pad_y))
	t.set_stylebox("hover", type, _frame(hover, edge, pad_x, pad_y))
	t.set_stylebox("hover_pressed", type, _frame(pressed, edge, pad_x, pad_y))
	t.set_stylebox("pressed", type, _frame(pressed, edge, pad_x, pad_y))
	t.set_stylebox("focus", type, _frame(hover, edge, pad_x, pad_y))
	t.set_stylebox("disabled", type, _frame("button_disabled", edge, pad_x, pad_y, 0.85))


func _build_theme() -> Theme:
	var t := Theme.new()
	t.default_font = body_font
	t.default_font_size = 20

	t.set_color("font_color", "Label", INK)

	# Buttons: dark brushed metal; the engraved line lights up cyan on hover/focus.
	t.set_font("font", "Button", title_font)
	t.set_font_size("font_size", "Button", 22)
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", CYAN)
	t.set_color("font_focus_color", "Button", CYAN)
	t.set_color("font_pressed_color", "Button", CYAN)
	t.set_color("font_hover_pressed_color", "Button", CYAN)
	t.set_color("font_disabled_color", "Button", Color(MUTED, 0.45))
	t.set_color("font_outline_color", "Button", Color(0, 0, 0, 0.6))
	t.set_constant("outline_size", "Button", 4)
	_set_button_frames(t, "Button", "button", "button_hover", "button_pressed")

	# Primary action: teal-tinted metal with a glowing line. Danger: magenta line on hover.
	t.set_type_variation("PrimaryButton", "Button")
	t.set_color("font_color", "PrimaryButton", Color("dffcf8"))
	t.set_color("font_hover_color", "PrimaryButton", Color.WHITE)
	t.set_color("font_focus_color", "PrimaryButton", Color.WHITE)
	_set_button_frames(t, "PrimaryButton", "button_primary", "button_primary_hover", "button_pressed")

	t.set_type_variation("DangerButton", "Button")
	t.set_color("font_hover_color", "DangerButton", MAGENTA)
	t.set_color("font_focus_color", "DangerButton", MAGENTA)
	t.set_color("font_pressed_color", "DangerButton", MAGENTA)
	_set_button_frames(t, "DangerButton", "button", "button_danger_hover", "button_danger_hover")

	# Small square buttons (attribute +/-).
	t.set_type_variation("SmallButton", "Button")
	t.set_font("font", "SmallButton", body_bold)
	t.set_font_size("font_size", "SmallButton", 22)
	_set_button_frames(t, "SmallButton", "chip", "chip_selected", "chip_selected", 10.0, 8.0, 4.0)

	# Choice chips (appearance options): engraved line glows while selected.
	t.set_type_variation("ChipButton", "Button")
	t.set_font("font", "ChipButton", body_font)
	t.set_font_size("font_size", "ChipButton", 17)
	t.set_constant("outline_size", "ChipButton", 0)
	_set_button_frames(t, "ChipButton", "chip", "chip_selected", "chip_selected", 10.0, 14.0, 6.0)
	# Keyboard focus on chips: a thin outline, so it doesn't look like the selected one.
	var chip_focus := StyleBoxFlat.new()
	chip_focus.draw_center = false
	chip_focus.border_color = Color(CYAN, 0.45)
	chip_focus.set_border_width_all(1)
	chip_focus.set_corner_radius_all(4)
	t.set_stylebox("focus", "ChipButton", chip_focus)

	# Panels.
	t.set_stylebox("panel", "PanelContainer", _frame("panel", 30.0, 26.0, 22.0))
	t.set_type_variation("GlowPanel", "PanelContainer")
	t.set_stylebox("panel", "GlowPanel", _frame("panel_glow", 30.0, 26.0, 22.0))

	# Text input: inset plate.
	t.set_stylebox("normal", "LineEdit", _frame("field", 12.0, 16.0, 8.0))
	t.set_stylebox("focus", "LineEdit", _frame("field_focus", 12.0, 16.0, 8.0))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", CYAN)
	t.set_font_size("font_size", "LineEdit", 22)

	# Checkbox / slider accents.
	t.set_color("font_color", "CheckButton", INK)
	t.set_color("font_hover_color", "CheckButton", CYAN)

	# Label variations.
	t.set_type_variation("TitleLabel", "Label")
	t.set_font("font", "TitleLabel", title_font)
	t.set_font_size("font_size", "TitleLabel", 40)
	t.set_color("font_outline_color", "TitleLabel", Color(0, 0, 0, 0.7))
	t.set_constant("outline_size", "TitleLabel", 6)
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
