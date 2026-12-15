extends RefCounted

# 60 Hz capture, 81.00–81.80. A crossing step, pass, open step, pass.
# The two contacts last 16 samples each, the passes last eight.
const CONTACTS := [3,3,0,4,4,0]

static func pose(travel: float, attacking: bool) -> int:
	if travel <= 0:
		return 0
	if attacking:
		return [1,0,2,0][int(travel/11.0)%4]
	return CONTACTS[int(travel*CONTACTS.size()/44.0)%CONTACTS.size()]

# The torso rises only on the passing frame between planted steps.
static func torso_lift(travel: float, attacking: bool) -> int:
	return 1 if travel > 0 and not attacking and pose(travel,false) == 0 else 0

# Register each painted layer by its centre and sandal line, in a 48px cel.
static func layer(dst: Image, src: Image, top: int, bottom: int, shift: Vector2i, left := -24, right := 24) -> void:
	var centre := src.get_width()/2
	var start := maxi(-centre,left)
	var end := mini(src.get_width()-centre,right)
	var region := Rect2i(centre+start,top,end-start,bottom-top)
	dst.blend_rect(src,region,Vector2i(24+start,top)+shift)

# The reference spans roughly 14px between heels in the open pose at
# our resolution. On the reverse step the near knee hides the other shoe.
static func contacts(idle: Image, reach: Image, step: Image, rear: bool, hero_open: Image = null) -> Array[Texture2D]:
	var hero := hero_open != null
	var result: Array[Texture2D] = []
	for crossing in [true,false]:
		var cel := Image.create(48,48,false,Image.FORMAT_RGBA8)
		if crossing:
			# Keep the trailing thigh visible above the lifted foot.
			layer(cel,idle,29,40,Vector2i(0,-3))
			layer(cel,step,26,37,Vector2i.ZERO)
			if rear:
				layer(cel,step,30,46,Vector2i(3,-2),-24,0)
			else:
				layer(cel,step,30,40,Vector2i(-4,0),0,24)
				layer(cel,step,40,45,Vector2i(-4,0),2,24)
		else:
			var legs := hero_open if hero else reach
			var inset := 0 if hero else 5
			layer(cel,legs,29,46,Vector2i(inset,-2),-24,0)
			layer(cel,legs,29,46,Vector2i(-inset,-2),0,24)
			layer(cel,step,25,34,Vector2i.ZERO)
		# The near arm trails the near knee. Lock the face to the same
		# horizontal pixel in all poses, with a two-pixel dip on contact.
		var arms := reach if crossing != rear else step
		if hero:
			arms = reach if crossing else hero_open
		layer(cel,arms,16,31,Vector2i(0,1))
		layer(cel,idle,0,18,Vector2i(0,2))
		result.append(ImageTexture.create_from_image(cel))
	return result
