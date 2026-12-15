extends RefCounted

const Motion = preload("res://attack_motion.gd")
const Member = preload("res://character.gd")
const ART = preload("res://art/battle/gear/sword.tres")

static func interval(job: String) -> float:
	match Motion.Hip.profile(job):
		"Kensei": return 0.18
		"Samurai": return 0.34
		_: return 0.29

static func blade(w: Node2D, base: Transform2D, pose: Transform2D, cloth: Motion.Hip.Outfit, side: int, art: Motion.WeaponArt, lean := Vector2.ZERO) -> void:
	var hand := pose*art.grip
	Motion.arm(w,base,lean+Vector2(5*side,-1),hand,cloth)
	w.draw_set_transform_matrix(base*pose)
	w.draw_texture(art.sprite,Vector2.ZERO)
	Motion.stamp(w,base,Motion.HAND,hand,0,cloth.glove)
	w.draw_set_transform(Vector2.ZERO)

static func carried(hand: Vector2, angle: float, art: Motion.WeaponArt, size: float) -> Transform2D:
	return Transform2D(angle,hand.round()).scaled_local(Vector2(size,1)).translated_local(-art.grip)

# Hold both silhouettes clear of the walking feet, including mirrored steps.
static func rest(w: Node2D, feet: Vector2, facing: int, stride: float, enemy: bool, member: Member, raised := false, scale := 1.0) -> void:
	var flip := facing in [3,4,5]
	var base := Transform2D(Vector2.LEFT if flip else Vector2.RIGHT,Vector2.DOWN,feet.round())
	base = base.scaled_local(Vector2.ONE*scale).translated_local(Vector2(0,-21))
	var swing := sin(TAU*stride/44.0)
	var cloth := Motion.Hip.Outfit.new(member.job,enemy)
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
		var art := member.sword_art(side < 0)
		var held := carried(hand,angle,art,1.0 if raised else art.idle_scale())
		blade(w,base,held,cloth,side,art)

# Relative to first contact. A short compression leads into a ballistic
# jump, with a full turn before the first overhead arc begins.
static func altitude(t: float) -> float:
	var u := clampf((t+0.30)/0.30,0,1)
	var crouch := smoothstep(-0.38,-0.32,t)-smoothstep(-0.32,-0.30,t)
	var land := smoothstep(0,0.045,t)-smoothstep(0.045,0.12,t)
	return roundf(31*4*u*(1-u)-3*crouch-3*land)

static func rotation_phase(t: float) -> float:
	return clampf((t+0.30)/0.23,0,1)

static func turn(dir: Vector2i, t: float) -> Vector2i:
	var steps := roundi(4*rotation_phase(t))
	for i in steps:
		dir = Vector2i(-dir.y,dir.x)
	return dir

# Split the orbit at the silhouette so the far arc passes behind the body.
static func orbit(w: Node2D, center: Vector2, t: float, front: bool) -> void:
	var phase := rotation_phase(t)
	if t <= -0.30 or t >= 0.0:
		return
	w.draw_set_transform(Vector2.ZERO)
	var fade := smoothstep(-0.30,-0.24,t)*(1.0-smoothstep(-0.10,0,t))
	for side in [0.0,PI]:
		for i in 18:
			var a: float = phase*TAU+side-0.12*i
			if (sin(a) > 0) != front:
				continue
			var p := center+Vector2(cos(a)*32,sin(a)*11+i*0.42)
			var q := center+Vector2(cos(a-0.12)*32,sin(a-0.12)*11+(i+1)*0.42)
			var alpha := fade*(1-i/18.0)
			w.draw_line(p,q,Color(0.26,0.75,1,alpha*0.48),3)
			w.draw_line(p,q,Color(0.9,1,1,alpha),1)
			if i%5 == 0:
				w.draw_rect(Rect2(p.round()+Vector2(0,-4),Vector2(2,2)),Color(1,0.89,0.6,alpha))

static func landing(w: Node2D, feet: Vector2, t: float) -> void:
	if t < 0 or t > 0.26:
		return
	w.draw_set_transform(Vector2.ZERO)
	var u := t/0.26
	for i in 12:
		var axis := Vector2.from_angle(TAU*i/12.0)
		var p := feet+axis*Vector2(1,0.33)*(10+u*22)
		p.y -= (4+i%3*3)*sin(PI*u)
		w.draw_rect(Rect2(p.round(),Vector2(3,2)),Color(1,0.85,0.58,1-u))

static func half_sweep(job: String) -> float:
	return 0.077 if Motion.Hip.profile(job) == "Kensei" else 0.128

# Sample a single timeline for the hands, blade edges and trailing light.
static func pose(side: int, t: float, aim: Vector2, job: String, art: Motion.WeaponArt) -> Transform2D:
	var span := half_sweep(job)
	var rise := smoothstep(-0.34 if side == 1 else -interval(job),-span,t)
	var settle := smoothstep(span+0.04,0.49,t)
	var home := Vector2(9*side,5)
	var angle := 0.63 if side > 0 else PI-0.63
	# Both arcs descend in sprite space. Offset the peaks so the hands
	# remain distinct even during Kensei's closely spaced contacts.
	var peak := Vector2(4*side,-13)
	var overhead := -1.85 if side > 0 else -2.12
	var contact := clampf(aim.angle(),-0.7,0.7)+0.15
	var finish := 1.65 if Motion.Hip.profile(job) == "Samurai" else 1.32
	var sweep := smoothstep(-span,span,t)
	var hand := home.lerp(peak,rise).lerp(Vector2(6+side*3,9),sweep)
	hand.x += (12-side*2)*sin(PI*sweep)
	var turn := lerp_angle(angle,overhead,rise)
	if t >= -span:
		turn = lerpf(overhead,contact,2*sweep) if t < 0 else lerpf(contact,finish,2*sweep-1)
	# Foreshorten through the low pose to keep the tip above the HP bar.
	var size := lerpf(art.idle_scale(),1.0,rise)
	size = lerpf(size,minf(0.85,13.0/art.grip.distance_to(art.tip)),smoothstep(0,span,t))
	return carried(hand.lerp(home,settle),lerp_angle(turn,angle,settle),art,lerpf(size,art.idle_scale(),settle))

static func attack(w: Node2D, base: Transform2D, frame: Texture2D, stance: Texture2D, aim: Vector2, time: float, cloth: Motion.Hip.Outfit, rear: bool, member: Member, facing: int, delay: float) -> void:
	var job := member.job
	var t := time-Motion.contact(Motion.Style.DUAL)
	var fast := Motion.Hip.profile(job) == "Kensei"
	var lean := Vector2(3,1)*(smoothstep(-0.13,0,t)-smoothstep(delay+0.09,delay+0.48,t))
	if fast and t > -0.09 and t < delay+0.14:
		Motion.body(w,base.translated_local(Vector2(-10,0)),frame,stance,lean.round(),Color(0.66,0.9,1,0.32),-1,true)
	for side in [1,-1]:
		var art := member.sword_art(side < 0)
		var local: float = t if side == 1 else (t-delay if delay > 0 else -1.0)
		if not rear and side == -1:
			Motion.body(w,base,frame,stance,lean.round(),Color.WHITE,-1 if Motion.Hip.painted_belt(job) else facing,true)
		w.draw_set_transform_matrix(base)
		if local > -0.10 and local < 0.20:
			for i in 9:
				var stamp := local-0.011*i
				if stamp < -half_sweep(job):
					break
				var edge := pose(side,stamp,aim,job,art)*art.tip
				var prev := pose(side,maxf(-half_sweep(job),stamp-0.011),aim,job,art)*art.tip
				var alpha := (1.0-i/9.0)*(1.0-smoothstep(0.08,0.2,local))
				w.draw_line(prev,edge,Color(0.48,0.8,1,alpha*0.55),5 if fast else 3)
				w.draw_line(prev,edge,Color(1,1,1,alpha),1.5)
		blade(w,base,pose(side,local,aim,job,art),cloth,side,art,lean)
	if rear:
		Motion.body(w,base,frame,stance,lean.round(),Color.WHITE,-1 if Motion.Hip.painted_belt(job) else facing,true)
	w.draw_set_transform(Vector2.ZERO)

static func flash(w: Node2D, center: Vector2, age: float, side: int) -> void:
	if age >= 0.42:
		return
	var axis := Vector2(side*28,23)
	var width := axis.orthogonal().normalized()*(1.0-smoothstep(0.04,0.42,age))
	var tip := center+axis*lerpf(0.1,1.0,smoothstep(0,0.065,age))
	var opacity := 1.0-smoothstep(0.11,0.42,age)
	w.draw_colored_polygon([center-axis,center+width*5,tip,center-width*5],Color(0.36,0.74,1,opacity*0.52))
	w.draw_colored_polygon([center-axis,center+width*2,tip,center-width*2],Color(0.94,1,1,opacity))

static func fallen(w: Node2D, feet: Vector2, member: Member) -> void:
	for side in [-1,1]:
		var art := member.sword_art(side < 0)
		var held := carried(feet+Vector2(5*side,-3),-0.08 if side == 1 else PI+0.13,art,art.idle_scale())
		w.draw_set_transform_matrix(held)
		w.draw_texture(art.sprite,Vector2.ZERO)
	w.draw_set_transform(Vector2.ZERO)
