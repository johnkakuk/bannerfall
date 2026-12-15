extends RefCounted

# Price, affected attribute, bonus, brocade and embroidery.
const ITEMS := {
	"Crane cord": [45,"HP",12,"853a33","ffe29a"],
	"Pine seal": [60,"DEF",3,"23594c","b9ecac"],
	"Fox knot": [75,"Evasion",5,"aa5331","fff3ce"],
	"Falcon eye": [80,"Accuracy",6,"2e5575","b0ebf1"],
	"Tiger crest": [95,"ATK",4,"935622","ffdc67"],
	"Wind bell": [125,"Speed",2,"534876","f3cafe"],
	"Jade turtle": [190,"DEF",6,"146456","afffd5"],
	"Daybreak": [260,"ATK",8,"8d222d","ffef86"]
}

const RANK := {"Jade turtle":2,"Daybreak":4}

static func benefit(item: String) -> String:
	return "+%d %s" % [ITEMS[item][2],ITEMS[item][1]]

static func icon(w: Node2D, item: String, at: Vector2, scale: int) -> void:
	var cloth := Color(ITEMS[item][3])
	var trim := Color(ITEMS[item][4])
	var ink := Color("191421")
	w.draw_set_transform(at,0,Vector2.ONE*scale)
	w.draw_polyline([Vector2(-3,-5),Vector2(0,-9),Vector2(3,-5)],trim,1)
	w.draw_rect(Rect2(-7,-5,14,14),ink)
	w.draw_rect(Rect2(-6,-6,12,14),cloth)
	w.draw_rect(Rect2(-5,-5,10,12),trim,false,1)
	w.draw_rect(Rect2(-6,-4,12,2),ink)
	w.draw_line(Vector2(-5,-4),Vector2(5,-4),trim)
	w.draw_rect(Rect2(-1,-5,2,3),trim)
	var patterns := ["10001/01010/00100/01110/00100","00100/01110/00100/11111/00100",
		"10001/11011/10101/01110/00100","00100/01110/11011/01110/00100",
		"10101/11111/00100/01110/10001","00100/01110/01110/11111/00100",
		"10101/01110/11111/01110/10001","00100/10101/01110/11111/00000"]
	var rows: PackedStringArray = patterns[ITEMS.keys().find(item)].split("/")
	for y in 5:
		for x in 5:
			if rows[y][x] == "1":
				w.draw_rect(Rect2(x-2,y,1,1),trim)
	w.draw_set_transform(Vector2.ZERO)
