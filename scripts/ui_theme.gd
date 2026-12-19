class_name UITheme
extends RefCounted
## Единая тема интерфейса: тёмный фон, золотые акценты, шрифты с кириллицей.

const COL_BG := Color(0.043, 0.055, 0.094)
const COL_PANEL := Color(0.071, 0.086, 0.157)
const COL_GOLD := Color(0.886, 0.725, 0.373)
const COL_GOLD_SOFT := Color(0.788, 0.643, 0.361)
const COL_TEXT := Color(0.941, 0.918, 0.851)
const COL_MUTED := Color(0.663, 0.639, 0.58)
const COL_BLUE := Color(0.498, 0.639, 0.878)
const COL_RED := Color(0.851, 0.42, 0.42)
const COL_GREEN := Color(0.498, 0.725, 0.541)
const COL_HP_ALLY := Color(0.373, 0.612, 0.42)
const COL_HP_ENEMY := Color(0.753, 0.322, 0.322)
const COL_SHIELD := Color(0.435, 0.659, 0.863)


static func font_regular() -> Font:
	return load("res://assets/fonts/NotoSans-Regular.ttf") as Font


static func font_bold() -> Font:
	return load("res://assets/fonts/NotoSans-Bold.ttf") as Font


static func font_italic() -> Font:
	return load("res://assets/fonts/NotoSans-Italic.ttf") as Font


static func font_serif() -> Font:
	return load("res://assets/fonts/NotoSerif-Bold.ttf") as Font


static func box(bg: Color, border: Color, border_width: int = 1, radius: int = 8, pad: Vector4 = Vector4(14, 10, 14, 10)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_right = pad.z
	sb.content_margin_bottom = pad.w
	return sb


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = font_regular()
	theme.default_font_size = 20

	theme.set_color("font_color", "Label", COL_TEXT)
	theme.set_font_size("font_size", "Label", 20)

	var btn_pad := Vector4(18, 11, 18, 11)
	theme.set_stylebox("normal", "Button", box(Color(0.10, 0.12, 0.22, 0.92), Color(0.788, 0.643, 0.361, 0.5), 1, 8, btn_pad))
	theme.set_stylebox("hover", "Button", box(Color(0.15, 0.18, 0.31, 0.98), COL_GOLD, 1, 8, btn_pad))
	theme.set_stylebox("pressed", "Button", box(Color(0.25, 0.20, 0.10, 0.98), COL_GOLD, 2, 8, btn_pad))
	theme.set_stylebox("disabled", "Button", box(Color(0.07, 0.08, 0.14, 0.7), Color(0.4, 0.4, 0.47, 0.25), 1, 8, btn_pad))
	theme.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), Color(0.886, 0.725, 0.373, 0.9), 2, 8, btn_pad))
	theme.set_color("font_color", "Button", COL_TEXT)
	theme.set_color("font_hover_color", "Button", Color("fff3d6"))
	theme.set_color("font_pressed_color", "Button", COL_GOLD)
	theme.set_color("font_focus_color", "Button", Color("fff3d6"))
	theme.set_color("font_hover_pressed_color", "Button", COL_GOLD)
	theme.set_color("font_disabled_color", "Button", Color(0.45, 0.45, 0.5))
	theme.set_font("font", "Button", font_bold())
	theme.set_font_size("font_size", "Button", 20)

	var panel_sb := box(Color(0.06, 0.075, 0.14, 0.94), Color(0.788, 0.643, 0.361, 0.45), 1, 14, Vector4(18, 16, 18, 16))
	theme.set_stylebox("panel", "Panel", panel_sb)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)

	theme.set_font("normal_font", "RichTextLabel", font_regular())
	theme.set_font("bold_font", "RichTextLabel", font_bold())
	theme.set_font("italics_font", "RichTextLabel", font_italic())
	theme.set_font_size("normal_font_size", "RichTextLabel", 22)
	theme.set_font_size("bold_font_size", "RichTextLabel", 22)
	theme.set_font_size("italics_font_size", "RichTextLabel", 22)
	theme.set_color("default_color", "RichTextLabel", COL_TEXT)

	theme.set_stylebox("panel", "TooltipPanel", box(Color(0.04, 0.05, 0.1, 0.97), Color(0.788, 0.643, 0.361, 0.6), 1, 6, Vector4(10, 8, 10, 8)))
	theme.set_font("font", "TooltipLabel", font_regular())
	theme.set_font_size("font_size", "TooltipLabel", 15)
	theme.set_color("font_color", "TooltipLabel", COL_TEXT)

	_label_variation(theme, "TitleLabel", font_serif(), 84, COL_GOLD)
	_label_variation(theme, "SubtitleLabel", font_italic(), 22, Color(0.85, 0.83, 0.77))
	_label_variation(theme, "OverlineLabel", font_bold(), 14, COL_GOLD_SOFT)
	_label_variation(theme, "HeadingLabel", font_serif(), 28, COL_GOLD)
	_label_variation(theme, "SubheadingLabel", font_bold(), 20, COL_GOLD)
	_label_variation(theme, "SmallLabel", font_regular(), 15, COL_MUTED)
	_label_variation(theme, "BodyLabel", font_regular(), 19, COL_TEXT)
	_label_variation(theme, "BodyBoldLabel", font_bold(), 19, COL_TEXT)
	_label_variation(theme, "NameLabel", font_bold(), 23, COL_GOLD)
	_label_variation(theme, "PromptLabel", font_serif(), 27, COL_TEXT)
	_label_variation(theme, "EndTitleLabel", font_serif(), 48, COL_GOLD)
	_label_variation(theme, "EndSubtitleLabel", font_italic(), 24, COL_TEXT)
	_label_variation(theme, "CardNameLabel", font_bold(), 18, COL_TEXT)
	_label_variation(theme, "CardMetaLabel", font_regular(), 13, COL_MUTED)
	_label_variation(theme, "HpLabel", font_bold(), 13, COL_TEXT)
	_label_variation(theme, "StatusLabel", font_regular(), 13, COL_SHIELD)

	_menu_button(theme, "MenuBtn", Vector4(26, 13, 26, 13), 22, font_bold())
	_menu_button(theme, "ChoiceButton", Vector4(22, 13, 22, 13), 20, font_regular())
	_menu_button(theme, "SmallButton", Vector4(12, 6, 12, 6), 15, font_regular())
	_menu_button(theme, "IconButton", Vector4(6, 4, 6, 4), 16, font_bold())
	_menu_button(theme, "SlotButton", Vector4(12, 10, 12, 10), 17, font_regular())

	theme.set_stylebox("slider", "HSlider", box(Color(0.07, 0.09, 0.16, 0.95), Color(0.788, 0.643, 0.361, 0.35), 1, 4, Vector4(0, 3, 0, 3)))
	theme.set_stylebox("grabber_area", "HSlider", box(COL_GOLD_SOFT, Color(0, 0, 0, 0), 0, 4, Vector4(0, 3, 0, 3)))
	theme.set_stylebox("grabber_area_highlight", "HSlider", box(COL_GOLD, Color(0, 0, 0, 0), 0, 4, Vector4(0, 3, 0, 3)))
	var grabber := load("res://assets/icons/slider_grabber.svg") as Texture2D
	if grabber != null:
		theme.set_icon("grabber", "HSlider", grabber)
		theme.set_icon("grabber_highlight", "HSlider", grabber)
		theme.set_icon("grabber_disabled", "HSlider", grabber)

	var ab_pad := Vector4(10, 8, 10, 8)
	theme.set_type_variation("AbilityButton", "Button")
	theme.set_stylebox("normal", "AbilityButton", box(Color(0.10, 0.115, 0.21, 0.95), Color(0.788, 0.643, 0.361, 0.35), 1, 8, ab_pad))
	theme.set_stylebox("hover", "AbilityButton", box(Color(0.17, 0.19, 0.32, 1.0), COL_GOLD, 1, 8, ab_pad))
	theme.set_stylebox("pressed", "AbilityButton", box(Color(0.25, 0.20, 0.10, 1.0), COL_GOLD, 2, 8, ab_pad))
	theme.set_stylebox("disabled", "AbilityButton", box(Color(0.06, 0.07, 0.12, 0.75), Color(0.4, 0.4, 0.47, 0.2), 1, 8, ab_pad))
	theme.set_stylebox("focus", "AbilityButton", box(Color(0, 0, 0, 0), COL_GOLD, 2, 8, ab_pad))
	theme.set_font("font", "AbilityButton", font_bold())
	theme.set_font_size("font_size", "AbilityButton", 17)

	theme.set_stylebox("background", "ProgressBar", box(Color(0.03, 0.04, 0.08, 0.9), Color(0.3, 0.3, 0.4, 0.4), 1, 4, Vector4(0, 0, 0, 0)))
	theme.set_stylebox("fill", "ProgressBar", box(COL_GOLD, COL_GOLD, 0, 4, Vector4(0, 0, 0, 0)))

	theme.set_stylebox("scroll", "VScrollBar", box(Color(0.05, 0.06, 0.11, 0.5), Color(0, 0, 0, 0), 0, 4, Vector4(3, 3, 3, 3)))
	theme.set_stylebox("grabber", "VScrollBar", box(Color(0.788, 0.643, 0.361, 0.5), Color(0, 0, 0, 0), 0, 4, Vector4(3, 3, 3, 3)))
	theme.set_stylebox("grabber_highlight", "VScrollBar", box(COL_GOLD, Color(0, 0, 0, 0), 0, 4, Vector4(3, 3, 3, 3)))
	theme.set_stylebox("grabber_pressed", "VScrollBar", box(COL_GOLD, Color(0, 0, 0, 0), 0, 4, Vector4(3, 3, 3, 3)))
	return theme


static func make_icon_button(icon_path: String, button_size: Vector2 = Vector2(34, 32), icon_size: int = 18) -> Button:
	var btn := Button.new()
	btn.theme_type_variation = &"IconButton"
	btn.text = ""
	btn.custom_minimum_size = button_size
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_NONE
	var icon := TextureRect.new()
	icon.texture = load(icon_path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.anchor_left = 0.5
	icon.anchor_right = 0.5
	icon.anchor_top = 0.5
	icon.anchor_bottom = 0.5
	icon.offset_left = -icon_size * 0.5
	icon.offset_right = icon_size * 0.5
	icon.offset_top = -icon_size * 0.5
	icon.offset_bottom = icon_size * 0.5
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon)
	return btn


static func _label_variation(theme: Theme, type_name: String, font: Font, size: int, color: Color) -> void:
	theme.set_type_variation(type_name, "Label")
	theme.set_font("font", type_name, font)
	theme.set_font_size("font_size", type_name, size)
	theme.set_color("font_color", type_name, color)


static func _menu_button(theme: Theme, type_name: String, pad: Vector4, font_size: int, font: Font) -> void:
	theme.set_type_variation(type_name, "Button")
	theme.set_stylebox("normal", type_name, box(Color(0.06, 0.08, 0.15, 0.86), Color(0.788, 0.643, 0.361, 0.4), 1, 8, pad))
	theme.set_stylebox("hover", type_name, box(Color(0.16, 0.17, 0.28, 0.97), COL_GOLD, 1, 8, pad))
	theme.set_stylebox("pressed", type_name, box(Color(0.26, 0.21, 0.11, 0.98), COL_GOLD, 2, 8, pad))
	theme.set_stylebox("disabled", type_name, box(Color(0.06, 0.07, 0.12, 0.65), Color(0.4, 0.4, 0.47, 0.2), 1, 8, pad))
	theme.set_stylebox("focus", type_name, box(Color(0, 0, 0, 0), COL_GOLD, 2, 8, pad))
	theme.set_font("font", type_name, font)
	theme.set_font_size("font_size", type_name, font_size)
