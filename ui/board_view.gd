class_name ShiftBoardView
extends Control
## Draws the board as a harbour basin seen from above (art layer, kit design 16): water, stone quay with the opening
## between two lights, barges that only sail along their length, rafts, mooring posts and the white boat.
## Turns swipes (touch or mouse drag) into a signal. Pieces glide to their new cells all at the same speed.

signal swiped(dir: int)

const FIT_X := 0.8 ## board margin in cells, horizontal: the quay
const FIT_Y := 1.1 ## vertical: quay above, quay and its front face below
const QUAY := 0.333 ## quay width in cells
const FACE := 0.333 ## height of the quay's front face in cells
const DEPTH := 0.06 ## side face of a piece in cells (16.4)
const SPEED := 16.0 ## cells per second
const SWIPE_MIN := 24.0 ## px of drag before it counts as a swipe
const SIMPLE_BELOW := 80.0 ## cell size in screen px under which barges lose their deck cargo (16.15 C)

var board: ShiftBoard
var state: PackedInt32Array
var _shown: Array[Vector2] = [] ## where each piece is drawn now, in cells
var _white_alpha := 1.0
var _drag_from := Vector2.ZERO
var _dragging := false


func _init() -> void:
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func show_board(b: ShiftBoard, s: PackedInt32Array) -> void:
	board = b
	state = s
	_shown.clear()
	for i in b.count():
		_shown.append(_target(i))
	_white_alpha = 0.0 if b.is_won(s) else 1.0
	queue_redraw()


## Moves to a new state with animation.
func set_state(s: PackedInt32Array, animate: bool = true) -> void:
	state = s
	if not animate:
		show_board(board, s)
	queue_redraw()


func busy() -> bool:
	if board == null:
		return false
	for i in board.count():
		if _shown[i] != _target(i):
			return true
	return false


## Barges without containers and ropes when a cell is small on screen; hull, bow and stern stay.
static func simple_cargo(cell_px: float) -> bool:
	return cell_px < SIMPLE_BELOW


## Cargo choice for a cell of `cell` units; `scale` = viewport final transform (stretch + window) scale.
static func plain_for(cell: float, scale: float) -> bool:
	return simple_cargo(cell * scale)


func _target(i: int) -> Vector2:
	var p := Vector2(state[i * 2], state[i * 2 + 1])
	if i == 0 and board.is_won(state):
		p += Vector2(ShiftBoard.STEP[board.exit_side]) * 1.6
	return p


func _process(delta: float) -> void:
	if board == null:
		return
	var moving := false
	for i in board.count():
		var t := _target(i)
		if _shown[i] != t:
			_shown[i] = _shown[i].move_toward(t, SPEED * delta)
			moving = true
	if board.is_won(state) and not moving and _white_alpha > 0.0:
		_white_alpha = maxf(0.0, _white_alpha - delta * 3.0)
		moving = true
	if moving:
		queue_redraw()


## Cell size and board origin. The margin holds the quay around the basin and its front face below it.
func _layout() -> Dictionary:
	var n := maxi(board.w, board.h)
	var cell := floorf(minf(size.x / (n + FIT_X), size.y / (n + FIT_Y)))
	var origin := (size - Vector2(board.w, board.h) * cell) / 2.0 - Vector2(0, cell * 0.15)
	return {"cell": cell, "origin": origin}


func _draw() -> void:
	if board == null:
		return
	var l := _layout()
	var cell: float = l.cell
	var o: Vector2 = l.origin
	var basin := Rect2(o, Vector2(board.w, board.h) * cell)
	var q := cell * QUAY
	var outer := basin.grow(q)
	var gap := _exit_gap(o, cell, q)
	_draw_quay_face(outer, gap, cell)
	_draw_water(basin, cell)
	_draw_beam(basin, cell)
	draw_rect(Rect2(basin.position, Vector2(basin.size.x, cell * 0.19)), Art.color("wall_top"))
	draw_rect(Rect2(basin.position, Vector2(cell * 0.15, basin.size.y)), Art.color("wall_left"))
	var pin := Art.tex("piece_mooring")
	for p in board.pins:
		_draw_tex_depth(pin, o + Vector2(p) * cell, Vector2.ONE * cell, false, cell, 1.0)
	for i in board.count():
		if i == 0:
			continue
		_draw_piece(i, o, cell, 1.0)
	_draw_quay(basin, outer, gap, cell)
	_draw_piece(0, o, cell, _white_alpha)


## The opening in the quay in front of the exit cell.
func _exit_gap(o: Vector2, cell: float, q: float) -> Rect2:
	var e := board.exit_cell()
	match board.exit_side:
		ShiftBoard.Dir.RIGHT:
			return Rect2(o + Vector2(board.w * cell, e.y * cell), Vector2(q, cell))
		ShiftBoard.Dir.LEFT:
			return Rect2(o + Vector2(-q, e.y * cell), Vector2(q, cell))
		ShiftBoard.Dir.DOWN:
			return Rect2(o + Vector2(e.x * cell, board.h * cell), Vector2(cell, q))
	return Rect2(o + Vector2(e.x * cell, -q), Vector2(cell, q))


## Cast shadow and front face of the stone block the basin sits in.
func _draw_quay_face(outer: Rect2, gap: Rect2, cell: float) -> void:
	var face := Rect2(outer.position.x, outer.end.y, outer.size.x, cell * FACE)
	var sh := Art.color("shadow")
	for k in 3:
		var grow := cell * 0.06 * k
		draw_rect(Rect2(face.position + Vector2(cell * 0.12, cell * 0.12), face.size).grow(grow), Color(sh, sh.a / (k + 1.5)))
	var top := Art.color("frame_face_top")
	var bottom := Art.color("frame_face_bottom")
	var parts: Array[Rect2] = [face]
	if board.exit_side == ShiftBoard.Dir.DOWN:
		parts = [Rect2(face.position, Vector2(gap.position.x - face.position.x, face.size.y)),
			Rect2(Vector2(gap.end.x, face.position.y), Vector2(face.end.x - gap.end.x, face.size.y))]
	for r in parts:
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([top, top, bottom, bottom]))
		var x := r.position.x + cell * 0.83
		while x < r.end.x - 2.0:
			draw_line(Vector2(x, r.position.y + 2), Vector2(x, r.end.y - 2), Color("0F151C"), 1.0)
			x += cell * 1.25


## Water with a diagonal gradient and faint wave marks.
func _draw_water(basin: Rect2, cell: float) -> void:
	var a := Art.color("board")
	var b := Art.color("board_deep")
	var mid := a.lerp(b, 0.5)
	draw_polygon(PackedVector2Array([basin.position, Vector2(basin.end.x, basin.position.y), basin.end,
		Vector2(basin.position.x, basin.end.y)]), PackedColorArray([a, mid, b, mid]))
	var wave := Art.color("wave")
	var wgt := maxf(1.0, cell * 0.025)
	var y := basin.position.y
	var row := 0
	while y < basin.end.y - cell * 0.1:
		var x := basin.position.x + (cell * 0.04 if row % 2 == 0 else cell * 0.54)
		var yy := y + (cell * 0.17 if row % 2 == 0 else cell * 0.42)
		while x + cell * 0.42 < basin.end.x and yy < basin.end.y:
			_wave(Vector2(x, yy), cell * 0.42, cell * 0.05, wave, wgt)
			x += cell
		y += cell * 0.5
		row += 1


func _wave(at: Vector2, width: float, amp: float, col: Color, wgt: float) -> void:
	var pts := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		pts.append(at + Vector2(t * width, -absf(sin(t * TAU)) * amp))
	draw_polyline(pts, col, wgt, true)


## Path of light on the water from the opening inwards.
func _draw_beam(basin: Rect2, cell: float) -> void:
	var e := Vector2(board.exit_cell())
	var step := Vector2(ShiftBoard.STEP[board.exit_side])
	var reach := minf(3.0, float(board.w if step.x != 0.0 else board.h))
	var near := basin.position + (e + Vector2(0.5, 0.5) + step * 0.5) * cell
	var far := near - step * reach * cell
	var across := Vector2(-step.y, step.x) * cell * 0.46
	var c0 := Color(Art.color("light"), 0.0)
	var c1 := Color(Art.color("light"), 0.34)
	draw_polygon(PackedVector2Array([far - across, near - across, near + across, far + across]),
		PackedColorArray([c0, c1, c1, c0]))


## Stone quay around the basin with the opening, lamps on both sides of the opening, bollards.
func _draw_quay(basin: Rect2, outer: Rect2, gap: Rect2, cell: float) -> void:
	var stone := Art.color("frame")
	var strips: Array[Rect2] = [
		Rect2(outer.position, Vector2(outer.size.x, basin.position.y - outer.position.y)),
		Rect2(Vector2(outer.position.x, basin.end.y), Vector2(outer.size.x, outer.end.y - basin.end.y)),
		Rect2(Vector2(outer.position.x, basin.position.y), Vector2(basin.position.x - outer.position.x, basin.size.y)),
		Rect2(Vector2(basin.end.x, basin.position.y), Vector2(outer.end.x - basin.end.x, basin.size.y)),
	]
	for s in strips:
		for part in _cut(s, gap):
			draw_rect(part, stone)
			_bricks(part, cell)
	# channel through the quay, lit by the harbour lights
	draw_rect(gap, Color("123448"))
	draw_rect(gap, Color(Art.color("light"), 0.22))
	var edge := Art.color("frame_edge")
	for part in _cut(Rect2(outer.position, Vector2(outer.size.x, 2.0)), gap):
		draw_rect(part, edge)
	var lamp := Art.tex("frame_lamp")
	if lamp:
		var along := Vector2(0, 1) if gap.size.y > gap.size.x else Vector2(1, 0)
		var lsz := Vector2.ONE * cell * 0.62
		for end in [gap.get_center() - along * cell * 0.5, gap.get_center() + along * cell * 0.5]:
			draw_texture_rect(lamp, Rect2(end - lsz / 2.0, lsz), false)
	var br := cell * 0.09
	for c in [outer.position + Vector2(cell * 0.17, cell * 0.25), Vector2(outer.position.x + cell * 0.17, outer.end.y - cell * 0.1),
			Vector2(outer.get_center().x, outer.end.y - cell * 0.1)]:
		if gap.grow(br * 2).has_point(c):
			continue
		draw_set_transform(c + Vector2(0, br * 0.7), 0.0, Vector2(1, 0.66))
		draw_circle(Vector2.ZERO, br, Color("161D26"))
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(c - Vector2(br * 0.78, br * 1.1), Vector2(br * 1.56, br * 1.8)), Art.color("bollard_side"))
		draw_set_transform(c - Vector2(0, br * 1.1), 0.0, Vector2(1, 0.53))
		draw_circle(Vector2.ZERO, br, Art.color("bollard"))
		draw_set_transform(Vector2.ZERO)


## Parts of r outside the gap (r minus the gap, split along r's long side).
func _cut(r: Rect2, gap: Rect2) -> Array[Rect2]:
	var i := r.intersection(gap)
	if i.size.x <= 0.0 or i.size.y <= 0.0:
		return [r]
	if r.size.x >= r.size.y:
		return [Rect2(r.position, Vector2(i.position.x - r.position.x, r.size.y)),
			Rect2(Vector2(i.end.x, r.position.y), Vector2(r.end.x - i.end.x, r.size.y))]
	return [Rect2(r.position, Vector2(r.size.x, i.position.y - r.position.y)),
		Rect2(Vector2(r.position.x, i.end.y), Vector2(r.size.x, r.end.y - i.end.y))]


## Running bond of stones (design pattern of 18 by 14 units on a 48 unit cell).
func _bricks(r: Rect2, cell: float) -> void:
	if r.size.x < 1.0 or r.size.y < 1.0:
		return
	var bw := cell * 0.375
	var bh := cell * 0.146
	var line := Art.color("frame_line")
	var light := Art.color("frame_light")
	var y := r.position.y
	var row := 0
	while y < r.end.y:
		var y1 := minf(y + bh, r.end.y)
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), line, 1.0)
		var x := r.position.x + (bw * 0.5 if row % 2 == 0 else 0.0)
		while x < r.end.x:
			draw_line(Vector2(x, y), Vector2(x, y1), line, 1.0)
			var hx := minf(x + bw * 0.4, r.end.x)
			if y + 2.0 < y1 and x + 2.0 < hx:
				draw_line(Vector2(x + 2.0, y + 2.0), Vector2(hx, y + 2.0), light, 1.0)
			x += bw
		y += bh
		row += 1


func _draw_piece(i: int, o: Vector2, cell: float, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var kind := board.kinds[i]
	var length := clampi(board.lens[i], 2, 3)
	var pos := o + _shown[i] * cell
	var plain := plain_for(cell, get_viewport().get_final_transform().get_scale().x)
	match kind:
		ShiftBoard.Kind.HBAR:
			var h := "piece_barge_plain%d" if plain else "piece_barge_h%d"
			_draw_tex_depth(Art.tex(h % length), pos, Vector2(length, 1) * cell, false, cell, alpha)
		ShiftBoard.Kind.VBAR:
			var v := "piece_barge_plain%d" if plain else "piece_barge_v%d"
			_draw_tex_depth(Art.tex(v % length), pos, Vector2(length, 1) * cell, true, cell, alpha)
		ShiftBoard.Kind.BLOCK:
			_draw_tex_depth(Art.tex("piece_raft"), pos, Vector2.ONE * cell, false, cell, alpha)
		_:
			_draw_tex_depth(Art.tex("piece_boat"), pos, Vector2.ONE * cell, false, cell, alpha)


## Cast shadow, side face and top of a piece texture whose outline is the piece (16.4). The texture is laid out
## horizontally in tsize; rotated turns it a quarter clockwise, so it fills a vertical rect at pos.
func _draw_tex_depth(tex: Texture2D, pos: Vector2, tsize: Vector2, rotated: bool, cell: float, alpha: float) -> void:
	if tex == null:
		return
	var sh := Art.color("shadow")
	var layers := [
		[Vector2(0.06, 0.13) * cell, Color(0, 0, 0, sh.a * 0.5 * alpha), 1.03],
		[Vector2(0.04, 0.1) * cell, Color(0, 0, 0, sh.a * alpha), 1.0],
		[Vector2.ZERO, Color(Art.color("side"), alpha), 1.0],
		[Vector2(0, -DEPTH * cell), Color(1, 1, 1, alpha), 1.0],
	]
	for layer in layers:
		var at: Vector2 = pos + layer[0]
		var grow: float = layer[2]
		var local := Rect2(Vector2.ZERO, tsize)
		if rotated:
			local = Rect2(Vector2(0, -tsize.y), tsize)
		var c := local.get_center()
		local = Rect2(c - local.size * grow / 2.0, local.size * grow)
		draw_set_transform(at, PI / 2.0 if rotated else 0.0)
		draw_texture_rect(tex, local, false, layer[1])
	draw_set_transform(Vector2.ZERO)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_from = event.position
			_dragging = true
		elif _dragging:
			_dragging = false
			_finish_drag(event.position)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		# fire as soon as the drag is long enough, so a quick flick feels immediate
		if (event.position - _drag_from).length() >= SWIPE_MIN * 2.0:
			_dragging = false
			_finish_drag(event.position)
		accept_event()


func _finish_drag(to: Vector2) -> void:
	var d := to - _drag_from
	if d.length() < SWIPE_MIN:
		return
	if absf(d.x) > absf(d.y):
		swiped.emit(ShiftBoard.Dir.RIGHT if d.x > 0 else ShiftBoard.Dir.LEFT)
	else:
		swiped.emit(ShiftBoard.Dir.DOWN if d.y > 0 else ShiftBoard.Dir.UP)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
