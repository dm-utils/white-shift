extends WhiteDayScreen
## The White Shift screen: the shared day screen of White Kit with the swipe board, the best route and the texts.
## Progress of each day is saved as the attempt records (user://progress.json), so a reload continues where you were.
## Debug (screenshots, nothing saved): -- --shot=<png> [--date=YYYY-MM-DD] [--practice] [--level=N] [--keys=DRzr] [--lang=en] [--best]

var best_btn: Button
var options_btn: Button
var lanterns: ArtLanterns


func _game_id() -> String:
	return "white-shift"


func _game_title() -> String:
	return "WHITE SHIFT"


func _first_day() -> String:
	return ShiftDaily.FIRST_DAY


func _texts() -> Dictionary:
	return Strings.TEXT


func _max_content_width() -> int:
	return 720


func _use_safe_area() -> bool:
	return true


func _load_day(d: String) -> Array:
	return ShiftPuzzles.day(d)


func _load_practice(index: int) -> Array:
	var out := []
	for i in 3:
		out.append(ShiftPuzzles.practice(index, i))
	return out


func _practice_count() -> int:
	return ShiftPuzzles.practice_count()


func _new_attempt(puzzle: Dictionary, _count_mode: int) -> WhiteAttempt:
	return ShiftAttempt.new(puzzle.board)


func _make_view() -> Control:
	var v := ShiftBoardView.new()
	v.swiped.connect(_on_swipe)
	return v


func _view_show(a: WhiteAttempt) -> void:
	view.show_board((a as ShiftAttempt).board, a.state)


func _view_clear() -> void:
	view.board = null
	view.queue_redraw()


func _view_update(a: WhiteAttempt) -> void:
	view.set_state(a.state)


func _extra_buttons() -> Array[Button]:
	best_btn = WhiteUi.button("", _show_best)
	refreshed.connect(_on_refreshed)
	_art_setup()
	return [best_btn]


# --- art layer (kit design 16.2): backdrop behind the kit screen, restyled labels and buttons ----------------------

const DECOR_PORTRAIT := 96.0 ## free strip below the buttons for town and lighthouse, base units
const DECOR_LANDSCAPE := 130.0 ## landscape: decor in the side gutters, behind the button row
const PENNANT_WIDTH := 64 ## px of the level pennants on the tabs

var _decor_spacer: Control


## Kit hook: runs right after the background rect, before any label exists.
func _make_backdrop() -> Control:
	Art.init(_debug)
	return ArtBackdrop.new()


## Runs during the kit's build, after every label, the view and the four standard buttons exist.
func _art_setup() -> void:
	options_btn = WhiteUi.button("", _open_options)
	lang_btn.get_parent().add_child(options_btn)
	# light string where the swipe and par labels are; they show with the numbers option
	lanterns = ArtLanterns.new()
	lanterns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lanterns.size_flags_stretch_ratio = 2.0
	counter.get_parent().add_child(lanterns)
	counter.get_parent().move_child(lanterns, 0)
	lanterns.resized.connect(_sync_info)
	# the button row is already in the column; the spacer goes below it
	_decor_spacer = Control.new()
	_decor_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.get_parent().add_child(_decor_spacer)
	get_viewport().size_changed.connect(_art_layout)
	mode_btn.item_rect_changed.connect(_art_layout)
	_art_layout.call_deferred()


## Kit hook: end of the build and after restyle().
func _style_screen() -> void:
	Art.style_label(title, "text")
	for l in [subtitle, par_label, clock_label, message]:
		Art.style_label(l, "dim")
	Art.style_label(counter, "text")
	for b in tabs + [mode_btn, lang_btn, options_btn, undo_btn, restart_btn, share_btn, next_btn, best_btn]:
		Art.style_button(b)
	for i in tabs.size():
		tabs[i].icon = Art.tex("pennants_%d" % (i + 1))
		tabs[i].icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tabs[i].add_theme_constant_override("icon_max_width", PENNANT_WIDTH)
	_sync_info()
	backdrop.queue_redraw()


func _on_refreshed() -> void:
	best_btn.text = Strings.t("show_best")
	options_btn.text = WhiteText.t("options")
	if puzzles.is_empty():
		lanterns.set_counts(0, 0)
	else:
		lanterns.set_counts(attempts[level].count(), int(puzzles[level].par))
	_sync_info()


## Labels are the fallback of the light string: numbers option, or lanterns too close together.
func _sync_info() -> void:
	if lanterns == null:
		return
	var show := Art.numbers or lanterns.is_dense()
	counter.visible = show
	par_label.visible = show


func _open_options() -> void:
	var state := {"themes": Art.ids(), "theme": Art.theme, "numbers": Art.numbers}
	var panel := WhiteOptionsPanel.open(self, state, Art.colors(), Art.theme_name)
	panel.changed.connect(_on_option_changed)


func _on_option_changed(key: String, value: Variant) -> void:
	match key:
		"theme":
			Art.set_theme(str(value))
		"numbers":
			Art.set_numbers(bool(value))
	restyle()


func _art_layout() -> void:
	var bd := backdrop as ArtBackdrop
	var vs := get_viewport_rect().size
	var ins := _insets_for(vs)
	var portrait := vs.y > vs.x * 1.2
	_decor_spacer.custom_minimum_size.y = DECOR_PORTRAIT if portrait else 0.0
	bd.beam = portrait
	if portrait:
		bd.strip = DECOR_PORTRAIT + WhiteTheme.SPACING + ins.bottom
		bd.content = Rect2(ins.left, 0, vs.x - ins.left - ins.right, vs.y)
	else:
		bd.strip = DECOR_LANDSCAPE
		bd.content = Rect2(Vector2.ZERO, vs)
	bd.avoid.clear()
	for l in [title, subtitle, counter, par_label, clock_label, message, lanterns]:
		bd.avoid.append(l.get_global_rect())
	var m := mode_btn.get_global_rect()
	bd.moon_at = Vector2(m.position.x - 76, m.get_center().y + 4) if m.size.x > 0 else Vector2(-1, -1)
	bd.queue_redraw()


func _hint_text() -> String:
	return Strings.t("hint") + "\n" + Strings.t("rule_more")


func _key_move(event: InputEventKey) -> Variant:
	match event.keycode:
		KEY_RIGHT, KEY_D:
			return ShiftBoard.Dir.RIGHT
		KEY_LEFT, KEY_A:
			return ShiftBoard.Dir.LEFT
		KEY_DOWN, KEY_S:
			return ShiftBoard.Dir.DOWN
		KEY_UP, KEY_W:
			return ShiftBoard.Dir.UP
	return null


func _on_debug_extra() -> void:
	if _debug.has("best"):
		_on_swipe_all_best()


func _on_swipe(dir: int) -> void:
	_on_move(dir)


## Debug: solve the current puzzle along its best route.
func _on_swipe_all_best() -> void:
	for dir in puzzles[level].path:
		_on_swipe(dir)


## Plays the shortest solution from the start; the attempt itself is not changed.
func _show_best() -> void:
	if _replaying:
		return
	_replaying = true
	var p: Dictionary = puzzles[level]
	var b: ShiftBoard = p.board
	var s := b.start
	view.show_board(b, s)
	await get_tree().create_timer(0.6).timeout
	for dir in p.path:
		if not _replaying:
			return
		s = b.swipe(s, dir)
		view.set_state(s)
		await get_tree().create_timer(0.55).timeout
	_replaying = false
