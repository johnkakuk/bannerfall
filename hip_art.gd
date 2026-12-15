extends RefCounted

# Use the facing, not the texture flip. Front and back walking frames
# sometimes mirror the texture for one stride without changing direction.
const ANGLE := -0.26
const GOLD := Color("f4c069")
const INK := Color("1a1120")
const SWORD := preload("res://art/battle/gear/katana.png")

static func carries(job: String) -> bool:
	return job in ["Ashigaru","Samurai","Kensei"]

static func behind(facing: int) -> bool:
	return facing in [0,5,6,7]

static func mount(feet: Vector2, facing: int) -> Transform2D:
	var flip := facing in [2,3,4,5]
	var far := behind(facing)
	var straight := facing in [2,6]
	var x := -5 if far else 5
	if facing in [0,4]:
		x = 1 if far else -1
	var origin := feet.round()+Vector2(x,-16)
	var base := Transform2D(Vector2.LEFT if flip else Vector2.RIGHT,Vector2.DOWN,origin)
	if straight:
		var angled := Transform2D(-0.68,Vector2.ZERO)
		angled.x *= 0.66
		return base*angled
	return base*Transform2D(ANGLE,Vector2.ZERO)

static func scabbard(w: Node2D, mount_at: Transform2D) -> void:
	w.draw_set_transform_matrix(mount_at)
	w.draw_rect(Rect2(-28,-2,29,5),INK)
	w.draw_rect(Rect2(-27,-1,26,2),Color("813132"))
	w.draw_rect(Rect2(-25,-1,20,1),Color("c34c36"))
	for x in [-27,-6,-2]:
		w.draw_rect(Rect2(x,-1,1,3),GOLD)

static func draw(w: Node2D, mount_at: Transform2D, drawn := false) -> void:
	scabbard(w,mount_at)
	if not drawn:
		w.draw_set_transform_matrix(mount_at*Transform2D(PI,Vector2(17,7)))
		var hilt := Rect2(0,0,18,12)
		w.draw_texture_rect_region(SWORD,hilt,hilt)
	w.draw_set_transform(Vector2.ZERO)
