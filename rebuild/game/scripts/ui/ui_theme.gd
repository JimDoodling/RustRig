class_name UiTheme
## The look every screen shares: worn oiled steel panels, plated buttons, a ochre accent, and two free fonts
## (Barlow for words, Barlow Condensed for headings and big numbers). Made once and set on the game's window,
## so every panel, button, slider and list on every screen takes it without asking. The pictures come from
## artmaker/make_ui_kit.py; the margins here must match the ones it draws with.
##
## Type variations a control can take with `theme_type_variation`:
##   "Primary"   the one main action of a panel (rust red plate)
##   "Danger"    a button that throws something away (red words, red plate under the mouse)
##   "Flat"      a quiet button that is only words until the mouse is over it
##   "Tab"       a button in a row of tabs (pressed = the tab that is open)
##   "Heading"   a panel's heading (Label)
##   "Hint"      a line of help (Label)
##   "Paper"     a panel of faded paper, for long words (PanelContainer)
##   "Bar"       a screen's top bar (PanelContainer)

const INK := Color("eadfc8")
const DIM := Color("b5a38c")
const FAINT := Color("7e6e5e")
const OCHRE := Color("e0a040")
const GOOD := Color("8dbf5a")
const WARN := Color("f2c14e")
const DANGER := Color("f07a55")
const PAPER_INK := Color("2a211c")
const BODY := Color("2a211c")

const FONT := preload("res://art/fonts/Barlow-Regular.ttf")
const FONT_MEDIUM := preload("res://art/fonts/Barlow-Medium.ttf")
const FONT_STRONG := preload("res://art/fonts/Barlow-SemiBold.ttf")
const FONT_HEADING := preload("res://art/fonts/BarlowCondensed-SemiBold.ttf")
const FONT_BIG := preload("res://art/fonts/BarlowCondensed-Bold.ttf")
const FONT_LOGO := preload("res://art/fonts/SairaStencilOne-Regular.ttf")

const BODY_SIZE := 16
const UI := "res://art/ui/"

static var _made: Theme


## The theme, made the first time it is asked for.
static func shared() -> Theme:
	if _made == null:
		_made = _make()
	return _made


## Make the kit the game's own look: folded into the engine's default theme, so every control on every
## layer takes it (a theme set on the window stops at a CanvasLayer).
static func use() -> void:
	var base := ThemeDB.get_default_theme()
	if base.has_meta("rustrig"):
		return
	base.merge_with(shared())
	base.default_font = FONT
	base.default_font_size = BODY_SIZE
	base.set_meta("rustrig", true)
	ThemeDB.fallback_font = FONT
	ThemeDB.fallback_font_size = BODY_SIZE


## A nine-patch from the kit: `margin` pixels of each edge are kept as drawn, `pad` is the room inside.
static func patch(name: String, margin: float, pad := Vector4(12, 8, 12, 8)) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load(UI + name + ".png")
	box.texture_margin_left = margin
	box.texture_margin_top = margin
	box.texture_margin_right = margin
	box.texture_margin_bottom = margin
	box.content_margin_left = pad.x
	box.content_margin_top = pad.y
	box.content_margin_right = pad.z
	box.content_margin_bottom = pad.w
	return box


static func flat(colour: Color, radius := 4, pad := Vector4(8, 4, 8, 4)) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad.x
	box.content_margin_top = pad.y
	box.content_margin_right = pad.z
	box.content_margin_bottom = pad.w
	return box


## A panel's body, as every panel on screen has it.
static func panel_box(rivets := true) -> StyleBoxTexture:
	return patch("panel" if rivets else "panel_plain", 16.0, Vector4(18, 14, 18, 14))


static func _make() -> Theme:
	var t := Theme.new()
	t.default_font = FONT
	t.default_font_size = BODY_SIZE

	# Panels
	for type: String in ["Panel", "PanelContainer"]:
		t.set_stylebox("panel", type, panel_box())
	t.set_type_variation("Paper", "PanelContainer")
	t.set_stylebox("panel", "Paper", patch("paper", 6.0, Vector4(12, 10, 12, 10)))
	t.set_type_variation("Bar", "PanelContainer")
	t.set_stylebox("panel", "Bar", patch("title_bar", 6.0, Vector4(10, 4, 10, 6)))

	# Words
	t.set_color("font_color", "Label", INK)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))
	t.set_type_variation("Heading", "Label")
	t.set_font("font", "Heading", FONT_HEADING)
	t.set_font_size("font_size", "Heading", 22)
	t.set_color("font_color", "Heading", INK)
	t.set_type_variation("Hint", "Label")
	t.set_font_size("font_size", "Hint", 14)
	t.set_color("font_color", "Hint", DIM)
	t.set_color("default_color", "RichTextLabel", INK)

	# Buttons
	var plain := { "normal": patch("button", 6.0, Vector4(14, 6, 14, 6)), "hover": patch("button_hover", 6.0, Vector4(14, 6, 14, 6)),
			"pressed": patch("button_pressed", 6.0, Vector4(14, 7, 14, 5)), "disabled": patch("button_disabled", 6.0, Vector4(14, 6, 14, 6)) }
	plain["hover_pressed"] = plain["pressed"]
	for type: String in ["Button", "OptionButton", "MenuButton", "ColorPickerButton"]:
		for state: String in plain:
			t.set_stylebox(state, type, plain[state])
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
		t.set_color("font_color", type, INK)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, OCHRE)
		t.set_color("font_hover_pressed_color", type, OCHRE)
		t.set_color("font_focus_color", type, INK)
		t.set_color("font_disabled_color", type, FAINT)
		t.set_font("font", type, FONT_MEDIUM)
	t.set_icon("arrow", "OptionButton", load(UI + "chevron.png"))
	t.set_constant("arrow_margin", "OptionButton", 8)

	t.set_type_variation("Primary", "Button")
	var primary := { "normal": patch("primary", 6.0, Vector4(18, 8, 18, 8)), "hover": patch("primary_hover", 6.0, Vector4(18, 8, 18, 8)),
			"pressed": patch("primary_pressed", 6.0, Vector4(18, 9, 18, 7)), "disabled": patch("primary_disabled", 6.0, Vector4(18, 8, 18, 8)) }
	primary["hover_pressed"] = primary["pressed"]
	for state: String in primary:
		t.set_stylebox(state, "Primary", primary[state])
	t.set_color("font_color", "Primary", Color("f4ead6"))
	t.set_color("font_hover_color", "Primary", Color.WHITE)
	t.set_color("font_pressed_color", "Primary", Color("f4ead6"))
	t.set_color("font_disabled_color", "Primary", Color("8a7666"))
	t.set_font("font", "Primary", FONT_STRONG)

	t.set_type_variation("Danger", "Button")
	t.set_stylebox("hover", "Danger", patch("danger_hover", 6.0, Vector4(14, 6, 14, 6)))
	t.set_color("font_color", "Danger", DANGER)
	t.set_color("font_hover_color", "Danger", Color.WHITE)

	t.set_type_variation("Flat", "Button")
	var none := StyleBoxEmpty.new()
	none.content_margin_left = 6
	none.content_margin_right = 6
	t.set_stylebox("normal", "Flat", none)
	t.set_stylebox("disabled", "Flat", none)
	t.set_stylebox("hover", "Flat", flat(Color(1, 1, 1, 0.08), 4, Vector4(6, 2, 6, 2)))
	t.set_stylebox("pressed", "Flat", flat(Color(0, 0, 0, 0.25), 4, Vector4(6, 2, 6, 2)))
	t.set_stylebox("hover_pressed", "Flat", flat(Color(0, 0, 0, 0.25), 4, Vector4(6, 2, 6, 2)))
	t.set_color("font_color", "Flat", DIM)

	t.set_type_variation("Tab", "Button")
	var tab := { "normal": patch("tab_off", 6.0, Vector4(14, 8, 14, 6)), "hover": patch("tab_hover", 6.0, Vector4(14, 8, 14, 6)),
			"pressed": patch("tab_on", 6.0, Vector4(14, 8, 14, 6)), "hover_pressed": patch("tab_on", 6.0, Vector4(14, 8, 14, 6)),
			"disabled": patch("tab_off", 6.0, Vector4(14, 8, 14, 6)) }
	for state: String in tab:
		t.set_stylebox(state, "Tab", tab[state])
	t.set_color("font_color", "Tab", Color("a89580"))
	t.set_color("font_pressed_color", "Tab", Color("f4ead6"))
	t.set_color("font_hover_pressed_color", "Tab", Color("f4ead6"))
	t.set_font("font", "Tab", FONT_HEADING)
	t.set_font_size("font_size", "Tab", 18)

	# Tab bars (TabContainer)
	t.set_stylebox("tab_selected", "TabContainer", tab["pressed"])
	t.set_stylebox("tab_unselected", "TabContainer", tab["normal"])
	t.set_stylebox("tab_hovered", "TabContainer", tab["hover"])
	t.set_stylebox("panel", "TabContainer", panel_box(false))
	t.set_color("font_selected_color", "TabContainer", Color("f4ead6"))
	t.set_color("font_unselected_color", "TabContainer", Color("a89580"))
	t.set_color("font_hovered_color", "TabContainer", INK)
	t.set_font("font", "TabContainer", FONT_HEADING)
	t.set_font_size("font_size", "TabContainer", 18)
	for state: String in ["tab_selected", "tab_unselected", "tab_hovered"]:
		t.set_stylebox(state, "TabBar", t.get_stylebox(state, "TabContainer"))

	# Typing
	for type: String in ["LineEdit", "TextEdit", "SpinBox"]:
		t.set_stylebox("normal", type, patch("field", 5.0, Vector4(10, 6, 10, 6)))
		t.set_stylebox("focus", type, patch("field_focus", 5.0, Vector4(10, 6, 10, 6)))
		t.set_stylebox("read_only", type, patch("field", 5.0, Vector4(10, 6, 10, 6)))
		t.set_color("font_color", type, INK)
		t.set_color("font_placeholder_color", type, Color("8a7a6a"))
		t.set_color("caret_color", type, OCHRE)
		t.set_color("selection_color", type, Color(OCHRE, 0.35))

	# Sliders
	var track := patch("slider_track", 3.0, Vector4(0, 3, 0, 3))
	var fill := patch("slider_fill", 3.0, Vector4(0, 3, 0, 3))
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	t.set_icon("grabber", "HSlider", load(UI + "grabber.png"))
	t.set_icon("grabber_highlight", "HSlider", load(UI + "grabber_hover.png"))
	t.set_icon("grabber_disabled", "HSlider", load(UI + "grabber_pressed.png"))
	t.set_constant("center_grabber", "HSlider", 0)

	# Tick boxes
	for type: String in ["CheckBox", "CheckButton"]:
		for state: String in ["normal", "pressed", "hover", "hover_pressed", "disabled", "focus"]:
			t.set_stylebox(state, type, StyleBoxEmpty.new())
		t.set_color("font_color", type, INK)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, INK)
		t.set_color("font_hover_pressed_color", type, Color.WHITE)
		t.set_color("font_disabled_color", type, FAINT)
		t.set_constant("h_separation", type, 8)
	for icon: String in ["unchecked", "unchecked_disabled", "radio_unchecked", "radio_unchecked_disabled"]:
		t.set_icon(icon, "CheckBox", load(UI + "tick_off.png"))
	for icon: String in ["checked", "checked_disabled", "radio_checked", "radio_checked_disabled"]:
		t.set_icon(icon, "CheckBox", load(UI + "tick_on.png"))

	# Lists and pop-ups
	t.set_stylebox("panel", "PopupMenu", panel_box(false))
	t.set_stylebox("hover", "PopupMenu", flat(Color("4a3a30"), 3))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_color("font_disabled_color", "PopupMenu", FAINT)
	t.set_color("font_separator_color", "PopupMenu", DIM)
	t.set_icon("checked", "PopupMenu", load(UI + "tick_on.png"))
	t.set_icon("unchecked", "PopupMenu", load(UI + "tick_off.png"))
	t.set_icon("radio_checked", "PopupMenu", load(UI + "tick_on.png"))
	t.set_icon("radio_unchecked", "PopupMenu", load(UI + "tick_off.png"))
	t.set_constant("v_separation", "PopupMenu", 8)
	t.set_stylebox("panel", "ItemList", patch("field", 5.0, Vector4(6, 6, 6, 6)))
	t.set_stylebox("focus", "ItemList", StyleBoxEmpty.new())
	t.set_stylebox("selected", "ItemList", flat(Color("4a3a30"), 3))
	t.set_stylebox("selected_focus", "ItemList", flat(Color("5a4636"), 3))
	t.set_stylebox("hovered", "ItemList", flat(Color(1, 1, 1, 0.06), 3))
	t.set_color("font_color", "ItemList", INK)
	t.set_color("font_selected_color", "ItemList", Color.WHITE)

	# Scrolling
	for type: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", type, flat(Color("1a1310"), 4, Vector4(4, 4, 4, 4)))
		t.set_stylebox("grabber", type, flat(Color("5a4636"), 4))
		t.set_stylebox("grabber_highlight", type, flat(Color("7a6350"), 4))
		t.set_stylebox("grabber_pressed", type, flat(Color("8a7360"), 4))

	# Tool tips: faded paper, dark words
	t.set_stylebox("panel", "TooltipPanel", patch("paper", 6.0, Vector4(10, 6, 10, 6)))
	t.set_color("font_color", "TooltipLabel", PAPER_INK)
	t.set_font_size("font_size", "TooltipLabel", 15)

	# Seams between groups of rows
	var seam := StyleBoxLine.new()
	seam.color = Color("4a3a2e")
	seam.thickness = 2
	seam.grow_begin = 0
	seam.grow_end = 0
	t.set_stylebox("separator", "HSeparator", seam)
	t.set_constant("separation", "HSeparator", 14)
	var upright := seam.duplicate()
	upright.vertical = true
	t.set_stylebox("separator", "VSeparator", upright)

	# Windows the engine opens (colour picker, file dialogs)
	for type: String in ["Window", "AcceptDialog", "ConfirmationDialog", "PopupPanel"]:
		t.set_stylebox("panel", type, panel_box(false))
		t.set_stylebox("embedded_border", type, panel_box(false))
	t.set_color("title_color", "Window", INK)
	return t
