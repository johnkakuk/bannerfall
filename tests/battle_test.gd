extends SceneTree

const Battle = preload("res://battle.gd")
const House = preload("res://house.gd")

func _init() -> void:
	check_criticals()
	check_passage()
	var h := House.new()
	h.rng.seed = 17
	var hero := h.roster[0]
	hero.agility = 40
	hero.strength = 100
	hero.mastered["Revive"] = "Herbalist"
	hero.select_secondary("Revive")
	var b := Battle.new(h,h.roster.slice(0,2),0,0)
	assert(not b.move(Vector2i(1,4)) and not b.move(Vector2i(-1,2)))
	assert(b.move(b.origin))
	b.units[1].hp = 0
	var healing := b.projected_hp("Revive",b.units[1])
	assert(b.act("Revive",b.units[1]))
	assert(healing == b.units[1].hp)
	assert(b.units[1].hp > 0 and hero.experience == 20)
	for step in 100:
		if b.result != "":
			break
		if b.active.enemy:
			b.enemy_turn()
		else:
			if b.active.member == hero:
				b.move(Vector2i(4,3))
			if not b.moved:
				b.move(b.origin)
			if not b.act("Attack",b.units.back()):
				b.act("Wait",b.active)
	assert(b.result == "Victory" and h.points == 1)
	assert(h.injured.is_empty() and hero.progress.Shove > 0)
	b.finish("Victory")
	assert(h.points == 1)
	var loss := Battle.new(h,[h.roster[1]],10,2)
	loss.units[0].hp = 1
	for step in 80:
		if loss.result != "":
			break
		if loss.active.enemy:
			loss.enemy_turn()
		else:
			loss.move(loss.origin)
			loss.act("Wait",loss.active)
	assert(loss.result == "Defeat" and h.remaining(h.roster[1],10) == 7)
	assert(h.points == 1)
	var duel := Battle.new(h,[hero],0,0)
	var defender := duel.units[1]
	defender.pos = Vector2i(2,3)
	defender.member.agility = 50
	defender.hp = 1
	assert(duel.projected_hp("Attack",defender) == 0 and defender.hp == 1)
	var hp := 50000
	defender.hp = hp
	for trial in 100:
		defender.facing = Vector2i.RIGHT
		duel.acted = false
		duel.resolve("Shove",defender)
		if duel.missed:
			break
		defender.hp = hp
		defender.pos = Vector2i(2,3)
	assert(duel.missed and defender.hp == hp and defender.pos == Vector2i(2,3))
	assert(defender.facing == Vector2i.LEFT)
	for start in Battle.DIRECTIONS:
		for facing in Battle.DIRECTIONS:
			var view := preload("res://combat_view.gd")
			assert(view.spin(start,facing,0.0) == start)
			assert(view.spin(start,facing,0.5) == facing)
	print("Battle tests passed")
	quit()

func check_passage() -> void:
	for rival in [false,true]:
		var h := House.new()
		var b := Battle.new(h,h.roster.slice(0,3),0,0,Battle.Setup.QUICK_WIN)
		b.active = b.units[3 if rival else 0]
		b.origin = Vector2i(1,3)
		b.active.pos = b.origin
		b.active.member.agility = 5
		var middle := Vector2i(2,3)
		var end := Vector2i(3,3)
		var blocker := b.units[4 if rival else 1]
		blocker.pos = middle
		for ally in [true,false]:
			blocker.enemy = rival if ally else not rival
			for down in [false,true]:
				blocker.hp = 0 if down else 1
				assert(middle not in b.reachable() and not b.move(middle))
				if ally or down:
					assert(b.path_to(end) == [b.origin,middle,end])
					assert(b.move(end) and b.at(middle) == blocker)
					b.undo()
				else:
					assert(b.path_to(end).is_empty())
		if not rival:
			var target := b.units[3]
			target.pos = middle
			blocker.pos = end
			b.active.member.dexterity = 60
			target.hp = 200
			assert(b.resolve("Shove",target) and not b.missed)
			assert(target.pos == middle and blocker.pos == end)
		if rival:
			# Melee AI must cross the first ally, then stop short of the second.
			b.units[0].pos = Vector2i(6,3)
			b.units[1].hp = 0
			b.units[2].hp = 0
			blocker.enemy = true
			blocker.hp = 1
			b.units[5].pos = Vector2i(4,3)
			assert(b.enemy_destination() == end)
			assert(b.move(b.enemy_destination()))

func check_criticals() -> void:
	var h := House.new()
	var b := Battle.new(h,[h.roster[0]],0,0)
	var target := b.units[0]
	b.active = b.units[1]
	b.active.pos = target.pos+Vector2i.RIGHT
	h.rng.seed = 328
	var rolls := RandomNumberGenerator.new()
	rolls.state = h.rng.state
	var criticals := 0
	var misses := 0
	for i in 500:
		target.hp = 500
		b.acted = false
		var normal := b.amount("Attack",target)
		assert(b.projected_hp("Attack",target) == 500-normal)
		assert(h.rng.state == rolls.state)
		var miss := rolls.randi_range(1,100) > b.accuracy("Attack",target)
		var crit := not miss and rolls.randi_range(1,100) <= 10
		assert(b.resolve("Attack",target))
		assert(b.missed == miss and b.critical == crit)
		assert(h.rng.state == rolls.state)
		assert(b.impact_amount == target.hp-500 and b.impact_loot == 0)
		assert(target.hp == 500-(0 if miss else (roundi(normal*1.5) if crit else normal)))
		criticals += int(crit)
		misses += int(miss)
	assert(criticals > 0 and misses > 0)
	var healer := Battle.new(h,[h.roster[3]],0,0)
	healer.active.hp = 1
	healer.critical = true
	var before := h.rng.state
	assert(healer.resolve("Poultice",healer.active))
	assert(healer.impact_amount == healer.active.hp-1)
	assert(not healer.critical and h.rng.state == before)
