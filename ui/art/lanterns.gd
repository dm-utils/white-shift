class_name ArtLanterns
extends Control
## Light string as swipe counter (kit design 16.15 B): one lantern per swipe of par, lit while swiping, unlit up to par.
## Past par the extra lanterns glow in the alarm colour and hang lower. The labels stay in the screen and show with
## the numbers option, or when the lanterns get too close together.

const MAX_SPACING := 30.0 ## base units between lanterns
const MIN_SPACING := 10.0 ## below this the labels are shown as well
const DROP := 6.0 ## extra hang of lanterns past par
const BODY_H := 26.0
const CORD_Y := 5.0

var swipes := 0
var par := 0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, CORD_Y + BODY_H + DROP + 6.0)
	resized.connect(queue_redraw)


## {count, lit, unlit, over}: lit and unlit lanterns up to par, over = lanterns past par.
static func layout(swipe_count: int, par_count: int) -> Dictionary:
	var s := maxi(swipe_count, 0)
	var p := maxi(par_count, 0)
	return {"count": maxi(s, p), "lit": mini(s, p), "unlit": maxi(p - s, 0), "over": maxi(s - p, 0)}


static func spacing(width: float, count: int) -> float:
	return minf(MAX_SPACING, width / float(maxi(count, 1)))


static func too_dense(width: float, count: int) -> bool:
	return count > 0 and spacing(width, count) < MIN_SPACING


func set_counts(swipe_count: int, par_count: int) -> void:
	swipes = swipe_count
	par = par_count
	queue_redraw()


func is_dense() -> bool:
	return too_dense(size.x, int(layout(swipes, par).count))


func _draw() -> void:
	var l := layout(swipes, par)
	var n: int = l.count
	if n == 0 or size.x <= 0.0:
		return
	var sp := spacing(size.x, n)
	var w := minf(18.0, sp * 0.62)
	var x0 := 2.0 + w / 2.0
	var cord := Art.color("frame_edge")
	var end := x0 + sp * (n - 1)
	draw_line(Vector2(x0 - 2.0, CORD_Y), Vector2(end + 2.0, CORD_Y), cord, 1.5)
	for i in n:
		var over: bool = i >= int(l.lit) + int(l.unlit)
		var lit: bool = i < int(l.lit) or over
		var cx := x0 + sp * i
		var top := CORD_Y + 1.0 + (DROP if over else 0.0)
		draw_line(Vector2(cx, CORD_Y), Vector2(cx, top + 2.0), cord, 1.2)
		var body := Rect2(cx - w / 2.0, top + 2.0, w, BODY_H - 2.0)
		var box := StyleBoxFlat.new()
		box.set_corner_radius_all(int(w * 0.35))
		box.anti_aliasing = true
		if lit:
			box.bg_color = Art.color("alarm") if over else Art.color("lantern")
		else:
			box.bg_color = Art.color("lantern_off")
			box.set_border_width_all(2)
			box.border_color = Art.color("dim")
		draw_style_box(box, body)
