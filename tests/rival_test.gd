extends SceneTree

const Rival = preload("res://rival.gd")
const Travel = Rival.Travel

func _init() -> void:
	var map := Travel.new()
	var rivals := Rival.new()
	rivals.rng.seed = 82
	map.cursor = 3
	map.depart()
	var scout := Rival.Party.new(4)
	rivals.parties.append(scout)
	var waits := 0
	for i in 4000:
		rivals.plan(map)
		if scout.goal == scout.site:
			waits += 1
			rivals.walk(map,0.5)
			assert(scout.feet == Travel.POINTS[4])
		else:
			assert(scout.goal == 3)
	assert(waits > 900 and waits < 1100)
	# Entering a waiting party's site must also start the same face-off.
	map.cursor = 4
	map.depart()
	map.arrive()
	rivals.parties = [scout]
	for attempt in 100:
		rivals.plan(map)
		assert(scout.goal != map.current)
		if scout.goal == scout.site:
			break
	map.arrive()
	rivals.arrive(map)
	assert(rivals.engaged and rivals.opponent == scout)
	rivals.clear()
	assert(not rivals.engaged and rivals.parties.is_empty())
	for edge in Travel.ROADS:
		for direction in 2:
			map.current = edge[direction]
			map.cursor = edge[1-direction]
			map.depart()
			rivals.challenge(map)
			assert(rivals.parties.size() == 3)
			for i in 8:
				rivals.plan(map)
				var claimed := {}
				for party in rivals.parties:
					assert(party.goal != map.current and not claimed.has(party.goal))
					claimed[party.goal] = true
					assert(party.goal == party.site or party.goal in map.adjacent(party.site))
					for other in rivals.parties:
						assert(party == other or party.goal != other.site)
				rivals.walk(map,1.0)
				map.arrive()
				rivals.arrive(map)
				if rivals.engaged:
					rivals.clear()
					assert(rivals.parties.size() == 2)
					break
				map.cursor = edge[(i+direction)%2]
				map.depart()
			rivals.parties.clear()
	print("Rival tests passed, waits per 4000 uncontested turns = ",waits)
	quit()
