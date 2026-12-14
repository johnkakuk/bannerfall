extends RefCounted

# The two contacts each last twice as long as the passing pose.
const CONTACTS := [3,3,0,4,4,0]

static func pose(travel: float, attacking: bool) -> int:
	if travel <= 0:
		return 0
	if attacking:
		# Preserve the long lunges and braced bow pose.
		return [1,0,2,0][int(travel/11.0)%4]
	return CONTACTS[int(travel*CONTACTS.size()/44.0)%CONTACTS.size()]

# The two short-step sheets have different arms but both lift the right
# sandal. On the other contact tuck the far foot behind the advancing hem.
# Draw the painted clothing and footwear at their native pixel scale.
static func compact_step(w: Node2D, frame: Texture2D, origin: Vector2, bottom: int, rear: bool, planted: bool, tint: Color) -> void:
	var width := frame.get_width()
	var split := width/2
	var hem := bottom-7
	var top := Rect2(0,0,width,hem)
	w.draw_texture_rect_region(frame,Rect2(origin,top.size),top,tint)
	for near in [false,true]:
		var left: bool = near != rear
		var region := Rect2(0 if left else split,hem-3,split if left else width-split,10)
		var inset := 2 if planted else 3
		var shift := Vector2(inset if left else -inset,-2 if left else 2)
		w.draw_texture_rect_region(frame,Rect2(origin+region.position+shift,region.size),region,tint)
