class_name Art
extends RefCounted
## Art layer of White Shift (kit design 16.8): theme table, active theme, textures, depth and button styles.
## Static only; settings through WhiteSettings, label and (later) shared drawing through WhiteArt.

const THEMES := { # first key is the default
	"harbour": {"name": {"nl": "Haven", "en": "Harbour"},
		"colors": {"bg_top": Color("24385C"), "boot": Color("24385C"), "bg_mid": Color("14233A"), "bg_bottom": Color("0B1522"),
			"board": Color("16415A"), "board_deep": Color("0C2636"), "frame": Color("4C5868"),
			"frame_line": Color("38424F"), "frame_light": Color("6A7889"), "frame_edge": Color("8795A6"),
			"frame_face_top": Color("2E3844"), "frame_face_bottom": Color("161D26"),
			"wall_top": Color("1E2832"), "wall_left": Color("27323E"), "bollard": Color("5B6878"),
			"bollard_side": Color("2A323D"), "light": Color("FFB84D"), "wave": Color(1, 1, 1, 0.08),
			"wake": Color(1, 1, 1, 0.28), "star": Color(1, 1, 1, 0.7), "moon": Color("FFF3D6"),
			"moon_glow": Color(1, 0.914, 0.722, 0.12), "town_water": Color("0C2636"),
			"shadow": Color(0, 0, 0, 0.4), "side": Color("101E2B"), "gloss": Color(1, 1, 1, 0.6),
			"text": Color("F3F6FA"), "dim": Color("8FA3BA"), "accent": Color("FFB84D"),
			"button": Color("1C2E48"), "button_pressed": Color("263C5C"), "button_text": Color("F3F6FA"),
			"button_border": Color("2D4464"), "button_side": Color("0E1826"),
			"badge": Color("1B2838"), "badge_text": Color("FFFFFF"), "panel": Color("1B2A40"),
			"lantern": Color("FFC867"), "lantern_off": Color("14233A"), "alarm": Color("FF7A59")},
		"assets": ["pennants_1", "pennants_2", "pennants_3", "piece_boat", "piece_barge_h2", "piece_barge_h3", "piece_barge_v2", "piece_barge_v3", "piece_barge_plain2", "piece_barge_plain3",
			"piece_raft", "piece_mooring", "frame_lamp", "deco_town", "deco_lighthouse"]},
}

static var theme := "" ## active theme id; "" until init
static var numbers := false ## numbers option; Shift shows no counts, kept for the shared settings file
static var motion := true ## motion option (16.15); Shift has no ambient animation, kept for the shared settings file
static var still := false ## true under --shot: no ambient animation
static var _cache := {}


## Settings file (unless debug.shot), then --theme, --numbers and --no-motion.
static func init(debug: Dictionary) -> void:
	still = debug.has("shot")
	var s := WhiteSettings.defaults(ids()) if still else WhiteSettings.read(ids())
	theme = s.theme
	numbers = s.numbers
	motion = s.motion and not debug.has("no-motion")
	if debug.has("theme"):
		theme = str(debug.theme) if str(debug.theme) in ids() else ids()[0]
	if debug.has("numbers"):
		numbers = true


static func ids() -> PackedStringArray:
	return PackedStringArray(THEMES.keys())


static func _active() -> Dictionary:
	return THEMES.get(theme, THEMES[ids()[0]])


static func color(key: String) -> Color:
	var c: Dictionary = _active().colors
	if not c.has(key):
		push_error("Art: no colour '%s'" % key)
		return Color.MAGENTA
	return c[key]


## res://art/<theme>/<name>.svg, else art/shared/; cached.
static func tex(name: String) -> Texture2D:
	var id := theme if theme != "" else ids()[0]
	var key := id + "/" + name
	if not _cache.has(key):
		var path := "res://art/%s/%s.svg" % [id, name]
		if not ResourceLoader.exists(path):
			path = "res://art/shared/%s.svg" % name
		_cache[key] = load(path) if ResourceLoader.exists(path) else null
	return _cache[key]


static func theme_name(id: String) -> String:
	var names: Dictionary = THEMES.get(id, THEMES[ids()[0]]).name
	return names.get(WhiteText.lang, names.en)


static func set_theme(id: String) -> void:
	if not id in ids():
		return
	theme = id
	_save()


static func set_numbers(on: bool) -> void:
	numbers = on
	_save()


static func colors() -> Dictionary:
	return _active().colors


static func set_motion(on: bool) -> void:
	motion = on
	_save()


static func _save() -> void:
	if not still:
		WhiteSettings.write({"theme": theme, "numbers": numbers, "motion": motion}, ids())


## Shadow and side face of a rounded piece in rect (16.4); returns the top-face rect to draw on.
static func draw_depth(ci: CanvasItem, rect: Rect2, radius: float, cell: float, lifted: bool) -> Rect2:
	var off := Vector2(0, cell * (0.1 if lifted else 0.05))
	var sh := color("shadow")
	var soft := sh
	soft.a *= 0.5
	_rounded(ci, rect.grow(rect.size.x * 0.015), radius, soft, off)
	_rounded(ci, rect, radius, sh, off)
	_rounded(ci, rect, radius, color("side"), Vector2.ZERO)
	var lift := cell * (0.1 if lifted else 0.06)
	return Rect2(rect.position - Vector2(0, lift), rect.size)


static func _rounded(ci: CanvasItem, rect: Rect2, radius: float, col: Color, off: Vector2) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = col
	box.set_corner_radius_all(int(radius))
	box.anti_aliasing = true
	ci.draw_style_box(box, Rect2(rect.position + off, rect.size))


## Style boxes and font colours from the active theme: a raised button with a darker lower edge.
static func style_button(b: Button) -> void:
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var box := StyleBoxFlat.new()
		var base := color("button_pressed") if state.contains("pressed") else color("button")
		if state == "hover":
			base = base.lightened(0.06)
		if state == "disabled":
			base = base.darkened(0.25)
		box.bg_color = base
		box.set_corner_radius_all(WhiteTheme.BUTTON_RADIUS + 4)
		box.set_border_width_all(2)
		box.border_color = color("accent") if state.contains("pressed") else color("button_border")
		box.shadow_color = color("button_side")
		box.shadow_size = 1
		box.shadow_offset = Vector2(0, 5)
		box.content_margin_left = WhiteTheme.BUTTON_PADDING
		box.content_margin_right = WhiteTheme.BUTTON_PADDING
		box.anti_aliasing = true
		b.add_theme_stylebox_override(state, box)
	b.add_theme_color_override("font_color", color("button_text"))
	b.add_theme_color_override("font_hover_color", color("button_text"))
	b.add_theme_color_override("font_pressed_color", color("accent"))
	b.add_theme_color_override("font_hover_pressed_color", color("accent"))
	b.add_theme_color_override("font_disabled_color", color("dim").darkened(0.35))


static func style_label(l: Label, key: String) -> void:
	WhiteArt.style_label(l, _active().colors, key)
