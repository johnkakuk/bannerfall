extends RefCounted

const House = preload("res://house.gd")
const Travel = preload("res://travel.gd")
const TABS := ["Commissions","Journal","Rumors","Inn","Dispatch"]
const RUMORS := {
	"Flying blue":["A blue banner means the land is ours.","Every road brings in a day’s tax.","Stewardship increases the yield at each site."],
	"Ferry tolls":["The ferrymen of Ōtsu pay twice these days.","Once to the steward. Once to men in red.","Cross by either bridge. Watch the far bank."],
	"The empty road":["A rival patrol can interrupt a journey.","Defeating it leaves your commission open.","Look for the gold pennant, then press J there."],
	"Old wounds":["A retainer on their feet at the final blow","can march the following morning.","Bring a healer and revive them before victory."],
	"School bells":["Win two battles with a drill instructor away.","Training opens the school commission.","The best pupils still need individual mastery."],
	"An open hand":["The shrine keepers at Nara need help.","Earn their trust to raise Diplomacy.","The merchants in Osaka will take notice."]
}
const NIGHTS := [1,3,7]
const RATE := 5
var pick := -1
var opened := false
var tab := 0
var row := 0
var confirming := false

func enter(h: House) -> void:
	opened = true
	pick = -1
	tab = 1 if h.contract != "" else 0
	row = 0
	confirming = false

func entries(h: House) -> Array:
	if tab == 3:
		return ["One night","Three nights","Seven nights"]
	if tab == 4:
		return [h.dispatch] if h.dispatch != "" else House.ERRANDS.keys()
	if tab == 2:
		return RUMORS.keys()
	if tab == 1:
		return [h.contract] if h.contract != "" else []
	return House.JOBS.keys()

func handle(w: Node, event: InputEvent) -> void:
	var h: House = w.house
	var list := entries(h)
	if tab == 4 and dispatch_input(w,event,list[row]):
		return
	if event.is_action_pressed("back"):
		if confirming:
			confirming = false
		else:
			opened = false
		w.cue("cancel")
	elif event.is_action_pressed("accept_trip"):
		if tab == 3:
			if h.funds < RATE*NIGHTS[row]:
				w.cue("cancel")
				return
			if confirming:
				opened = false
				confirming = false
				w.rest(NIGHTS[row])
			else:
				confirming = true
			w.cue("confirm")
			return
		if list.is_empty() or tab == 2 or (tab == 0 and not h.offered(list[row])):
			w.cue("cancel")
			return
		if confirming:
			if tab == 1:
				h.contract = ""
			else:
				h.contract = list[row]
			enter(h)
		else:
			confirming = true
		w.cue("confirm")
	elif not confirming:
		if event.is_action_pressed("east") or event.is_action_pressed("west"):
			tab = posmod(tab+(1 if event.is_action_pressed("east") else -1),TABS.size())
			row = 0
		elif not list.is_empty() and (event.is_action_pressed("south") or event.is_action_pressed("north")):
			row = posmod(row+(1 if event.is_action_pressed("south") else -1),list.size())
		else:
			return
		w.cue("move")

func draw(w: Node2D) -> void:
	var h: House = w.house
	var list := entries(h)
	w.draw_rect(Rect2(0,0,640,360),Color("10162699"))
	w.panel(Rect2(20,14,600,332))
	w.text_at(32,42,235,w.model.location_name(w.model.current)+"   /   The Reed & Bell",16,w.GOLD)
	w.text_at(330,42,260,"House Lv %d     •     %d coins" % [h.level,h.funds],14)
	for i in TABS.size():
		if i == tab:
			w.draw_rect(Rect2(42+i*111,56,108,26),Color("904332"))
		w.text_at(42+i*111,74,108,TABS[i],14,w.GOLD if i == tab else w.PAPER)
	w.draw_line(Vector2(236,95),Vector2(236,289),Color("ba9458"))
	var start := clampi(row-4,0,maxi(0,list.size()-8))
	for i in range(start,mini(start+8,list.size())):
		var y := 113+24*(i-start)
		if i == row:
			w.draw_rect(Rect2(38,y-17,186,23),Color("395451"))
			w.draw_rect(Rect2(38,y-17,3,23),w.GOLD)
		var dim := tab == 0 and not h.offered(list[i])
		w.text_at(40,y,184,list[i],13,Color("93a6a6") if dim else (w.GOLD if i == row else w.PAPER))
	var hint := "A D   Tab       W S   Browse       K   Leave"
	if list.is_empty():
		w.text_at(240,183,364,"No outstanding work",16,w.GOLD)
	else:
		var title: String = list[row]
		w.text_at(240,115,364,title,18,w.GOLD)
		if tab == 3:
			var days: int = NIGHTS[row]
			var ready := 0
			var recovering := 0
			for u in h.roster:
				var left := h.remaining(u,w.model.days)
				if left > 0:
					recovering += 1
					if left <= days:
						ready += 1
			w.text_at(240,149,364,"%s    →    %s" % [w.model.calendar(),w.model.calendar(days)],15)
			w.text_at(240,177,364,"%d of %d injured retainers return" % [ready,recovering],13)
			w.text_at(240,204,364,"%d coins    •    %d per night" % [RATE*days,RATE],14,w.GOLD)
			w.text_at(240,237,364,"Patrols keep moving. Combat ends your stay.",13)
			w.text_at(240,260,364,"Only nights spent are charged.",12)
			hint = "A D   Tab     W S   Duration     J   Rest     K   Leave"
			if confirming:
				hint = "Stay until "+w.model.calendar(days)+"?      J   Confirm      K   Cancel"
			elif h.funds < RATE*days:
				hint = "Not enough coins     •     W S   Duration       K   Leave"
		elif tab == 4:
			hint = draw_dispatch(w,title)
		elif tab == 2:
			for i in RUMORS[title].size():
				w.text_at(240,160+i*29,364,RUMORS[title][i],13)
		else:
			var job: Dictionary = House.JOBS[title]
			w.text_at(240,143,364,"%s   /   Lv %d   /   Deploy %d" % [Travel.NAMES[job.site],job.level,job.cap],14)
			w.text_at(240,171,364,job.note,13)
			w.text_at(240,204,364,"Bonus   •   %d coins   •   +1 %s" % [job.pay,job.bonus],14,w.GOLD)
			var extra := "     +%d House Points" % job.points if job.has("points") else ""
			w.text_at(240,227,364,"+25 House EXP     +10 AP   (base)"+extra,12)
			var status := "Repeatable"
			if job.get("claim",false):
				status = "Territory   •   +%d coins per day" % (3+h.ranks.Stewardship)
			if title in House.CHAPTERS:
				status = "Story   •   Defeat "+House.CHAPTERS[title].leader
			elif job.has("event"):
				status = "School   •   tuition each travel day"
			if job.get("event","") in h.events:
				status = "Chapter complete" if title in House.CHAPTERS else "School established"
			elif job.has("after") and job.after not in h.events:
				for prior in House.JOBS:
					if House.JOBS[prior].get("event","") == job.after:
						status = "Complete   /   "+prior
			elif job.site in h.territories:
				status = "Held by your house"
			elif tab == 1:
				status = "Press J at "+Travel.NAMES[job.site]+" to deploy."
			elif h.contract != "":
				status = "Finish or abandon your current job first."
			elif not h.offered(title):
				status = "House Lv %d / %d" % [h.level,job.level]
				for key in job.needs:
					status += "    %s %d / %d" % [key,h.ranks[key],job.needs[key]]
			w.text_at(240,273,364,status,13,w.GOLD)
			if tab == 1 or h.offered(title):
				hint = "A D   Tab     W S   Browse     J   %s     K   Leave" % ("Abandon" if tab == 1 else "Accept")
			if confirming:
				hint = ("Abandon" if tab == 1 else "Accept")+" this commission?       J   Yes       K   No"
	w.draw_line(Vector2(40,301),Vector2(600,301),Color("ba9458"))
	w.text_at(20,328,600,hint,13,w.GOLD if confirming else w.PAPER)

func dispatch_input(w: Node, event: InputEvent, title: String) -> bool:
	var h: House = w.house
	if event.is_action_pressed("accept_trip"):
		if confirming:
			if h.dispatch != "":
				h.recall()
			elif not h.send(title,pick,w.model.days):
				return true
			confirming = false
			row = 0
			pick = -1
		elif h.dispatch != "":
			confirming = true
		elif h.roster.size() < 2:
			w.cue("cancel")
			return true
		elif pick < 0:
			pick = 1
		elif h.can_send(pick,w.model.days):
			confirming = true
		else:
			w.cue("cancel")
			return true
		w.cue("confirm")
		return true
	if pick < 0 or confirming:
		return false
	if event.is_action_pressed("back"):
		pick = -1
		w.cue("cancel")
	elif event.is_action_pressed("north") or event.is_action_pressed("south"):
		var delta := 1 if event.is_action_pressed("south") else -1
		pick = 1+posmod(pick-1+delta,h.roster.size()-1)
		w.cue("move")
	return true

func draw_dispatch(w: Node2D, title: String) -> String:
	var h: House = w.house
	var task: Array = House.ERRANDS[title]
	w.text_at(240,140,364,task[4],13)
	w.text_at(240,163,364,"%d / %d %s" % [h.completed,task[1],task[0]],14,w.GOLD)
	w.text_at(240,186,364,"%d coins    +1 %s    20 EXP    25 AP" % [task[3],task[2]],13)
	var index := h.away_index if h.dispatch != "" else pick
	if h.roster.size() < 2:
		return "Recruit a retainer to send on dispatch.       K   Leave"
	if index < 0:
		w.text_at(240,238,364,"One retainer will leave the company.",13)
		w.text_at(240,260,364,"They return automatically on completion.",13)
		return "A D   Tab      W S   Browse      J   Pick retainer      K   Leave"
	var u := h.roster[index]
	w.portraits.draw_face(w,u,Vector2(267,201),80,false,h.remaining(u,w.model.days)>0)
	w.text_at(350,230,245,"%s    /    %s    Lv %d" % [u.title,u.job,u.level],14,w.GOLD)
	var days := h.remaining(u,w.model.days)
	var status := "Ready" if days == 0 else "Recovering   •   %d days" % days
	w.text_at(350,258,245,"On assignment" if h.dispatch != "" else status,13)
	if confirming:
		return ("Recall without reward?" if h.dispatch != "" else "Send "+u.title+"?")+"      J   Yes      K   No"
	if h.dispatch != "":
		return "A D   Tab       J   Recall       K   Leave"
	return "W S   Retainer       J   Select       K   Back"
