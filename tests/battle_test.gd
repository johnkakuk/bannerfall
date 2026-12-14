extends SceneTree

const Battle = preload("res://battle.gd")
const House = preload("res://house.gd")

func _init() -> void:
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
