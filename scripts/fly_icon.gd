extends Control
## A little picture of what a word made, flying from the word to the hive.

const TEX := {
	"worker": preload("res://art/bees/top_forager.png"),
	"soldier": preload("res://art/bees/top_worker2.png"),
	"young": preload("res://art/bees/top_nurse2.png"),
	"nurse": preload("res://art/bees/top_nurse.png"),
	"queen": preload("res://art/bees/top_queen.png"),
}

var kind := "comb"


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(64, 64)
	pivot_offset = size / 2


func _draw() -> void:
	var c := size / 2
	if TEX.has(kind):
		var t: Texture2D = TEX[kind]
		var s := 58.0 / maxf(t.get_width(), t.get_height())
		var sz := Vector2(t.get_width(), t.get_height()) * s
		draw_texture_rect(t, Rect2(c - sz / 2, sz), false)
		if kind == "soldier":
			draw_arc(c, 30, 0, TAU, 32, Color(1, 0.55, 0.15), 3.0)
		return
	match kind:
		"comb":
			for o in [Vector2(0, 0), Vector2(17, 10), Vector2(-17, 10), Vector2(0, -20), Vector2(17, -10), Vector2(-17, -10), Vector2(0, 20)]:
				_hex(c + o, 11.0, Color(1, 0.78, 0.2), Color(0.75, 0.48, 0.08))
		"flower":
			for i in 6:
				var a := TAU * i / 6.0
				draw_circle(c + Vector2(cos(a), sin(a)) * 14.0, 10.0, Color(1, 0.86, 0.15))
			draw_circle(c, 9.0, Color(0.55, 0.32, 0.08))
		"propolis":
			draw_circle(c, 22.0, Color(0.6, 0.32, 0.1))
			draw_circle(c + Vector2(-6, -6), 8.0, Color(0.85, 0.55, 0.2))
		"alarm":
			for r in [10.0, 18.0, 26.0]:
				draw_arc(c, r, 0, TAU, 28, Color(1, 0.85, 0.2), 3.0)
		"heatball":
			draw_circle(c, 24.0, Color(1, 0.45, 0.1))
			draw_circle(c, 15.0, Color(1, 0.75, 0.2))
			draw_circle(c, 7.0, Color(1, 0.95, 0.6))


func _hex(p: Vector2, r: float, fill: Color, edge: Color) -> void:
	var pts := PackedVector2Array()
	for i in 6:
		var a := deg_to_rad(60 * i + 30)
		pts.append(p + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, edge, 2.0)
