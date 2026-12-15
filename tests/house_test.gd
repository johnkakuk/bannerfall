extends SceneTree

const House = preload("res://house.gd")

func _init() -> void:
	var h := House.new()
	h.rng.seed = 8
	assert(h.roster.size() == 6)
	var hero := h.roster[0]
	h.finish([hero], [hero], 4, false, 0)
	assert(h.remaining(hero, 6) == 5 and h.points == 0)
	h.ranks.Medicine = 9
	h.finish([hero], [], 7, true, 1)
	assert(h.invest("Medicine") and h.remaining(hero, 7) == 3)
	assert(h.remaining(hero, 10) == 0)
	assert(not h.eligible(2, {"Stewardship":2}))
	h.mission(50, 20, [hero], "Stewardship")
	assert(h.eligible(2, {"Stewardship":2}) and h.points == 1)
	h.ranks.Training = 20
	assert(h.cost("Training") == 2 and not h.invest("Training"))
	h.mission(20000, 100, [hero])
	assert(h.level == 99 and h.invest("Training"))
	for i in 50:
		h.candidate = h.recruit(i)
		assert(h.candidate.job not in hero.MILESTONES)
		assert(h.candidate.secondary in h.candidate.mastered)
		assert(h.candidate.secondary != h.candidate.technique())
		assert(h.candidate.missing(h.candidate.job, []) == "")
		h.decide(i % 2 == 0)
	assert(h.roster.size() == 31)
	print("House tests passed")
	quit()
