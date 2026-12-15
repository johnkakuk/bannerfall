extends SceneTree

const House = preload("res://house.gd")
const Battle = preload("res://battle.gd")
const Field = preload("res://battlefield.gd")
const Member = Battle.Member
const Roster = preload("res://roster.gd")

func _init() -> void:
	for action in preload("res://world.gd").BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	check_turn()
	check_training()
	check_rolls()
	for job in Member.SWORD_JOBS:
		check_timing(job)
		check_arcs(job)
	print("Double Sword tests passed")
	quit()

func choose(menu: Roster, tab: int, label: String) -> void:
	menu.tab = tab
	menu.row = menu.options().find(label)
	assert(menu.row >= 0)
	var event := InputEventAction.new()
	event.action = "accept_trip"
	event.pressed = true
	menu.handle(event)

func check_training() -> void:
	var h := House.new()
	var u := h.roster[0]
	var menu := Roster.new(h)
	assert(not u.select_passive(Member.DOUBLE) and not u.equip_sword("Katana",true))
	assert(u.change_job("Scout",[]))
	u.gain_ap(100)
	assert(u.equip("Fox mask"))
	u.gain_ap(100)
	assert(u.change_job("Shinobi",[]))
	choose(menu,2,"Crow cloak")
	u.intelligence = 5
	h.mission(0,100,[u])
	assert(u.progress[Member.DOUBLE] == 125 and not u.select_passive(Member.DOUBLE))
	h.mission(0,300,[u])
	assert(u.mastered[Member.DOUBLE] == "Shinobi" and not u.select_secondary(Member.DOUBLE))
	assert(u.select_passive(Member.DOUBLE) and u.dual())
	assert(u.select_passive(""))
	choose(menu,1,"Archer")
	assert(not u.select_passive(Member.DOUBLE))
	choose(menu,1,"Ashigaru")
	choose(menu,3,"Ambush")
	var speed := u.speed()
	var defense := u.defense()
	var attack := u.attack()
	choose(menu,3,Member.DOUBLE)
	assert(u.secondary == "Ambush" and u.dual() and u.speed() == speed)
	assert(u.defense() == defense+1 and u.attack(true) == attack-1)
	choose(menu,2,"Main / Wakizashi")
	choose(menu,2,"Off / Katana")
	assert(u.attack() == attack-1 and u.attack(true) == attack)
	h.mission(0,20,[u])
	assert(u.progress.Shove == 25 and u.progress["Heavy blow"] == 25)
	choose(menu,3,"Passive / None")
	assert(not u.dual() and u.off_sword == "" and u.secondary == "Ambush")
	assert(u.change_job("Archer",[]) and u.main_sword == "")

func check_rolls() -> void:
	var combinations := {}
	for seed_value in 350:
		var h := House.new()
		h.rng.seed = 11
		var u := Member.new("Rolls","Ashigaru",h.rng)
		u.mastered[Member.DOUBLE] = "Shinobi"
		u.select_passive(Member.DOUBLE)
		var g := Battle.new(h,[u],0,0)
		var victim := g.units[1]
		victim.pos = Vector2i(2,3)
		victim.member.strength = 16
		victim.member.agility = 12
		victim.hp = victim.member.max_hp()
		var hp := victim.hp
		var prediction := g.projected_hp("Attack",victim)
		var first := g.hit_amount("Attack",victim)
		var second := g.hit_amount("Attack",victim,true)
		assert(prediction == hp-first-second)
		h.rng.seed = seed_value
		assert(g.begin_action("Attack",victim))
		var one := "M" if g.missed else ("C" if g.critical else "H")
		assert(g.follow_up == victim and u.experience == 0)
		g.complete_pair()
		var two := "M" if g.missed else ("C" if g.critical else "H")
		combinations[one+two] = true
		assert(u.experience == 20 and g.follow_up == null and g.acted)
		if one+two == "HH":
			assert(victim.hp == prediction)
		if one+two == "CC":
			assert(hp-victim.hp == roundi(first*1.5)+roundi(second*1.5))
	assert(combinations.size() == 9)

func check_timing(job: String) -> void:
	var h := House.new()
	h.rng.seed = 140
	var u := Member.new("Test",job,h.rng)
	u.mastered[Member.DOUBLE] = "Shinobi"
	u.select_passive(Member.DOUBLE)
	u.dexterity = 20
	var g := Battle.new(h,[u],0,0)
	var f := Field.new(g)
	var victim := g.units[1]
	victim.pos = Vector2i(2,3)
	victim.member.strength = 22
	victim.hp = victim.member.max_hp()
	f.target = victim
	f.skill = "Attack"
	f.windup()
	assert(f.attack_style == Field.Motion.Style.DUAL)
	f.update(0.39)
	assert(f.mode == "Impact" and g.follow_up == victim and f.first_result.is_empty())
	var hp := victim.hp
	f.update(f.second_delay+0.001)
	assert(g.follow_up == null and victim.hp < hp and not f.first_result.is_empty())
	assert(g.earned_exp[u] == 20 and not g.resolve("Attack",victim))
	g.acted = false
	victim.hp = victim.member.max_hp()
	assert(not g.paired(u.technique()))
	assert(Field.Motion.style(job,u.technique(),true) == Field.Motion.Style.DUAL)
	assert(g.resolve(u.technique(),victim) and g.follow_up == null)
	g.acted = false
	victim.pos = Vector2i(2,3) # Shove moved the test target.
	victim.hp = 1
	assert(g.resolve("Attack",victim) and g.follow_up == null and g.result == "Victory")
	assert(g.earned_exp[u] == 60 and g.lesson_gains[u].size() == 2)
	for value in g.lesson_gains[u].values():
		assert(value > 0)

func check_arcs(job: String) -> void:
	const Dual = preload("res://dual_motion.gd")
	var span := Dual.half_sweep(job)
	for side in [-1,1]:
		for slope in [-0.75,0.0,0.75]:
			var aim := Vector2(1,slope).normalized()
			var high := Dual.pose(side,-span,aim,job,Dual.ART)
			var contact := Dual.pose(side,0,aim,job,Dual.ART)
			var low := Dual.pose(side,span,aim,job,Dual.ART)
			assert((high*Dual.ART.tip).y < -30)
			assert((high*Dual.ART.grip).y < (contact*Dual.ART.grip).y)
			assert((contact*Dual.ART.grip).y < (low*Dual.ART.grip).y)
			assert((high*Dual.ART.tip).y < (contact*Dual.ART.tip).y)
			assert((low*Dual.ART.tip).y < 24)
			assert(high.x.cross(contact.x) > 0 and contact.x.cross(low.x) > 0)

func check_turn() -> void:
	const Dual = preload("res://dual_motion.gd")
	assert(Dual.altitude(-0.38) == 0 and Dual.altitude(-0.15) == 31)
	assert(Dual.altitude(0.0) == 0 and Dual.altitude(0.12) == 0)
	for dir: Vector2i in Battle.DIRECTIONS:
		var seen := {}
		for tick in 24:
			var heading := Dual.turn(dir,-0.30+tick/100.0)
			assert(heading in Battle.DIRECTIONS)
			seen[heading] = true
		assert(seen.size() == 4)
		assert(Dual.turn(dir,-Dual.half_sweep("Kensei")) == dir)
		assert(Dual.turn(dir,0.0) == dir)
