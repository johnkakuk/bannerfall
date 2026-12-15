extends RefCounted

const Travel = preload("res://travel.gd")
const Retainer = preload("res://retainer.gd")
const Hip = Retainer.Hip
const Motion = preload("res://attack_motion.gd")
const KATANA = preload("res://art/battle/gear/sword.tres")
const DURATION := 3.35
const BURST := 0.96
const HOLD_CHANCE := 0.33
const SPAWN_SECONDS := 0.56
const MIN_DAYS := 10
const MAX_DAYS := 15

class Party:
	var company := 0
	var expires_on: int
	var presence := 0.0
	var site: int
	var goal: int
	var feet: Vector2
	var heading := Vector2i.DOWN

	const FACINGS := {Vector2i.RIGHT:1,Vector2i.DOWN:3,Vector2i.LEFT:5,Vector2i.UP:7}

	func _init(start: int, expiry := MAX_DAYS) -> void:
		company = (start+expiry)%3
		expires_on = expiry
		site = start
		goal = site
		feet = Travel.POINTS[site]

var parties: Array[Party] = []
# Departing sprites no longer claim roads or trigger combat.
var leaving: Array[Party] = []
var opponent: Party
var engaged: bool:
	get: return opponent != null
var origin := 0
var timer := 0.0
var rng := RandomNumberGenerator.new()
var lettering := preload("res://combat_text.gd").new()
var hero_side := -1

func spawn(site: int, day: int) -> void:
	parties.append(Party.new(site,day+rng.randi_range(MIN_DAYS,MAX_DAYS)))

func expire(day: int, all := false) -> void:
	for party in parties.duplicate():
		if party != opponent and (all or day >= party.expires_on):
			parties.erase(party)
			if party.presence > 0:
				leaving.append(party)

func update(delta: float) -> void:
	for party in parties:
		party.presence = minf(1.0,party.presence+delta/SPAWN_SECONDS)
	for i in range(leaving.size()-1,-1,-1):
		var party := leaving[i]
		party.presence -= delta/SPAWN_SECONDS
		if party.presence <= 0:
			leaving.remove_at(i)

func reinforce(map: Travel, held: Array) -> void:
	if parties.size() >= 3:
		return
	var occupied := [map.current]
	for party in parties + leaving:
		occupied.append(party.site)
		occupied.append(party.goal)
	var sites := []
	for site in Travel.POINTS.size():
		if site not in held and site not in occupied and map.route(map.current,site).size() in [2,3,4]:
			sites.append(site)
	if not sites.is_empty():
		spawn(sites[rng.randi_range(0,sites.size()-1)],map.days)

func challenge(map: Travel, held: Array = []) -> void:
	if not parties.is_empty():
		expire(map.days,true)
		return
	if not leaving.is_empty():
		return
	var target := map.adjacent(map.current)[0] as int
	if map.cursor >= 0 and map.cursor != map.current:
		target = map.route(map.current,map.cursor)[0]
	for neighbor in map.adjacent(target):
		if neighbor != map.current and neighbor not in held:
			spawn(neighbor,map.days)
			break
	if parties.is_empty():
		reinforce(map,held)
		if parties.is_empty():
			return
	# Keep the other patrols outside the first encounter, on separate roads.
	for site in [5,27,14,18,10]:
		if parties.size() == 3:
			break
		if site not in held and site != parties[0].site and map.route(map.current,site).size() >= 3:
			spawn(site,map.days)

func plan(map: Travel) -> void:
	if map.remaining.is_empty():
		return
	plan_day(map,map.remaining.front())

func plan_day(map: Travel, destination: int) -> void:
	origin = map.current
	# Reserve origins for the entire day, then claim each goal once. No
	# party can take the reverse edge or end on another patrol's tile.
	var reserved := {}
	# A resting party has no outbound road to reserve.
	if destination != map.current:
		reserved[map.current] = true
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
	expire(map.days)
	if not map.remaining.is_empty():
		plan(map)

func clear() -> void:
	if engaged:
		parties.erase(opponent)
		opponent = null
	timer = 0.0

# A ring of dust parts around the landing sprite. Expiry runs the same
# timeline backward, including the hop and flecks of gold.
func dust(w: Node2D, feet: Vector2, t: float) -> void:
	var swell := smoothstep(0,0.28,t)*(1-smoothstep(0.32,0.92,t))
	for i in 10:
		var angle := TAU*i/10.0
		var spread := smoothstep(0.22,1,t)
		var p := feet+Vector2(0,-19-10*spread)+Vector2.from_angle(angle)*Vector2(8+24*spread,14+6*spread)
		var radius := roundf((12+i%3)*swell)
		if radius > 0:
			w.draw_circle(p.round(),radius,Color("6a4130"))
			w.draw_circle(p.round()+Vector2.UP,radius-1,Color("dba765"))
			w.draw_circle(p.round()+Vector2.UP*2,radius*0.72,Color("fff0bc"))
		var spark := feet+Vector2(0,-18)+Vector2.from_angle(angle+0.4*t)*Vector2(38,42)*t
		var size := roundf(3*sin(PI*t))
		if size > 0:
			w.draw_rect(Rect2(spark.round(),Vector2(size,size)),Color("ffdc79"))

func draw(w: Node2D, scroll: Vector2) -> void:
	for party in parties + leaving:
		if party == opponent:
			continue
		var p: Vector2 = party.feet.round()-scroll
		if p.y < -20 or p.y > 434:
			continue
		var t: float = party.presence
		if t < 0.28:
			dust(w,p,t)
			continue
		var ground := p
		p.y -= roundf(11*sin(PI*smoothstep(0.28,0.92,t)))
		var stride := Retainer.cycle(w.elapsed,party.site != party.goal and (w.progress > 0 or w.nights > 0))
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
		if t < 1.0:
			dust(w,ground,t)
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
