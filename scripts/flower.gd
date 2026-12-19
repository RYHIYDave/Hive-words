class_name Flower
extends Node2D
## A wildflower that workers forage. Nectar refills slowly during waves.

const MAX_NECTAR := 3.0
const REGEN := 0.22

var nectar := MAX_NECTAR
var petal_color := Color(0.95, 0.5, 0.7)
var sway := 0.0


func take() -> float:
	var t := minf(1.0, nectar)
	nectar -= t
	return t


func regrow(delta: float) -> void:
	nectar = minf(nectar + REGEN * delta, MAX_NECTAR)


func _process(delta: float) -> void:
	sway += delta
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(3, 19), 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.16))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_line(Vector2(0, 0), Vector2(0, 18), Color(0.25, 0.55, 0.2), 3)
	var full := nectar / MAX_NECTAR
	var c := petal_color.lerp(Color(0.6, 0.6, 0.55), 0.6 * (1.0 - full))
	var r := 7.0
	for i in 6:
		var a := TAU * i / 6.0 + sin(sway) * 0.1
		draw_circle(Vector2(cos(a), sin(a)) * r, 6.0, c)
	draw_circle(Vector2.ZERO, 5.0, Color(1, 0.85, 0.2))
