extends RefCounted

const Battle = preload("res://battle.gd")
const STEP := 0.16 / 0.75
const BLUE := Color("88ceff")
const RED := Color("ff9381")
const GOLD := Color("ffdd80")
const TILE := [Vector2(-40,0),Vector2(0,-20),Vector2(40,0),Vector2(0,20)]
var rng := RandomNumberGenerator.new()
var framing := -78.0
var focus := Vector2.ZERO
var offset := Vector2.ZERO
var sprite := preload("res://retainer.gd").new()

func project(cell: Vector2i) -> Vector2:
	return Vector2(40*(cell.x-cell.y),20*(cell.x+cell.y)-10*Battle.elevation(cell))

func path_position(b: RefCounted) -> Vector2:
	var step := minf(b.timer/STEP,b.route.size()-1)
	var n := floori(step)
	return project(b.route[n]).lerp(project(b.route[mini(n+1,b.route.size()-1)]),step-n)

func track(b: RefCounted, delta: float) -> void:
	var aim := project(b.cursor)
	if b.mode == "Walking":
		aim = path_position(b)
	elif b.mode in ["Forecast","Strike","Impact"]:
		aim = aim.lerp(project(b.game.active.pos),0.4)
	framing = lerpf(framing,-78.0 if b.mode in b.MENUS else 0.0,1.0-exp(-10*delta))
	focus = focus.lerp(aim,1.0-exp(-10*delta))

func landscape(w: Node2D) -> void:
	w.draw_set_transform(Vector2.ZERO)
	for i in 90:
		w.draw_rect(Rect2(0,i*4,640,4),Color("e3aa76").lerp(Color("ffedba"),minf(i/39.0,1.0)))
	w.draw_circle(Vector2(526,59),33,Color("ffebbb"))
	for layer in 3:
		var ridge := PackedVector2Array([Vector2(0,360)])
		for i in 81:
			var y := 81 + 48*layer + 27*sin(0.16*i+layer*4) + 11*cos(0.33*i) + 5*sin(3*i)
			ridge.append(Vector2(i*8,y))
		ridge.append(Vector2(640,360))
		w.draw_colored_polygon(ridge,[Color("bc9b76"),Color("818776"),Color("496563")][layer])
		if layer == 2:
			for i in 80:
				var p := ridge[i+1]
				var h := 12+9*sin(i*5.7)
				w.draw_colored_polygon([p+Vector2(-9,10),p+Vector2(0,-h),p+Vector2(9,10)],Color("496563"))
	for i in 18:
		w.draw_rect(Rect2(0,210+i*9,640,9),Color("496563").lerp(Color("263f44"),i/18.0))

func ground(w: Node2D, cell: Vector2i) -> void:
	var height := Battle.elevation(cell)
	var seed_value := cell.x*47 + cell.y*83
	rng.seed = 12000 + seed_value
	var grass := height == 3 or (cell.y >= 5 and cell.x > 3) or (cell.x>=6 and cell.y<3) or (cell.x<2 and cell.y>=4)
	var color := Color("89974e") if grass else Color("c2a26f")
	if height == 0:
		color = Color("939956")
	color = color.lightened((seed_value%5)*0.025)
	var p := project(cell)+offset
	w.draw_set_transform(p)
	for side in 2:
		var direction := Vector2i.DOWN if side == 0 else Vector2i.RIGHT
		var lower := Battle.elevation(cell+direction) if Battle.BOARD.has_point(cell+direction) else -2
		var edge: Vector2 = TILE[side*2]
		for level in range(height-lower):
			for brick in 4:
				var a := edge.lerp(TILE[3],brick/4.0)+Vector2(0,level*10)
				var d := (Vector2(TILE[3])-edge)*0.25
				var stone := Color("826b50") if side else Color("9c865f")
				stone = stone.lightened(posmod(seed_value+brick*3+level,5)*0.036)
				w.draw_colored_polygon([a,a+d,a+d+Vector2(0,11),a+Vector2(0,11)],stone)
				w.draw_line(a,a+Vector2(0,10),Color("604c3d88"))
				w.draw_line(a,a+d,Color("594633"))
	w.draw_colored_polygon(TILE,color)
	for i in 4:
		w.draw_line(TILE[i],TILE[(i+1)%4],Color("79593266") if i>=2 else Color("fff5b566"))
	for i in 42:
		var v := Vector2(rng.randi_range(-16,16),rng.randi_range(-16,16))
		var t := Vector2(v.x-v.y,(v.x+v.y)*0.5)
		if not grass and i < 7:
			var span := rng.randi_range(3,7)
			w.draw_line(t+Vector2.DOWN,t+Vector2(span,1),Color("75563488"),3)
			w.draw_line(t,t+Vector2(span,0),Color("ecd09a"),3)
		elif grass and i%5 == 0:
			for blade in [-2,0,2]:
				var end := t+Vector2(blade,-rng.randi_range(2,6))
				w.draw_line(t,end,Color("43582d"),2)
				w.draw_line(t+Vector2.RIGHT,end+Vector2.RIGHT,Color("d1ca6e"))
			if i == 0:
				w.draw_circle(t+Vector2.UP*5,2,Color("ffe9b6"))
		else:
			w.draw_line(t,t+Vector2(i%4+1,1),Color("635b3555") if i%2 else Color("fff5ba88"))

func highlight(w: Node2D,b: RefCounted,cell: Vector2i) -> void:
	var g: Battle = b.game
	var glow := Color.TRANSPARENT
	if (b.mode == "Move" and cell in b.cells) or (b.mode in ["Formation","Orient"] and cell.x<=1):
		glow = Color("298afb")
	elif b.mode == "Target" and g.distance(g.active.pos,cell)<=g.reach(b.skill):
		glow = Color("42b896") if g.active.member.healing(b.skill)>0 else Color("ce5336")
	w.draw_set_transform(project(cell)+offset)
	if glow.a > 0:
		w.draw_colored_polygon(TILE,Color(glow,0.68))
		for i in 4:
			w.draw_line(TILE[i],TILE[(i+1)%4],glow.lightened(0.46),1)
		if b.mode == "Target" and g.valid(b.skill,g.at(cell)):
			w.draw_colored_polygon(TILE,Color(glow,0.76))
	if cell == b.cursor and b.mode not in ["Walking","Strike","Impact"]:
		for i in 4:
			for j in [-1,1]:
				var start: Vector2 = TILE[i]*0.88
				var end := start.lerp(TILE[posmod(i+j,4)]*0.88,0.38)
				w.draw_line(start,end,Color("81461e"),5)
				w.draw_line(start,end,GOLD,3)

func fighter(w: Node2D,b: RefCounted,f: Battle.Fighter) -> void:
	var active: bool = f == b.game.active and b.mode not in ["Formation","Orient"]
	var orienting: bool = b.mode == "Orient" and f == b.formation_pick
	var p := project(f.pos)+offset
	if orienting:
		p = project(b.cursor)+offset
	elif b.mode == "Orient" and f.pos == b.cursor:
		p = project(b.formation_pick.pos)+offset
	var dir := f.facing
	var tint := RED if f.enemy else BLUE
	sprite.distance = 0
	if active and b.mode == "Walking":
		p = path_position(b)+offset
		var n := floori(b.timer/STEP)
		if n+1 < b.route.size():
			dir = b.route[n+1]-b.route[n]
		sprite.distance = b.timer*195
	if orienting or (active and b.mode == "Facing"):
		dir = b.pending_facing
	if active and b.mode == "Strike":
		p += p.direction_to(project(b.cursor)+offset)*sin(b.timer*PI/0.40)*14
	if f == b.target and b.mode == "Impact" and b.timer < 0.35:
		p.x += 4*sin(b.timer*52)
		tint = Color.WHITE
	w.draw_set_transform(Vector2.ZERO)
	if f.hp <= 0 and not (b.mode == "Impact" and f == b.target and b.timer < 0.32):
		w.draw_circle(p,12,w.INK)
		w.text_at(p.x-14,p.y+4,28,"KO",11,tint)
		return
	sprite.facing = 1+2*Battle.DIRECTIONS.find(dir)
	# A compact house standard keeps the two lines legible in a crowd.
	var flag := p.round() + Vector2(14 if f.enemy else -14,-42)
	w.draw_rect(Rect2(flag.x-1,flag.y,2,33),w.INK)
	w.draw_rect(Rect2(flag.x-5,flag.y,11,19),w.INK)
	w.draw_rect(Rect2(flag.x-4,flag.y+1,9,17),Color("ae3428") if f.enemy else Color("245e93"))
	if f.enemy:
		w.draw_circle(flag+Vector2(0,6),3,w.PAPER)
	else:
		w.draw_line(flag+Vector2(-4,5),flag+Vector2(5,5),w.PAPER,2)
		w.draw_line(flag+Vector2(-4,9),flag+Vector2(5,9),w.PAPER,2)
	sprite.draw(w,p.round(),w.elapsed,tint.lightened(0.28))
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(p.x-15,p.y+3,30,5),w.INK)
	w.draw_rect(Rect2(p.x-14,p.y+4,28.0*f.hp/f.member.max_hp(),3),RED if f.enemy else BLUE)
	if active or f == b.formation_pick:
		var tip := p+Vector2(0,-44)
		w.draw_colored_polygon([tip,tip+Vector2(-7,-11),tip+Vector2(7,-11)],w.INK)
		w.draw_colored_polygon([tip+Vector2(0,-3),tip+Vector2(-5,-10),tip+Vector2(5,-10)],GOLD)
	if orienting or (active and b.mode == "Facing"):
		var arrow := (Vector2(dir.x-dir.y,(dir.x+dir.y)*0.5)).normalized()
		var head := p+arrow*33
		w.draw_colored_polygon([head,head-arrow*14+arrow.orthogonal()*7,head-arrow*14-arrow.orthogonal()*7],GOLD)

func effects(w: Node2D, b: RefCounted) -> void:
	var p := project(b.cursor)+offset-Vector2(0,19)
	if b.mode == "Strike":
		var t: float = b.timer/0.40
		var start := project(b.game.active.pos)+offset-Vector2(0,24)
		if b.game.distance(b.game.active.pos,b.cursor) > 1:
			w.draw_line(start.lerp(p,maxf(0,t-0.16)),start.lerp(p,t),GOLD,3)
		else:
			w.draw_arc(p,25,-2.6+3*t,-2.5+4*t,18,Color.WHITE,3)
	elif b.mode == "Impact":
		var t: float = b.timer
		var heal: bool = b.game.active.member.healing(b.skill)>0
		if t<0.4 and b.game.message != "Miss":
			for i in 10:
				var ray := Vector2.RIGHT.rotated(i*TAU/10)
				w.draw_line(p+ray*t*90,p+ray*(10+t*90),Color(Color("91ffad") if heal else GOLD,1-t*2.5),3)
		p.y -= 22+minf(20,t*54)
		w.text_at(p.x-72,p.y+1,144,b.game.message,18,w.INK)
		w.text_at(p.x-72,p.y-1,144,b.game.message,18,Color("91ffad") if heal else Color.WHITE)

func draw(w: Node2D,b: RefCounted) -> void:
	var g: Battle = b.game
	landscape(w)
	offset = (Vector2(300+framing,164)-focus*0.70-Vector2(20,135)*0.30).round()
	for y in Battle.BOARD.size.y:
		for x in Battle.BOARD.size.x:
			ground(w,Vector2i(x,y))
	for y in Battle.BOARD.size.y:
		for x in Battle.BOARD.size.x:
			highlight(w,b,Vector2i(x,y))
	w.draw_set_transform(Vector2.ZERO)
	if b.mode == "Move" and b.cursor in b.cells:
		for cell in g.path_to(b.cursor):
			w.draw_circle(project(cell)+offset,3,GOLD)
	if b.mode in ["Strike","Impact"]:
		w.draw_rect(Rect2(0,0,640,360),Color("10262755"))
	for depth in 16:
		for f in g.units:
			if f.pos.x+f.pos.y == depth:
				fighter(w,b,f)
	effects(w,b)
	hud(w,b)

func card(w: Node2D,f: Battle.Fighter,x: int) -> void:
	var u := f.member
	var tint := RED if f.enemy else BLUE
	w.panel(Rect2(x,257,222,68))
	w.draw_rect(Rect2(x+4,261,4,60),tint)
	w.draw_texture(sprite.frames[0],Vector2(x+10,265),tint)
	w.text_at(x+44,276,172,"%s   /   %s" % [u.title,u.job],13,tint)
	w.text_at(x+44,294,172,"Lv %d    HP %d / %d" % [u.level,f.hp,u.max_hp()],12)
	w.draw_rect(Rect2(x+56,300,148,4),Color("40595b"))
	w.draw_rect(Rect2(x+56,300,148.0*f.hp/u.max_hp(),4),tint)
	w.text_at(x+44,318,172,"Speed %d   •   %d EXP" % [u.speed(),u.experience],11)

func banner(w: Node2D, text: String) -> void:
	w.panel(Rect2(119,9,402,32))
	w.text_at(119,30,402,text,13,GOLD)

func hud(w: Node2D,b: RefCounted) -> void:
	var game: Battle = b.game
	var a := game.active
	var hovered := game.at(b.cursor)
	var hint := "W S   Choose      J   Confirm      K   Back"
	if b.mode == "Results":
		results(w,game)
		return
	if b.mode in ["Rival","Walking","Strike","Impact"]:
		var caption := a.member.title + "   /   " + ("Red Pine" if a.enemy else "Your house")
		if b.mode in ["Strike","Impact"]:
			caption = a.member.title + "    •    " + b.skill
			if b.mode == "Impact" and not a.enemy and b.timer >= 0.5:
				caption = "+%d EXP" % game.house.trained(20)
				if b.leveled:
					caption += "    •    Level up!"
		banner(w,caption)
		return
	if b.mode in ["Formation","Orient"]:
		var selected: Battle.Fighter = b.formation_pick if b.formation_pick != null else hovered
		if selected != null:
			card(w,selected,10)
	else:
		card(w,a,10)
	if b.mode in b.MENUS:
		var list: Array = b.options()
		var top := 320-list.size()*27-35
		w.panel(Rect2(466,top,164,325-top))
		w.text_at(466,top+21,164,b.mode.to_upper(),12,GOLD)
		for i in list.size():
			var y := top+26+27*i
			if b.choice == i:
				w.draw_rect(Rect2(473,y,150,26),Color("38595b"))
				w.text_at(475,y+18,25,"›",17,GOLD)
			var color: Color = GOLD if i == b.choice else w.PAPER
			w.text_at(472,y+18,152,list[i],14,color if b.enabled(list[i]) else Color("839492"))
		if b.mode == "Command":
			if game.moved:
				hint = "W S   Select      J   Confirm      K   Undo move"
			else:
				hint = "W S   Select      J   Confirm      K   Withdraw"
		elif b.mode == "Techniques":
			var name: String = list[b.choice]
			banner(w,"%s    •    Range %d" % [name,game.reach(name)])
	elif b.mode == "Withdraw":
		banner(w,"Withdraw from battle?")
		hint = "J   Withdraw      K   Resume"
	elif b.mode == "Facing":
		banner(w,"Choose your final facing")
		hint = "WASD   Face      J   End turn"
	elif b.mode == "Formation":
		banner(w,"Formation    /    Select a retainer, then a blue tile")
		hint = "WASD   Move     J   Pick     K   Roster     Return   Battle"
		if b.formation_pick != null:
			hint = "WASD   Move     J   Place or swap     K   Cancel"
	elif b.mode == "Orient":
		banner(w,"Choose starting direction")
		hint = "WASD   Face     J   Confirm     K   Reposition"
	else:
		if hovered != null and hovered != a:
			card(w,hovered,408)
		if b.mode == "Status":
			if hovered != null:
				var u := hovered.member
				banner(w,"%s    ATK %d    DEF %d    Move %d    %s" % [u.title,u.attack(),u.defense(),u.movement(),u.technique()])
			hint = "Hold WASD   Inspect      Q E   Cycle units      K   Back"
		elif b.mode == "Move":
			hint = "WASD   Select blue tile      J   Move      K   Back"
		elif b.mode == "Target":
			banner(w,"%s    •    Range %d" % [b.skill,game.reach(b.skill)])
			hint = "WASD   Aim     Q E   Cycle targets     J   Preview     K   Back"
		elif b.mode == "Forecast":
			var value := game.amount(b.skill,hovered)
			var label := "+%d HP" % value if a.member.healing(b.skill)>0 else "%d damage" % value
			banner(w,"%s    /    %s    /    %d%% hit" % [b.skill,label,game.accuracy(b.skill,hovered)])
			hint = "J   Execute      K   Change target"
	if b.announcement > 0:
		banner(w,"Defeat Red Pine House")
	elif b.feedback != "":
		banner(w,b.feedback)
	w.panel(Rect2(572,9,58,32))
	w.text_at(572,30,58,"Ht %d" % Battle.elevation(b.cursor),13,GOLD)
	w.draw_rect(Rect2(0,332,640,28),Color("142932ed"))
	w.text_at(0,351,640,hint,12)

func results(w: Node2D,game: Battle) -> void:
	if game.result != "":
		w.panel(Rect2(92,82,456,186))
		w.text_at(92,118,456,game.result,21,w.GOLD)
		var recruit := game.house.candidate
		var reward := "No victory rewards"
		if game.result == "Victory":
			reward = "50 base House EXP    •    30 base AP    •    +1 House Point"
		w.text_at(92,149,456,reward,12)
		if recruit != null:
			w.text_at(92,177,456,"%s   /   Lv %d %s wants to join" % [recruit.title,recruit.level,recruit.job],14,w.GOLD)
			w.text_at(92,202,456,"STR %d    AGI %d    DEX %d    INT %d" % [recruit.strength,recruit.agility,recruit.dexterity,recruit.intelligence],12)
			w.text_at(92,241,456,"J   Accept      K   Refuse")
		else:
			w.text_at(92,234,456,"J   Return to map")
