extends Control
class_name CleanArrow

@export var dash_count: int = 4
@export var thickness: float = 5.0
@export var dash_spacing: float = 7.0
@export var head_size: float = 11.0
@export var direction: Vector2 = Vector2.RIGHT # (1,0)=Right, (-1,0)=Left, (0,1)=Down

var progress: float = 0.0 # From 0.0 to 100.0
var active_color: Color = Color.ORANGE
var background_color: Color = Color.WHITE

func update_arrow(new_progress: float, color: Color) -> void:
	progress = clampf(new_progress, 0.0, 100.0)
	active_color = color
	queue_redraw()

func _draw() -> void:
	var dir := direction.normalized()
	var perp := Vector2(-dir.y, dir.x) # Perpendicular vector for the arrowhead
	
	var start_pos := Vector2.ZERO
	var end_pos := size
	
	# Adjust start and end points based on direction
	if dir.x > 0: # Pointing right
		start_pos = Vector2(0, size.y / 2.0)
		end_pos = Vector2(size.x - thickness, size.y / 2.0)
	elif dir.x < 0: # Pointing left
		start_pos = Vector2(size.x, size.y / 2.0)
		end_pos = Vector2(thickness, size.y / 2.0)
	elif dir.y > 0: # Pointing down
		start_pos = Vector2(size.x / 2.0, 0)
		end_pos = Vector2(size.x / 2.0, size.y - thickness)

	var total_length := start_pos.distance_to(end_pos)
	var dashes_zone_length := total_length - head_size
	var single_dash_length := (dashes_zone_length - (dash_spacing * (dash_count - 1))) / dash_count
	
	var filled_segments := roundi((progress / 100.0) * dash_count)

	# 1. Draw evenly spaced dashes
	for i in range(dash_count):
		var start_dist := i * (single_dash_length + dash_spacing)
		var p1 := start_pos + dir * start_dist
		var p2 := p1 + dir * single_dash_length
		
		var col := active_color if i < filled_segments else background_color
		draw_line(p1, p2, col, thickness, true)
		# Clean rounded caps
		draw_circle(p1, thickness / 2.0, col)
		draw_circle(p2, thickness / 2.0, col)

	# 2. Draw the chevron arrowhead at the tip
	var head_color := active_color if filled_segments >= dash_count else background_color
	var head_base := end_pos - dir * head_size
	var top_wing := head_base + perp * (head_size * 0.75)
	var bottom_wing := head_base - perp * (head_size * 0.75)
	
	draw_line(top_wing, end_pos, head_color, thickness, true)
	draw_line(bottom_wing, end_pos, head_color, thickness, true)
	# Rounded caps on the arrowhead
	draw_circle(end_pos, thickness / 2.0, head_color)
	draw_circle(top_wing, thickness / 2.0, head_color)
	draw_circle(bottom_wing, thickness / 2.0, head_color)
