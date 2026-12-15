extends RefCounted

const Motion = preload("res://attack_motion.gd")
const Reactions = preload("res://reactions.gd")
const RELEASE := 0.43
const INK := Color("251a27")
const PAPER := Color("fff1bb")

# The packet is drawn at the palm until release. Travel and the hand pose
# use the same local anchor, including for mirrored rear views.
static func palm(time: float, self_use: bool) -> Vector2:
	var reach := smoothstep(0.02,0.21,time)
	var cast := smoothstep(0.26,RELEASE,time)
	var relax := smoothstep(0.75,1.07,time)
	var hand := Vector2(7,6).lerp(Vector2(-6,4),reach)
	var end := Vector2(4,-6) if self_use else Vector2(17,-10)
	hand = hand.lerp(end,cast)+Vector2.UP*5*sin(PI*cast)
	return hand.lerp(Vector2(6,5),relax).round()

static func packet(w: Node2D, p: Vector2, turn: float, revive: bool) -> void:
	var thread := Color("cb3f28") if revive else Color("34865c")
	w.draw_set_transform(p.round(),turn)
	w.draw_rect(Rect2(-5,-4,10,8),INK)
	w.draw_rect(Rect2(-4,-3,8,6),Color("d49457"))
	w.draw_rect(Rect2(-4,-3,8,4),PAPER)
	w.draw_rect(Rect2(-4,-1,8,2),thread)
	w.draw_rect(Rect2(-1,-3,2,6),thread)
	w.draw_rect(Rect2(-1,-1,2,2),Color("ffda61"))
	w.draw_set_transform(Vector2.ZERO)

static func prepare(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, cloth: Motion.Hip.Outfit, time: float, rear: bool, self_use: bool, revive: bool) -> void:
	var load := smoothstep(0.0,0.2,time)-smoothstep(0.26,RELEASE,time)
	var give := smoothstep(0.26,RELEASE,time)-smoothstep(0.65,1.07,time)
	var lean := (Vector2(-2,3)*load+Vector2(3,-1)*give).round()
	var hand := palm(time,self_use)
	var other := Vector2(-4,6).lerp(Vector2(1,3),load+give).round()
	var far := hand if rear else other
	var near := other if rear else hand
	Motion.arm(w,base,Vector2(4,-1)+lean,far,cloth)
	Motion.stamp(w,base,Motion.HAND,far,0,cloth.glove)
	Motion.body(w,base,frame,stance,lean,Color.WHITE)
	Motion.arm(w,base,Vector2(-4,-1)+lean,near,cloth)
	Motion.stamp(w,base,Motion.HAND,near,0,cloth.glove)
	if time >= 0.18 and (time < RELEASE or (self_use and time < Motion.REMEDY_HIT)):
		packet(w,base*(hand+Vector2.UP*3),0,revive)

static func path(start: Vector2, end: Vector2, phase: float) -> Vector2:
	var height := clampf(start.distance_to(end)*0.32,14,46)
	return start.lerp(end,phase)+Vector2.UP*(4*phase*(1-phase)*height)

static func flight(w: Node2D, base: Transform2D, end: Vector2, time: float, revive: bool) -> void:
	if time < RELEASE or time >= Motion.REMEDY_HIT:
		return
	var start := base*(palm(RELEASE,false)+Vector2.UP*3)
	var phase := (time-RELEASE)/(Motion.REMEDY_HIT-RELEASE)
	for i in 4:
		var t := phase-0.055*(i+1)
		if t > 0:
			var fleck := path(start,end,t)+Vector2.DOWN*i
			Reactions.glint(w,fleck,2.4-0.5*i,PAPER if revive else Reactions.JADE)
	packet(w,path(start,end,phase),TAU*phase*signf(end.x-start.x),revive)
