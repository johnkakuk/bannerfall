extends RefCounted

enum Style { OTHER, SWORD, BOW, UNARMED, SAMURAI, KENSEI, DUAL, REMEDY }
const REMEDY_HIT := 0.80
const RELEASE := 0.60
const SHOT := 0.88
const CUT := 0.57
const SAMURAI_HIT := 0.72
const KENSEI_HIT := 0.50
const Hip = preload("res://hip_art.gd")
const WeaponArt = preload("res://weapon_art.gd")
const ARROW = preload("res://art/battle/gear/arrow.png")
const HAND = preload("res://art/battle/gear/grip.png")
const SLEEVE = preload("res://art/battle/gear/sleeve.png")
const BRACER = preload("res://art/battle/gear/bracer.png")

static func style(job: String, skill: String, paired := false) -> Style:
	if skill in preload("res://accessories.gd").SUPPLIES or skill in ["Poultice","Treatment","Revive","Resuscitate","Mend","Renew"]:
		return Style.REMEDY
	if skill in ["Long shot","Sure shot","Far sight","Pierce"]:
		return Style.BOW
	if skill == "Attack" and job in ["Archer","Sniper"]:
		return Style.BOW
	var profile := Hip.profile(job)
	var basic := skill == "Attack" and Hip.carries(job)
	var technique := skill in ["Heavy blow","Cleave","Twin strike","Moonfall","Sunrise"]
	var resolve := skill == "Resolve" and profile in ["Samurai","Kensei"]
	if Hip.carries(job) and skill in ["Rush","Steal","Ambush","Shadow","Extort"]:
		technique = true
	if paired and (basic or technique or skill in ["Resolve","Shove","Palm strike","Mountain fist"]):
		return Style.DUAL
	if basic or technique or resolve:
		if profile == "Samurai":
			return Style.SAMURAI
		if profile == "Kensei":
			return Style.KENSEI
		return Style.SWORD
	if skill in ["Shove","Palm strike","Mountain fist"] or (skill == "Attack" and job in ["Monk","Warrior Monk"]):
		return Style.UNARMED
	return Style.OTHER

static func contact(kind: Style) -> float:
	match kind:
		Style.REMEDY: return REMEDY_HIT
		Style.DUAL: return 0.38
		Style.BOW: return SHOT
		Style.SWORD: return CUT
		Style.SAMURAI: return SAMURAI_HIT
		Style.KENSEI: return KENSEI_HIT
		_: return 0.4

static func is_sword(kind: Style) -> bool:
	return kind in [Style.SWORD,Style.SAMURAI,Style.KENSEI,Style.DUAL]

static func recovery(kind: Style) -> float:
	match kind:
		Style.REMEDY: return 0.28
		Style.DUAL: return 0.56
		Style.SWORD: return CUT_RECOVERY
		Style.SAMURAI: return 0.65
		Style.KENSEI: return 1.64
		_: return 0.18

static func swing_cue(kind: Style) -> float:
	match kind:
		Style.DUAL: return 0.27
		Style.SAMURAI: return SAMURAI_HIT-0.17
		Style.KENSEI: return KENSEI_HIT-0.11
		_: return WINDUP_END

# Author poses facing right in chest-relative pixels. Mirror the entire rig,
# including the fingers and equipment, in one transform for left-facing units.
static func socket(hand: Vector2, angle: float, art: WeaponArt) -> Transform2D:
	return Transform2D(angle,hand.round()).translated_local(-art.grip)

static func stamp(w: Node2D, base: Transform2D, texture: Texture2D, at: Vector2, angle := 0.0, shade := Color.WHITE) -> void:
	w.draw_set_transform_matrix(base*Transform2D(angle,at.round()))
	w.draw_texture(texture,-Vector2(texture.get_size()/2).floor(),shade)

static func arm(w: Node2D, base: Transform2D, shoulder: Vector2, hand: Vector2, cloth: Hip.Outfit) -> void:
	var axis := shoulder.direction_to(hand)
	var elbow := shoulder.lerp(hand,0.48)+Vector2.DOWN*clampf(4.0-shoulder.distance_to(hand)*0.2,0,3)
	stamp(w,base,SLEEVE,shoulder,0,cloth.sleeve)
	if shoulder.distance_to(elbow) >= 7:
		stamp(w,base,SLEEVE,shoulder.lerp(elbow,0.5),0,cloth.sleeve)
	stamp(w,base,SLEEVE,elbow,0,cloth.sleeve)
	stamp(w,base,BRACER,hand-axis*4,(hand-elbow).angle(),cloth.sleeve)
	if cloth.band.a > 0:
		w.draw_set_transform_matrix(base*Transform2D((elbow-shoulder).angle(),shoulder.lerp(elbow,0.45).round()))
		w.draw_rect(Rect2(-1,-3,2,6),cloth.band)

static func body(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, shift: Vector2, tint: Color, belt_facing := -1, dual := false) -> void:
	# The middle strip excludes the hanging sleeves of the walking sprite.
	# The legs stay planted as the shoulders turn into the strike.
	w.draw_set_transform_matrix(base)
	var width := frame.get_width()
	var mid := floori(width*0.5)
	var top := frame.get_height()-46
	var half := 6 if dual else 7
	if dual:
		# The upper rows of the stance include the original painted fists.
		w.draw_texture_rect_region(stance,Rect2(-9,6,18,6),Rect2(15,33,18,3),tint)
		w.draw_texture_rect_region(stance,Rect2(-24,12,48,14),Rect2(0,33,48,14),tint)
	elif stance == frame:
		w.draw_texture_rect_region(frame,Rect2(-mid,7,width,16),Rect2(0,top+30,width,16),tint)
	else:
		w.draw_texture_rect_region(stance,Rect2(-24,6,48,20),Rect2(0,27,48,20),tint)
	var torso := Vector2(half*2,12 if dual else 15)
	w.draw_texture_rect_region(frame,Rect2(Vector2(-half,-6)+shift,torso),Rect2(Vector2(mid-half,top+17),torso),tint)
	w.draw_texture_rect_region(frame,Rect2(-mid+shift.x,-23+shift.y,width,19),Rect2(0,top,width,19),tint)
	if belt_facing >= 0:
		Hip.sash(w,base*Vector2(shift.x*0.5,21+shift.y*0.5),belt_facing)

# Keep the bow upright on steep shots. The same release anchors are used
# before and after the projectile changes from local to battlefield space.
static func bow_hand(aim: Vector2) -> Vector2:
	return Vector2(17,roundf(aim.y*6))

static func arrow_axis(aim: Vector2) -> Vector2:
	return Vector2.from_angle(clampf(aim.angle(),-0.42,0.42))

static func draw_point(aim: Vector2) -> Vector2:
	return (bow_hand(aim)-arrow_axis(aim)*18).round()

static func arrow_start(aim: Vector2) -> Vector2:
	return draw_point(aim)+draw_point(aim).direction_to(bow_hand(aim))*ARROW.get_width()

static func bow(w: Node2D, base: Transform2D, frame: Texture2D, aim: Vector2, time: float, cloth: Hip.Outfit, tint: Color, rear: bool, art: WeaponArt) -> void:
	var raise := smoothstep(0,0.22,time)
	var pull := smoothstep(0.18,0.48,time)
	var snap := smoothstep(RELEASE,RELEASE+0.05,time)
	var lower := smoothstep(SHOT,SHOT+0.18,time)
	var angle := lerpf(0.43,arrow_axis(aim).angle()*0.55,raise-lower)
	var hand := Vector2(12,5).lerp(bow_hand(aim),raise-lower).round()
	var held := socket(hand,angle,art)
	var upper := held*art.string_top
	var bottom := held*art.string_bottom
	var rest := upper.lerp(bottom,0.5)
	var nock := rest.lerp(draw_point(aim),pull*(1-snap)).round()
	var draw_hand := nock.lerp(Vector2(-9,-1),snap).round()
	var lean := Vector2(-roundf(pull*(1-snap)*2),0)
	if not rear:
		arm(w,base,Vector2(4,-2)+lean,hand,cloth)
		body(w,base,frame,frame,lean,tint)
	else:
		w.draw_set_transform_matrix(base)
	w.draw_polyline([upper,nock,bottom],Color("ffeac0"),1)
	w.draw_set_transform_matrix(base*held)
	w.draw_texture(art.sprite,Vector2.ZERO)
	if time < RELEASE:
		w.draw_set_transform_matrix(base*Transform2D((hand-nock).angle(),nock))
		w.draw_texture(ARROW,Vector2(0,-3))
	arm(w,base,Vector2(-5,-1)+lean,draw_hand,cloth)
	stamp(w,base,HAND,draw_hand,0,cloth.glove)
	if rear:
		body(w,base,frame,frame,lean,tint)
		arm(w,base,Vector2(4,-2)+lean,hand,cloth)
	stamp(w,base,HAND,hand,0,cloth.glove)

static func flight_arrow(w: Node2D, base: Transform2D, target: Vector2, time: float) -> void:
	if time < RELEASE or time >= SHOT:
		return
	var flight := (time-RELEASE)/(SHOT-RELEASE)
	var local_target := base.affine_inverse()*target
	var aim := local_target.normalized()
	var start := arrow_start(aim)
	var tip := start.lerp(local_target,flight)
	var initial := (bow_hand(aim)-draw_point(aim)).angle()
	var angle := lerp_angle(initial,(local_target-start).angle(),smoothstep(0,0.25,flight))
	w.draw_set_transform_matrix(base*Transform2D(angle,tip))
	w.draw_texture(ARROW,Vector2(-ARROW.get_width(),-3))
	w.draw_set_transform(Vector2.ZERO)

# The sword and both hands share one transform. The trail samples prior
# poses so its curve follows the moving tip even through the second cut.
const WINDUP_END := 0.39
const CUT_RECOVERY := 0.49
const FOLLOW := CUT+0.115
const ARC_SECONDS := 0.175

static func sword_pose(aim: Vector2, time: float, double: bool, art: WeaponArt) -> Transform2D:
	var ready := Vector2(12,2)
	var high := Vector2(7,-20)
	var contact_hand := Vector2(16,roundf(aim.y*8)-2)
	var finish := Vector2(10,6)
	var high_angle := -2.02
	var strike_angle := clampf(aim.angle()*0.65+0.12,-0.52,0.60)
	var low_angle := clampf(strike_angle+0.72,0.49,0.73)
	var hand := ready
	var angle := -0.42
	if double and time < WINDUP_END:
		var first := smoothstep(0.11,0.26,time)
		var reload := smoothstep(0.26,WINDUP_END,time)
		hand = ready.lerp(Vector2(10,-13),smoothstep(0,0.11,time))
		hand = hand.lerp(Vector2(15,6),first).lerp(high,reload)
		angle = lerpf(lerpf(-0.42,-1.38,smoothstep(0,0.11,time)),low_angle,first)
		angle = lerpf(angle,high_angle,reload)
	elif time < WINDUP_END:
		var raise := ease(clampf(time/0.33,0,1),0.45)
		hand = ready.lerp(high,raise)+Vector2(3,0)*sin(PI*raise)
		angle = lerpf(angle,high_angle,smoothstep(0.055,0.34,time))
	else:
		# One unbroken arc. Align its contact angle with the impact tick
		# at every elevation instead of starting a second tween on hit.
		var fraction := inverse_lerp(high_angle,low_angle,strike_angle)
		var phase := acos(1.0-2.0*fraction)/PI
		var t := clampf(phase+(time-CUT)/ARC_SECONDS,0,1)
		var sweep := 0.5-0.5*cos(PI*t)
		var settle := smoothstep(FOLLOW+0.095,CUT+CUT_RECOVERY,time)
		var extend := smoothstep(WINDUP_END+0.03,CUT,time)
		var turn := smoothstep(CUT-0.02,FOLLOW,time)
		hand = high.lerp(contact_hand,extend)+Vector2(3,0)*sin(PI*extend)
		hand = hand.lerp(finish,turn).lerp(ready,settle)
		angle = lerpf(lerpf(high_angle,low_angle,sweep),angle,settle)
	return socket(hand,angle,art)

static func sword_trail(w: Node2D, base: Transform2D, aim: Vector2, time: float, double: bool, art: WeaponArt) -> void:
	var first := double and time >= 0.17 and time <= 0.29
	if not first and (time < 0.445 or time > FOLLOW):
		return
	w.draw_set_transform_matrix(base)
	var trail := PackedVector2Array()
	for i in 9:
		var sample_time := maxf(0.11 if first else WINDUP_END,time-i*0.007)
		trail.append(sword_pose(aim,sample_time,double,art)*art.tip)
	for i in 8:
		var weight := (1.0-i/8.0)*(1.0-smoothstep(CUT+0.03,FOLLOW,time))
		if weight > 0.01:
			w.draw_line(trail[i],trail[i+1],Color("ffd074",0.48*weight),5*weight)
			w.draw_line(trail[i],trail[i+1],Color("fffcec",weight),1.6)

static func sword(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, aim: Vector2, time: float, cloth: Hip.Outfit, rear: bool, double: bool, art: WeaponArt, belt_facing: int) -> void:
	var held := sword_pose(aim,time,double,art)
	var load := smoothstep(0,0.32,time)
	var turn := smoothstep(WINDUP_END+0.04,CUT+0.035,time)
	var recover := smoothstep(FOLLOW+0.095,CUT+CUT_RECOVERY,time)
	var lean := (Vector2(-3,-1)*load).lerp(Vector2(4,2),turn).lerp(Vector2.ZERO,recover).round()
	sword_trail(w,base,aim,time,double,art)
	two_handed(w,base,frame,stance,lean,held,cloth,rear,art,belt_facing)

# When seen from behind, the back and head occlude both hands and the
# moving sprite for the entire arc. Front poses keep the near sleeve on top.
static func two_handed(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, lean: Vector2, held: Transform2D, cloth: Hip.Outfit, rear: bool, art: WeaponArt, belt_facing: int) -> void:
	var lead := held*art.grip
	var support := held*art.second_grip
	if art.grip.distance_to(art.second_grip) < 6:
		support = lean+Vector2(-6,4)
	arm(w,base,lean+Vector2(5,-2),support if rear else lead,cloth)
	if not rear:
		body(w,base,frame,stance,lean,Color.WHITE,belt_facing)
	arm(w,base,lean+Vector2(-4,-1),lead if rear else support,cloth)
	w.draw_set_transform_matrix(base*held)
	w.draw_texture(art.sprite,Vector2.ZERO)
	stamp(w,base,HAND,support,0,cloth.glove)
	stamp(w,base,HAND,lead,0,cloth.glove)
	if rear:
		body(w,base,frame,stance,lean,Color.WHITE,belt_facing)

static func unarmed(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, aim: Vector2, time: float, cloth: Hip.Outfit, tint: Color, rear: bool, shove: bool) -> void:
	var hit := contact(Style.UNARMED)
	var gather := smoothstep(0,0.21,time)
	var extend := smoothstep(0.25,hit,time)
	var return_to_idle := smoothstep(hit+0.04,hit+0.18,time)
	var lean := Vector2(-2,2).lerp(Vector2(4,1),extend)*gather*(1-return_to_idle)
	var near := Vector2(4,6).lerp(Vector2(-3,2),gather)
	var far := Vector2(10,4).lerp(Vector2(10,-4),gather)
	var end := Vector2(21,clampf(aim.y*20,-10,10))
	near = near.lerp(end,extend).lerp(Vector2(4,6),return_to_idle)
	far = far.lerp(end+Vector2(-2,-6) if shove else Vector2(5,3),extend).lerp(Vector2(10,4),return_to_idle)
	if rear:
		var swap := near
		near = far
		far = swap
	arm(w,base,lean+Vector2(5,-1),far,cloth)
	stamp(w,base,HAND,far,0,cloth.glove)
	body(w,base,frame,stance,lean.round(),tint)
	arm(w,base,lean+Vector2(-4,-1),near,cloth)
	stamp(w,base,HAND,near,0,cloth.glove)
