extends RefCounted

const TOWNS = ["Kyoto", "Osaka", "Nara", "Ōtsu", "Iga"]
const POINTS = [Vector2(264, 114), Vector2(154, 224), Vector2(310, 258), Vector2(421, 91), Vector2(494, 211)]
const ROADS = [[0, 1], [0, 2], [0, 3], [1, 2], [2, 4], [3, 4]]
var current := 0
var cursor := 0
var days := 0
var remaining: Array = []

func adjacent(i: int) -> Array:
	var result := []
	for edge in ROADS:
		if i in edge:
			result.append(edge[1] if edge[0] == i else edge[0])
	return result

func route(start: int, goal: int) -> Array:
	var queue := [[start]]
	var seen := [start]
	while not queue.is_empty():
		var path: Array = queue.pop_front()
		var last: int = path.back()
		if last == goal:
			return path.slice(1)
		for neighbor in adjacent(last):
			if neighbor not in seen:
				seen.append(neighbor)
				queue.append(path + [neighbor])
	return []

func navigate(direction: Vector2) -> void:
	var best := 0.0
	var choice := cursor
	for neighbor in adjacent(cursor):
		var delta: Vector2 = POINTS[neighbor] - POINTS[cursor]
		var score := direction.dot(delta.normalized())
		if score > best:
			best = score
			choice = neighbor
	cursor = choice

func depart() -> void:
	remaining = route(current, cursor)

func arrive() -> void:
	if not remaining.is_empty():
		current = remaining.pop_front()
		days += 1

func calendar() -> String:
	var date := Time.get_date_dict_from_unix_time(Time.get_unix_time_from_datetime_string("1573-06-01T00:00:00") + days * 86400)
	return "%04d · %02d · %02d" % [date.year, date.month, date.day]
