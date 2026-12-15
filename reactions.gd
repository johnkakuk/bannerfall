extends RefCounted

# The game commits HP immediately. Only the bar and pose interpolate.
const STAGGER := 0.15
const FALL := 0.43
const RISE := 0.36
const GOLD := Color("ffcc66")
const JADE := Color("9deeb0")

static func display_hp(before: int, after: int, age: float) -> float:
	return lerpf(before,after,smoothstep(0.06,0.36,age))

static func glint(w: Node2D, at: Vector2, size: float, color: Color) -> void:
	if size < 0.5:
		return
	var p := at.round()
	var dx := Vector2.RIGHT*roundf(size)
	var dy := Vector2.DOWN*roundf(size*1.4)
	w.draw_line(p-dx,p+dx,color)
	w.draw_line(p-dy,p+dy,color)
	w.draw_rect(Rect2(p-Vector2.ONE,Vector2(2,2)),Color.WHITE)

static func sparks(w: Node2D, p: Vector2, age: float, axis: Vector2, heavy: bool) -> void:
	if age > 0.46:
		return
	if age < 0.14:
		var burst := PackedVector2Array()
		for i in 16:
			var radius := (24 if i%2 == 0 else 8)*(1.0-age/0.14)
			burst.append(p+axis.rotated(i*PI/8+0.27)*radius)
		w.draw_colored_polygon(burst,Color("ffcc56"))
		w.draw_circle(p,10*(1.0-age/0.14),Color.WHITE)
	for i in 13:
		var t := age/(0.24+0.05*(i%5))
		if t >= 1:
			continue
		var ray := axis.rotated(i*2.4)
		var drift := axis*age*35+Vector2.DOWN*age*age*108
		var pos := p+drift+ray*(6+(i%4*6+19)*t*(2-t))
		var tail := pos-ray*(1-t)*11
		w.draw_line(tail.round(),pos.round(),Color("db6327"),2)
		w.draw_line(tail.round(),pos.round(),Color("fff19d"))
		if i%3 == 0:
			glint(w,pos,3*(1-t),GOLD)
	if heavy and age < 0.32:
		w.draw_set_transform(p+Vector2(0,17),0,Vector2(1,0.5))
		w.draw_arc(Vector2.ZERO,10+90*age,0,TAU,36,Color(GOLD,1-age/0.32),2)
		w.draw_set_transform(Vector2.ZERO)

static func leaves(w: Node2D, p: Vector2, age: float, revive: bool) -> void:
	for i in (15 if revive else 9):
		var t := (age-i*0.022)/0.59
		if t < 0 or t >= 1:
			continue
		var angle := i*2.4+t*4
		var leaf := p+Vector2(20*cos(angle),20-t*52+6*sin(angle))
		if i%3 == 0:
			glint(w,leaf,5*sin(PI*t),Color("fff5ac"))
		else:
			var vein := Vector2.RIGHT.rotated(angle)*4
			var side := vein.orthogonal()*0.52
			w.draw_colored_polygon([leaf-vein,leaf+side,leaf+vein,leaf-side],Color("438258"))
			w.draw_colored_polygon([leaf-vein,leaf+side,leaf+vein],JADE)

static func level_up(w: Node2D, feet: Vector2, age: float) -> void:
	for i in 12:
		var t := (age-i*0.025)/0.58
		if t < 0 or t >= 1:
			continue
		var a := i*2.4+t*1.5
		var star := feet+Vector2(19*cos(a),7*sin(a)-t*56)
		glint(w,star,4*sin(PI*t),GOLD)

static func evade(w: Node2D, p: Vector2, age: float, axis: Vector2) -> void:
	if age > 0.27:
		return
	for i in 3:
		var t := clampf((age-i*0.03)/0.21,0,1)
		var head := p+axis*(t*42-14)+axis.orthogonal()*(i-1)*5
		w.draw_line(head-axis*15*(1-t),head,Color(Color.WHITE,0.76*sin(PI*t)))

static func critical_burst(w: Node2D, p: Vector2, age: float, axis: Vector2) -> void:
	if age >= 0.38:
		return
	var t := age/0.38
	var wave := 1.0-pow(1.0-t,3)
	for i in 12:
		var ray := axis.rotated(i*TAU/12+0.15)
		var side := ray.orthogonal()*(1-t)*4
		var root := p+ray*(6+wave*28)
		var tip := root+ray*(55 if i%3 == 0 else 32)*(1-t)
		w.draw_colored_polygon([root-side,tip,root+side],Color("e24d24",1-t))
		w.draw_line(root,tip,Color("fff1a3",1-t),2)
		if i%2 == 0:
			glint(w,tip,5*sin(PI*t),GOLD)

static func critical_bubble(w: Node2D, p: Vector2, age: float, axis: Vector2) -> void:
	if age <= 0.05 or age >= 0.88:
		return
	# Pop out beside the damage digits, away from the attacker when space allows.
	var side := 1 if axis.x >= 0 else -1
	if p.x < 150 or p.x > 490:
		side = 1 if p.x < 150 else -1
	var scale := smoothstep(0.05,0.15,age)*(1.0-smoothstep(0.76,0.88,age))
	scale *= 1.0+0.13*sin(PI*clampf((age-0.12)/0.15,0,1))
	var pos := Vector2(p.x+side*82,clampf(p.y-27-age*10,64,327)).round()
	w.draw_set_transform(pos,side*-0.08,Vector2.ONE*scale)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("a4281e")
	box.border_color = GOLD
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.shadow_color = w.INK
	box.shadow_size = 2
	box.shadow_offset = Vector2(0,2)
	w.draw_style_box(box,Rect2(-49,-15,98,30))
	var tip := Vector2(-side*57,22)
	w.draw_colored_polygon([Vector2(-side*42,9),tip,Vector2(-side*19,13)],GOLD)
	w.draw_colored_polygon([Vector2(-side*40,8),tip*0.89,Vector2(-side*20,11)],box.bg_color)
	w.text_at(-49,6,98,"Critical!",17,Color("fff8d2"))
	w.draw_set_transform(Vector2.ZERO)
