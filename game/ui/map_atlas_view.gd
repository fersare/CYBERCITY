extends Control

## North-up atlas camera. Runtime controls and routing live outside this layer.
const MapProjection = preload("res://ui/map_projection.gd")
var atlas_texture: Texture2D
var region := Rect2(0,0,1,1)
var texture_region := Rect2(0,0,1,1)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(queue_redraw)


func configure(texture: Texture2D, normalized_region := Rect2(0,0,1,1), asset_region := Rect2(0,0,1,1)) -> bool:
	if normalized_region.size.x<=0 or normalized_region.size.y<=0:
		return false
	if not Rect2(0,0,1,1).encloses(normalized_region):
		return false
	if asset_region.size.x<=0 or asset_region.size.y<=0:
		return false
	if not Rect2(0,0,1,1).encloses(asset_region) or not asset_region.encloses(normalized_region):
		return false
	atlas_texture = texture
	region = normalized_region
	texture_region=asset_region
	queue_redraw()
	return true


func map_rect() -> Rect2:
	if atlas_texture == null or region.size.x<=0 or region.size.y<=0:
		return Rect2(size*0.5,Vector2.ZERO)
	return MapProjection.fit_rect(source_rect().size,Rect2(Vector2.ZERO,size))


func source_rect() -> Rect2:
	if atlas_texture==null: return Rect2()
	return Rect2((region.position-texture_region.position)/texture_region.size*atlas_texture.get_size(),region.size/texture_region.size*atlas_texture.get_size())


func global_to_screen(point: Vector2) -> Vector2:
	var fitted := map_rect()
	if fitted.size.x<=0 or fitted.size.y<=0: return fitted.position
	return fitted.position + ((point-region.position)/region.size)*fitted.size


func screen_to_global(point: Vector2) -> Vector2:
	var fitted := map_rect()
	if fitted.size.x<=0 or fitted.size.y<=0: return region.position
	return region.position + ((point-fitted.position)/fitted.size)*region.size


func contains_screen_point(point: Vector2) -> bool:
	return map_rect().has_point(point)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("03090d"))
	if atlas_texture == null: return
	draw_texture_rect_region(atlas_texture,map_rect(),source_rect())
