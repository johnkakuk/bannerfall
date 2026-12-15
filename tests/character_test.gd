extends SceneTree

const Member = preload("res://character.gd")

func _init() -> void:
	var guide := preload("res://job_guide.gd")
	for job in Member.PROFILES:
		assert(guide.lessons(job).size() == (3 if job == "Shinobi" else 2))
		assert((guide.chapter(job) != "") == (job in Member.MILESTONES))
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	for job in Member.PROFILES:
		var unit := Member.new("Test", job, rng)
		var base: Vector4i = Member.PROFILES[job]
		var stats := Vector4i(unit.strength, unit.agility, unit.dexterity, unit.intelligence)
		for i in 4:
			assert(absi(stats[i] - base[i]) <= 1)
		var hp := unit.max_hp()
		unit.gain_exp(10123)
		assert(unit.level == 102 and unit.experience == 23 and unit.max_hp() > hp)
		assert(unit.strength + unit.agility + unit.dexterity + unit.intelligence == stats.x + stats.y + stats.z + stats.w + 303)
	var hero := Member.new("Hero", "Ashigaru", rng)
	assert(hero.change_job("Scout", []))
	assert(not hero.change_job("Samurai", []) and hero.job == "Scout")
	hero.mastered = {"a":"Ashigaru", "b":"Ashigaru", "c":"Samurai", "d":"Monk"}
	assert(hero.change_job("Samurai", []))
	assert(not hero.change_job("Kensei", ["First school"]))
	hero.mastered["e"] = "Warrior Monk"
	assert(not hero.change_job("Kensei", []))
	assert(hero.change_job("Kensei", ["First school"]))
	assert(hero.mastered.size() == 5)
	var learner := Member.new("New", "Herbalist", rng)
	learner.intelligence = 5
	learner.gain_ap(20)
	assert(learner.progress.Poultice == 25 and learner.healing("Poultice") == 23)
	learner.intelligence = 10
	learner.gain_ap(20)
	assert(learner.progress.Poultice == 55 and learner.healing("Poultice") == 38)
	assert(not learner.select_secondary("Poultice") and not learner.equip("Iron sash"))
	assert(learner.equip("Silk roll"))
	learner.gain_ap(100)
	assert(not learner.change_job("Physician", []))
	assert(learner.equip("Herb pouch"))
	learner.gain_ap(30)
	assert(learner.change_job("Physician", []) and learner.select_secondary("Revive"))
	assert(learner.technique() == "Treatment" and learner.secondary == "Revive")
	print("Character tests passed")
	quit()
