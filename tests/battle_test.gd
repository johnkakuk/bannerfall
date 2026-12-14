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
	assert(not b.move(Vector2i(1,3)) and not b.move(Vector2i(-1,2)))
	assert(b.move(b.origin))
	b.units[1].hp = 0
	assert(b.act("Revive",b.units[1]))
	assert(b.units[1].hp > 0 and hero.experience == 20)
	for step in 100:
		if b.result != "":
			break
		if b.active.enemy:
			b.enemy_turn()
		else:
			if b.active.member == hero:
				b.move(Vector2i(5,2))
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
	print("Battle tests passed")
	quit()
