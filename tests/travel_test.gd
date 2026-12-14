extends SceneTree
const Travel = preload("res://travel.gd")

func _init() -> void:
	var world := Travel.new()
	assert(world.calendar() == "1573 · 06 · 01")
	for i in range(5):
		for j in range(5):
			world.current = i
			world.cursor = j
			var before := world.days
			world.depart()
			var expected := 0 if i == j else (1 if j in world.adjacent(i) else 2)
			assert(world.remaining.size() == expected)
			while not world.remaining.is_empty():
				assert(world.remaining.front() in world.adjacent(world.current))
				world.arrive()
			assert(world.current == j and world.days == before + expected)
	world.days = 30
	assert(world.calendar() == "1573 · 07 · 01")
	print("Travel tests passed")
	quit()
