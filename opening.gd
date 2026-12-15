extends RefCounted

const Field = preload("res://battlefield.gd")
const Battle = Field.Battle
const TAVERN := [
	[1,"Collector","Your innkeeper is three days behind.","Someone here can make up the difference."],
	[0,"Ren","I paid for a bowl of rice.","Take your hand off it."],
	[2,"Collector","Hear that? He thinks he owns the place.","Let's put him out in the rain."],
	[0,"Ren","Move into reach, then choose Action and Attack.","WASD moves. J confirms. K goes back."]
]
const CHALLENGE := [
	[1,"Stranger","You let the second man get behind you.","You were lucky he was drunk."],
	[0,"Ren","You want to show me what I missed?","There's still room on the floor."],
	[1,"Stranger","Very well. I'll even let you go first.",""]
]
const OFFER := [
	[0,"Ren","... How long was I out?",""],
	[1,"Stranger","Long enough for the rice to go cold.","You kept getting up. I could use a man like that."],
	[0,"Ren","Collecting debts?",""],
	[1,"Lord","Those men used my crest to rob this inn.","Tomorrow we visit the others. You'll march with me."],
	[0,"Ren","Your crest? Forgive me, my lord.","I didn't know."],
	[1,"Lord","Then let us start again. You'll serve as ashigaru.","Meet the others in Kyoto at dawn."],
	[0,"Ren","A roof, a meal and a place in the ranks.","I accept."]
]
const RETRY := [[0,"Ren","I can still get up.","J   Try the brawl again"]]
enum Scene { OFF, BRAWL, DUEL, HIRE, AGAIN }
var scene := Scene.OFF
var page := 0
var age := 0.0
var speaking: bool:
	get: return scene != Scene.OFF and page >= 0

func lines() -> Array:
	match scene:
		Scene.BRAWL: return TAVERN
		Scene.DUEL: return CHALLENGE
		Scene.HIRE: return OFFER
	return RETRY

func start(w: Node, duel := false) -> void:
	scene = Scene.DUEL if duel else Scene.BRAWL
	page = 0
	age = 0
	w.deployment = null
	var h: Battle.House = w.house
	var ren := h.roster[0]
	ren.change_job("Monk",h.events)
	var game := Battle.new(h,[],0,-1)
	game.team = [ren]
	game.earned_exp[ren] = 0
	var hero := Battle.Fighter.new(ren,false,3)
	hero.pos.x = 3
	hero.ready = 0
	game.units.append(hero)
	for i in (1 if duel else 2):
		var u := Battle.Member.new("Stranger" if duel else ["Goro","Bunta"][i],"Warrior Monk" if duel else "Monk",h.rng)
		if duel:
			u.gain_exp(900)
			u.dexterity = 25
		else:
			u.strength = 3
			u.agility = 4
			u.dexterity = 3
		var foe := Battle.Fighter.new(u,true,3+i)
		foe.pos.x = 4 if duel else 5+i
		game.units.append(foe)
	game.next_turn()
	var field := Field.new(game)
	field.can_withdraw = false
	field.sound.connect(w.cue)
	field.map_return.connect(w.return_from_battle)
	w.field = field
	w.score(true)

func complete(w: Node) -> void:
	if scene == Scene.BRAWL and w.field.game.result == "Victory":
		start(w,true)
		return
	scene = Scene.HIRE if scene == Scene.DUEL else Scene.AGAIN
	page = 0
	age = 0
	w.score(false)

func handle(w: Node, event: InputEvent) -> void:
	if not event.is_action_pressed("accept_trip"):
		return
	var line: Array = lines()[page]
	if age*52 < line[2].length()+line[3].length():
		age = 10
		return
	w.cue("confirm")
	age = 0
	page += 1
	if page < lines().size():
		return
	match scene:
		Scene.HIRE:
			w.house.roster[0].change_job("Ashigaru",w.house.events)
			w.house.events.append("Joined house")
			w.field = null
			scene = Scene.OFF
			w.house.report = "At dawn   •   Shift   Orders     P   Pub     Return   House"
		Scene.AGAIN: start(w)
		_: page = -1

func draw(w: Node2D) -> void:
	var line: Array = lines()[page]
	var u: Battle.Fighter = w.field.game.units[line[0]]
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(0,0,640,360),Color("220e1b30"))
	w.panel(Rect2(16,14,252,30))
	w.text_at(16,35,252,"Kyoto    /    The Reed & Bell",14,w.GOLD)
	w.panel(Rect2(22,232,596,114))
	w.portraits.draw_face(w,u.member,Vector2(39,249),80,u.enemy)
	w.text_at(133,260,448,line[1],16,w.GOLD)
	var letters := int(age*52)
	w.text_at(133,285,448,line[2].left(letters),14)
	w.text_at(133,308,448,line[3].left(maxi(0,letters-line[2].length())),14)
	if letters >= line[2].length()+line[3].length():
		w.text_at(533,334,72,"J   Next",12,w.GOLD)
