extends Polygon2D
class_name IslandZone

func contains_world_point(world_point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(to_local(world_point), polygon)


func is_point_inside(world_position: Vector2) -> bool:
	return contains_world_point(world_position)
