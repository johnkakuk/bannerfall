extends RefCounted

const Battle = preload("res://battle.gd")
const Outcome = preload("res://outcome.gd")
const OUTCOME_DURATION := Outcome.DURATION
var outcome := Outcome.new()
var combat_text := preload("res://combat_text.gd").new()
const Remedy = preload("res://remedy_motion.gd")
const Reactions = preload("res://reactions.gd")
const Hip = preload("res://hip_art.gd")
const Dual = preload("res://dual_motion.gd")
const Signature = preload("res://signature_motion.gd")
const Motion = preload("res://attack_motion.gd")
var sword_art: Motion.WeaponArt = load("res://art/battle/gear/sword.tres")
var bow_art: Motion.WeaponArt = load("res://art/battle/gear/bow.tres")
const STEP := 0.16 / 0.75
const BLUE := Color("88ceff")
const RED := Color("ff9381")
const GOLD := Color("ffdd80")
const TILE := [Vector2(-40,0),Vector2(0,-20),Vector2(40,0),Vector2(0,20)]
const TERRAIN = preload("res://art/battle/terrain.png")
var textures: Array[Texture2D] = []

const Backdrop = preload("res://backdrop.gd")
var backdrop: Backdrop

const Inn = preload("res://inn.gd")
var terrain: Battle.Terrain

func _init(site := 0) -> void:
	terrain = Battle.Terrain.new(site)
	backdrop = Backdrop.new(maxi(0,site))
	var sheet := TERRAIN.get_image()
	var size := sheet.get_size()/2
	for corner in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
		var material := sheet.get_region(Rect2i(corner*size,size).grow(-6))
		material.resize(192,192,Image.INTERPOLATE_LANCZOS)
		textures.append(ImageTexture.create_from_image(material))
var framing := -78.0
var focus := Vector2.ZERO
var offset := Vector2.ZERO
var sprite := preload("res://retainer.gd").new()

func project(cell: Vector2i) -> Vector2:
	return Vector2(40*(cell.x-cell.y),20*(cell.x+cell.y)-10*terrain.elevation(cell))

func path_position(b: RefCounted) -> Vector2:
	var step := minf(b.timer/STEP,b.route.size()-1)
	var n := floori(step)
	return project(b.route[n]).lerp(project(b.route[mini(n+1,b.route.size()-1)]),step-n)

func track(b: RefCounted, delta: float) -> void:
	var aim := project(b.cursor)
	if b.mode == "Outcome":
		aim = project(Vector2i(3,3))-Vector2(0,59)
	elif b.mode == "Walking":
		aim = path_position(b)
	elif b.mode == "Forecast":
		# Frame the target above the central selector even along the lower edge.
		aim.y = (aim.y+17.0)/0.70
	elif b.mode in ["Strike","Impact"]:
		aim = aim.lerp(project(b.game.active.pos),0.4)
	framing = lerpf(framing,-78.0 if b.mode in b.MENUS else 0.0,1.0-exp(-10*delta))
	focus = focus.lerp(aim,1.0-exp(-10*delta))

func ground(w: Node2D, cell: Vector2i) -> void:
	if terrain.interior:
		Inn.floor_tile(w,cell,project(cell)+offset)
		return
	var height := terrain.elevation(cell)
	var cover := terrain.cover(cell)
	var surface := 1 if cover == "g" else (2 if cover == "p" else 0)
	w.draw_set_transform(project(cell)+offset)
	for side in 2:
		var direction := Vector2i.DOWN if side == 0 else Vector2i.RIGHT
		var lower := terrain.elevation(cell+direction) if Battle.BOARD.has_point(cell+direction) else -2
		if lower >= height:
			continue
		var edge: Vector2 = TILE[side*2]
		var drop := Vector2(0,10*(height-lower)+1)
		var left := Vector2((cell.x+cell.y)%4*0.25,0)
		var right := left+Vector2(0.25,0)
		var depth := Vector2(0,drop.y/160.0)
		var shade := Color("af9882") if side else Color("e4d4b7")
		w.draw_colored_polygon([edge,TILE[3],TILE[3]+drop,edge+drop],shade,
			[left,right,right+depth,left+depth],textures[3])
		w.draw_line(edge+Vector2.DOWN,TILE[3]+Vector2.DOWN,Color("36231299"),2)
	# A patch spans nine tiles. Shared UV boundaries preserve continuous paths.
	var uv := PackedVector2Array()
	for corner in [Vector2.DOWN,Vector2.ZERO,Vector2.RIGHT,Vector2.ONE]:
		uv.append((Vector2(cell%3)+corner)/3.0)
	w.draw_colored_polygon(TILE,backdrop.light,uv,textures[surface])
	if terrain.water(cell):
		river(w,cell)
	elif cover == "b":
		bridge(w,cell)
	# Shade the lower side of ledges without obscuring the tile highlights.
	for i in 2:
		var neighbor := cell + (Vector2i.LEFT if i == 0 else Vector2i.UP)
		if Battle.BOARD.has_point(neighbor) and terrain.elevation(neighbor) > height:
			var a: Vector2 = TILE[i]
			var b: Vector2 = TILE[i+1]
			w.draw_colored_polygon([a,b,b*0.72,a*0.72],Color("241c3b3a"))
	if surface == 1 and (cell.x*3+cell.y*7)%5 < 2:
		grass_tuft(w,cell)
	for i in 4:
		w.draw_line(TILE[i],TILE[(i+1)%4],Color("54392166") if i>=2 else Color("fff5b566"))

func river(w: Node2D, cell: Vector2i) -> void:
	w.draw_colored_polygon(TILE,Color("185b78ca"))
	# Reflected sky and dark water under the banks.
	for i in 4:
		var other: Vector2i = cell+[Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN][i]
		if not Battle.BOARD.has_point(other) or terrain.water(other):
			continue
		var a: Vector2 = TILE[i]
		var b: Vector2 = TILE[(i+1)%4]
		var shade := Color("0f344c8a") if i < 2 else Color("6dbbaa66")
		w.draw_colored_polygon([a,b,b*0.65,a*0.65],shade)
		w.draw_line(a,b,Color("b5dfc9"),2)
		for n in 5:
			var p := a.lerp(b,0.12+0.19*n)*0.88
			var size := 2+(n*11+cell.y)%3
			w.draw_rect(Rect2(p,Vector2(size,2)),Color("6aa8a0"))
			w.draw_line(p,p+Vector2(size,0),Color("ecf2d8"),1)
	for i in 12:
		var seed_id := cell.x*31+cell.y*17+i*43
		var y := seed_id%29-14
		var span := 30-2*absi(y)
		var x := roundf(sin(seed_id*2.3+w.elapsed*0.8)*span)
		var glint := Color("bde9db99") if i%3 == 0 else Color("11374c88")
		var width := 3+roundi(6*absf(sin(seed_id+w.elapsed*1.4)))
		w.draw_rect(Rect2(x-width/2.0,y,width,1),glint)
		w.draw_rect(Rect2(x+1,y+1,3,1),Color("82c8c17a"))

func bridge(w: Node2D, cell: Vector2i) -> void:
	for i in 5:
		var a: Vector2 = TILE[1].lerp(TILE[2],i/5.0)
		var b := a+Vector2(8,4)
		var across := Vector2(-40,20)
		var shade := Color("a97245").lightened(0.06*((cell.x+i*2)%3))
		w.draw_colored_polygon([a,b,b+across,a+across],shade)
		w.draw_line(a,a+across,Color("4d3024"),1)
		w.draw_line(a+Vector2.RIGHT,a+across+Vector2.RIGHT,Color("ebba78"),1)
		for j in 6:
			var grain := cell.y*23+cell.x*59+i*71+j*31
			var point := a+Vector2(8,4)*(0.23+0.12*j)+across*((grain%73)/100.0)
			var tint := Color("69392780") if grain%3 else Color("ffdf9666")
			w.draw_line(point,point+across*(0.09+(grain%16)*0.01),tint,1)
		for t in [0.12,0.88]:
			w.draw_rect(Rect2(a+across*t+Vector2(3,1),Vector2(2,2)),Color("46312b"))
	for start in [TILE[0],TILE[1]]:
		w.draw_line(start,start+Vector2(40,20),Color("573b2a"),3)
		w.draw_line(start,start+Vector2(40,20),Color("e6b277"),1)
		if cell.x in [2,5]:
			var post: Vector2 = start+Vector2(40,20)*(0.85 if cell.x == 5 else 0.15)
			w.draw_rect(Rect2(post-Vector2(3,8),Vector2(6,10)),Color("482b26"))
			w.draw_rect(Rect2(post-Vector2(2,7),Vector2(3,8)),Color("986441"))
			w.draw_rect(Rect2(post-Vector2(3,5),Vector2(6,2)),Color("392927"))
			w.draw_rect(Rect2(post-Vector2(2,8),Vector2(4,2)),Color("f7cb84"))

func grass_tuft(w: Node2D, cell: Vector2i) -> void:
	# Stable placement independent of the battle RNG. Leave tile centres clear.
	var seed_id := cell.y*31+cell.x*71
	var at := Vector2(-19 if seed_id%3 else 18,seed_id%11-5)
	w.draw_line(at-Vector2(4,0),at+Vector2(5,0),Color("3e421da8"),2)
	var breeze := roundf(sin(w.elapsed*2+cell.x*0.4+cell.y*0.8))
	for i in 5:
		var tip := at+Vector2(2*i-4+breeze,-3-(seed_id+i*3)%4)
		w.draw_line(at+Vector2(i-2,0),tip,Color("37401d"),2)
		w.draw_line(at+Vector2(i-2,0),tip,Color("b5be56"))
		if i%2 and seed_id%4 == 1:
			w.draw_rect(Rect2(tip.x-1,tip.y-1,3,2),Color("fff0ba"))

func highlight(w: Node2D,b: RefCounted,cell: Vector2i) -> void:
	var g: Battle = b.game
	var glow := Color.TRANSPARENT
	if (b.mode == "Move" and cell in b.cells) or (b.mode == "Formation" and cell.x<=1):
		glow = Color("298afb")
	elif b.mode == "Target" and g.distance(g.active.pos,cell)<=g.reach(b.skill):
		glow = Color("45be83")
		if g.valid(b.skill,g.at(cell)):
			glow = Color("85edbd") if g.active.member.healing(b.skill)>0 else Color("ce5336")
	elif b.mode == "Walking" and cell == b.cursor:
		glow = Color("f27c57") if g.active.enemy else GOLD
	w.draw_set_transform(project(cell)+offset)
	if glow.a > 0:
		w.draw_colored_polygon(TILE,Color(glow,0.68))
		for i in 4:
			w.draw_line(TILE[i],TILE[(i+1)%4],glow.lightened(0.46),1)
		if b.mode == "Target" and g.valid(b.skill,g.at(cell)):
			w.draw_colored_polygon(TILE,Color(glow,0.76))
	if cell == b.cursor and b.mode not in ["Walking","Strike","Impact","Orient","Facing","Outcome"]:
		for i in 4:
			for j in [-1,1]:
				var start: Vector2 = TILE[i]*0.88
				var end := start.lerp(TILE[posmod(i+j,4)]*0.88,0.38)
				w.draw_line(start,end,Color("81461e"),5)
				w.draw_line(start,end,GOLD,3)

static func spin(start: Vector2i, finish: Vector2i, time: float) -> Vector2i:
	var first := Battle.DIRECTIONS.find(start)
	var steps := posmod(Battle.DIRECTIONS.find(finish)-first,4)
	var turn := -1 if steps == 1 else 1
	var count := [4,3,2,3][steps] as int
	var frame := mini(count,floori(time*count/0.32))
	return Battle.DIRECTIONS[posmod(first+turn*frame,4)]

func fallen(w: Node2D, f: Battle.Fighter, feet: Vector2, age: float) -> void:
	var job: String = "Hero" if f.member == w.house.roster[0] else f.member.job
	var pose: Texture2D = w.portraits.down[job][int(f.enemy)]
	var settle := clampf(age/0.28,0,1)
	var bounce := 5.0*sin(PI*settle)*(1-settle)
	w.draw_set_transform(feet,0,Vector2(1,0.34))
	w.draw_circle(Vector2.ZERO,18,Color("221e2070"))
	w.draw_set_transform(feet,0,Vector2(-1 if f.enemy else 1,1))
	w.draw_texture(pose,Vector2(-21,6-pose.get_height()-roundi(bounce)))
	if f.member.dual():
		Dual.fallen(w,feet-Vector2.DOWN*roundf(bounce),f.member)
	elif Hip.carries(f.member.job):
		Hip.draw(w,Transform2D(-0.10,feet.round()+Vector2(5,-5-roundi(bounce))),f.member.sword_art())
	w.draw_set_transform(Vector2.ZERO)
	if age < 0.35:
		for i in 7:
			var direction := Vector2.RIGHT.rotated(i*TAU/7)
			var dust := feet+direction*Vector2(21,7)*(1+age)+Vector2.UP*age*20
			w.draw_circle(dust,3*(1-age/0.35),Color("ffe1aa99"))
	# Orbit the head only. The still body marks the occupied revival tile.
	var head := feet+Vector2(12 if f.enemy else -12,-pose.get_height()+3)
	for i in 3:
		var phase: float = w.elapsed*4 + i*TAU/3
		var dot := head+Vector2(cos(phase)*10,sin(phase)*4)
		w.draw_circle(dot,2.6,w.INK)
		w.draw_circle(dot,1.9,GOLD)

func kneel(w: Node2D, f: Battle.Fighter, feet: Vector2, rising: bool) -> void:
	var job: String = "Hero" if f.member == w.house.roster[0] else f.member.job
	var frame: Texture2D = w.portraits.kneeling[job][int(f.enemy)]
	w.draw_set_transform(feet.round(),0,Vector2(1,0.34))
	w.draw_circle(Vector2.ZERO,15,Color("221e2070"))
	var facing := 3 if f.enemy else 1
	var belt := feet+Vector2.DOWN*5
	var carried := not f.member.dual() and Hip.carries(f.member.job)
	if carried and Hip.behind(facing):
		Hip.draw(w,Hip.mount(belt,facing),f.member.sword_art(),false,facing)
	w.draw_set_transform(feet.round(),0,Vector2(-1 if f.enemy else 1,1))
	w.draw_texture(frame,Vector2(-floorf(frame.get_width()/2.0),2-frame.get_height()),Color("deffdc") if rising else Color.WHITE)
	if f.member.dual():
		Dual.rest(w,belt,facing,0,f.enemy,f.member)
	elif carried and not Hip.behind(facing):
		Hip.draw(w,Hip.mount(belt,facing),f.member.sword_art(),false,facing)
	w.draw_set_transform(Vector2.ZERO)

func standard(w: Node2D, p: Vector2, jump: float, enemy: bool) -> void:
	# A compact house standard keeps the two lines legible in a crowd.
	var flag := p.round() + Vector2(14 if enemy else -14,-42-jump)
	w.draw_rect(Rect2(flag.x-1,flag.y,2,33),w.INK)
	w.draw_rect(Rect2(flag.x-5,flag.y,11,19),w.INK)
	w.draw_rect(Rect2(flag.x-4,flag.y+1,9,17),Color("ae3428") if enemy else Color("245e93"))
	if enemy:
		w.draw_circle(flag+Vector2(0,6),3,w.PAPER)
	else:
		w.draw_line(flag+Vector2(-4,5),flag+Vector2(5,5),w.PAPER,2)
		w.draw_line(flag+Vector2(-4,9),flag+Vector2(5,9),w.PAPER,2)

func fighter(w: Node2D,b: RefCounted,f: Battle.Fighter) -> void:
	var active: bool = f == b.game.active and b.mode not in ["Formation","Orient","Outcome","Briefing","Epilogue"]
	var orienting: bool = b.mode == "Orient" and f == b.formation_pick
	var p := project(f.pos)+offset
	if orienting:
		p = project(b.cursor)+offset
	elif b.mode == "Orient" and f.pos == b.cursor:
		p = project(b.formation_pick.pos)+offset
	var dir := f.facing
	var jump := 0.0
	var marching: bool = f.hp > 0 and b.mode not in ["Strike","Impact","Results"]
	sprite.distance = sprite.cycle(w.elapsed + f.pos.x*0.19 + f.pos.y*0.07,false) if marching else 0.0
	var walking: bool = active and b.mode == "Walking"
	if walking:
		p = path_position(b)+offset
		var n := floori(b.timer/STEP)
		if n+1 < b.route.size():
			dir = b.route[n+1]-b.route[n]
			if terrain.elevation(b.route[n]) != terrain.elevation(b.route[n+1]):
				var phase: float = b.timer/STEP-n
				jump = roundf(40*phase*(1-phase))
		sprite.distance = sprite.cycle(b.timer,true)
	if orienting or (active and b.mode == "Facing"):
		dir = b.pending_facing
	if b.mode in ["Strike","Impact"]:
		var axis := project(b.game.active.pos).direction_to(project(b.cursor))
		var heal: bool = b.game.active.member.healing(b.skill)>0
		if active and not heal and b.attack_style != Motion.Style.BOW:
			var melee: bool = b.game.distance(f.pos,b.cursor) == 1
			var reach := 17.0 if melee else 5.0
			if not melee and Motion.is_sword(b.attack_style) and b.skill in ["Rush","Ambush","Shadow","Extort"]:
				# Close the visual gap only. The action still resolves from the original tile.
				reach = maxf(5.0,project(f.pos).distance_to(project(b.cursor))-28.0)
			if Motion.is_sword(b.attack_style) and f.member.sword_art():
				var offset_x := f.member.sword_art().approach()
				if b.attack_style == Motion.Style.DUAL and b.second_delay > 0:
					var blend := smoothstep(0,b.second_delay,b.pose_time()-Motion.contact(b.attack_style))
					offset_x = lerpf(offset_x,f.member.sword_art(true).approach(),blend)
				reach = maxf(3.0,reach+offset_x)
			if b.attack_style == Motion.Style.DUAL:
				var phase: float = b.pose_time()-Motion.contact(b.attack_style)
				var launch := -0.30 if Hip.profile(f.member.job) == "Kensei" else -0.16
				p += axis * reach*(smoothstep(launch,0.0,phase)-smoothstep(b.second_delay+0.08,b.second_delay+0.48,phase))
			elif b.attack_style in [Motion.Style.SAMURAI,Motion.Style.KENSEI]:
				var time: float = b.timer if b.mode == "Strike" else Motion.contact(b.attack_style)+b.timer
				p += axis * Signature.step(b.attack_style,time,reach)
			elif b.mode == "Strike":
				var load := smoothstep(0.0,0.22,b.timer)
				var lunge := smoothstep(0.32 if b.attack_style == Motion.Style.SWORD else 0.22,Motion.contact(b.attack_style),b.timer)
				p += axis * (-6*load+(reach+6)*lunge)
				sprite.distance = 25.0 if lunge < 0.4 else 5.0
			elif b.attack_style == Motion.Style.SWORD:
				p += axis * reach*(1.0-smoothstep(0.19,Motion.CUT_RECOVERY,b.timer))
			elif b.timer < 0.25:
				p += axis * reach*(1.0-smoothstep(0.05,0.25,b.timer))
				sprite.distance = 5.0
		if f == b.target and b.mode == "Impact" and not heal:
			if b.game.missed:
				var dodge := sin(PI*minf(1.0,b.timer/0.46))
				dir = spin(b.target_facing,f.facing,b.timer)
				p += (axis.orthogonal()*14+axis*5)*dodge
				p.y -= 5*dodge
			else:
				# Travel from the original tile if the technique pushed the target.
				p = (project(b.cursor)+offset).lerp(p,smoothstep(0.0,0.23,b.timer))
				var recoil := sin(PI*minf(1.0,b.timer/0.24))
				p += axis*recoil*(14 if b.game.critical else 8)
				if b.game.critical:
					p.y -= roundf(6*recoil)
	w.draw_set_transform(Vector2.ZERO)
	var reacting: bool = b.mode == "Impact" and f == b.target
	if f.hp == 0:
		if not reacting or b.timer >= Reactions.FALL:
			fallen(w,f,p,b.timer-Reactions.FALL if reacting else 1.0)
			return
		if b.timer >= Reactions.STAGGER:
			kneel(w,f,p,false)
			return
		dir = spin(f.facing,-f.facing,b.timer)
	elif reacting and b.reviving:
		if b.timer < 0.12:
			fallen(w,f,p,1.0)
			return
		if b.timer < Reactions.RISE:
			kneel(w,f,p,true)
			return
		jump = roundf(6*sin(PI*clampf((b.timer-Reactions.RISE)/0.32,0,1)))
	if b.mode == "Outcome" and not f.enemy:
		var job: String = "Hero" if f.member == w.house.roster[0] else f.member.job
		var pose: Texture2D = w.portraits.cheers[job]
		var beat := maxf(0,b.timer-0.09*b.game.team.find(f.member))
		var phase := fmod(beat,0.82)/0.48
		var leap := 44*phase*(1-phase) if phase < 1.0 else 0.0
		w.draw_set_transform(p,0,Vector2(1,0.32))
		w.draw_circle(Vector2.ZERO,14,Color("211c2a77"))
		w.draw_set_transform(Vector2.ZERO)
		if not f.member.dual() and Hip.carries(f.member.job):
			Hip.draw(w,Hip.mount(p-Vector2.DOWN*roundf(leap),1),f.member.sword_art(),false,1)
		w.draw_texture(pose,p+Vector2(-floorf(pose.get_width()/2.0),-44-roundf(leap)))
		if f.member.dual():
			Dual.rest(w,p-Vector2.DOWN*roundf(leap),1,0,false,f.member,true)
		return
	sprite.facing = 1+2*Battle.DIRECTIONS.find(dir)
	# Keep the standard from intersecting the turning silhouette.
	if not (active and b.mode == "Strike" and b.attack_style == Motion.Style.DUAL and Hip.profile(f.member.job) == "Kensei"):
		standard(w,p,jump,f.enemy)
		if f == b.game.leader():
			var crest := p.round()+Vector2(14,-36-jump)
			w.draw_colored_polygon([crest+Vector2.UP*5,crest+Vector2.RIGHT*4,crest+Vector2.DOWN*5,crest+Vector2.LEFT*4],GOLD)
			w.draw_rect(Rect2(crest-Vector2.ONE,Vector2(2,2)),w.INK)
	var attacking: bool = b.mode in ["Strike","Impact"]
	var posed: bool = active and attacking and b.attack_style != Motion.Style.OTHER
	var recovery := Motion.recovery(b.attack_style)
	var animating: bool = posed and (b.mode == "Strike" or b.timer < recovery)
	var hip: bool = not f.member.dual() and Hip.carries(f.member.job) and not (animating and b.attack_style == Motion.Style.KENSEI)
	var drawn: bool = animating and Motion.is_sword(b.attack_style)
	var stride: float = sprite.distance if marching else 0.0
	var belt := p-Vector2.DOWN*(jump+sprite.Gait.torso_lift(stride,attacking))
	var mount_at := Hip.mount(belt,sprite.facing,stride,walking)
	var pinned: bool = hip and not animating and not reacting
	var hero: bool = f.member == w.house.roster[0]
	if hip and (Hip.behind(sprite.facing) or drawn):
		Hip.draw(w,mount_at,f.member.sword_art(),drawn,sprite.facing)
		if pinned:
			Hip.resting_hand(w,mount_at,sprite.facing,f.enemy,hero,f.member.job)
	if animating:
		attack_pose(w,b,f,p.round(),dir)
	elif hero:
		sprite.draw(w,p.round(),w.elapsed,Color.WHITE,jump,true,attacking,f.member,pinned)
	else:
		var arms := Hip.BOTH_ARMS if f.member.dual() else (sprite.facing if pinned else -1)
		w.portraits.draw(w,f.member.job,f.enemy,p.round(),dir,sprite.distance,jump,attacking,arms)
	if f.member.dual() and not animating:
		Hip.sash(w,belt,sprite.facing,f.member.job)
		Dual.rest(w,belt,sprite.facing,stride,f.enemy,f.member)
	if hip and not animating:
		var pose := sprite.Gait.pose(sprite.distance,attacking)
		Hip.sash(w,belt,sprite.facing,"Hero" if hero else f.member.job,pose)
	if hip and not Hip.behind(sprite.facing) and not drawn:
		Hip.draw(w,mount_at,f.member.sword_art())
		if pinned:
			Hip.resting_hand(w,mount_at,sprite.facing,f.enemy,hero,f.member.job)
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(p.x-15,p.y+3,30,5),w.INK)
	var hp := Reactions.display_hp(b.previous_hp,f.hp,b.timer) if reacting else float(f.hp)
	var width := 28.0/f.member.max_hp()
	if reacting and hp < b.previous_hp:
		w.draw_rect(Rect2(p.x-14,p.y+4,width*b.previous_hp,3),GOLD)
	if hp > 0:
		w.draw_rect(Rect2(p.x-14,p.y+4,maxf(1.0,width*hp),3),RED if f.enemy else BLUE)
	if b.mode not in ["Orient","Facing","Strike","Impact","Walking"] and (active or f == b.formation_pick):
		var tip := p+Vector2(0,-47-jump)
		w.draw_colored_polygon([tip,tip+Vector2(-7,-11),tip+Vector2(7,-11)],w.INK)
		w.draw_colored_polygon([tip+Vector2(0,-3),tip+Vector2(-5,-10),tip+Vector2(5,-10)],GOLD)

func attack_transform(feet: Vector2, dir: Vector2i) -> Transform2D:
	var x := Vector2.LEFT if dir.x-dir.y < 0 else Vector2.RIGHT
	return Transform2D(x,Vector2.DOWN,feet.round()-Vector2(0,21))

func attack_pose(w: Node2D, b: RefCounted, f: Battle.Fighter, feet: Vector2, dir: Vector2i) -> void:
	var hero: bool = f.member == w.house.roster[0]
	var sky: bool = b.attack_style == Motion.Style.DUAL and Hip.profile(f.member.job) == "Kensei"
	var phase: float = b.pose_time()-Motion.contact(Motion.Style.DUAL) if sky else 0.0
	var lift := Dual.altitude(phase) if sky else 0.0
	var heading := Dual.turn(dir,phase) if sky else dir
	var rear := heading.x+heading.y < 0
	var step := 0 if lift > 10 else 1
	var frame: Texture2D
	var stance: Texture2D
	if hero:
		var row := 3 if rear else 1
		frame = sprite.frames[row*sprite.COLUMN_X.size()]
		stance = sprite.march[row][step]
	else:
		frame = w.portraits.pose(f.member.job,f.enemy,rear)
		stance = w.portraits.march[f.member.job][int(f.enemy)*2+int(rear)][step]
	w.draw_set_transform(feet,0,Vector2(1,0.34))
	w.draw_circle(Vector2.ZERO,14-maxf(0,lift)*0.14,Color("211c2a77"))
	var base := attack_transform(feet-Vector2.DOWN*lift,heading)
	var target := project(b.cursor)+offset-Vector2(0,19)
	var aim := (base.affine_inverse()*target).normalized()
	var time: float = b.timer if b.mode == "Strike" else Motion.contact(b.attack_style)+b.timer
	var cloth := Hip.Outfit.new("" if hero else f.member.job,f.enemy)
	var main := f.member.sword_art()
	if not main:
		main = sword_art
	var belt_facing := -1 if Hip.painted_belt(f.member.job) else sprite.facing
	if b.attack_style == Motion.Style.DUAL:
		var delay: float = Dual.interval(f.member.job) if b.mode == "Strike" and b.game.paired(b.skill) else b.second_delay
		if sky:
			Dual.landing(w,feet,phase)
			Dual.orbit(w,base.origin,phase,false)
		var facing := 1+2*Battle.DIRECTIONS.find(heading)
		Dual.attack(w,base,frame,stance,aim,b.pose_time(),cloth,rear,f.member,facing,delay)
		if sky:
			Dual.orbit(w,base.origin,phase,true)
	elif b.attack_style == Motion.Style.SWORD:
		Motion.sword(w,base,frame,stance,aim,time,cloth,rear,b.skill in ["Twin strike","Cleave","Moonfall"],main,belt_facing if Hip.carries(f.member.job) else -1)
	elif b.attack_style == Motion.Style.SAMURAI:
		Signature.samurai(w,base,frame,stance,aim,time,cloth,rear,main,belt_facing)
	elif b.attack_style == Motion.Style.KENSEI:
		Signature.kensei(w,base,frame,stance,aim,time,cloth,main,sprite.facing,belt_facing)
	elif b.attack_style == Motion.Style.REMEDY:
		Remedy.prepare(w,base,frame,stance,cloth,time,rear,f == b.target,b.reviving)
	elif b.attack_style == Motion.Style.UNARMED:
		Motion.unarmed(w,base,frame,stance,aim,time,cloth,Color.WHITE,rear,b.skill == "Shove")
	else:
		Motion.bow(w,base,frame,aim,time,cloth,Color.WHITE,rear,bow_art)

func facing_dots(w: Node2D,b: RefCounted) -> void:
	var center := project(b.cursor)+offset-Vector2(0,55)
	for d in Battle.DIRECTIONS:
		var point := center+Vector2((d.x-d.y)*12,(d.x+d.y)*6)
		var chosen: bool = d == b.pending_facing
		var radius := 5 if chosen else 4
		w.draw_circle(point,radius+1,w.INK)
		w.draw_circle(point,radius,GOLD if chosen else Color("769896"))
		w.draw_circle(point-Vector2(1,1),2 if chosen else 1,w.PAPER)

func effects(w: Node2D, b: RefCounted) -> void:
	var p := project(b.cursor)+offset-Vector2(0,19)
	if b.mode not in ["Strike","Impact"]:
		return
	var heal: bool = b.game.active.member.healing(b.skill)>0
	if b.mode == "Strike":
		if b.attack_style == Motion.Style.REMEDY and b.target != b.game.active:
			var caster := attack_transform(project(b.game.active.pos)+offset,b.game.active.facing)
			Remedy.flight(w,caster,p+Vector2.DOWN*13 if b.reviving else p,b.timer,b.reviving)
		if b.attack_style == Motion.Style.BOW:
			var base := attack_transform(project(b.game.active.pos)+offset,b.game.active.facing)
			Motion.flight_arrow(w,base,p,b.timer)
		if b.attack_style != Motion.Style.OTHER:
			return
		var start := project(b.game.active.pos)+offset-Vector2(0,24)
		var t := clampf((b.timer-0.16)/(Motion.contact(b.attack_style)-0.16),0,1)
		if b.game.distance(b.game.active.pos,b.cursor) > 1:
			if t>0:
				for i in (3 if b.skill == "Volley" else 1):
					var arc := Vector2.UP*(18+i*12)
					var head := start.lerp(p,t)+arc*sin(PI*t)
					var tail := maxf(0,t-0.12)
					w.draw_line(start.lerp(p,tail)+arc*sin(PI*tail),head,GOLD,2)
					w.draw_circle(head,2,Color.WHITE)
		elif t>0:
			var angle := (start-p).angle()
			var trail := PackedVector2Array()
			for j in 13:
				var a := angle+t*3.1-j*0.13-1.0
				trail.append(p+Vector2.RIGHT.rotated(a)*26)
			for j in range(12,-1,-1):
				trail.append(trail[j].lerp(p,0.23*sin(j*PI/12.0)))
			w.draw_colored_polygon(trail,GOLD)
			w.draw_polyline(trail.slice(0,13),Color.WHITE,1.5)
		return
	var t: float = b.timer
	var source := project(b.game.active.pos)+offset
	var axis := (source-Vector2(0,19)).direction_to(p)
	if b.game.missed:
		Reactions.evade(w,p,t,axis)
	elif heal:
		Reactions.leaves(w,p,t,b.reviving)
	else:
		if b.game.critical:
			Reactions.critical_burst(w,p,t,axis)
		Reactions.sparks(w,p,t,axis,b.game.critical or b.skill in ["Shove","Heavy blow","Mountain fist","Palm strike"])
	if b.leveled:
		Reactions.level_up(w,source,t-0.46)
	if b.attack_style == Motion.Style.DUAL and Hip.profile(b.game.active.member.job) == "Kensei":
		if not b.first_result.is_empty() and not b.first_result.miss:
			Dual.flash(w,p,t+b.second_delay,1)
		if not b.game.missed:
			Dual.flash(w,p,t,1 if b.first_result.is_empty() else -1)
	if b.second_delay > 0:
		var old: Dictionary = b.first_result
		if not old.is_empty():
			combat_text.result(w,p,t+b.second_delay,old.amount,old.miss,old.crit,0,-1)
		combat_text.result(w,p,t,b.game.impact_amount,b.game.missed,b.game.critical,0,-1 if old.is_empty() else 1)
		return
	combat_text.draw(w,p,t,b.game)

func foot_depth(b: RefCounted, f: Battle.Fighter) -> float:
	if b.mode == "Walking" and f == b.game.active:
		return path_position(b).y
	if b.mode == "Orient":
		if f == b.formation_pick:
			return project(b.cursor).y
		if f.pos == b.cursor:
			return project(b.formation_pick.pos).y
	return project(f.pos).y

func draw(w: Node2D,b: RefCounted) -> void:
	var g: Battle = b.game
	offset = (Vector2(300+framing,164)-focus*0.70-Vector2(20,135)*0.30).round()
	if terrain.interior:
		if w.opening.speaking:
			offset = Vector2(280,30)
		Inn.draw(w,offset,w.elapsed)
	else:
		backdrop.draw(w,focus,w.elapsed)
	for y in Battle.BOARD.size.y:
		for x in Battle.BOARD.size.x:
			ground(w,Vector2i(x,y))
	for y in Battle.BOARD.size.y:
		for x in Battle.BOARD.size.x:
			highlight(w,b,Vector2i(x,y))
	w.draw_set_transform(Vector2.ZERO)
	if b.mode == "Move" and b.cursor in b.cells:
		for cell in g.path_to(b.cursor):
			w.draw_circle(project(cell)+offset,3,GOLD)
	if b.mode in ["Strike","Impact"]:
		var shade := smoothstep(0,0.22,b.timer) if b.mode == "Strike" else 1.0-smoothstep(0.2,0.75,b.timer)
		w.draw_rect(Rect2(0,0,640,360),Color(Color("102627"),shade*0.45))
	# The model commits the destination before the walk plays. Sort by visible feet.
	var order := g.units.duplicate()
	order.sort_custom(func(left: Battle.Fighter, right: Battle.Fighter) -> bool:
		return foot_depth(b,left) < foot_depth(b,right))
	for f in order:
		fighter(w,b,f)
	if b.mode in ["Briefing","Epilogue"]:
		chapter_card(w,g,b.mode == "Epilogue",b.timer)
		return
	if terrain.interior and w.opening.speaking:
		return
	if b.mode == "Outcome":
		outcome.draw(w,b.timer,g.result == "Victory")
		return
	effects(w,b)
	if b.mode in ["Orient","Facing"]:
		facing_dots(w,b)
		return
	hud(w,b)

func card(w: Node2D,f: Battle.Fighter,x: int, projected := -1) -> void:
	var u := f.member
	var tint := RED if f.enemy else BLUE
	w.panel(Rect2(x,257,222,68))
	w.portraits.draw_face(w,u,Vector2(x+6,263),56,f.enemy,f.hp == 0)
	w.text_at(x+64,276,153,"%s   /   %s" % [u.title,"Rōnin" if terrain.interior and not f.enemy else u.job],12,tint)
	w.text_at(x+64,294,153,"Lv %d    HP %d / %d" % [u.level,f.hp,u.max_hp()],12)
	w.draw_rect(Rect2(x+72,300,136,4),Color("40595b"))
	w.draw_rect(Rect2(x+72,300,136.0*f.hp/u.max_hp(),4),tint)
	if projected >= 0:
		var start := 136.0*mini(projected,f.hp)/u.max_hp()
		var span := 136.0*absi(projected-f.hp)/u.max_hp()
		var color := Color("83f0ad") if projected > f.hp else GOLD
		w.draw_rect(Rect2(x+72+start,299,span,6),color)
		w.text_at(x+64,318,153,"HP  %d  →  %d" % [f.hp,projected],12,color)
	else:
		w.text_at(x+64,318,153,"Speed %d   •   %d EXP" % [u.speed(),u.experience],11)

func confirmation(w: Node2D, choice: int) -> void:
	for i in 2:
		var selected := i == choice
		var x := 240 if selected else 250
		var y := 146+36*i
		var fill: Color = w.PAPER if selected else Color("b6d7d8")
		var box := StyleBoxFlat.new()
		box.bg_color = fill
		box.border_color = w.INK
		box.set_border_width_all(2)
		box.set_corner_radius_all(16)
		w.draw_style_box(box,Rect2(x,y,150,32))
		w.draw_circle(Vector2(x+20,y+16),6,w.INK)
		w.draw_circle(Vector2(x+20,y+16),4,GOLD if selected else fill)
		if selected:
			w.draw_circle(Vector2(x+20,y+16),2,Color("c87124"))
		w.text_at(x+30,y+22,103,["Do it","Cancel"][i],16,w.INK)

func banner(w: Node2D, text: String) -> void:
	w.panel(Rect2(119,9,402,32))
	w.text_at(119,30,402,text,13,GOLD)

func hud(w: Node2D,b: RefCounted) -> void:
	var game: Battle = b.game
	var a := game.active
	var hovered := game.at(b.cursor)
	var hint := "W S   Choose      J   Confirm      K   Back"
	if b.mode == "Walking":
		return
	if b.mode in ["Rival","Strike","Impact"]:
		var caption := a.member.title + "   /   " + ("Red Pine" if a.enemy else "Your house")
		if terrain.interior:
			caption = a.member.title
		if b.mode in ["Strike","Impact"]:
			caption = a.member.title + "    •    " + ("Double Sword" if game.paired(b.skill) else b.skill)
			if b.mode == "Impact" and not terrain.interior and not a.enemy and b.timer >= 0.5:
				caption = "+%d EXP" % game.house.trained(20)
				if b.leveled:
					caption += "    •    Level up!"
		banner(w,caption)
		return
	var predicted := -1
	if b.mode in ["Target","Forecast"] and game.valid(b.skill,hovered):
		predicted = game.projected_hp(b.skill,hovered)
	if b.mode in ["Formation","Orient"]:
		var selected: Battle.Fighter = b.formation_pick if b.formation_pick != null else hovered
		if selected != null:
			card(w,selected,10)
	else:
		card(w,a,10,predicted if hovered == a else -1)
	if b.mode in b.MENUS:
		var list: Array = b.options()
		var top := 320-list.size()*27-35
		w.panel(Rect2(466,top,164,325-top))
		w.text_at(466,top+21,164,b.mode.to_upper(),12,GOLD)
		for i in list.size():
			var y := top+26+27*i
			if b.choice == i:
				w.draw_rect(Rect2(473,y,150,26),Color("38595b"))
				w.text_at(475,y+18,25,"›",17,GOLD)
			var color: Color = GOLD if i == b.choice else w.PAPER
			var label: String = list[i]
			if b.mode == "Items":
				label += "  ×%d" % game.house.stock[label]
			w.text_at(472,y+18,152,label,12 if b.mode == "Items" else 14,color if b.enabled(list[i]) else Color("839492"))
		if b.mode == "Command":
			if game.moved:
				hint = "W S   Select      J   Confirm      K   Undo move"
			else:
				hint = "W S   Select      J   Confirm" + ("      K   Withdraw" if b.can_withdraw else "")
		elif b.mode == "Items":
			banner(w,Battle.Member.Goods.benefit(list[b.choice])+"   •   Range 1")
		elif b.mode == "Techniques":
			var name: String = list[b.choice]
			banner(w,"%s    •    Range %d" % [name,game.reach(name)])
	elif b.mode == "Withdraw":
		banner(w,"Withdraw from battle?")
		hint = "J   Withdraw      K   Resume"
	elif b.mode == "Formation":
		banner(w,"Formation    /    Select a retainer, then a blue tile")
		hint = "WASD   Move     J   Pick     K   Roster     Return   Battle"
		if b.formation_pick != null:
			hint = "WASD   Move     J   Place or swap     K   Cancel"
	else:
		if hovered != null and hovered != a:
			card(w,hovered,408,predicted)
		if b.mode == "Status":
			if hovered != null:
				var u := hovered.member
				banner(w,"%s    ATK %d    DEF %d    Move %d    %s" % [u.title,u.attack(),u.defense(),u.movement(),u.technique()])
			hint = "Hold WASD   Inspect      Q E   Cycle units      K   Back"
		elif b.mode == "Move":
			hint = "WASD   Select blue tile      J   Move      K   Back"
		elif b.mode == "Target":
			banner(w,"%s    •    Range %d" % [b.skill,game.reach(b.skill)])
			hint = "WASD   Aim     Q E   Cycle targets     J   Preview     K   Back"
		elif b.mode == "Forecast":
			var value := game.amount(b.skill,hovered)
			var label := "+%d HP" % value if a.member.healing(b.skill)>0 else "%d damage" % value
			if game.paired(b.skill):
				label = "%d + %d" % [game.hit_amount(b.skill,hovered),game.hit_amount(b.skill,hovered,true)]
			confirmation(w,b.choice)
			w.panel(Rect2(236,257,168,68))
			w.text_at(236,282,168,"Double Sword" if game.paired(b.skill) else b.skill,14,GOLD)
			var forecast := label
			if a.member.healing(b.skill) == 0:
				forecast = "%s   •   %d%% hit" % [label,game.accuracy(b.skill,hovered)]
				w.text_at(236,319,168,("%d%% critical each" if game.paired(b.skill) else "%d%% critical") % Battle.CRITICAL_PERCENT,11,GOLD)
			w.text_at(236,300,168,forecast,12)
			hint = "W S   Choose      J   Confirm      K   Back"
	if b.announcement > 0:
		banner(w,game.objective_text())
	elif b.feedback != "":
		banner(w,b.feedback)
	w.panel(Rect2(572,9,58,32))
	w.text_at(572,30,58,"Water" if terrain.water(b.cursor) else "Ht %d" % terrain.elevation(b.cursor),13,GOLD)
	w.draw_rect(Rect2(0,332,640,28),Color("142932ed"))
	w.text_at(0,351,640,hint,12)

func results(w: Node2D,b: RefCounted) -> void:
	var game: Battle = b.game
	if b.recap >= 0:
		preload("res://recap.gd").draw(w,game,b.recap,b.recap_age)
		return
	var won := game.result == "Victory"
	var t: float = b.timer if game.result != "Withdrawn" else 2.0
	w.draw_rect(Rect2(0,0,640,360),Color(0,0,0,1-smoothstep(0,0.48,t)))
	if t < 0.38:
		return
	var leader: Battle.Fighter = game.units[0]
	for f in game.units:
		if not f.enemy and f.hp>0:
			leader = f
			break
	var top := roundf(13-90*(1-smoothstep(0.38,0.69,t)))
	var speech := StyleBoxFlat.new()
	speech.bg_color = Color("fff0cb")
	speech.border_color = w.INK
	speech.set_border_width_all(3)
	speech.set_corner_radius_all(25)
	w.draw_style_box(speech,Rect2(62,top,516,70))
	w.portraits.draw_face(w,leader.member,Vector2(77,top+7),56,false,not won)
	w.text_at(128,top+25,428,"%s at %s" % [game.result,w.model.location_name(game.region)],17,w.INK)
	var line := "The road ahead is ours. Let’s keep moving."
	if game.result == "Defeat":
		line = "We’ll need time to recover."
	elif not won:
		line = "We’ve broken away from Red Pine."
	elif game.commission != "":
		line = game.commission+" complete    •    +1 "+Battle.House.JOBS[game.commission].bonus
	w.text_at(128,top+49,428,line.left(maxi(0,int((t-0.5)*84))),13,w.INK)
	if t<0.9:
		return
	var y := roundf(94+48*(1-smoothstep(0.9,1.1,t)))
	w.draw_rect(Rect2(62,y,516,252),Color("153659ee"))
	w.draw_rect(Rect2(64,y+2,512,248),Color("ba9458"),false)
	var summary := "%s   /   %d %s   •   +%d House EXP   •   +%d %s" % [
		game.commission if game.commission != "" else "Red Pine House",
		game.turns,"turn" if game.turns == 1 else "turns",game.house_xp,
		game.house_points,"point" if game.house_points == 1 else "points"]
	if game.coins > 0:
		summary += "   •   +%d coins" % game.coins
	w.text_at(70,y+23,500,summary,12,GOLD)
	w.draw_line(Vector2(80,y+34),Vector2(560,y+34),Color("ba9458"))
	for i in game.team.size():
		var unit: Battle.Member = game.team[i]
		var row := y+55+i*21
		var days := game.house.remaining(unit,game.day)
		var status := "Ready" if days == 0 else ("Out 1 day" if days == 1 else "Out %d days" % days)
		w.text_at(76,row,90,unit.title,13)
		w.text_at(166,row,72,"Lv %d" % unit.level,12)
		w.text_at(238,row,80,"+%d EXP" % game.earned_exp[unit],12,BLUE)
		var ap := "%s +%d AP" % [unit.technique(),game.earned_ap[unit]]
		if game.lesson_gains[unit].size() > 1:
			var gains := PackedStringArray()
			for gain in game.lesson_gains[unit].values():
				gains.append("+%d" % gain)
			ap = "  /  ".join(gains)+" AP"
		var learned := PackedStringArray()
		for skill in game.lesson_gains[unit]:
			if game.lesson_gains[unit][skill] > 0 and skill in unit.mastered:
				learned.append(skill)
		if not learned.is_empty():
			ap = "Mastered  "+learned[0] if learned.size() == 1 else "%d skills mastered!" % learned.size()
			w.draw_rect(Rect2(319,row-13,138,17),Color("7e4530"))
		w.text_at(318,row,140,ap,11,GOLD)
		w.text_at(458,row,102,status,12,RED if days else w.PAPER)
	w.draw_line(Vector2(80,y+172),Vector2(560,y+172),Color("ba9458"))
	var recruit := game.house.candidate
	if recruit != null:
		w.portraits.draw_face(w,recruit,Vector2(86,y+183),56)
		w.text_at(146,y+193,414,"%s   /   Lv %d %s wants to join" % [recruit.title,recruit.level,recruit.job],14,GOLD)
		w.text_at(146,y+213,414,"STR %d    AGI %d    DEX %d    INT %d" % [recruit.strength,recruit.agility,recruit.dexterity,recruit.intelligence],12)
		w.text_at(146,y+236,414,"Q   Inspect recruit    E   Team    J   Accept    K   Refuse",12)
	else:
		w.text_at(64,y+215,512,"Q / E   Retainer details        J   Continue",14,GOLD)

func chapter_card(w: Node2D, game: Battle, ending: bool, age: float) -> void:
	var chapter: Dictionary = Battle.House.CHAPTERS[game.commission]
	var lines: Array = chapter.ending if ending else chapter.orders
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(0,0,640,360),Color("10182788"))
	w.panel(Rect2(30,83,580,194))
	w.text_at(30,115,580,game.commission+"    /    "+w.model.location_name(game.region),19,GOLD)
	w.draw_line(Vector2(47,128),Vector2(593,128),Color("ba9458"))
	var face: Battle.Member = game.house.roster[0] if ending else game.leader().member
	w.portraits.draw_face(w,face,Vector2(54,142),80,not ending)
	w.text_at(145,152,442,"Ren" if ending else "Orders from the lord",14,GOLD)
	for i in lines.size():
		w.text_at(145,177+i*21,442,lines[i],13)
	w.text_at(145,222,442,chapter.reward if ending else game.objective_text()+"   •   Gold crest",14,GOLD)
	w.text_at(30,258,580,"J   Return to map" if ending else "J   Formation",13)
	if ending and Battle.House.JOBS[game.commission].event == "Captain":
		promotion(w,age)

func promotion(w: Node2D, age: float) -> void:
	var drop := smoothstep(0.0,0.45,age)
	w.draw_set_transform(Vector2(320,roundf(52*drop)))
	w.draw_rect(Rect2(-30,-50,60,69),w.INK)
	w.draw_rect(Rect2(-28,-50,56,67),Color("205689"))
	for x in [-26,24]:
		w.draw_rect(Rect2(x,-50,2,65),GOLD)
	for y in [-45,-38]:
		w.draw_rect(Rect2(-22,y,44,3),w.PAPER)
	w.draw_circle(Vector2(0,-8),24,w.INK)
	w.draw_circle(Vector2(0,-8),21,GOLD,false,2)
	for i in 6:
		var angle := i*PI/3
		var axis := Vector2.from_angle(angle)
		var center := Vector2(0,-8)
		var p := center+axis*10
		w.draw_colored_polygon([p-axis*6,p+axis.orthogonal()*4,p+axis*8,p-axis.orthogonal()*4],GOLD)
		if age > 0.4 and age < 1.2:
			var t := (age-0.4)/0.8
			var spark := (center+axis*(23+38*t)).round()
			w.draw_rect(Rect2(spark,Vector2(3,3)),Color(GOLD,1.0-t))
	w.draw_circle(Vector2(0,-8),3,w.PAPER)
	w.draw_set_transform(Vector2.ZERO)
