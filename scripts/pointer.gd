extends Control
## Brian's pointing finger for the walkthrough: a bobbing arrow and a pulsing
## ring around whatever the player should tap next.

var target := Rect2()
var arrow := true
var t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2.ZERO
	size = Vector2(720, 1280)
	visible = false


func point_at(r: Rect2, with_arrow := true) -> void:
	target = r
	arrow = with_arrow
	visible = r.size != Vector2.ZERO
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		t += delta
		queue_redraw()


func _draw() -> void:
	if not visible:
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
