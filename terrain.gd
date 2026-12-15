extends RefCounted

const Travel = preload("res://travel.gd")
enum Kind { TOWN, PASS, GROVE, MEADOW, FORD }
# Rows run along the southeast axis. Digits are heights. A tilde is deep
# water, with dry crossing tiles left open in the same column.
const HEIGHTS := {
	Kind.TOWN: ["333322222","333322222","222222222","111111122",
		"111111122","111111122","000001122","000001122"],
	Kind.PASS: ["233444432","223444322","122343221","112232111",
		"111222111","001121100","001232100","012343210"],
	Kind.GROVE: ["222211122","222111222","211102222","110001112",
		"100011111","111122211","221122221","222111111"],
	Kind.MEADOW: ["111100011","111000111","110001111","100011111",
		"100111001","101110001","111100011","111100111"],
	Kind.FORD: ["221~~1122","211~~1112","111111112","1111~1111",
		"111~~1111","211111112","211~11112","221~~1122"]
}
# Soil, grass, paving and wooden bridge decks.
const COVER := {
	Kind.TOWN: ["ggggp.ggg","ggggp.ggg","....p.ggg","ppppppppp",
		"ppppppppp","gg..ggggg","gg..ggggg","gg..ggggg"],
	Kind.PASS: ["gg....ggg","g...p..gg","g..ppp..g","..pp.pp..",
		"ppp...ppp","g..ppp..g","gg..p..gg","ggg...ggg"],
	Kind.GROVE: ["gggg..ggg","ggg..gggg","gg..ggggg","g..gggggg",
		"..ggg....","g....gggg","ggggggggg","ggggggggg"],
	Kind.MEADOW: ["gggg..ggg","ggg..gggg","gg..ggggg","...gggggg",
		"gg...gggg","gggg...gg","gggggg...","ggggggggg"],
	Kind.FORD: ["gg....ggg","gg....ggg","..bbbb...","ggg...ggg",
		"gg....ggg","..bbbb...","gg....ggg","gg....ggg"]
}
var kind := Kind.TOWN
var interior := false

func _init(site: int) -> void:
	if site == -1:
		interior = true
		return
	match Travel.TYPES[site]:
		"mountain": kind = Kind.PASS
		"forest": kind = Kind.GROVE
		"plains","blank": kind = Kind.MEADOW
		"river": kind = Kind.FORD
		"town":
			if Travel.NAMES[site] == "Ōtsu":
				kind = Kind.FORD
			elif Travel.NAMES[site] == "Iga":
				kind = Kind.GROVE

func water(cell: Vector2i) -> bool:
	return HEIGHTS[kind][cell.y][cell.x] == "~"

func elevation(cell: Vector2i) -> int:
	if interior:
		return 0
	return 0 if water(cell) else int(HEIGHTS[kind][cell.y][cell.x])

func cover(cell: Vector2i) -> String:
	return COVER[kind][cell.y][cell.x]
