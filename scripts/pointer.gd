extends Control
## Brian's pointing finger for the walkthrough: a bobbing arrow and a pulsing
## ring around whatever the player should tap next.

var target := Rect2()
var arrow := true
var t := 0.0
# Demo mode: a ghost finger taps these points in turn, over and over, to show
# what to do instead of saying it (David: show me, don't tell me).
var demo: Array = []
var demo_t := 0.0
const DEMO_STEP := 0.7


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(720, 1280)
	visible = false


func show_demo(points: Array) -> void:
	demo = points
	demo_t = 0.0
	target = Rect2()
	visible = not points.is_empty()
	queue_redraw()


func point_at(r: Rect2, with_arrow := true) -> void:
	demo = []
	target = r
	arrow = with_arrow
	visible = r.size != Vector2.ZERO
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		t += delta
		demo_t += delta
		queue_redraw()


func _draw() -> void:
	if not visible:
		return
	if not demo.is_empty():
		_draw_demo()
		return
	var pulse := 0.5 + 0.5 * sin(t * 5.0)
	var c := target.get_center()
	var rx := target.size.x * 0.5 + 8.0 + pulse * 6.0
	var ry := target.size.y * 0.5 + 8.0 + pulse * 6.0
	var pts := PackedVector2Array()
	for i in 49:
		var a := TAU * i / 48.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, Color(1, 0.85, 0.1, 0.55 + 0.4 * pulse), 6.0, true)
	if not arrow:
		return
	# Arrow above the target (below it when the target is near the top).
	var up := target.position.y < 260.0
	var bob := sin(t * 6.0) * 10.0
	var tip_y := (target.end.y + 10.0 + bob) if up else (target.position.y - 10.0 - bob)
	var dir := -1.0 if up else 1.0
	var tip := Vector2(c.x, tip_y)
	var head := PackedVector2Array([tip, tip + Vector2(-26, -34 * dir), tip + Vector2(26, -34 * dir)])
	var shaft := Rect2(tip.x - 10, tip.y - (34 + 44) * dir if not up else tip.y + 34, 20, 44)
	draw_rect(shaft, Color(0.95, 0.35, 0.1))
	draw_colored_polygon(head, Color(0.95, 0.35, 0.1))
	draw_polyline(PackedVector2Array([head[0], head[1], head[2], head[0]]), Color(1, 1, 1), 3.0)


## The ghost finger: glides to each point, presses (a ring pops), moves on,
## then pauses and starts over.
func _draw_demo() -> void:
	var n := demo.size()
	var cycle := DEMO_STEP * (n + 1.5)
	var u := fmod(demo_t, cycle) / DEMO_STEP
	var i := int(u)
	if i >= n:
		return   # a short rest between loops
	var f := u - i
	var to: Vector2 = demo[i]
	var from: Vector2 = demo[i - 1] if i > 0 else to + Vector2(60, 90)
	var glide := clampf(f / 0.55, 0.0, 1.0)
	var p := from.lerp(to, glide * glide * (3.0 - 2.0 * glide))
	# Taps already made in this loop stay lit.
	for k in i:
		draw_circle(demo[k], 34, Color(1, 0.75, 0.1, 0.4))
	if f > 0.55:
		var press := (f - 0.55) / 0.45
		draw_arc(to, 20 + 26 * press, 0, TAU, 40, Color(1, 0.85, 0.1, 1.0 - press), 5.0)
		draw_circle(to, 34, Color(1, 0.75, 0.1, 0.4))
	# The finger: a round tip with a soft shadow.
	var down := 6.0 if f > 0.55 and f < 0.8 else 0.0
	# A fingertip: drawn as a rounded finger coming up from below.
	var tipc := p + Vector2(0, -down * 0.3)
	draw_circle(tipc + Vector2(10, 16), 26, Color(0, 0, 0, 0.22))
	draw_rect(Rect2(tipc + Vector2(-22, 0), Vector2(44, 70)), Color(0.98, 0.84, 0.7))
	draw_circle(tipc, 22, Color(0.98, 0.84, 0.7))
	draw_arc(tipc, 22, PI, TAU, 24, Color(0.45, 0.25, 0.12), 4.0)
	draw_line(tipc + Vector2(-22, 0), tipc + Vector2(-22, 70), Color(0.45, 0.25, 0.12), 4.0)
	draw_line(tipc + Vector2(22, 0), tipc + Vector2(22, 70), Color(0.45, 0.25, 0.12), 4.0)
	# Fingernail.
	draw_circle(tipc + Vector2(0, -6), 9, Color(1, 0.93, 0.88))
