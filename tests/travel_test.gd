extends SceneTree
const Travel = preload("res://travel.gd")

func _init() -> void:
	var world := Travel.new()
	for edge in Travel.ROADS:
		var a: int = edge[0]
		var b: int = edge[1]
		var curve := world.road(a, b)
		assert(world.road_position(a, b, 0.0).is_equal_approx(Travel.POINTS[a]))
		assert(world.road_position(a, b, 1.0).is_equal_approx(Travel.POINTS[b]))
		var max_bend := 0.0
		for step in range(101):
			var t := step / 100.0
			var pos := world.road_position(a, b, t)
			assert(pos.distance_to(world.road_position(b, a, 1.0 - t)) < 0.01)
			assert(pos.distance_to(curve.get_closest_point(pos)) < 0.01)
			var straight := Geometry2D.get_closest_point_to_segment(pos, Travel.POINTS[a], Travel.POINTS[b])
			max_bend = maxf(max_bend, pos.distance_to(straight))
		assert(max_bend > 5.0)
	assert(world.calendar() == "1573 · 06 · 01")
	# Compute independent shortest distances for every pair.
	var n := Travel.POINTS.size()
	var distances := []
	for i in range(n):
		var row := []
		for j in range(n):
			row.append(0 if i == j else (1 if j in world.adjacent(i) else n))
		distances.append(row)
	for k in range(n):
		for i in range(n):
			for j in range(n):
				distances[i][j] = mini(distances[i][j], distances[i][k] + distances[k][j])
	for i in range(n):
		var reachable := []
		for direction in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			world.cursor = i
			world.navigate(direction)
			reachable.append(world.cursor)
		for neighbor in world.adjacent(i):
			assert(neighbor in reachable)
		for j in range(n):
			world.current = i
			world.cursor = j
			var before := world.days
			world.depart()
			var expected: int = distances[i][j]
			assert(expected < n)
			assert(world.remaining.size() == expected)
			while not world.remaining.is_empty():
				assert(world.remaining.front() in world.adjacent(world.current))
				world.arrive()
			assert(world.current == j and world.days == before + expected)
	world.days = 30
	assert(world.calendar() == "1573 · 07 · 01")
	print("Travel tests passed")
	quit()
