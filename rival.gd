extends RefCounted

const Travel = preload("res://travel.gd")
const Retainer = preload("res://retainer.gd")
const Hip = Retainer.Hip
const Motion = preload("res://attack_motion.gd")
const KATANA = preload("res://art/battle/gear/sword.tres")
const DURATION := 3.35
const BURST := 0.96
const HOLD_CHANCE := 0.25

class Party:
	var site: int
	var goal: int
	var feet: Vector2
	var heading := Vector2i.DOWN

	const FACINGS := {Vector2i.RIGHT:1,Vector2i.DOWN:3,Vector2i.LEFT:5,Vector2i.UP:7}

	func _init(start: int) -> void:
		site = start
		goal = site
		feet = Travel.POINTS[site]

var parties: Array[Party] = []
var opponent: Party
var engaged: bool:
	get: return opponent != null
var origin := 0
var timer := 0.0
var rng := RandomNumberGenerator.new()
var lettering := preload("res://combat_text.gd").new()
var hero_side := -1

func challenge(map: Travel) -> void:
	if not parties.is_empty():
		parties.clear()
		return
	var target := map.adjacent(map.current)[0] as int
	if map.cursor >= 0 and map.cursor != map.current:
		target = map.route(map.current,map.cursor)[0]
	for neighbor in map.adjacent(target):
		if neighbor != map.current:
			parties.append(Party.new(neighbor))
			break
	# Keep the other patrols outside the first encounter, on separate roads.
	for site in [5,27,14,18,10]:
		if parties.size() == 3:
			break
		if site != parties[0].site and map.route(map.current,site).size() >= 3:
			parties.append(Party.new(site))

func plan(map: Travel) -> void:
	if map.remaining.is_empty():
		return
	origin = map.current
	var destination: int = map.remaining.front()
	# Reserve origins for the entire day, then claim each goal once. No
	# party can take the reverse edge or end on another patrol's tile.
	var reserved := {map.current:true}
	for party in parties:
		reserved[party.site] = true
	for party in parties:
		party.goal = party.site
		if rng.randf() < HOLD_CHANCE:
			continue
		# Prefer pursuit, but take another road if the direct route is blocked.
		var best := Travel.POINTS.size()
		for neighbor in map.adjacent(party.site):
			if reserved.has(neighbor):
				continue
			var days := map.route(neighbor,destination).size()
			if days < best:
				party.goal = neighbor
				best = days
		reserved[party.goal] = true

func walk(map: Travel, progress: float) -> void:
	for party in parties:
		if party.site == party.goal:
			continue
		var next := map.road_position(party.site,party.goal,progress)
		var delta := next-party.feet
		if delta.length_squared() > 0.0001:
			party.heading = Vector2i.RIGHT if delta.x >= 0 else Vector2i.DOWN
			if delta.y < 0:
				party.heading = Vector2i.UP if delta.x >= 0 else Vector2i.LEFT
		party.feet = next

func arrive(map: Travel) -> void:
	for party in parties:
		var start := party.site
		party.site = party.goal
		party.feet = Travel.POINTS[party.site]
		if party.site == map.current:
			opponent = party
			hero_side = -1 if Travel.POINTS[origin].x < Travel.POINTS[start].x else 1
			map.remaining.clear()
			map.cursor = map.current
			timer = 0.0
	if not map.remaining.is_empty():
		plan(map)

func clear() -> void:
	if engaged:
		parties.erase(opponent)
		opponent = null
	timer = 0.0

func draw(w: Node2D, scroll: Vector2) -> void:
	for party in parties:
		if party == opponent:
			continue
		var p := party.feet.round()-scroll
		if p.y < -4 or p.y > 414:
			continue
		var stride := Retainer.cycle(w.elapsed,party.site != party.goal and w.progress > 0)
		var facing: int = Party.FACINGS[party.heading]
		var waist := p-Vector2.DOWN*Retainer.Gait.torso_lift(stride,false)
		var mount := Hip.mount(waist,facing,stride,party.site != party.goal)
		if Hip.behind(facing):
			Hip.draw(w,mount,KATANA,false,facing)
			Hip.resting_hand(w,mount,facing,true)
		w.portraits.draw(w,"Ashigaru",true,p,party.heading,stride,0,false,facing)
		Hip.sash(w,waist,facing,"Ashigaru",Retainer.Gait.pose(stride,false))
		if not Hip.behind(facing):
			Hip.draw(w,mount,KATANA,false,facing)
			Hip.resting_hand(w,mount,facing,true)
		w.draw_set_transform(Vector2.ZERO)
	if engaged:
		face_off(w,opponent.feet.round()-scroll)

func face_off(w: Node2D, center: Vector2) -> void:
	var split := smoothstep(0,0.27,timer)
	var brace := smoothstep(0.19,0.40,timer)
	var space := roundf(30*split-6*brace)
	var hop := roundf(9*sin(PI*split))
	for enemy in [false,true]:
		var side := -hero_side if enemy else hero_side
		var feet := center+Vector2(side*space,0)
		w.draw_set_transform(feet,0,Vector2(1,0.32))
		w.draw_circle(Vector2.ZERO,14,Color("211c2a77"))
		var base := Transform2D(Vector2.RIGHT*(-side),Vector2.DOWN,feet-Vector2(0,21+hop))
		var frame: Texture2D = w.portraits.pose("Ashigaru",true) if enemy else w.retainer.frames[5]
		var stance: Texture2D = w.portraits.march.Ashigaru[2][1] if enemy else w.retainer.march[1][1]
		var lean := Vector2(2,2)*brace
		var cloth := Hip.Outfit.new("Ashigaru",enemy)
		var far := Vector2(8,6).lerp(Vector2(14,-6),brace).round()
		var near := Vector2(-6,6).lerp(Vector2(1,-3),brace).round()
		var art: Hip.Art = KATANA if enemy else w.house.roster[0].sword_art()
		var facing := 1 if side < 0 else 3
		var mount := Hip.mount(feet-Vector2.DOWN*hop,facing)
		if art and Hip.behind(facing):
			Hip.draw(w,mount,art,false,facing)
		Motion.arm(w,base,Vector2(5,0),far,cloth)
		Motion.body(w,base,frame,stance,lean.round(),Color.WHITE,facing,true)
		if art and not Hip.behind(facing):
			Hip.draw(w,mount,art,false,facing)
		Motion.arm(w,base,Vector2(-5,0),near,cloth)
		for hand in [far,near]:
			Motion.stamp(w,base,Motion.HAND,hand,0)
	w.draw_set_transform(Vector2.ZERO)
	var title := Vector2(clampf(center.x,85,555),maxf(35,center.y-78))
	if timer >= BURST:
		burst(w,title)
	lettering.line(w,"Battle!",title,Color("fb5339"),(timer-0.38)*0.65,true)
	w.draw_rect(Rect2(0,0,640,360),Color(0,0,0,smoothstep(DURATION-0.38,DURATION,timer)))

func burst(w: Node2D, center: Vector2) -> void:
	var age := timer-BURST
	var zoom := smoothstep(0,0.08,age)+0.15*sin(PI*clampf(age/0.19,0,1))
	if zoom < 0.01:
		return
	for layer in 3:
		var points := PackedVector2Array()
		for i in 48:
			var ray := Vector2.from_angle(TAU*i/48)
			var radius := 1.0 if i%2 else 1.19+0.18*sin(i*19.3)
			points.append(center+ray*Vector2(58-2*layer,23-2*layer)*radius*zoom)
		w.draw_colored_polygon(points,[Color("241625"),Color("f5a43d"),Color("fff5d5")][layer])
