extends Control
## The time of day at a glance (David: no clock, just show it): a little
## window of sky where the sun rises on the left, arcs over, and sets on the
## right, while the sky goes from dawn pink to day blue to dusk orange.
## `t` runs 0 (sunrise) to 1 (sunset); above 1 is dusk and night.

var t := 0.0

# Sky colors (top, horizon) through the day.
const SKY := [
	[-0.1, Color(0.35, 0.35, 0.62), Color(0.95, 0.6, 0.6)],  # before sunrise
	[0.0, Color(0.55, 0.55, 0.8), Color(1.0, 0.7, 0.6)],     # dawn
	[0.2, Color(0.45, 0.68, 0.95), Color(0.85, 0.9, 0.95)],  # morning
	[0.8, Color(0.42, 0.65, 0.95), Color(0.9, 0.88, 0.8)],   # afternoon
	[1.0, Color(0.45, 0.4, 0.7), Color(1.0, 0.6, 0.3)],      # sunset
	[1.2, Color(0.08, 0.1, 0.28), Color(0.35, 0.25, 0.45)],  # night
]


func set_t(v: float) -> void:
	if absf(v - t) > 0.002:
		t = v
		queue_redraw()


func _sky(i: int) -> Color:
	if t <= SKY[0][0]:
		return SKY[0][i]
	for k in SKY.size() - 1:
		var a: Array = SKY[k]
		var b: Array = SKY[k + 1]
		if t >= a[0] and t <= b[0]:
			return (a[i] as Color).lerp(b[i], (t - a[0]) / (b[0] - a[0]))
	return SKY[-1][i]


func _draw() -> void:
	var top := _sky(1)
	var low := _sky(2)
	var bands := 12
	for i in bands:
		var y0 := size.y * i / bands
		draw_rect(Rect2(0, y0, size.x, size.y / bands + 1), top.lerp(low, float(i) / (bands - 1)))
	var ground := Color(0.3, 0.45, 0.2).lerp(Color(0.1, 0.14, 0.1), clampf((t - 1.0) * 5.0, 0.0, 1.0))
	var hills := PackedVector2Array([Vector2(0, size.y)])
	for i in 9:
		var x := size.x * i / 8.0
		hills.append(Vector2(x, size.y - 7 - 3 * sin(i * 1.7)))
	hills.append(Vector2(size.x, size.y))
	# The sun's path: rises left, peaks mid-window, sets right.
	var p := clampf(t, 0.0, 1.0)
	if t <= 1.05:
		var sun := Vector2(14 + (size.x - 28) * p, size.y - 6 - (size.y - 18) * sin(PI * p))
		if t < 0.0:
			sun.y = size.y - 4   # just peeking over the hills before sunrise
		draw_circle(sun, 11, Color(1, 0.85, 0.4, 0.35))
		draw_circle(sun, 7, Color(1, 0.86, 0.25) if p > 0.1 and p < 0.9 else Color(1, 0.6, 0.25))
	else:
		var m := Vector2(size.x * 0.2, size.y * 0.4)
		draw_circle(m, 6, Color(0.95, 0.95, 0.85))
		draw_circle(m + Vector2(3, -2), 5, top)
		for s in [Vector2(0.4, 0.3), Vector2(0.6, 0.5), Vector2(0.75, 0.25), Vector2(0.9, 0.45)]:
			draw_circle(Vector2(s.x * size.x, s.y * size.y), 1.2, Color(1, 1, 0.9))
	draw_colored_polygon(hills, ground)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.36, 0.22, 0.1), false, 3.0)
