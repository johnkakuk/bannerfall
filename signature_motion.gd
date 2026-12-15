extends RefCounted

const Motion = preload("res://attack_motion.gd")
const Art = preload("res://weapon_art.gd")
const Reactions = preload("res://reactions.gd")
const HEAVY := Motion.SAMURAI_HIT
const FLASH := Motion.KENSEI_HIT
const GOLD := Color("ffcb62")
const ICE := Color("9ff5ff")

# These offsets move the drawing only, never the fighter's logical cell.
static func step(kind: Motion.Style, time: float, reach: float) -> float:
	if kind == Motion.Style.KENSEI:
		var burst := smoothstep(FLASH-0.10,FLASH+0.015,time)
		return (-4*smoothstep(0,0.25,time)+(reach+6)*burst)*(1-smoothstep(0.84,1.23,time))
	var plant := smoothstep(HEAVY-0.23,HEAVY,time)
	return (-6*smoothstep(0,0.32,time)+(reach+6)*plant)*(1-smoothstep(1.01,1.32,time))

static func samurai_pose(aim: Vector2, time: float, art: Art) -> Transform2D:
	var lift := smoothstep(0.03,0.41,time)
	var gather := smoothstep(0.22,0.50,time)
	var hand := Vector2(12,3).lerp(Vector2(10,-17),lift).lerp(Vector2(0,-23),gather)
	var angle := lerpf(-0.26,-1.28,lift)
	angle = lerpf(angle,-2.43,gather)
	# The upper body leads the arc. The banner and feet remain planted
	# during the low hold, then the whole silhouette settles back together.
	var drive := smoothstep(0.54,HEAVY+0.04,time)
	var sweep := smoothstep(HEAVY-0.14,HEAVY+0.052,time)
	var low := smoothstep(HEAVY,HEAVY+0.115,time)
	var recover := smoothstep(1.00,1.34,time)
	hand = hand.lerp(Vector2(15,aim.y*6),drive)+Vector2(4,0)*sin(PI*drive)
	hand = hand.lerp(Vector2(9,7),low).lerp(Vector2(12,3),recover)
	angle = lerpf(angle,0.62+aim.y*0.47,sweep)
	angle = lerpf(lerpf(angle,0.52,low),-0.26,recover)
	return Motion.socket(hand,angle,art)

static func samurai(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, aim: Vector2, time: float, cloth: Color, rear: bool, art: Art) -> void:
	var held := samurai_pose(aim,time,art)
	var lead := held*art.grip
	var support := held*art.second_grip
	var lean := Vector2(-3,-1)*smoothstep(0,0.41,time)
	lean = lean.lerp(Vector2(5,4),smoothstep(0.53,0.78,time)).lerp(Vector2.ZERO,smoothstep(0.97,1.29,time)).round()
	if time >= 0.59 and time < 0.86:
		w.draw_set_transform_matrix(base)
		var fade := 1.0-smoothstep(0.74,0.86,time)
		var prev := held*art.tip
		for i in range(1,15):
			var point := samurai_pose(aim,time-i*0.007,art)*art.tip
			var width := (1.0-i/15.0)*fade
			w.draw_line(prev,point,Color(GOLD,width*0.65),maxf(1,width*9))
			w.draw_line(prev,point,Color("fffce1",fade),maxf(1,width*3))
			prev = point
	Motion.arm(w,base,lean+Vector2(5,-2),support if rear else lead,cloth)
	Motion.body(w,base,frame,stance,lean,Color.WHITE)
	Motion.arm(w,base,lean+Vector2(-4,-1),lead if rear else support,cloth)
	w.draw_set_transform_matrix(base*held)
	w.draw_texture(art.sprite,Vector2.ZERO)
	Motion.stamp(w,base,Motion.HAND,support)
	Motion.stamp(w,base,Motion.HAND,lead)
	w.draw_set_transform_matrix(base)
	Reactions.glint(w,held*art.tip,5*sin(PI*clampf((time-0.40)/0.16,0,1)),GOLD)

# A local anchor shared by the scabbard, the supporting hand and the crop
# of the sliding sprite. Move it back during the snap and forward on return.
static func sheath_anchor(time: float) -> Vector2:
	var pull := smoothstep(0.33,0.45,time)-smoothstep(0.85,1.17,time)
	var close := smoothstep(1.28,1.63,time)
	return Vector2(-3-8*pull-5*(smoothstep(1.04,1.27,time)-close),5+2*pull).round()

static func exposure(time: float) -> float:
	return smoothstep(0.33,0.45,time)*(1-smoothstep(1.28,1.63,time))

static func kensei_pose(aim: Vector2, time: float, art: Art) -> Transform2D:
	var axis := Vector2.from_angle(PI-0.26)
	var length := (art.tip-art.grip).length()
	var reach := lerpf(6,length,exposure(time))
	var start := sheath_anchor(time)-axis*reach
	var angle := axis.angle()-(art.tip-art.grip).angle()
	var sweep := smoothstep(0.45,0.535,time)
	var high := Vector2(18,-11+aim.y*4)
	var hand := start.lerp(high,sweep)
	angle = lerpf(angle,-0.88+aim.y*0.35,sweep)
	var lower := smoothstep(0.81,1.07,time)
	hand = hand.lerp(Vector2(16,6),lower)
	angle = lerpf(angle,0.24,lower)
	var align := smoothstep(1.07,1.28,time)
	hand = hand.lerp(start,align)+Vector2(0,-14)*sin(PI*align)
	angle = lerpf(angle,axis.angle()-(art.tip-art.grip).angle(),align)
	# Foreshorten the sprite when it turns across the camera.
	var depth := 1.0-0.73*maxf(sin(PI*sweep),sin(PI*align))
	var held := Motion.socket(hand,angle,art)
	held.x *= depth
	held.origin = hand.round()-held.basis_xform(art.grip)
	return held

static func kensei(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, aim: Vector2, time: float, cloth: Color, art: Art) -> void:
	var held := kensei_pose(aim,time,art)
	var hand := held*art.grip
	var mouth := sheath_anchor(time)
	var lean := Vector2(-2,3)*smoothstep(0,0.26,time)
	lean = lean.lerp(Vector2(4,1),smoothstep(0.39,0.52,time)).lerp(Vector2.ZERO,smoothstep(0.88,1.22,time)).round()
	var sheath := base*Transform2D(-0.26,mouth)
	w.draw_set_transform_matrix(sheath)
	w.draw_rect(Rect2(-32,-3,33,6),Color("160f22"))
	w.draw_rect(Rect2(-30,-2,28,2),Color("813132"))
	for x in [-31,-7,-3]:
		w.draw_rect(Rect2(x,-2,2,4),GOLD)
	Motion.arm(w,base,lean+Vector2(-4,0),mouth,cloth)
	Motion.body(w,base,frame,stance,lean,Color.WHITE)
	Motion.stamp(w,base,Motion.HAND,mouth)
	Motion.arm(w,base,lean+Vector2(4,-2),hand,cloth)
	w.draw_set_transform_matrix(base*held)
	var visible := ceilf(lerpf(art.grip.x+6,art.sprite.get_width(),exposure(time)))
	var crop := Rect2(0,0,visible,art.sprite.get_height())
	w.draw_texture_rect_region(art.sprite,crop,crop)
	Motion.stamp(w,base,Motion.HAND,hand)
	w.draw_set_transform_matrix(base)
	Reactions.glint(w,mouth,5*sin(PI*clampf((time-0.19)/0.17,0,1)),ICE)
	Reactions.glint(w,mouth,4*sin(PI*clampf((time-1.58)/0.16,0,1)),GOLD)
	var age := time-FLASH
	if age >= -0.035 and age < 0.21:
		var center := aim*27
		var line := Vector2(1,-0.54).normalized()
		var t := smoothstep(-0.035,0.06,age)
		var fade := 1.0-smoothstep(0.035,0.21,age)
		if fade < 0.02:
			return
		var tail := center-line*29*fade
		var tip := center+line*42*t
		var side := line.orthogonal()*4*fade
		w.draw_colored_polygon([tail,center+side,tip,center-side],Color(ICE,0.74*fade))
		w.draw_line(tail,tip,Color(Color.WHITE,fade),1.5)
