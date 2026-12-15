extends RefCounted

const Battle = preload("res://battle.gd")
const Member = Battle.Member

static func draw(w: Node2D, game: Battle, page: int, age: float) -> void:
	var recruit := page == game.team.size()
	var u: Member = game.house.candidate if recruit else game.team[page]
	var total := game.team.size()+int(game.house.candidate != null)
	var tint: Color = w.GOLD if recruit else Color("8dd1fa")
	w.draw_rect(Rect2(0,0,640,360),Color("11202688"))
	w.panel(Rect2(39,19,562,322))
	w.text_at(55,48,209,"Prospective retainer" if recruit else "Battle record",16,w.GOLD)
	w.text_at(445,48,132,"%d   /   %d" % [page+1,total],14)
	w.draw_line(Vector2(57,60),Vector2(583,60),Color("ba9458"))
	w.portraits.draw_face(w,u,Vector2(67,80),128)
	w.text_at(211,94,365,"%s   /   Lv %d %s" % [u.title,u.level,u.job],18,tint)
	w.text_at(211,118,365,"HP %d    ATK %d    DEF %d    Speed %d" % [u.max_hp(),u.attack(),u.defense(),u.speed()],13)
	w.text_at(211,138,365,"STR %d    AGI %d    DEX %d    INT %d" % [u.strength,u.agility,u.dexterity,u.intelligence],12)
	if recruit:
		w.text_at(211,171,365,u.equipment+"   /   "+u.technique(),14,w.GOLD)
		w.text_at(211,197,365,"Secondary    •    "+("None" if u.secondary == "" else u.secondary),12)
		w.text_at(53,232,534,"%d mastered abilities" % u.mastered.size(),14,w.GOLD)
		var names := u.mastered.keys()
		var columns := 5 if names.size() > 12 else 4
		for i in names.size():
			var width := 540.0/columns
			var y := 248+15*floori(float(i)/columns)
			w.text_at(50+width*(i%columns),y,width,names[i],11)
	else:
		var exp: int = game.earned_exp[u]
		var days := game.house.remaining(u,game.day)
		var condition: String = "Ready" if days == 0 else "Returns "+w.model.calendar(days)
		w.text_at(56,240,150,condition,13,w.GOLD)
		w.text_at(56,266,150,"+%d EXP" % exp,15,tint)
		w.text_at(56,287,150,"%d / 100" % u.experience,12)
		var skills: Array = game.lesson_gains[u].keys()
		for i in skills.size():
			var skill: String = skills[i]
			var amount: int = game.lesson_gains[u][skill]
			var cost := Member.DOUBLE_COST if skill == Member.DOUBLE else Member.AP_COST
			var now: int = cost if skill in u.mastered else u.progress.get(skill,0)
			var before := now-amount
			var fraction := smoothstep(0.12,0.7,age)
			var shown := before+roundi(amount*fraction)
			var y := 171+i*45
			var result := "%d / %d" % [shown,cost]
			if shown == cost:
				result = "Mastered!" if amount > 0 else "Mastered"
			w.text_at(213,y,143,skill,13,w.GOLD)
			w.text_at(356,y,98,"+%d AP" % amount,12,tint)
			w.text_at(454,y,125,result,13,w.GOLD if shown == cost else w.PAPER)
			w.draw_rect(Rect2(228,y+9,333,6),Color("385452"))
			w.draw_rect(Rect2(228,y+9,roundf(333.0*shown/cost),6),w.GOLD)
			w.draw_rect(Rect2(228,y+9,roundf(333.0*before/cost),6),tint)
	w.draw_line(Vector2(57,302),Vector2(583,302),Color("ba9458"))
	w.text_at(39,327,562,"Q / E   Browse        J / K   Return to summary",13)
