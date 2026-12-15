extends RefCounted

const House = preload("res://house.gd")
const Member = House.Member

static func lessons(job: String) -> Array:
	var rows := []
	for item in Member.KITS[job]:
		rows.append([item,Member.KITS[job][item]])
	if job == "Shinobi":
		rows.append(["Crow cloak",Member.DOUBLE])
	return rows

static func requirement(u: Member, job: String) -> String:
	var needs := PackedStringArray()
	for source in Member.REQUIREMENTS.get(job,{}):
		var goal: int = Member.REQUIREMENTS[job][source]
		var learned := u.mastered.values().count(source)
		needs.append("%s %d/%d" % [source,mini(learned,goal),goal])
	return "     •     ".join(needs) if not needs.is_empty() else "No mastery required"

static func chapter(job: String) -> String:
	if job in Member.MILESTONES:
		for title in House.JOBS:
			if House.JOBS[title].get("event") == Member.MILESTONES[job]:
				return title
	return ""

static func draw(w: Node2D, h: House, u: Member, job: String) -> void:
	var tier := "III" if job in Member.MILESTONES else ("II" if job in Member.REQUIREMENTS else "I")
	var locked := u.missing(job,h.events) != ""
	var dim := Color("9caeaa")
	var step: float = w.retainer.cycle(w.elapsed,false)
	w.portraits.draw(w,job,false,Vector2(280,119),Vector2i.DOWN,step)
	w.draw_set_transform(Vector2.ZERO)
	w.text_at(308,84,283,"%s    /    %s    •    Tier %s" % [u.title,job,tier],15,w.GOLD)
	w.text_at(308,107,283,requirement(u,job),12)
	var mission := chapter(job)
	var story := "Open to all retainers" if tier == "I" else "Master the techniques above"
	if mission != "":
		story = ("Cleared   /   " if Member.MILESTONES[job] in h.events else "Mission   /   ")+mission
	elif tier == "II":
		story = "Mastery complete" if not locked else "Master techniques in the listed job"
	w.text_at(308,128,283,story,12,dim if locked else w.GOLD)
	w.draw_line(Vector2(254,140),Vector2(590,140),Color("ba9458"))
	var rows := lessons(job)
	for i in rows.size():
		var y := 161+38*i
		var skill: String = rows[i][1]
		var cost := Member.DOUBLE_COST if skill == Member.DOUBLE else Member.AP_COST
		var learned := skill in u.mastered
		var ap: int = cost if learned else u.progress.get(skill,0)
		var tint: Color = w.GOLD if learned else Color("84ceff")
		w.text_at(248,y,119,rows[i][0],12)
		w.text_at(363,y,120,skill,13,w.GOLD)
		w.text_at(481,y,113,"Mastered" if learned else "%d / %d AP" % [ap,cost],12,tint)
		w.draw_rect(Rect2(260,y+8,322,4),Color("395451"))
		w.draw_rect(Rect2(260,y+8,roundf(322.0*ap/cost),4),tint)
	if rows.size() == 2:
		var ap := u.mastery_gain(h.trained(30))
		w.text_at(245,251,351,"Next patrol victory    •    %d AP per equipped lesson" % ap,12,dim)
	var prompt := "J   Change job"
	if h.away(u):
		prompt = "Away    /    "+h.dispatch
	elif job == u.job:
		prompt = "Current job    •    E   Equipment"
	elif locked:
		prompt = "Locked"
	w.text_at(244,287,360,prompt,14,w.GOLD)
	w.text_at(20,326,600,"Q E   Tab       A D   Retainer       W S   Job       J   Confirm       K   Close",12)
