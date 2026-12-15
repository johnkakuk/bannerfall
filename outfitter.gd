extends RefCounted

const House = preload("res://house.gd")
const Goods = House.Member.Goods
var opened := false
var selling := false
var row := 0
var confirming := false
var message := ""

func enter() -> void:
	opened = true
	selling = false
	confirming = false
	message = ""
	row = 0

func handle(w: Node, event: InputEvent) -> void:
	var h: House = w.house
	var item: String = Goods.catalog()[row]
	if event.is_action_pressed("back"):
		if confirming:
			confirming = false
		else:
			opened = false
		message = ""
		w.cue("cancel")
	elif event.is_action_pressed("accept_trip"):
		if not h.can_trade(item,selling):
			message = "No spare copies" if selling else "Not enough coins"
			w.cue("cancel")
		elif confirming:
			h.trade(item,selling)
			if selling and w.roster.tab == 2:
				w.roster.row = mini(w.roster.row,w.roster.options().size()-1)
			message = ("Sold " if selling else "Bought ")+item
			confirming = false
			w.cue("confirm")
		else:
			message = ""
			confirming = true
			w.cue("confirm")
	elif not confirming:
		if event.is_action_pressed("west") or event.is_action_pressed("east"):
			selling = not selling
		elif event.is_action_pressed("north"):
			row = posmod(row-1,Goods.catalog().size())
		elif event.is_action_pressed("south"):
			row = (row+1)%Goods.catalog().size()
		else:
			return
		message = ""
		w.cue("move")

func draw(w: Node2D) -> void:
	var h: House = w.house
	var item: String = Goods.catalog()[row]
	var price := h.price(item,selling)
	w.draw_rect(Rect2(0,0,640,360),Color("10162699"))
	w.panel(Rect2(30,20,580,320))
	w.text_at(45,51,338,w.model.location_name(w.model.current)+"   /   Outfitter",19,w.GOLD)
	w.text_at(407,50,181,"%d coins" % h.funds,16,w.GOLD)
	w.draw_line(Vector2(48,64),Vector2(592,64),Color("ba9458"))
	for i in 2:
		var current := selling == (i == 1)
		w.draw_rect(Rect2(48+123*i,76,120,25),Color("924430") if current else Color("294247"))
		w.text_at(48+123*i,94,120,["Buy","Sell"][i],14,w.GOLD if current else w.PAPER)
	var first := clampi(row-4,0,Goods.catalog().size()-8)
	for i in range(first,first+8):
		var name: String = Goods.catalog()[i]
		var y := 119+(i-first)*21
		var color: Color = Color("95a398") if not h.can_trade(name,selling) else w.PAPER
		if row == i:
			w.draw_rect(Rect2(48,y-15,243,20),Color("395451"))
			w.draw_rect(Rect2(48,y-15,3,20),w.GOLD)
			color = w.GOLD
		Goods.icon(w,name,Vector2(68,y-7),1)
		w.text_at(85,y,139,name,13,color)
		w.text_at(229,y,56,str(h.price(name,selling)),13,color)
	w.draw_line(Vector2(306,76),Vector2(306,270),Color("876d49"))
	w.text_at(315,94,276,item,17,w.GOLD)
	w.draw_circle(Vector2(453,148),40,Color("263d3e"))
	w.draw_arc(Vector2(453,148),40,0,TAU,48,Color("bfa16a"),1)
	Goods.icon(w,item,Vector2(453,148),3)
	w.text_at(315,211,276,Goods.benefit(item),14,w.GOLD)
	w.text_at(315,234,276,"Owned %d     •     Spare %d" % [h.stock.get(item,0),h.spare(item)],13)
	w.text_at(315,257,276,"%d / %d    •    Commerce   %d" % [row+1,Goods.catalog().size(),h.ranks.Commerce],12)
	w.draw_line(Vector2(48,273),Vector2(592,273),Color("876d49"))
	var status := message if message != "" else "Equip accessories in the house ledger"
	if item in Goods.SUPPLIES and message == "":
		status = "Single use   •   Action / Items   •   Self or adjacent ally"
	if not selling and h.ranks.Craftsmanship < Goods.RANK.get(item,1):
		status = "Requires Craftsmanship   %d / %d" % [h.ranks.Craftsmanship,Goods.RANK[item]]
	if confirming:
		status = "%s %s for %d coins?" % ["Sell" if selling else "Buy",item,price]
	w.text_at(40,295,560,status,14,w.GOLD)
	w.text_at(40,322,560,"J   Confirm        K   Cancel" if confirming else "A D   Buy / Sell       W S   Browse       J   Choose       K   Leave",12)
