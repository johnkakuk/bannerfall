extends SceneTree

const Member = preload("res://character.gd")

func _init() -> void:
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
	print("Character tests passed")
	quit()
