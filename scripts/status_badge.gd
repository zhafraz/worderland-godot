@tool
extends Node2D

## Draws a crisp yellow star (unsolved) or green checkmark badge (solved) with dark brown outline.

const OUTLINE_COLOR: Color = Color("#5C3D36")
const STAR_FILL_COLOR: Color = Color("#FFE066")
const CHECK_BG_COLOR: Color = Color("#6ED89E")
const CHECK_MARK_COLOR: Color = Color("#FFFFFF")

@export var solved: bool = false:
	set(value):
		if solved != value:
			solved = value
			queue_redraw()

@export var badge_radius: float = 16.0:
	set(value):
		badge_radius = value
		queue_redraw()


func _draw() -> void:
	if solved:
		_draw_checkmark_badge()
	else:
		_draw_star_badge()


func _draw_star_badge() -> void:
	var outer_r: float = badge_radius
	var inner_r: float = badge_radius * 0.48
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(10):
		var angle: float = -PI * 0.5 + float(i) * (PI / 5.0)
		var r: float = outer_r if i % 2 == 0 else inner_r
		points.append(Vector2(cos(angle), sin(angle)) * r)

	# Subtle drop shadow
	var shadow_points: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		shadow_points.append(p + Vector2(0.0, 2.5))
	draw_colored_polygon(shadow_points, Color(0.25, 0.16, 0.14, 0.35))

	draw_colored_polygon(points, STAR_FILL_COLOR)
	var outline: PackedVector2Array = points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, OUTLINE_COLOR, 3.0, true)


func _draw_checkmark_badge() -> void:
	draw_circle(Vector2(0.0, 2.5), badge_radius * 0.9, Color(0.25, 0.16, 0.14, 0.35))
	draw_circle(Vector2.ZERO, badge_radius * 0.9, CHECK_BG_COLOR)
	draw_arc(Vector2.ZERO, badge_radius * 0.9, 0.0, TAU, 24, OUTLINE_COLOR, 3.0, true)

	var r: float = badge_radius * 0.45
	var check_pts: PackedVector2Array = PackedVector2Array([
		Vector2(-r * 0.9, r * 0.05),
		Vector2(-r * 0.2, r * 0.75),
		Vector2(r * 0.95, -r * 0.65),
	])
	draw_polyline(check_pts, OUTLINE_COLOR, 5.5, true)
	draw_polyline(check_pts, CHECK_MARK_COLOR, 3.0, true)
