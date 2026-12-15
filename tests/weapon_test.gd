extends SceneTree

const Deployment = preload("res://deployment.gd")
const Member = preload("res://character.gd")
const Signature = preload("res://signature_motion.gd")
const Dual = preload("res://dual_motion.gd")

func _init() -> void:
	for action in preload("res://world.gd").BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	check_art()
	for job in Member.SWORD_JOBS:
		check_pairs(job)
	check_training()
	print("Weapon tests passed")
	quit()

func check_art() -> void:
	var width := 0
	var sheath_width := 0
	for key in ["Tanto","Wakizashi","Katana","Dai-katana"]:
		var item: Member.Weapon = Member.SWORDS[key]
		assert(item.title == key)
		var art := item.art
		assert(art.sprite.get_width() > width and art.sheath.get_width() > sheath_width)
		width = art.sprite.get_width()
		sheath_width = art.sheath.get_width()
		for anchor in [art.tip,art.grip,art.second_grip,art.collar]:
			assert(Rect2(Vector2.ZERO,art.sprite.get_size()).has_point(anchor))
		assert(Rect2(Vector2.ZERO,art.sheath.get_size()).has_point(art.sheath_origin))
		for time in [0.0,Signature.GUIDE,Signature.DOCK,Signature.CLOSED]:
			var pose := Signature.kensei_pose(Vector2.RIGHT,time,art)
			var anchor := art.collar if time in [0.0,Signature.CLOSED] else Signature.guide_point(time,art)
			assert((pose*anchor).is_equal_approx(Signature.sheath_anchor(time)))

func check_pairs(job: String) -> void:
	var unit := Member.new("Tester",job,RandomNumberGenerator.new())
	var speed := unit.speed()
	assert(unit.main_sword == "Katana" and not unit.sword(true))
	assert(not unit.equip_sword("Tanto",true))
	unit.mastered[Member.DOUBLE] = "Shinobi"
	assert(unit.select_passive(Member.DOUBLE))
	assert(unit.available_swords().size() == 4)
	for main in unit.available_swords():
		for off in unit.available_swords():
			assert(unit.equip_sword(main,false) and unit.equip_sword(off,true))
			assert(unit.speed() == speed and unit.dual())
			assert(unit.defense() == unit.strength+unit.agility+unit.sword().defense_bonus+unit.sword(true).defense_bonus)
			for side in [1,-1]:
				var art := unit.sword_art(side < 0)
				assert(art == Member.SWORDS[main if side > 0 else off].art)
				var pose := Dual.pose(side,0,Vector2.RIGHT,job,art)
				assert(is_equal_approx((pose*art.grip).distance_to(pose*art.tip),art.grip.distance_to(art.tip)))
				assert(unit.attack(side < 0) == unit.strength*2+unit.agility+unit.dexterity+unit.sword(side < 0).attack_bonus)
			unit.progress.clear()
			unit.intelligence = 10
			unit.gain_ap(10)
			for item in [main,off]:
				assert(unit.progress[unit.sword_skill(item)] == 15)
	assert(unit.change_job("Archer",[]))
	assert(unit.available_swords().is_empty() and not unit.sword() and not unit.sword(true))

func check_training() -> void:
	var house := Deployment.House.new()
	var unit := Member.new("Tester","Scout",house.rng)
	house.roster[1] = unit
	var menu := Deployment.new(house,0,1,Deployment.Battle.Setup.DUEL)
	unit.mastered[Member.DOUBLE] = "Shinobi"
	unit.select_passive(Member.DOUBLE)
	for action in ["pan_south","west"]:
		var event := InputEventAction.new()
		event.pressed = true
		event.action = action
		menu.handle(event)
	assert(unit.main_sword == "Dai-katana" and unit.off_sword == "Tanto")
