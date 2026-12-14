extends RefCounted

const TOWNS = ["Kyoto", "Osaka", "Nara", "Ōtsu", "Iga"]
const POINTS = [Vector2(264, 114), Vector2(154, 224), Vector2(310, 258), Vector2(421, 91), Vector2(494, 211)]
const ROADS = [[0, 1], [0, 2], [0, 3], [1, 2], [2, 4], [3, 4]]
# Intermediate landmarks in map pixels, from the lower town index to the higher.
const BENDS = {
	Vector2i(0, 1): [Vector2(222, 125), Vector2(210, 151), Vector2(178, 163), Vector2(177, 195)],
	Vector2i(0, 2): [Vector2(288, 146), Vector2(279, 175), Vector2(303, 203), Vector2(298, 229)],
	Vector2i(0, 3): [Vector2(298, 97), Vector2(330, 104), Vector2(368, 82), Vector2(393, 88)],
	Vector2i(1, 2): [Vector2(193, 224), Vector2(211, 242), Vector2(249, 239), Vector2(271, 255)],
	Vector2i(2, 4): [Vector2(355, 254), Vector2(377, 232), Vector2(414, 237), Vector2(446, 211)],
	Vector2i(3, 4): [Vector2(426, 120), Vector2(458, 139), Vector2(459, 168), Vector2(485, 182)],
}
var roads: Dictionary = {}

var current := 0
var cursor := 0
var days := 0
var remaining: Array = []

func _init() -> void:
	for edge in ROADS:
		var key := Vector2i(edge[0], edge[1])
		var points: Array = [POINTS[key.x]] + BENDS[key] + [POINTS[key.y]]
		var curve := Curve2D.new()
		curve.bake_interval = 2.0
		for i in range(points.size()):
			var tangent := Vector2.ZERO
			if i > 0 and i < points.size() - 1:
				tangent = (points[i + 1] - points[i - 1]) / 6.0
			curve.add_point(points[i], -tangent, tangent)
		roads[key] = curve

func road(a: int, b: int) -> Curve2D:
	return roads[Vector2i(mini(a, b), maxi(a, b))]

func road_position(a: int, b: int, fraction: float) -> Vector2:
	var curve := road(a, b)
	var t := fraction if a < b else 1.0 - fraction
	return curve.sample_baked(curve.get_baked_length() * t)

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
