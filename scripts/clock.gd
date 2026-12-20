extends Control
## A little pocket-watch in the top bar showing the time of day (David's ask).
## `hours` is the time on a 24-hour clock, e.g. 6.5 = half past six.

var hours := 6.0


func set_time(h: float) -> void:
	if absf(h - hours) > 0.01:
		hours = h
		queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) / 2.0 - 2.0
	draw_circle(c + Vector2(0, 2), r, Color(0, 0, 0, 0.35))
	draw_circle(c, r, Color(0.78, 0.55, 0.18))          # brass rim
	draw_circle(c, r - 4.0, Color(1, 0.97, 0.88))       # face
	# Day half of the dial gets a soft sky tint: blue by day, deep blue at night.
	var night := hours < 6.0 or hours >= 20.0
	draw_circle(c, r - 7.0, Color(0.55, 0.75, 1.0, 0.18) if not night else Color(0.1, 0.15, 0.4, 0.35))
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector2(sin(a), -cos(a))
		var l := 5.0 if i % 3 == 0 else 3.0
		draw_line(c + d * (r - 6.0), c + d * (r - 6.0 - l), Color(0.3, 0.2, 0.08), 2.0 if i % 3 == 0 else 1.0)
	var h12 := fmod(hours, 12.0)
	var mins := fmod(hours, 1.0)
	var ha := TAU * h12 / 12.0
	var ma := TAU * mins
	draw_line(c, c + Vector2(sin(ha), -cos(ha)) * (r * 0.5), Color(0.2, 0.12, 0.04), 3.5)
	draw_line(c, c + Vector2(sin(ma), -cos(ma)) * (r * 0.75), Color(0.2, 0.12, 0.04), 2.0)
	draw_circle(c, 3.0, Color(0.78, 0.55, 0.18))
	# A tiny sun or moon so it reads at a glance.
	var badge := c + Vector2(0, r * 0.42)
	if night:
		draw_circle(badge, 4.5, Color(0.95, 0.95, 0.8))
		draw_circle(badge + Vector2(2, -1), 4.0, Color(0.85, 0.85, 0.95))
	else:
		draw_circle(badge, 4.0, Color(1, 0.72, 0.1))
