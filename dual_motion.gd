extends RefCounted

const Motion = preload("res://attack_motion.gd")
const ART = preload("res://art/battle/gear/sword.tres")

static func interval(job: String) -> float:
	match job:
		"Kensei": return 0.18
		"Samurai": return 0.34
		_: return 0.29

static func blade(w: Node2D, base: Transform2D, pose: Transform2D, cloth: Color, side: int, art: Motion.WeaponArt, lean := Vector2.ZERO) -> void:
	var hand := pose*art.grip
	Motion.arm(w,base,lean+Vector2(5*side,-1),hand,cloth)
	w.draw_set_transform_matrix(base*pose)
	w.draw_texture(art.sprite,Vector2.ZERO)
	Motion.stamp(w,base,Motion.HAND,hand)
	w.draw_set_transform(Vector2.ZERO)

static func carried(hand: Vector2, angle: float, art: Motion.WeaponArt, size: float) -> Transform2D:
	return Transform2D(angle,hand.round()).scaled_local(Vector2(size,1)).translated_local(-art.grip)

# Hold both silhouettes clear of the walking feet, including mirrored steps.
static func rest(w: Node2D, feet: Vector2, facing: int, stride: float, enemy: bool, raised := false, scale := 1.0) -> void:
	var flip := facing in [3,4,5]
	var base := Transform2D(Vector2.LEFT if flip else Vector2.RIGHT,Vector2.DOWN,feet.round())
	base = base.scaled_local(Vector2.ONE*scale).translated_local(Vector2(0,-21))
	var swing := sin(TAU*stride/44.0)
	for side in [-1,1]:
		var angle: float = 0.63+side*swing*0.045
		var hand := Vector2(9*side,5+roundf(side*swing))
		if raised:
			angle = -1.09
			hand = Vector2(10*side,-10)
		elif facing in [5,6,7]:
			angle = 0.12+side*swing*0.045
		if side < 0:
			angle = PI-angle
		var held := carried(hand,angle,ART,1.0 if raised else 0.68)
		blade(w,base,held,Color("ff7461") if enemy else Color.WHITE,side,ART)

# Sample a single timeline for the hands, blade edges and trailing light.
static func pose(side: int, t: float, aim: Vector2, job: String, art: Motion.WeaponArt) -> Transform2D:
	var fast := job == "Kensei"
	var span := 0.077 if fast else 0.128
	var reach := 1.52 if job == "Samurai" else 1.22
	var ready := smoothstep(-0.34 if side == 1 else -interval(job),-span,t)
	var sweep := smoothstep(-span,span,t)
	var settle := smoothstep(span+0.04,0.49,t)
	var home := Vector2(9*side,5)
	var angle := 0.63 if side > 0 else PI-0.63
	var start := aim.angle()-side*reach
	var arc := start+side*reach*2*sweep
	var hand := home.lerp(Vector2(5,-side*9),ready)
	hand = hand.lerp(Vector2(7,side*8),sweep)+Vector2.RIGHT*(9*sin(PI*sweep))
	var turn := lerp_angle(angle,start,ready)+(arc-start)
	return carried(hand.lerp(home,settle),lerp_angle(turn,angle,settle),art,0.68+0.32*ready*(1-settle))

static func attack(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, aim: Vector2, time: float, cloth: Color, rear: bool, art: Motion.WeaponArt, facing: int, job: String, delay: float) -> void:
	var t := time-Motion.contact(Motion.Style.DUAL)
	var fast := job == "Kensei"
	var lean := Vector2(3,1)*(smoothstep(-0.13,0,t)-smoothstep(delay+0.09,delay+0.48,t))
	if fast and t > -0.09 and t < delay+0.14:
		w.draw_set_transform_matrix(base)
		w.draw_texture(frame,Vector2(-frame.get_width()/2.0-10,-23),Color(0.66,0.9,1,0.32))
	for side in [1,-1]:
		var local: float = t if side == 1 else (t-delay if delay > 0 else -1.0)
		if not rear and side == -1:
			Motion.body(w,base,frame,stance,lean.round(),Color.WHITE,facing)
		w.draw_set_transform_matrix(base)
		if local > -0.10 and local < 0.20:
			for i in 9:
				var stamp := local-0.011*i
				var edge := pose(side,stamp,aim,job,art)*art.tip
				var prev := pose(side,stamp-0.011,aim,job,art)*art.tip
				var alpha := (1.0-i/9.0)*(1.0-smoothstep(0.08,0.2,local))
				w.draw_line(prev,edge,Color(0.48,0.8,1,alpha*0.55),5 if fast else 3)
				w.draw_line(prev,edge,Color(1,1,1,alpha),1.5)
		blade(w,base,pose(side,local,aim,job,art),cloth,side,art,lean)
	if rear:
		Motion.body(w,base,frame,stance,lean.round(),Color.WHITE,facing)
	w.draw_set_transform(Vector2.ZERO)

static func flash(w: Node2D, center: Vector2, age: float, side: int) -> void:
	if age >= 0.42:
		return
	var axis := Vector2(28,side*23)
	var width := axis.orthogonal().normalized()*(1.0-smoothstep(0.04,0.42,age))
	var tip := center+axis*lerpf(0.1,1.0,smoothstep(0,0.065,age))
	var opacity := 1.0-smoothstep(0.11,0.42,age)
	w.draw_colored_polygon([center-axis,center+width*5,tip,center-width*5],Color(0.36,0.74,1,opacity*0.52))
	w.draw_colored_polygon([center-axis,center+width*2,tip,center-width*2],Color(0.94,1,1,opacity))

static func fallen(w: Node2D, feet: Vector2) -> void:
	for side in [-1,1]:
		var held := carried(feet+Vector2(5*side,-3),-0.08 if side == 1 else PI+0.13,ART,0.68)
		w.draw_set_transform_matrix(held)
		w.draw_texture(ART.sprite,Vector2.ZERO)
	w.draw_set_transform(Vector2.ZERO)
