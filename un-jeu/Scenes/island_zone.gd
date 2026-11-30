extends Polygon2D
class_name IslandZone

func contains_world_point(world_point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(
		to_local(world_point),
		polygon
	)


func is_point_inside(world_position: Vector2) -> bool:
	var local_position = to_local(world_position)
	return Geometry2D.is_point_in_polygon(local_position, polygon)


func contains_world_rect(world_rect: Rect2) -> bool:
	var corners = [
		world_rect.position,
		world_rect.position + Vector2(world_rect.size.x, 0),
		world_rect.position + Vector2(0, world_rect.size.y),
		world_rect.position + world_rect.size
	]

	for corner in corners:
		if not contains_world_point(corner):
			return false

	# Vérifie aussi l'intérieur du bâtiment pour éviter
	# qu'un grand bâtiment chevauche le bord de l'île.
	var step := 8.0
	var x := step

	while x < world_rect.size.x:
		var y := step
		while y < world_rect.size.y:
			var point = world_rect.position + Vector2(x, y)
			if not contains_world_point(point):
				return false
			y += step
		x += step

	return true
