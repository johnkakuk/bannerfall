extends RefCounted

const Hip = preload("res://hip_art.gd")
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

static func samurai(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, aim: Vector2, time: float, cloth: Hip.Outfit, rear: bool, art: Art, facing: int) -> void:
	var held := samurai_pose(aim,time,art)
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
	Motion.two_handed(w,base,frame,stance,lean,held,cloth,rear,art,facing)
	w.draw_set_transform_matrix(base)
	Reactions.glint(w,held*art.tip,5*sin(PI*clampf((time-0.40)/0.16,0,1)),GOLD)

# Animation beats after the flash. The same cursor along the illustrated
# sprite drives the wrist position and the edge of the visible region.
const GUIDE := 1.16
const DOCK := 1.55
const CLOSED := 1.98
const REST := Vector2(-5,5)

static func sheath_anchor(time: float, rest := REST) -> Vector2:
	var draw_back := smoothstep(0.31,0.45,time)
	var return_in := smoothstep(0.85,GUIDE,time)
	var anchor := rest.lerp(Vector2(-11,7),draw_back).lerp(Vector2(1,3),return_in)
	anchor = anchor.lerp(Vector2(-9,5),smoothstep(GUIDE,DOCK,time))
	return anchor.lerp(rest,smoothstep(DOCK,CLOSED,time)).round()

static func exposure(time: float) -> float:
	return smoothstep(0.33,0.45,time)*(1-smoothstep(DOCK+0.045,CLOSED,time))

static func guide_point(time: float, art: Art) -> Vector2:
	var edge := art.collar+Vector2(3,-1)
	return edge.lerp(art.tip,smoothstep(GUIDE,DOCK,time))

static func kensei_pose(aim: Vector2, time: float, art: Art, rest := REST) -> Transform2D:
	var mouth := sheath_anchor(time,rest)
	var closed := art.collar
	var angle := PI+Hip.ANGLE
	var contact := closed.lerp(art.tip,exposure(time))
	if time >= GUIDE and time < DOCK:
		contact = guide_point(time,art)
	if time <= 0.45 or time >= GUIDE:
		var size := lerpf(art.carry_scale,1.0,exposure(time))
		return Transform2D(angle,mouth).scaled_local(Vector2.ONE*size).translated_local(-contact)
	var start := mouth-(art.tip-art.grip).rotated(angle)
	var sweep := smoothstep(0.45,0.535,time)
	var high := Vector2(18,-11+aim.y*4)
	var hand := start.lerp(high,sweep)
	var rotation := lerpf(angle,-0.88+aim.y*0.35,sweep)
	var lower := smoothstep(0.81,0.98,time)
	hand = hand.lerp(Vector2(16,6),lower)
	rotation = lerpf(rotation,0.24,lower)
	var align := smoothstep(0.98,GUIDE,time)
	var join := mouth-(guide_point(GUIDE,art)-art.grip).rotated(angle)
	hand = hand.lerp(join,align)+Vector2(0,-15)*sin(PI*align)
	rotation = lerpf(rotation,angle,align)
	var depth := 1.0-0.73*maxf(sin(PI*sweep),sin(PI*align))
	var held := Motion.socket(hand,rotation,art)
	held.x *= depth
	held.origin = hand.round()-held.basis_xform(art.grip)
	return held

static func kensei(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, aim: Vector2, time: float, cloth: Hip.Outfit, art: Art, facing: int, belt_facing: int) -> void:
	var mount_at := Hip.mount(base.origin+Vector2(0,21),facing)
	var rest := base.affine_inverse()*mount_at.origin
	var held := kensei_pose(aim,time,art,rest)
	var hand := held*art.grip
	var mouth := sheath_anchor(time,rest)
	var lean := Vector2(-2,3)*smoothstep(0,0.26,time)
	lean = lean.lerp(Vector2(4,1),smoothstep(0.39,0.52,time)).lerp(Vector2.ZERO,smoothstep(0.88,1.22,time)).round()
	var sheath := base*Transform2D(Hip.ANGLE,mouth)
	# At full extension the moving arms follow the attack direction.
	# At the hip the equipment follows the near/far side of the belt.
	var behind := facing in [5,7] if time >= 0.45 and time < GUIDE else Hip.behind(facing)
	if behind:
		if time < 0.32 or time >= CLOSED:
			Hip.draw(w,sheath,art,false,facing)
			Motion.arm(w,base,lean+Vector2(4,-2),hand,cloth)
			Motion.stamp(w,base,Motion.HAND,hand,0,cloth.glove)
			Motion.body(w,base,frame,stance,lean,Color.WHITE,belt_facing)
			return
		Hip.scabbard(w,sheath,art)
	Motion.arm(w,base,lean+Vector2(-4,0),mouth,cloth)
	if not behind:
		Motion.body(w,base,frame,stance,lean,Color.WHITE,belt_facing)
		Hip.scabbard(w,sheath,art)
	Motion.stamp(w,base,Motion.HAND,mouth,0,cloth.glove)
	Motion.arm(w,base,lean+Vector2(4,-2),hand,cloth)
	w.draw_set_transform_matrix(base*held)
	var visible := ceilf(lerpf(art.collar.x+1,art.sprite.get_width(),exposure(time)))
	var crop := Rect2(0,0,visible,art.sprite.get_height())
	w.draw_texture_rect_region(art.sprite,crop,crop)
	Motion.stamp(w,base,Motion.HAND,hand,0,cloth.glove)
	w.draw_set_transform_matrix(base)
	if time >= GUIDE and time <= CLOSED:
		# A foreground thumb overlaps the moving silver pixels at the guide.
		w.draw_rect(Rect2(mouth+Vector2(-3,0),Vector2(5,4)),Color("271524"))
		w.draw_rect(Rect2(mouth+Vector2(-2,0),Vector2(3,3)),Color("e28f5c")*cloth.glove)
		w.draw_rect(Rect2(mouth+Vector2(-2,-1),Vector2(2,2)),Color("ffdc9e")*cloth.glove)
	Reactions.glint(w,mouth,5*sin(PI*clampf((time-0.19)/0.17,0,1)),ICE)
	Reactions.glint(w,mouth,4*sin(PI*clampf((time-CLOSED+0.04)/0.16,0,1)),GOLD)
	flash_trail(w,aim,time-FLASH)
	if behind:
		Motion.body(w,base,frame,stance,lean,Color.WHITE,belt_facing)

static func flash_trail(w: Node2D, aim: Vector2, age: float) -> void:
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
