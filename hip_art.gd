extends RefCounted

# Use the facing, not the texture flip. Front and back walking frames
# sometimes mirror the texture for one stride without changing direction.
const SIZE := 0.88
const HIP_X := [-1,8,6,5,-1,-8,-6,-5]
const HAND = preload("res://art/battle/gear/grip.png")
const ANGLE := -0.26
const GOLD := Color("f4c069")
const INK := Color("1a1120")
const SWORD := preload("res://art/battle/gear/katana.png")

static func carries(job: String) -> bool:
	return job in ["Ashigaru","Samurai","Kensei"]

static func behind(facing: int) -> bool:
	return facing in [0,5,6,7]

# Two vertical beats per stride, shared by the sash and everything attached.
static func waist(feet: Vector2, travel: float) -> Vector2:
	return feet + Vector2.DOWN*roundf(sin(2.0*TAU*travel/44.0))

# Pivot at the sash. The extrema trail the two contact poses slightly.
# Quantize the angle to avoid subpixel shimmer on the pixel-art trim.
static func mount(feet: Vector2, facing: int, travel := 0.0, walking := false) -> Transform2D:
	var swing := 0.0
	if travel > 0:
		var amplitude := 0.045 if walking else 0.0225
		swing = snappedf(sin(TAU*travel/44.0)*amplitude,0.01125)
	var flip := facing in [2,3,4,5]
	var straight := facing in [2,6]
	var x: int = HIP_X[facing]
	var origin := feet.round()+Vector2(x,-16)
	var base := Transform2D(Vector2.LEFT if flip else Vector2.RIGHT,Vector2.DOWN,origin)
	if straight:
		var angled := Transform2D(-0.68+swing,Vector2.ZERO)
		angled.x *= 0.66
		return base*angled
	return base*Transform2D(ANGLE+swing,Vector2.ZERO)

static func scabbard(w: Node2D, mount_at: Transform2D) -> void:
	w.draw_set_transform_matrix(mount_at.scaled_local(Vector2.ONE*SIZE))
	w.draw_rect(Rect2(-28,-2,29,5),INK)
	w.draw_rect(Rect2(-27,-1,26,2),Color("813132"))
	w.draw_rect(Rect2(-25,-1,20,1),Color("c34c36"))
	for x in [-27,-6,-2]:
		w.draw_rect(Rect2(x,-1,1,3),GOLD)

static func draw(w: Node2D, mount_at: Transform2D, drawn := false) -> void:
	scabbard(w,mount_at)
	if not drawn:
		w.draw_set_transform_matrix(mount_at.scaled_local(Vector2.ONE*SIZE)*Transform2D(PI,Vector2(17,7)))
		var hilt := Rect2(0,0,18,12)
		w.draw_texture_rect_region(SWORD,hilt,hilt)
	w.draw_set_transform(Vector2.ZERO)

# Paint the back of the sash after the torso even when the sword is hidden.
static func sash(w: Node2D, feet: Vector2, facing: int) -> void:
	var side := -1 if behind(facing) else 1
	var half := 5 if facing in [0,4] else 7
	w.draw_set_transform(feet.round()+Vector2(0,-16),0,Vector2(side,1))
	w.draw_rect(Rect2(-half,-2,half*2,4),INK)
	w.draw_rect(Rect2(-half,-1,half*2,2),Color("873e28"))
	w.draw_rect(Rect2(1-half,-1,half*2-2,1),Color("e6ac58"))
	for x in range(2-half,half-4,3):
		w.draw_rect(Rect2(x,-1,1,1),Color("975337"))
		w.draw_rect(Rect2(x+1,0,1,1),Color("c1864d"))
	# Knot and two short, uneven cord ends.
	w.draw_rect(Rect2(half-4,-2,4,5),INK)
	w.draw_rect(Rect2(half-3,-1,2,3),GOLD)
	w.draw_rect(Rect2(half-4,2,1,4),Color("bb6930"))
	w.draw_rect(Rect2(half-5,4,1,2),Color("f2c06f"))
	w.draw_rect(Rect2(half-2,2,1,3),GOLD)
	w.draw_set_transform(Vector2.ZERO)

static func hand_center(mount_at: Transform2D) -> Vector2:
	return (mount_at*Vector2(-3.5*SIZE,0)).round()

static func resting_hand(w: Node2D, mount_at: Transform2D, enemy := false) -> void:
	var center := hand_center(mount_at)
	var sleeve := Color("973c33") if enemy else Color("37365a")
	w.draw_set_transform(center)
	w.draw_rect(Rect2(-3,-5,7,5),INK)
	w.draw_rect(Rect2(-2,-6,5,4),sleeve)
	w.draw_rect(Rect2(-1,-6,3,1),sleeve.lightened(0.24))
	w.draw_rect(Rect2(-2,-4,5,1),GOLD)
	w.draw_texture(HAND,Vector2(-3,-3))
	w.draw_set_transform(Vector2.ZERO)
