extends RefCounted

# Use the facing, not the texture flip. Front and back walking frames
# sometimes mirror the texture for one stride without changing direction.
const SIZE := 0.88
const HIP_X := [-1,8,6,5,-1,-8,-6,-5]
const HAND = preload("res://art/battle/gear/grip.png")
const ANGLE := -0.26
const GOLD := Color("f4c069")
const INK := Color("1a1120")
const Art = preload("res://weapon_art.gd")

static func carries(job: String) -> bool:
	return job in preload("res://character.gd").SWORD_JOBS

# Share animation timing without changing the job used to choose artwork.
static func profile(job: String) -> String:
	match job:
		"Scout": return "Ashigaru"
		"Shinobi": return "Samurai"
		"Spymaster": return "Kensei"
	return job

# The three recon sheets supply their own belts.
static func painted_belt(job: String) -> bool:
	return job in ["Scout","Shinobi","Spymaster"]

class Outfit:
	var sleeve: Color
	var glove := Color.WHITE
	var band := Color.TRANSPARENT

	func _init(job: String, enemy: bool) -> void:
		sleeve = Color("ff7461") if enemy else Color.WHITE
		if job in ["Shinobi","Spymaster"]:
			sleeve = Color("a07c50")
			band = Color("b54839") if enemy else Color("4861ab")
		if job == "Spymaster":
			glove = Color("504e53")

static func behind(facing: int) -> bool:
	# Eastward headings put the anatomical left hip on the far side.
	# Straight north also hides it. Screen X alone only sets the anchor.
	return facing in [7,0,1,6]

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

static func scabbard(w: Node2D, mount_at: Transform2D, art: Art) -> void:
	w.draw_set_transform_matrix(mount_at.scaled_local(Vector2.ONE*art.carry_scale))
	w.draw_texture(art.sheath,-art.sheath_origin)
	w.draw_set_transform(Vector2.ZERO)

static func draw(w: Node2D, mount_at: Transform2D, art: Art, drawn := false, facing := -1) -> void:
	scabbard(w,mount_at,art)
	# Away-right, the handle points into depth behind the torso. A full
	# side projection leaks past the moving sleeve on the opposite side.
	if not drawn and facing != 7:
		w.draw_set_transform_matrix(mount_at.scaled_local(Vector2.ONE*art.carry_scale)*Transform2D(PI,art.collar))
		var hilt := Rect2(0,0,art.collar.x+1,art.sprite.get_height())
		w.draw_texture_rect_region(art.sprite,hilt,hilt)
	w.draw_set_transform(Vector2.ZERO)

# The right sleeve and fist are part of the source frame. Clip the band
# at their inner edge, in local coordinates measured toward the left hip.
# Action poses and paired weapons draw their own arms separately.
static func sash_start(facing: int, pose: int, job: String) -> int:
	if pose < 0:
		return -7
	match facing:
		1:
			# Ren swings farther across his chest than the class sheets.
			if job != "Hero":
				return -3
			if pose == 3:
				return -4
			return 1 if pose == 4 else -2
		2,6: return -3
		3,5: return -4
		7: return -2
		_: return -5

static func sash(w: Node2D, feet: Vector2, facing: int, job := "", pose := -1) -> void:
	# The recon sheets already include a utility belt, colored sash or black wrap.
	if painted_belt(job):
		return
	var side := -1 if HIP_X[facing] < 0 else 1
	# In direct profile the near sleeve covers the painted waist.
	if pose >= 0 and facing == 0:
		return
	var half := 5 if facing in [0,4,7] else 7
	var start := maxi(-half,sash_start(facing,pose,job))
	if facing == 7:
		start = maxi(start,-4)
	w.draw_set_transform(feet.round()+Vector2(0,-16),0,Vector2(side,1))
	w.draw_rect(Rect2(start,-2,half-start,4),INK)
	w.draw_rect(Rect2(start,-1,half-start,2),Color("873e28"))
	w.draw_rect(Rect2(start+1,-1,half-start-2,1),Color("e6ac58"))
	for x in range(2-half,half-4,3):
		if x < start:
			continue
		w.draw_rect(Rect2(x,-1,1,1),Color("975337"))
		w.draw_rect(Rect2(x+1,0,1,1),Color("c1864d"))
	if facing == 7:
		w.draw_set_transform(Vector2.ZERO)
		return
	# Knot and two short, uneven cord ends.
	w.draw_rect(Rect2(half-4,-2,4,5),INK)
	w.draw_rect(Rect2(half-3,-1,2,3),GOLD)
	w.draw_rect(Rect2(half-4,2,1,4),Color("bb6930"))
	w.draw_rect(Rect2(half-5,4,1,2),Color("f2c06f"))
	w.draw_rect(Rect2(half-2,2,1,3),GOLD)
	w.draw_set_transform(Vector2.ZERO)

static func hand_center(mount_at: Transform2D) -> Vector2:
	return (mount_at*Vector2(-3.5*SIZE,0)).round()

# Remove the painted swinging arm on the anatomical left. Work in the
# unflipped texture's coordinates, including mirrored north/south steps.
static func arm_side(facing: int, flipped: bool) -> int:
	var side := -1 if facing >= 4 else 1
	return -side if flipped else side

# Both arms are supplied by Dual.rest. Keep the head and stride, with
# a narrow torso and a continuation of the fabric below the original fists.
const BOTH_ARMS := -2

static func body_frame(w: Node2D, frame: Texture2D, origin: Vector2, tint: Color, facing: int, flipped: bool, waist_y: float, hero_pass := false) -> void:
	if facing == BOTH_ARMS:
		var mid := roundi(-origin.x)
		var waist := roundi(waist_y-origin.y)
		var hem := waist+(7 if hero_pass else 5)
		var width := frame.get_width()
		for src: Rect2 in [Rect2(0,0,width,waist-8),Rect2(mid-6,waist-8,12,9),Rect2(0,hem,width,frame.get_height()-hem)]:
			w.draw_texture_rect_region(frame,Rect2(origin+src.position,src.size),src,tint)
		w.draw_texture_rect_region(frame,Rect2(origin+Vector2(mid-9,waist+1),Vector2(18,hem-waist-1)),Rect2(mid-9,hem,18,3),tint)
		return
	if facing < 0:
		w.draw_texture(frame,origin,tint)
		return
	var side := arm_side(facing,flipped)
	var width := frame.get_width()
	var top := roundi(waist_y-origin.y)-8
	var mid := roundi(-origin.x)
	var edge := mid+side*6
	var height := 9 if hero_pass else 12
	var middle := Rect2(0,top,edge,height) if side > 0 else Rect2(edge,top,width-edge,height)
	var hem := top+height
	if hero_pass:
		# Ren's fist hangs over the skirt. Preserve the opposite arm and
		# extend the skirt from below the fingers on the pinned side.
		var seam := mid+side*(-4 if facing == 4 else 4)
		var keep := Rect2(0,hem,seam,6) if side > 0 else Rect2(seam,hem,width-seam,6)
		w.draw_texture_rect_region(frame,Rect2(origin+keep.position,keep.size),keep,tint)
		var cloth := Rect2(seam if side > 0 else mid-10,hem+6,14 if facing == 4 else 6,3)
		w.draw_texture_rect_region(frame,Rect2(origin+cloth.position-Vector2(0,6),Vector2(cloth.size.x,6)),cloth,tint)
		hem += 6
	for src: Rect2 in [Rect2(0,0,width,top),middle,Rect2(0,hem,width,frame.get_height()-hem)]:
		w.draw_texture_rect_region(frame,Rect2(origin+src.position,src.size),src,tint)

static func resting_hand(w: Node2D, mount_at: Transform2D, facing: int, enemy := false, hero := false, job := "") -> void:
	var center := hand_center(mount_at)
	var sleeve := Color("443235") if hero else (Color("973c33") if enemy else Color("37365a"))
	var outfit := Outfit.new("" if hero else job,enemy)
	if outfit.band.a > 0:
		sleeve = Color("302c30")
	var side := arm_side(facing,false)
	var shoulder := mount_at.origin+Vector2(6*side-HIP_X[facing],-7)
	var elbow := shoulder+Vector2(3*side,4)
	w.draw_set_transform(Vector2.ZERO)
	for segment in [[shoulder,elbow],[elbow,center]]:
		w.draw_line(segment[0],segment[1],INK,7)
	w.draw_line(shoulder,elbow,sleeve,5)
	w.draw_line(elbow,center,sleeve,5)
	w.draw_rect(Rect2(elbow-Vector2(2,2),Vector2(5,4)),sleeve)
	w.draw_rect(Rect2(elbow-Vector2(2,2),Vector2(4,1)),sleeve.lightened(0.25))
	var trim := outfit.band if outfit.band.a > 0 else GOLD
	w.draw_rect(Rect2(elbow-Vector2(2,0),Vector2(5,1)),trim)
	w.draw_texture(HAND,center-Vector2(3,3),outfit.glove)
	w.draw_set_transform(Vector2.ZERO)
