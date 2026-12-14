extends RefCounted

const MONTHS = [
	"January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December",
]
const NAMES = [
	"Kyoto", "Osaka", "Nara", "Ōtsu", "Iga",
	"Daisetsu", "Kushiro", "Ishikari", "Tsugaru", "",
	"Akita", "Sendai", "Shinano", "Hida", "Musashi",
	"", "Fuji", "Harima", "Aki", "Kumano",
	"Yoshino", "", "Hakata", "Aso", "Kuma",
	"", "", "Kirishima",
]
const TYPES = [
	"town", "town", "town", "town", "town",
	"mountain", "plains", "river", "plains", "blank",
	"forest", "town", "river", "mountain", "plains",
	"blank", "mountain", "plains", "forest", "forest",
	"river", "blank", "town", "mountain", "river",
	"blank", "blank", "forest",
]
const POINTS = [
	Vector2(250, 793), Vector2(177, 909), Vector2(287, 935), Vector2(364, 764),
	Vector2(400, 888), Vector2(409, 106), Vector2(524, 171), Vector2(351, 207),
	Vector2(333, 333), Vector2(461, 351), Vector2(352, 441), Vector2(481, 472),
	Vector2(305, 550), Vector2(390, 614), Vector2(514, 671), Vector2(215, 625),
	Vector2(531, 806), Vector2(84, 801), Vector2(58, 894), Vector2(342, 1024),
	Vector2(224, 1089), Vector2(99, 1060), Vector2(106, 1171), Vector2(221, 1223),
	Vector2(103, 1307), Vector2(550, 568), Vector2(442, 997), Vector2(205, 1342),
]
const ROADS = [
	[0, 1], [0, 2], [0, 3], [1, 2], [2, 4], [3, 4],
	[5, 6], [5, 7], [6, 7], [7, 8], [8, 9], [8, 10],
	[9, 11], [10, 11], [10, 12], [11, 25], [12, 13], [12, 15],
	[13, 14], [3, 13], [14, 25], [14, 16], [0, 15], [4, 16],
	[15, 17], [1, 17], [17, 18], [18, 21], [2, 19], [19, 26],
	[4, 26], [19, 20], [20, 21], [21, 22], [22, 23], [22, 24],
	[23, 27], [24, 27],
]
const CROSSINGS = [Vector2i(7, 8), Vector2i(18, 21), Vector2i(19, 20), Vector2i(21, 22)]
# Control points run from the lower location index to the higher.
const BENDS = {
	Vector2i(0, 1): [Vector2(242, 825), Vector2(212, 842), Vector2(197, 871), Vector2(195, 895)],
	Vector2i(0, 2): [Vector2(248, 828), Vector2(273, 855), Vector2(279, 890), Vector2(273, 914)],
	Vector2i(0, 3): [Vector2(274, 778), Vector2(303, 785), Vector2(329, 776), Vector2(344, 762)],
	Vector2i(1, 2): [Vector2(204, 907), Vector2(225, 926), Vector2(252, 930), Vector2(271, 925)],
	Vector2i(2, 4): [Vector2(316, 932), Vector2(336, 908), Vector2(364, 900), Vector2(385, 902)],
	Vector2i(3, 4): [Vector2(381, 790), Vector2(374, 822), Vector2(386, 850), Vector2(401, 866)],
	Vector2i(5, 6): [Vector2(440, 113), Vector2(458, 141), Vector2(487, 154), Vector2(509, 154)],
	Vector2i(5, 7): [Vector2(388, 125), Vector2(388, 154), Vector2(371, 177), Vector2(355, 188)],
	Vector2i(6, 7): [Vector2(487, 192), Vector2(444, 179), Vector2(404, 192), Vector2(381, 211)],
	Vector2i(7, 8): [Vector2(356, 237), Vector2(337, 263), Vector2(336, 294), Vector2(343, 314)],
	Vector2i(8, 9): [Vector2(364, 328), Vector2(390, 347), Vector2(421, 348), Vector2(442, 341)],
	Vector2i(8, 10): [Vector2(330, 359), Vector2(347, 381), Vector2(349, 407), Vector2(343, 425)],
	Vector2i(9, 11): [Vector2(457, 380), Vector2(476, 404), Vector2(478, 434), Vector2(471, 454)],
	Vector2i(10, 11): [Vector2(384, 439), Vector2(409, 461), Vector2(440, 465), Vector2(462, 460)],
	Vector2i(10, 12): [Vector2(333, 463), Vector2(336, 492), Vector2(322, 517), Vector2(306, 530)],
	Vector2i(11, 25): [Vector2(490, 499), Vector2(517, 512), Vector2(531, 537), Vector2(534, 557)],
	Vector2i(12, 13): [Vector2(329, 559), Vector2(340, 583), Vector2(362, 596), Vector2(380, 599)],
	Vector2i(12, 15): [Vector2(290, 574), Vector2(261, 579), Vector2(241, 600), Vector2(234, 618)],
	Vector2i(13, 14): [Vector2(423, 618), Vector2(443, 646), Vector2(474, 656), Vector2(497, 655)],
	Vector2i(3, 13): [Vector2(381, 731), Vector2(368, 695), Vector2(378, 660), Vector2(394, 639)],
	Vector2i(14, 25): [Vector2(515, 645), Vector2(535, 626), Vector2(541, 601), Vector2(538, 582)],
	Vector2i(14, 16): [Vector2(508, 703), Vector2(528, 731), Vector2(529, 764), Vector2(521, 785)],
	Vector2i(0, 15): [Vector2(230, 757), Vector2(242, 716), Vector2(230, 676), Vector2(211, 654)],
	Vector2i(4, 16): [Vector2(420, 845), Vector2(451, 818), Vector2(468, 796), Vector2(506, 804)],
	Vector2i(15, 17): [Vector2(193, 669), Vector2(207, 713), Vector2(153, 747), Vector2(112, 757)],
	Vector2i(1, 17): [Vector2(163, 877), Vector2(130, 865), Vector2(110, 837), Vector2(105, 813)],
	Vector2i(17, 18): [Vector2(85, 824), Vector2(68, 842), Vector2(64, 865), Vector2(67, 881)],
	Vector2i(18, 21): [Vector2(79, 929), Vector2(68, 971), Vector2(82, 1010), Vector2(102, 1031)],
	Vector2i(2, 19): [Vector2(306, 952), Vector2(307, 978), Vector2(323, 998), Vector2(338, 1007)],
	Vector2i(19, 26): [Vector2(366, 1007), Vector2(378, 987), Vector2(402, 982), Vector2(422, 993)],
	Vector2i(4, 26): [Vector2(402, 916), Vector2(424, 935), Vector2(432, 962), Vector2(429, 982)],
	Vector2i(19, 20): [Vector2(320, 1047), Vector2(286, 1048), Vector2(259, 1066), Vector2(247, 1085)],
	Vector2i(20, 21): [Vector2(193, 1091), Vector2(169, 1070), Vector2(138, 1066), Vector2(117, 1072)],
	Vector2i(21, 22): [Vector2(109, 1085), Vector2(97, 1110), Vector2(101, 1137), Vector2(111, 1153)],
	Vector2i(22, 23): [Vector2(136, 1175), Vector2(155, 1200), Vector2(184, 1210), Vector2(206, 1208)],
	Vector2i(22, 24): [Vector2(96, 1202), Vector2(111, 1232), Vector2(107, 1265), Vector2(96, 1285)],
	Vector2i(23, 27): [Vector2(209, 1249), Vector2(220, 1277), Vector2(213, 1305), Vector2(201, 1322)],
	Vector2i(24, 27): [Vector2(129, 1308), Vector2(147, 1328), Vector2(173, 1334), Vector2(191, 1331)],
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

func location_name(index: int) -> String:
	return NAMES[index] if NAMES[index] != "" else "Unmarked site"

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

func caret_anchor(index: int) -> Vector2:
	var height := 5 if TYPES[index] == "blank" else 12
	if index == current:
		height = 43
	return POINTS[index] - Vector2(0, height)

func nearby_location(position: Vector2) -> int:
	var nearest := -1
	var best := 28.0 * 28.0
	for i in range(POINTS.size()):
		var distance := position.distance_squared_to(caret_anchor(i))
		if distance < best:
			best = distance
			nearest = i
	return nearest

func depart() -> void:
	if cursor >= 0:
		remaining = route(current, cursor)

func arrive() -> void:
	if not remaining.is_empty():
		current = remaining.pop_front()
		days += 1

func calendar(offset := 0) -> String:
	var date := Time.get_date_dict_from_unix_time(Time.get_unix_time_from_datetime_string("1573-06-01T00:00:00") + (days + offset) * 86400)
	return "%s %d" % [MONTHS[date.month - 1], date.day]
