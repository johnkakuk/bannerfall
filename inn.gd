extends RefCounted

# The projecting edges of each wall follow the same 2:1 grid as the floor.
const DARK := Color("291922")
const GOLD := Color("f9bf67")
const PLANK := [Color("ad6740"),Color("b47042"),Color("9e5e3e"),Color("ae6843")]

static func draw(w: Node2D, offset: Vector2, time: float) -> void:
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(0,0,640,360),Color("1e141e"))
	for side in [-1,1]:
		for bay in 5:
			var base := offset+Vector2(side*bay*80,40*bay-20)
			var t := Transform2D(Vector2(side,0.5),Vector2.DOWN,base)
			w.draw_set_transform_matrix(t)
			w.draw_rect(Rect2(0,-145,81,146),Color("683429"))
			w.draw_rect(Rect2(3,-111,76,80),Color("b85f39"))
			for col in 5:
				for row in 6:
					var heat := 1.0-absf(col-2)*0.08-absf(row-3)*0.07
					w.draw_rect(Rect2(7+14*col,-105+12*row,13,11),Color("ffcf7c")*Color(heat,heat,heat))
			for i in 10:
				w.draw_rect(Rect2(i*8,-26,7,24),Color("452229"))
			for y in [-115,-32,-7]:
				w.draw_rect(Rect2(0,y,81,7),DARK)
				w.draw_rect(Rect2(0,y,81,1),Color("b66839"))
			w.draw_rect(Rect2(-5,-147,10,147),DARK)
			w.draw_rect(Rect2(-3,-147,2,144),Color("89452f"))
			if bay%2 == 1:
				for i in 4:
					var cloth := Color("292841") if i%2 else Color("333453")
					w.draw_rect(Rect2(6+i*17,-112,16,47+i%2*3),cloth)
					w.draw_rect(Rect2(6+i*17,-72,16,2),GOLD)
				w.draw_circle(Vector2(40,-91),11,GOLD,false,2)
				w.draw_rect(Rect2(33,-93,14,4),GOLD)
			var p := base+Vector2(5*side,-68)
			w.draw_set_transform(p)
			w.draw_line(Vector2(0,-48),Vector2.ZERO,DARK,2)
			for j in 5:
				w.draw_circle(Vector2.ZERO,18+j*9,Color(1,0.48,0.14,0.05+0.01*sin(3*time+bay)))
			w.draw_rect(Rect2(-7,-20,14,42),DARK)
			for i in 17:
				var span := 11-absf(i-8)*absf(i-8)/14.0
				w.draw_rect(Rect2(-roundf(span),-17+2*i,roundf(span)*2,2),Color("e05732") if i%2 else Color("ff8850"))
			w.draw_rect(Rect2(-4,-14,7,28),Color("ffd980"))
			w.draw_rect(Rect2(-1,-8,2,16),DARK)
			for y in [-5,1,5]:
				w.draw_rect(Rect2(-4,y,8,2),DARK)

static func floor_tile(w: Node2D, cell: Vector2i, point: Vector2) -> void:
	var t := Transform2D(Vector2(1,0.5),Vector2(-1,0.5),point-Vector2(0,20))
	w.draw_set_transform_matrix(t)
	var rug := cell.x in [3,4,5] and cell.y in [2,3,4,5]
	for i in 4:
		var grain := (cell.x*7+cell.y*19+i*11)%4
		var dye: Color = PLANK[grain]
		if rug:
			dye = Color("9b4530") if i%2 else Color("a34a32")
		w.draw_rect(Rect2(0,i*10,40,10),dye)
		w.draw_rect(Rect2(0,i*10,40,1),Color("39182155"))
		for j in 3:
			w.draw_rect(Rect2((grain*7+j*11)%24,i*10+2+j*2,8+grain*2,1),Color("ffd38b28"))
	if rug:
		for x in [0,36]:
			if cell.x == (3 if x == 0 else 5):
				w.draw_rect(Rect2(x,0,4,40),GOLD)
		for y in [0,36]:
			if cell.y == (2 if y == 0 else 5):
				w.draw_rect(Rect2(0,y,40,4),GOLD)
		w.draw_polyline([Vector2(20,10),Vector2(30,20),Vector2(20,30),Vector2(10,20),Vector2(20,10)],Color("ef9456"),2)
	if cell.x == 0 or cell.y == 0:
		w.draw_rect(Rect2(0,0,40,40),Color("35102755"))
	w.draw_rect(Rect2(0,0,40,40),Color("401c2355"),false,1)
