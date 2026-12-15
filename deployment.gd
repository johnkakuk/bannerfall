extends RefCounted

const Hip = preload("res://hip_art.gd")
const House = preload("res://house.gd")
var team: Array = []
var candidates: Array[House.Member]
var index := 0
var commission := ""
var limit: int
var house: House
var day: int
const Battle = preload("res://battle.gd")
var setup: Battle.Setup

func _init(owner: House, today: int, cap: int, scenario := Battle.Setup.NORMAL) -> void:
	setup = scenario
	house = owner
	day = today
	limit = cap
	candidates = house.roster.slice(1,1+cap) if setup == Battle.Setup.DUEL else house.roster
	for u in candidates:
		if team.size() < limit and not house.away(u) and house.remaining(u,day) == 0:
			team.append(u)

func handle(event: InputEvent) -> void:
	if setup == Battle.Setup.DUEL:
		var member := candidates[index]
		for action in ["pan_north","pan_south","west","east"]:
			if not event.is_action_pressed(action):
				continue
			var off: bool = action in ["west","east"]
			if off and not member.dual():
				return
			var items := member.available_swords()
			var delta := 1 if action in ["pan_south","east"] else -1
			var current := member.off_sword if off else member.main_sword
			member.equip_sword(items[posmod(items.find(current)+delta,items.size())],off)
			return
	if setup in [Battle.Setup.QUICK_WIN,Battle.Setup.QUICK_DEFEAT] and (event.is_action_pressed("pan_north") or event.is_action_pressed("pan_south")):
		setup = Battle.Setup.QUICK_WIN if setup == Battle.Setup.QUICK_DEFEAT else Battle.Setup.QUICK_DEFEAT
	if event.is_action_pressed("north"):
		index = posmod(index-1,candidates.size())
	if event.is_action_pressed("south"):
		index = (index+1) % candidates.size()
	if event.is_action_pressed("accept_trip"):
		var unit := candidates[index]
		if unit in team:
			team.erase(unit)
		elif team.size() < limit and not house.away(unit) and house.remaining(unit,day) == 0:
			team.append(unit)

func draw(w: Node2D) -> void:
	var selected := candidates[index]
	w.panel(Rect2(28,18,584,324))
	w.text_at(50,50,194,commission if commission != "" else "Choose retainers",18,w.GOLD)
	w.text_at(406,49,181,"%d / %d deployed" % [team.size(),limit],14,w.GOLD)
	w.draw_line(Vector2(48,61),Vector2(592,61),Color("ba9458"))
	w.portraits.draw_face(w,selected,Vector2(54,78),128,false,house.remaining(selected,day)>0)
	w.text_at(38,229,161,selected.title,16,w.GOLD)
	w.text_at(38,249,161,"HP %d    Speed %d" % [selected.max_hp(),selected.speed()],12)
	w.text_at(38,269,161,selected.technique(),13)
	w.draw_line(Vector2(204,73),Vector2(204,284),Color("876d49"))
	var start := clampi(index-4,0,maxi(0,candidates.size()-8))
	for i in range(start,mini(start+8,candidates.size())):
		var u := candidates[i]
		var y := 91 + (i-start)*25
		if i == index:
			w.draw_rect(Rect2(217,y-17,377,23),Color("395451"))
			w.draw_rect(Rect2(217,y-17,3,23),w.GOLD)
		draw_member(w,u,237,y)
		w.text_at(249,y,79,u.title)
		w.text_at(329,y,110,u.job,12)
		w.text_at(439,y,54,"Lv %d" % u.level,12)
		var days := house.remaining(u,day)
		var status := "Selected" if u in team else "Available"
		if house.away(u):
			status = "Dispatched"
		elif days > 0:
			status = "Out %d days" % days
		w.text_at(493,y,98,status,12,w.GOLD if u in team else w.PAPER)
	if w.rival.engaged and house.ranks.Espionage >= 3:
		var names := house.company_jobs(w.rival.opponent.company,maxi(1,team.size()-1))
		w.text_at(217,278,377,"  /  ".join(names),11,w.GOLD)
	elif setup == Battle.Setup.DUEL:
		var loadout := "Q E   Main   /   "+selected.main_sword
		if selected.dual():
			loadout += "      A D   Off   /   "+selected.off_sword
		w.text_at(217,272,377,loadout,13,w.GOLD)
	elif setup != Battle.Setup.NORMAL:
		var mode := "Quick defeat   •   Allies at 1 HP" if setup == Battle.Setup.QUICK_DEFEAT else "Quick win   •   Rivals at 1 HP"
		w.text_at(217,272,377,"Q / E     " + mode,13,w.GOLD)
	w.draw_line(Vector2(48,295),Vector2(592,295),Color("ba9458"))
	var hint := "Return   Formation" if not team.is_empty() else "Choose a unit"
	if setup != Battle.Setup.NORMAL:
		hint += "      K   Back"
		if setup != Battle.Setup.DUEL:
			hint += "      C   Campaign"
	w.text_at(28,322,584,"W S   Browse      J   Toggle      %s" % hint,12)

static func draw_member(w: Node2D, u: House.Member, x: int, y: int) -> void:
	var icon: Texture2D = w.retainer.frames[0] if u == w.house.roster[0] else w.portraits.pose(u.job)
	var width := roundi(23.0*icon.get_width()/icon.get_height())
	w.draw_texture_rect(icon,Rect2(x-width/2,y-18,width,23),false)
	if u.dual():
		preload("res://dual_motion.gd").rest(w,Vector2(x-1,y+4),1,0,false,u,false,0.43)
	elif Hip.carries(u.job):
		var miniature := Transform2D(0,Vector2(x-1,y+4)).scaled_local(Vector2(0.48,0.48))
		Hip.draw(w,miniature*Hip.mount(Vector2.ZERO,2 if u == w.house.roster[0] else 3),u.sword_art())
