extends RefCounted

const House = preload("res://house.gd")
const Field = preload("res://battlefield.gd")
const Battle = Field.Battle
const Rival = preload("res://rival.gd")
const Deployment = preload("res://deployment.gd")
const Roster = preload("res://roster.gd")
const VERSION := 11
const OPENING := "scene page age"
const PUB := "pick opened tab row confirming"
const SHOP := "opened selling row confirming message"
const SLOT := "user://quicksave.bf"
const WORLD := "nights night_phase ticks pending_seconds impact progress stop_remaining hero caret scroll_y target_y"
const MEMBER := "title job level experience strength agility dexterity intelligence mastered equipment progress secondary passive main_sword off_sword accessory"
const UNIT := "enemy pos hp ready robbed facing"
const GAME := "commission day region origin result impact_amount impact_loot missed critical acted move_committed turns house_xp house_points coins previous moved"
const SCREEN := "recap recap_age attack_style can_withdraw mode cursor choice skill target_facing reviving previous_hp timer announcement route before_move pending_facing repeat_key repeat_delay feedback leveled first_result second_delay cells"
const CAMERA := "framing focus offset"
const PARTY := "company site goal feet heading expires_on presence"

static func take(source: Object, keys: String) -> Dictionary:
	var data := {}
	for key in keys.split(" "):
		data[key] = source.get(key)
	return data

static func apply(target: Object, data: Dictionary, keys: String) -> void:
	for key in keys.split(" "):
		if data[key] is Array:
			var values: Array = target.get(key)
			values.assign(data[key])
		else:
			target.set(key,data[key])

static func member(data: Dictionary, house: House) -> House.Member:
	var unit := House.Member.new(data.title,data.job,house.rng)
	apply(unit,data,MEMBER)
	return unit

static func pack_field(field: Field) -> Dictionary:
	var game := field.game
	var data := take(field,SCREEN)
	data.game = take(game,GAME)
	data.camera = take(field.view,CAMERA)
	data.units = []
	for fighter in game.units:
		var u := fighter.member
		var row := take(fighter,UNIT)
		if fighter.enemy:
			row.member = take(u,MEMBER)
		else:
			row.index = game.house.roster.find(u)
			for key in ["earned_exp","earned_ap","lesson_gains"]:
				if game.get(key).has(u):
					row[key] = game.get(key)[u]
		data.units.append(row)
	data.active = game.units.find(game.active)
	data.follow = game.units.find(game.follow_up)
	data.target = game.units.find(field.target)
	data.pick = game.units.find(field.formation_pick)
	return data

static func unpack_field(data: Dictionary, house: House) -> Field:
	var game := Battle.new(house,[],data.game.day,data.game.region)
	apply(game,data.game,GAME)
	for row in data.units:
		var u: House.Member = member(row.member,house) if row.enemy else house.roster[row.index]
		var fighter := Battle.Fighter.new(u,row.enemy,0)
		apply(fighter,row,UNIT)
		game.units.append(fighter)
		if not row.enemy:
			game.team.append(u)
			for key in ["earned_exp","earned_ap","lesson_gains"]:
				if row.has(key):
					game.get(key)[u] = row[key]
	game.active = game.units[data.active]
	game.follow_up = game.units[data.follow] if data.follow >= 0 else null
	var field := Field.new(game,false)
	apply(field,data,SCREEN)
	apply(field.view,data.camera,CAMERA)
	field.target = game.units[data.target] if data.target >= 0 else null
	field.formation_pick = game.units[data.pick] if data.pick >= 0 else null
	return field

static func snapshot(w: Node) -> Dictionary:
	var h: House = w.house
	var r: Rival = w.rival
	var data := {
		"version":VERSION, "orders":take(w.orders,"opened row"), "opening":take(w.opening,OPENING), "pub":take(w.pub,PUB), "shop":take(w.shop,SHOP), "world":take(w,WORLD), "travel":take(w.model,"current cursor days remaining"),
		"avatar":take(w.retainer,"distance facing"), "menu":take(w.roster,"opened tab index row dismissing"),
		"house":take(h,"events ranks level experience points funds stock contract territories dispatch away_index completed report"), "members":[],
		"candidate":take(h.candidate,MEMBER) if h.candidate else null,
		"rng":h.rng.state, "patrol_rng":r.rng.state, "rival":take(r,"timer origin hero_side"),
		"parties":[], "leaving":[], "opponent":r.parties.find(r.opponent),
		"music":w.music.get_playback_position()
	}
	for u in h.roster:
		var row := take(u,MEMBER)
		if h.injured.has(u):
			row.injured = h.injured[u]
		data.members.append(row)
	for key in ["parties","leaving"]:
		for party in r.get(key):
			data[key].append(take(party,PARTY))
	if w.departure:
		data.departure = take(w.departure,"age start scroll pan_seconds")
	if w.deployment:
		var d: Deployment = w.deployment
		data.deployment = take(d,"day limit index setup commission")
		data.deployment.team = []
		for u in d.team:
			data.deployment.team.append(h.roster.find(u))
	if w.field:
		data.field = pack_field(w.field)
	return data

static func restore(w: Node, data: Dictionary) -> void:
	var h := House.new()
	h.roster.clear()
	apply(h,data.house,"events ranks level experience points funds stock contract territories dispatch away_index completed report")
	for row in data.members:
		var u := member(row,h)
		h.roster.append(u)
		if row.has("injured"):
			h.injured[u] = row.injured
	if data.candidate != null:
		h.candidate = member(data.candidate,h)
	var r := Rival.new()
	apply(r,data.rival,"timer origin hero_side")
	for key in ["parties","leaving"]:
		for row in data[key]:
			var party := Rival.Party.new(row.site)
			apply(party,row,PARTY)
			r.get(key).append(party)
	if data.opponent >= 0:
		r.opponent = r.parties[data.opponent]
	r.rng.state = data.patrol_rng
	var menu := Roster.new(h)
	apply(menu,data.menu,"opened tab index row dismissing")
	var deployment: Deployment
	if data.has("deployment"):
		var d: Dictionary = data.deployment
		deployment = Deployment.new(h,d.day,d.limit,d.setup)
		deployment.index = d.index
		deployment.commission = d.commission
		deployment.team.clear()
		for index in d.team:
			deployment.team.append(h.roster[index])
	var field: Field
	if data.has("field"):
		field = unpack_field(data.field,h)
		field.sound.connect(w.cue)
		field.map_return.connect(w.return_from_battle)
	# Restore after constructors have finished rolling placeholder attributes.
	h.rng.state = data.rng
	w.house = h
	w.roster = menu
	w.rival = r
	w.deployment = deployment
	w.field = field
	w.departure = null
	if data.has("departure"):
		w.departure = w.Departure.new()
		apply(w.departure,data.departure,"age start scroll pan_seconds")
	apply(w.opening,data.opening,OPENING)
	apply(w.orders,data.orders,"opened row")
	apply(w.pub,data.pub,PUB)
	apply(w.shop,data.shop,SHOP)
	apply(w,data.world,WORLD)
	apply(w.model,data.travel,"current cursor days remaining")
	apply(w.retainer,data.avatar,"distance facing")
	w.sound.stop()
	for player in w.effects.values():
		player.stop()
	w.score(field.mode not in ["Results","Epilogue"] if field else deployment != null)
	w.music.seek(data.music)
	w.queue_redraw()

static func digest(payload: PackedByteArray) -> PackedByteArray:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(payload)
	return hash.finish()

static func save(w: Node, path := SLOT) -> String:
	var payload := var_to_bytes(snapshot(w))
	var temp := path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		return "Save failed"
	file.store_buffer(digest(payload))
	file.store_buffer(payload)
	file.flush()
	var ok := file.get_error() == OK and file.get_length() == payload.size()+32
	file.close()
	if not ok or DirAccess.rename_absolute(temp,path) != OK:
		return "Save failed"
	return "Quicksaved"

static func load_slot(w: Node, path := SLOT) -> String:
	if not FileAccess.file_exists(path):
		return "No quicksave"
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() <= 32 or digest(bytes.slice(32)) != bytes.slice(0,32):
		return "Damaged save"
	# Object decoding stays disabled. Only game-owned constructors run.
	var data = bytes_to_var(bytes.slice(32))
	if data is Dictionary and data.get("version") == 1:
		data.house.stock = {}
		data.shop = take(preload("res://outfitter.gd").new(),SHOP)
		for row in data.members:
			row.accessory = ""
		if data.candidate != null:
			data.candidate.accessory = ""
		if data.has("field"):
			for row in data.field.units:
				if row.enemy:
					row.member.accessory = ""
		data.version = 2
	if data is Dictionary and data.get("version") == 2:
		data.house.contract = ""
		data.pub = take(preload("res://pub.gd").new(),PUB)
		if data.has("deployment"):
			data.deployment.commission = ""
		if data.has("field"):
			data.field.game.commission = ""
		data.version = 3
	if data is Dictionary and data.get("version") == 3:
		data.house.territories = []
		data.version = 4
	if data is Dictionary and data.get("version") == 4:
		data.house.merge({"dispatch":"","away_index":-1,"completed":0,"report":""})
		data.pub.pick = -1
		data.version = 5
	if data is Dictionary and data.get("version") == 5:
		data.opening = {"scene":0,"page":0,"age":0.0}
		data.version = 6
	if data is Dictionary and data.get("version") == 6:
		data.menu.dismissing = false
		data.version = 7
	if data is Dictionary and data.get("version") == 7:
		data.world.nights = 0
		data.world.night_phase = 0.0
		if data.pub.tab == 3:
			data.pub.tab = 4
		data.version = 8
	if data is Dictionary and data.get("version") == 8:
		for party in data.parties + data.leaving:
			party.company = 0
		data.version = 9
	if data is Dictionary and data.get("version") == 9:
		data.orders = {"opened":false,"row":0}
		data.version = 10
	if data is Dictionary and data.get("version") == 10:
		if data.has("field"):
			data.field.recap = -1
			data.field.recap_age = 0.0
		data.version = VERSION
	if not data is Dictionary or data.get("version") != VERSION:
		return "Incompatible save"
	restore(w,data)
	return "Quickloaded"
