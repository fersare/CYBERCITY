extends RefCounted


static func fit_rect(source_size: Vector2, bounds: Rect2) -> Rect2:
	if source_size.x<=0.0 or source_size.y<=0.0:
		return Rect2(bounds.get_center(),Vector2.ZERO)
	var uniform_scale := minf(bounds.size.x/source_size.x,bounds.size.y/source_size.y)
	var fitted_size := source_size*uniform_scale
	return Rect2(bounds.position+(bounds.size-fitted_size)*0.5,fitted_size)


static func project_anchor(anchor: Vector2, fitted_rect: Rect2) -> Vector2:
	return fitted_rect.position+anchor*fitted_rect.size
