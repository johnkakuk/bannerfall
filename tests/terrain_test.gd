extends SceneTree
const Battle = preload("res://battle.gd")
const Travel = preload("res://travel.gd")

func _init() -> void:
	var house := Battle.House.new()
	var kinds := {}
	for site in Travel.POINTS.size():
		var game := Battle.new(house,house.roster,0,site)
		var terrain := game.terrain
		kinds[terrain.kind] = true
		for unit in game.units:
			assert(not terrain.water(unit.pos))
		var seen := [Vector2i.ZERO]
		for cell in seen:
			for direction in Battle.DIRECTIONS:
				var next: Vector2i = cell+direction
				if not Battle.BOARD.has_point(next) or next in seen:
					continue
				if terrain.water(next):
					assert(not game.passable(cell,next))
				elif absi(game.elevation(cell)-game.elevation(next)) <= 1:
					seen.append(next)
		for y in 8:
			for x in 9:
				var pos := Vector2i(x,y)
				assert(terrain.cover(pos) in ["g",".","p","b"])
				assert((pos in seen) != terrain.water(pos))
		game.active = game.units.back()
		game.origin = game.active.pos
		var goal := game.enemy_destination()
		assert(goal in game.reachable() and not terrain.water(goal))
	assert(kinds.size() == 5)
	print("Terrain tests passed")
	quit()
