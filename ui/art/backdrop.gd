class_name ArtBackdrop
extends Control
## Harbour at dusk behind the screen: sky with stars and moon, and at the bottom the town, the lighthouse, the quay
## and the water. Never takes input, never overlaps the board (the screen keeps a strip free below the buttons).

## mock-up units of the design (360 wide); the town strip there runs from y 597 to 720
const STRIP_MOCK := 123.0
# fractions of the screen, kept clear of the left-aligned texts so a star never reads as a dot on a letter
const STARS := [Vector2(0.58, 0.018), Vector2(0.69, 0.097), Vector2(0.42, 0.072), Vector2(0.5, 0.112),
	Vector2(0.36, 0.1), Vector2(0.03, 0.6), Vector2(0.97, 0.45), Vector2(0.1, 0.3), Vector2(0.9, 0.35),
	Vector2(0.96, 0.75)]

var strip := 0.0 ## height of the decor strip at the bottom, px
var content := Rect2() ## content column, local px
var beam := true ## lighthouse beam over the town; off when it would cross the content column
var moon_at := Vector2(-1, -1) ## centre of the moon, local px; negative = no moon
var avoid: Array[Rect2] = [] ## text rects, local px: no star on a letter


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _draw() -> void:
	var w := size.x
	var h := size.y
	_vgradient(Rect2(0, 0, w, h * 0.45), Art.color("bg_top"), Art.color("bg_mid"))
	_vgradient(Rect2(0, h * 0.45, w, h * 0.55), Art.color("bg_mid"), Art.color("bg_bottom"))
	for s in STARS:
		var at := Vector2(s.x * w, s.y * h)
		if not avoid.any(func(r: Rect2) -> bool: return r.grow(10).has_point(at)):
			draw_circle(at, 1.6, Art.color("star"))
	if moon_at.x >= 0.0:
		var glow := Art.color("moon_glow")
		for k in 4:
			draw_circle(moon_at, 68.0 - k * 9.0, Color(glow, glow.a * 0.4))
		draw_circle(moon_at, 30.0, Art.color("moon"))
		draw_circle(moon_at + Vector2(-12, -8), 30.0, Color(Art.color("bg_top"), 0.35))
	if strip > 0.0:
		_draw_harbour(w, h)


## Town, lighthouse, quay and water in the bottom strip, laid out as in the design's mock-up.
func _draw_harbour(w: float, h: float) -> void:
	var u := strip / STRIP_MOCK
	var base := h - (720.0 - 668.0) * u # quay top, where the houses stand
	var left := content.position.x
	var cw := content.size.x
	var town := Art.tex("deco_town")
	var lh := Art.tex("deco_lighthouse")
	var lamp := Vector2(left + cw * 0.81, base - 56.0 * u)
	# beam from the lamp to the left over the roofs
	var beam_end := left + cw * 0.27
	var c0 := Color(Art.color("light"), 0.0)
	var c1 := Color(Art.color("light"), 0.27)
	if beam:
		draw_polygon(PackedVector2Array([Vector2(beam_end, lamp.y - 8 * u), lamp + Vector2(0, -2 * u),
			lamp + Vector2(0, 2 * u), Vector2(beam_end, lamp.y + 16 * u)]), PackedColorArray([c0, c1, c1, c0]))
	if town:
		var tsz := Vector2(212, 71) * u
		draw_texture_rect(town, Rect2(Vector2(left + 4 * u, base - tsz.y), tsz), false)
	if lh:
		var lsz := Vector2(60, 86) * u
		draw_texture_rect(lh, Rect2(Vector2(lamp.x - 30 * u, base - lsz.y), lsz), false)
	draw_rect(Rect2(0, base - 4 * u, w, 6 * u), Art.color("frame"))
	draw_rect(Rect2(0, base + 2 * u, w, 6 * u), Art.color("frame_face_bottom"))
	draw_rect(Rect2(0, base + 8 * u, w, h - base), Art.color("town_water"))
	# window and lighthouse reflections, short warm dashes on the water
	var refl := Color(Art.color("light"), 0.45)
	for k in 9:
		var x := left + 4 * u + (12 + k * 23) * u
		if x > w:
			break
		draw_line(Vector2(x, base + (14 + (k % 3) * 4) * u), Vector2(x + 7 * u, base + (14 + (k % 3) * 4) * u),
			refl, maxf(1.5, 1.6 * u))
	for k in 3:
		var hw := (16 + 8 * (1 - absi(k - 1))) * u * 0.5
		var y := base + (14 + k * 10) * u
		draw_line(Vector2(lamp.x - hw, y), Vector2(lamp.x + hw, y), refl, maxf(1.5, 1.6 * u))


func _vgradient(r: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
		PackedColorArray([top, top, bottom, bottom]))
