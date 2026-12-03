extends RefCounted
## Art layer (kit design 16.9): assets, SVG cleaning rules, theme table, settings file, backdrop in the screen.

const FORBIDDEN := ["<filter", "filter=", "<use", "href=", "<text", "<style", "class=", "<image"]
const AppIcons := preload("res://addons/potion/tools/app_icons.gd")
const TEST_PATH := "user://white_shift_test_settings.json"

var _check: Callable


func run(check: Callable, node: Node) -> void:
	_check = check
	_asset_tests()
	_svg_tests()
	_theme_tests()
	_settings_tests()
	_init_tests()
	_extras_tests()
	await _screen_test(node)
	await _options_test(node)


func _asset_tests() -> void:
	for id in Art.ids():
		for name in Art.THEMES[id].assets:
			var path := "res://art/%s/%s.svg" % [id, name]
			if not ResourceLoader.exists(path):
				path = "res://art/shared/%s.svg" % name
			var tex: Variant = load(path) if ResourceLoader.exists(path) else null
			var ok: bool = tex is Texture2D and tex.get_width() > 0 and tex.get_height() > 0 \
				and tex.get_width() <= 2048 and tex.get_height() <= 2048
			_check.call(ok, "art: %s/%s loads as a texture of 1..2048 px" % [id, name])


func _svg_tests() -> void:
	var files: Array[String] = ["res://icon.svg"]
	for dir in DirAccess.get_directories_at("res://art"):
		for f in DirAccess.get_files_at("res://art/" + dir):
			if f.ends_with(".svg"):
				files.append("res://art/%s/%s" % [dir, f])
	_check.call(files.size() > 10, "art: svg files found (%d)" % files.size())
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		var bad: Array[String] = []
		for token in FORBIDDEN:
			if text.contains(token):
				bad.append(token)
		_check.call(bad.is_empty(), "art: %s keeps the cleaning rules %s" % [path, bad])
	var icon := FileAccess.get_file_as_string("res://icon.svg")
	_check.call(icon.contains('viewBox="0 0 128 128"'), "art: icon.svg is 128 by 128")
	_check.call(not FileAccess.file_exists("res://art/harbour/icon_candidate.svg"), "art: no icon candidate left")
	var layers: Dictionary = AppIcons.layers(icon)
	_check.call(icon.count(AppIcons.MARKER) == 1 and not layers.is_empty(), "art: icon.svg has the foreground marker once")
	_check.call(AppIcons.opaque(layers.get("background", ""), 128), "art: icon background layer is opaque at 128")
	var fg := Image.new()
	fg.load_svg_from_string(layers.get("foreground", ""), 1.0)
	fg.convert(Image.FORMAT_RGBA8)
	var data := fg.get_data()
	var clear := false
	for i in range(3, data.size(), 4):
		clear = clear or data[i] == 0
	_check.call(not fg.is_empty() and clear, "art: icon foreground layer renders with transparent pixels")


func _theme_tests() -> void:
	var keys: Array = Art.THEMES[Art.ids()[0]].colors.keys()
	for id in Art.ids():
		var missing := keys.filter(func(k: String) -> bool: return not Art.THEMES[id].colors.has(k))
		_check.call(missing.is_empty(), "art: theme %s has every colour key %s" % [id, missing])
	for k in ["bg_top", "bg_bottom", "board", "frame", "shadow", "side", "gloss", "text", "dim", "accent", "button",
			"button_pressed", "button_text", "badge", "badge_text", "boot"]:
		_check.call(k in keys, "art: default theme has colour %s" % k)
	_check.call(Art.theme_name("harbour") != "" and Art.theme_name("nope") != "", "art: theme names, unknown id falls back")


func _settings_tests() -> void:
	var first := Art.ids()[0]
	var defaults := {"theme": first, "numbers": false, "motion": true}
	var ids := Art.ids()
	for bad in [null, "x", [], {"theme": 3}, {"theme": "nope"}, {"numbers": "yes"}, {"motion": "x"}]:
		_check.call(WhiteSettings.sanitize(bad, ids) == defaults, "settings: %s gives the defaults" % str(bad))
	var kept := WhiteSettings.sanitize({"theme": first, "numbers": true, "k": 1}, ids)
	_check.call(kept.theme == first and kept.numbers == true and kept.k == 1, "settings: theme, numbers and unknown key kept")
	DirAccess.remove_absolute(TEST_PATH)
	_check.call(WhiteSettings.read(ids, TEST_PATH) == defaults, "settings: missing file gives the defaults")
	var f := FileAccess.open(TEST_PATH, FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	_check.call(WhiteSettings.read(ids, TEST_PATH) == defaults, "settings: damaged file gives the defaults")
	DirAccess.remove_absolute(TEST_PATH)
	_check.call(WhiteSettings.write({"theme": first, "numbers": true, "k": 1}, ids, TEST_PATH), "settings: write")
	var back := WhiteSettings.read(ids, TEST_PATH)
	_check.call(back.theme == first and back.numbers == true and back.get("k") == 1, "settings: write and read round-trip")
	DirAccess.remove_absolute(TEST_PATH)


func _init_tests() -> void:
	var had := FileAccess.file_exists(WhiteSettings.PATH)
	var before := FileAccess.get_file_as_string(WhiteSettings.PATH) if had else ""
	Art.init({"theme": "harbour", "shot": "x"})
	_check.call(Art.theme == "harbour" and Art.still, "art: init with --theme under --shot")
	Art.init({"theme": "nope", "shot": "x", "numbers": "1"})
	_check.call(Art.theme == Art.ids()[0] and Art.numbers, "art: unknown theme gives the default, --numbers sets it")
	Art.set_theme("harbour")
	var after := FileAccess.get_file_as_string(WhiteSettings.PATH) if FileAccess.file_exists(WhiteSettings.PATH) else ""
	_check.call(FileAccess.file_exists(WhiteSettings.PATH) == had and after == before, "art: --shot neither reads nor writes the file")
	_check.call(Art.color("nope") == Color.MAGENTA, "art: missing colour is magenta")
	Art.init({"shot": "x"})


func _screen_test(node: Node) -> void:
	var m: Control = load("res://ui/main.tscn").instantiate()
	node.add_child(m)
	await node.get_tree().process_frame
	var backdrop: Node = null
	for c in m.get_children():
		if c is ArtBackdrop:
			backdrop = c
	_check.call(backdrop != null, "art: the screen has a backdrop")
	if backdrop != null:
		var behind: bool = backdrop.get_index() < m.margin.get_index() and m.margin.is_ancestor_of(m.view)
		_check.call(behind and backdrop.mouse_filter == Control.MOUSE_FILTER_IGNORE, "art: backdrop behind the board view, no input")
	_check.call(m.view.texture_filter == CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS, "art: board view filters with mipmaps")
	m.queue_free()
	await node.get_tree().process_frame


func _extras_tests() -> void:
	# light string: counts at 0, par and past par (16.15 B)
	var l0 := ArtLanterns.layout(0, 5)
	_check.call(l0 == {"count": 5, "lit": 0, "unlit": 5, "over": 0}, "lanterns: 0 swipes, par 5")
	var lp := ArtLanterns.layout(5, 5)
	_check.call(lp == {"count": 5, "lit": 5, "unlit": 0, "over": 0}, "lanterns: swipes at par")
	var lo := ArtLanterns.layout(8, 5)
	_check.call(lo == {"count": 8, "lit": 5, "unlit": 0, "over": 3}, "lanterns: swipes past par add alarm lanterns")
	_check.call(ArtLanterns.layout(-2, -1).count == 0, "lanterns: negative counts give no lanterns")
	_check.call(ArtLanterns.spacing(300.0, 5) == ArtLanterns.MAX_SPACING, "lanterns: spacing capped")
	_check.call(not ArtLanterns.too_dense(300.0, 30) and ArtLanterns.too_dense(299.0, 30) and not ArtLanterns.too_dense(300.0, 0),
			"lanterns: labels forced below 10 units spacing")
	# simpler cargo (16.15 C)
	_check.call(ShiftBoardView.simple_cargo(79.9) and not ShiftBoardView.simple_cargo(80.0), "cargo: simple below 80 px per cell")
	# same cell in units, two window scales (stretch-aware)
	_check.call(ShiftBoardView.plain_for(100.0, 0.5) and not ShiftBoardView.plain_for(100.0, 1.625), "cargo: choice follows final transform scale")
	# hulls and raft (16.15 D)
	var water: Color = Art.THEMES.harbour.colors.board
	for name in ["piece_barge_h2", "piece_barge_h3", "piece_barge_v2", "piece_barge_v3", "piece_barge_plain2", "piece_barge_plain3"]:
		var text := FileAccess.get_file_as_string("res://art/harbour/%s.svg" % name)
		_check.call(text.contains("#7192A8") and text.contains("#7FA0B6") and not text.contains("#D08A35"),
				"art: %s has the slate hull" % name)
	var raft := FileAccess.get_file_as_string("res://art/harbour/piece_raft.svg")
	_check.call(WhiteArt.contrast(Color("A28C76"), water) >= 3.0 and raft.contains('fill="#A28C76"'), "art: raft wood reaches 3:1 on the water")
	for key in ["lantern", "alarm"]:
		_check.call(WhiteArt.contrast(Art.THEMES.harbour.colors[key], Art.THEMES.harbour.colors.bg_top) >= 3.0, "art: %s lantern reaches 3:1 on the sky" % key)
	_check.call(WhiteArt.contrast(Art.THEMES.harbour.colors.dim, Art.THEMES.harbour.colors.bg_top) >= 3.0, "art: unlit lantern outline reaches 3:1")
	# rule texts name no piece colours (16.14)
	var words := {"nl": ["blauw", "oranje", "amber", "grijs"], "en": ["blue", "orange", "amber", "grey", "gray"]}
	for lang in words:
		for key in ["hint", "rule_more"]:
			var text: String = Strings.TEXT[lang][key].to_lower()
			var bad: Array = words[lang].filter(func(w: String) -> bool: return text.contains(w))
			_check.call(bad.is_empty(), "texts: %s %s names no colour %s" % [lang, key, bad])
	_check.call(Strings.TEXT.nl.hint.contains("zeilboot") and Strings.TEXT.en.hint.contains("sailboat"), "texts: hint names the sailboat")


func _options_test(node: Node) -> void:
	Art.init({"shot": "x"})
	var m: Control = load("res://ui/main.tscn").instantiate()
	node.add_child(m)
	await node.get_tree().process_frame
	Art.still = true # no settings file in the tests
	Art.numbers = false
	m.restyle()
	_check.call(not m.counter.visible and not m.par_label.visible, "screen: swipe and par labels hidden without the numbers option")
	_check.call(m.tabs.all(func(b: Button) -> bool: return b.icon != null), "screen: level tabs have pennants")
	m.options_btn.pressed.emit()
	var panel: WhiteOptionsPanel = null
	for c in m.get_children():
		if c is WhiteOptionsPanel:
			panel = c
	_check.call(panel != null and panel.numbers_btn.visible and not panel.theme_btn.visible and not panel.motion_btn.visible,
			"screen: options panel with the numbers row only")
	if panel != null:
		panel.numbers_btn.pressed.emit()
		_check.call(Art.numbers and m.counter.visible and m.par_label.visible, "screen: numbers option shows the labels")
		panel.close()
	Art.numbers = false
	m.queue_free()
	await node.get_tree().process_frame
