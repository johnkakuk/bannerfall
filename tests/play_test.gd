extends SceneTree

var world := preload("res://world.tscn").instantiate()

func press(key: Key, scene: Node = world) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	scene._unhandled_input(event)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.add_child(world)
	await process_frame
	for id in world.EFFECT_DB:
		assert(world.effects.has(id) == ResourceLoader.exists("res://audio/local/%s.wav" % id))
	var images := {}
	for job in world.house.roster[0].PROFILES:
		for enemy in [false,true]:
			for rear in [false,true]:
				for step in 5:
					var pose: Texture2D = world.portraits.pose(job,enemy,rear,step)
					assert(pose.get_height() == 46 and pose.get_width() <= 52)
					images[pose.get_image().get_data().hex_encode()] = true
	assert(images.size() == 260)
	const Reactions = preload("res://reactions.gd")
	assert(Reactions.display_hp(40,0,0) == 40)
	assert(Reactions.display_hp(40,0,0.2) > 0 and Reactions.display_hp(40,0,0.2) < 40)
	assert(Reactions.display_hp(40,0,0.4) == 0)
	assert(Reactions.display_hp(0,18,Reactions.RISE) == 18)
	var knees := {}
	var portraits := {}
	for job in world.portraits.ORDER:
		for pose in world.portraits.kneeling[job]:
			assert(pose.get_height() == 33)
			knees[pose.get_image().get_data().hex_encode()] = true
		for faction in world.portraits.faces[job]:
			for side in [56,80,128]:
				assert(faction[side].get_size() == Vector2(side,side))
			portraits[faction[56].get_image().get_data().hex_encode()] = true
	assert(portraits.size() == 28 and knees.size() == 28)
	# Compare the silhouettes, not just pose IDs. The crossing foot hides
	# the far shoe while the open contact shows two separated feet.
	for job in world.portraits.march:
		for pair in world.portraits.march[job]:
			check_contacts(pair)
	var sprite = world.retainer
	for row in [1,3]:
		check_contacts(sprite.march[row])
	assert(sprite.frames.size() == 25)
	for moving in [true,false]:
		var period: float = sprite.STRIDE_SECONDS if moving else sprite.MARCH_SECONDS
		var sequence := []
		for beat in 7:
			var travel: float = sprite.cycle(period * beat / 6.0,moving)
			sequence.append(sprite.Gait.pose(travel,false))
		assert(sequence == [3,3,0,4,4,0,3])
	assert(sprite.Gait.pose(0.0,false) == 0)
	assert(sprite.Gait.torso_lift(0.0,false) == 0)
	for tick in 44:
		var progress := tick+0.5
		var expected := 1 if sprite.Gait.pose(progress,false) == 0 else 0
		assert(sprite.Gait.torso_lift(progress,false) == expected)
		assert(sprite.Gait.torso_lift(progress,true) == 0)
	assert(sprite.Gait.pose(5.0,true) == 1)
	assert(sprite.Gait.pose(17.0,true) == 0)
	assert(sprite.Gait.pose(25.0,true) == 2)
	if ResourceLoader.exists("res://audio/combat.ogg"):
		assert(world.music.stream.resource_path.ends_with("combat.ogg"))
	assert(world.deployment.team.size() == 3 and world.deployment.limit == 3)
	press(KEY_ENTER)
	assert(world.field.cursor == world.field.game.units[0].pos)
	assert(world.field.game.active.enemy)
	for unit in world.field.game.units:
		assert(unit.hp == (unit.member.max_hp() if unit.enemy else 1))
	press(KEY_K)
	press(KEY_E)
	press(KEY_ENTER)
	assert(world.field.game.units.size() == 6)
	check_grips(world.field.view)
	check_signature_attacks(world.field.view)
	var lettering = world.field.view.combat_text
	for letter in "0123456789+ CriticalMiss!coins":
		var glyph: Texture2D = lettering.glyph(letter,lettering.GOLD)
		assert(glyph.get_height() == 10)
		assert(glyph.get_image().get_used_rect().has_area() == (letter != " "))
	for viewport in [world.get_viewport_rect(), Rect2(0,0,960,540)]:
		for won in [true,false]:
			var bounds: Rect2 = world.field.view.outcome.emblem_rect(viewport,won)
			assert(bounds.get_center() == viewport.get_center())
	for unit in world.field.game.units:
		assert(unit.member.max_hp() > 1)
		assert(unit.hp == (1 if unit.enemy else unit.member.max_hp()))
	press(KEY_K)
	press(KEY_J)
	assert(world.deployment.team.size() == 2)
	press(KEY_K)
	assert(world.deployment == null)
	assert(not world.music.stream.resource_path.ends_with("combat.ogg"))
	world.deployment = world.Deployment.new(world.house,0,6)
	press(KEY_ENTER)
	var field = world.field
	assert(field != null and field.game.units.size() == 11)
	for unit in field.game.units:
		assert(unit.hp == unit.member.max_hp())
	assert(field.mode == "Formation")
	press(KEY_J)
	press(KEY_S)
	press(KEY_J)
	assert(field.mode == "Orient")
	for key in [KEY_D,KEY_S,KEY_A,KEY_W]:
		press(key)
		assert(field.pending_facing == field.game.DIRECTIONS[[KEY_D,KEY_S,KEY_A,KEY_W].find(key)])
		await process_frame
	press(KEY_A)
	press(KEY_J)
	assert(field.game.active.facing == Vector2i.LEFT)
	assert(field.game.active.pos == Vector2i(1,4))
	press(KEY_J)
	press(KEY_W)
	press(KEY_J)
	press(KEY_D)
	press(KEY_J)
	press(KEY_ENTER)
	press(KEY_W)
	press(KEY_J)
	assert(field.mode == "Status")
	press(KEY_D)
	Input.action_press("east")
	field.update(0.4)
	Input.action_release("east")
	assert(field.cursor.x == 5)
	press(KEY_K)
	press(KEY_J)
	for step in 3:
		press(KEY_D)
	field.update(0.6)
	await process_frame
	press(KEY_J)
	field.update(0.7)
	assert(field.game.moved and field.mode == "Command")
	press(KEY_J)
	press(KEY_S)
	press(KEY_J)
	assert(field.mode == "Techniques")
	press(KEY_J)
	press(KEY_J)
	assert(field.mode == "Forecast")
	press(KEY_S)
	assert(field.choice == 1)
	press(KEY_J)
	assert(field.mode == "Target" and not field.game.acted)
	press(KEY_J)
	assert(field.choice == 0)
	field.update(0.5)
	await process_frame
	press(KEY_K)
	assert(field.mode == "Target" and field.game.active.member.experience == 0)
	press(KEY_J)
	press(KEY_J)
	field.update(0.5)
	assert(field.mode == "Impact" and field.game.active.member.experience == 20)
	await process_frame
	field.update(1.5)
	assert(field.mode == "Facing")
	await process_frame
	press(KEY_A)
	press(KEY_J)
	assert(field.game.turns == 2)
	for i in 40:
		if field.mode == "Command":
			break
		field.update(1.6)
	assert(field.mode == "Command")
	press(KEY_K)
	press(KEY_J)
	press(KEY_J)
	assert(world.field == null)
	press(KEY_ENTER)
	assert(world.roster.opened)
	for key in [KEY_E, KEY_S, KEY_J, KEY_E, KEY_S, KEY_J, KEY_E, KEY_E]:
		press(key)
		await process_frame
	assert(world.house.roster[0].job == "Archer")
	assert(world.house.roster[0].equipment == "Hawk crest")
	press(KEY_K)
	assert(not world.roster.opened)
	check_camera_return(5)
	check_camera_return(27)
	world.model.cursor = 4
	press(KEY_SHIFT)
	assert(world.rival.parties.size() == 3)
	world.rival.rng.seed = 14
	world.begin_trip()
	world._process(3.0)
	assert(world.rival.engaged and world.model.days == 1 and world.model.remaining.is_empty())
	world._process(1.1)
	press(KEY_K)
	press(KEY_J)
	assert(world.rival.engaged and world.deployment == null)
	await process_frame
	world.house.injured[world.house.roster[0]] = 1
	world._process(world.rival.DURATION)
	press(KEY_K)
	await process_frame
	if ResourceLoader.exists("res://audio/local/mountain.ogg"):
		assert(world.music.stream.resource_path.ends_with("mountain.ogg"))
	assert(world.deployment.team.size() == 5)
	press(KEY_J)
	assert(world.deployment.team.size() == 5)
	press(KEY_S)
	press(KEY_J)
	assert(world.deployment.team.size() == 4)
	press(KEY_ENTER)
	await process_frame
	assert(world.field.mode == "Formation")
	press(KEY_ENTER)
	press(KEY_J)
	press(KEY_J)
	world.field.update(0.1)
	assert(world.field.game.moved)
	await process_frame
	press(KEY_K)
	press(KEY_K)
	assert(world.field.mode == "Command" and world.field.game.result == "")
	world.field.game.finish("Defeat")
	world.field.show_results()
	world.field.update(1.2)
	press(KEY_J)
	assert(world.field == null)
	assert(not world.rival.engaged)
	# Finish a forced one-hit encounter, then check the map overlay and dismissal.
	world.start_battle([world.house.roster[1]])
	field = world.field
	press(KEY_ENTER)
	field.game.active.member.dexterity = 80
	field.game.house.rng.seed = 14  # First contact is a critical hit.
	field.target = field.game.units[1]
	field.target.pos = Vector2i(2,3)
	field.target.hp = 1
	field.skill = "Attack"
	var cues: Array[String] = []
	field.sound.connect(func(id: String) -> void: cues.append(id))
	field.windup()
	world._process(0.5)
	assert(cues == ["swing"])
	assert(field.mode == "Strike" and field.target.hp == 1)
	world._process(0.1)
	assert(field.game.result == "Victory" and field.game.critical)
	world._process(0.19)
	await process_frame
	world._process(1.5)
	assert(field.mode == "Outcome")
	assert(cues == ["swing","clash","victory"])
	world._process(0.6)
	await process_frame
	press(KEY_J)
	world._process(0.6)
	assert(field.mode == "Results" and world.deployment == null)
	assert(not world.music.stream.resource_path.ends_with("combat.ogg"))
	world._process(1.2)
	await process_frame
	assert(field.game.house_points == 1 and field.game.house_xp == 50)
	assert(field.game.earned_exp[field.game.active.member] == 20)
	press(KEY_K)
	assert(world.field == null and world.house.candidate == null)
	# An archer releases before contact. No damage or XP during flight.
	world.start_battle([world.house.roster[2]])
	field = world.field
	press(KEY_ENTER)
	field.target = field.game.units[1]
	field.skill = "Attack"
	cues.clear()
	field.sound.connect(func(id: String) -> void: cues.append(id))
	field.windup()
	assert(field.attack_style == field.Motion.Style.BOW)
	var hp: int = field.target.hp
	var xp: int = field.game.active.member.experience
	field.update(0.71)
	assert(cues == ["release"])
	assert(field.mode == "Strike" and field.target.hp == hp and field.game.active.member.experience == xp)
	field.update(0.18)
	assert(field.mode == "Impact" and field.game.acted)
	assert(cues.size() == 2 and cues[1] in ["body","move"])
	# Exercise the startup ambush through real AI turns and defeat results.
	var demo := preload("res://world.tscn").instantiate()
	root.add_child(demo)
	press(KEY_ENTER,demo)
	press(KEY_ENTER,demo)
	assert(demo.field.mode == "Rival")
	for step in 240:
		if demo.field.mode == "Outcome":
			break
		demo.field.update(0.05)
	assert(demo.field.mode == "Outcome" and demo.field.game.result == "Defeat")
	demo.field.update(1.0)
	await process_frame
	demo.field.update(demo.field.view.OUTCOME_DURATION)
	assert(demo.field.mode == "Results")
	press(KEY_J,demo)
	assert(demo.field.mode == "Results" and demo.field.timer >= 1.1)
	assert(demo.field.game.turns == 3 and demo.house.injured.size() == 3)
	assert(demo.house.points == 0 and demo.house.candidate == null)
	press(KEY_J,demo)
	assert(demo.field == null and demo.deployment == null)
	demo.queue_free()
	# Give the last arrival cue a mixer frame before tearing down the scene.
	await create_timer(0.35).timeout
	world.music.stop()
	await create_timer(0.15).timeout
	world.queue_free()
	await process_frame
	print("Play tests passed")
	quit()

func check_contacts(pair: Array) -> void:
	var crossing: Image = pair[0].get_image()
	var wide: Image = pair[1].get_image()
	var head := Rect2i(0,2,48,14)
	var sandals := Rect2i(0,40,48,6)
	assert(crossing.get_region(head).get_data() == wide.get_region(head).get_data())
	var narrow_span := crossing.get_region(sandals).get_used_rect().size.x
	var wide_span := wide.get_region(sandals).get_used_rect().size.x
	assert(narrow_span > 0 and wide_span > narrow_span)

func check_grips(view: RefCounted) -> void:
	const Motion = preload("res://attack_motion.gd")
	for skill in ["Shove","Palm strike","Mountain fist"]:
		assert(Motion.style("Ashigaru",skill) == Motion.Style.UNARMED)
	for job in ["Monk","Warrior Monk"]:
		assert(Motion.style(job,"Attack") == Motion.Style.UNARMED)
		assert(Motion.style(job,"Mend") == Motion.Style.OTHER)
	assert(Motion.contact(Motion.Style.UNARMED) == 0.4)
	for aim in [Vector2(2,1), Vector2(2,-1)]:
		var lift := Motion.sword_pose(aim,Motion.WINDUP_END,false,view.sword_art)
		var before := Motion.sword_pose(aim,Motion.CUT-0.04,false,view.sword_art)
		var hit := Motion.sword_pose(aim,Motion.CUT,false,view.sword_art)
		var low := Motion.sword_pose(aim,Motion.FOLLOW,false,view.sword_art)
		assert(lift.get_rotation() < before.get_rotation())
		assert(hit.get_rotation()-before.get_rotation() > 0.5)
		assert(low.get_rotation() > hit.get_rotation())
	for facing in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var base: Transform2D = view.attack_transform(Vector2(200,120),facing)
		var sword: Motion.WeaponArt = view.sword_art
		assert(sword.sprite.get_image().get_pixelv(Vector2i(sword.second_grip)).a > 0)
		var span := sword.grip.distance_to(sword.second_grip)
		assert(span >= Motion.HAND.get_width())
		for double in [false,true]:
			for frame in 66:
				var aim := Vector2(2,signi(facing.x+facing.y)).normalized()
				var pose := base*Motion.sword_pose(aim,frame/60.0,double,sword)
				assert(pose.is_finite())
				assert(is_equal_approx((pose*sword.grip).distance_to(pose*sword.second_grip),span))
		var hand := Vector2(11,-12)
		for art in [view.sword_art,view.bow_art]:
			assert(art.sprite.get_image().get_pixelv(Vector2i(art.grip)).a > 0)
			for angle in [-1.91,-0.58,0.0,0.85]:
				var held := base*Motion.socket(hand,angle,art)
				assert((held*art.grip).is_equal_approx(base*hand))
		for aim in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN]:
			var nock := Motion.draw_point(aim)
			var axis := nock.direction_to(Motion.bow_hand(aim))
			var tip := base*(nock+axis*Motion.ARROW.get_width())
			assert(tip.is_equal_approx(base*Motion.arrow_start(aim)))

func check_camera_return(destination: int) -> void:
	var start: Vector2 = world.hero
	var home: float = world.scroll_y
	var day: int = world.model.days
	world.model.cursor = destination
	world.caret = world.model.caret_anchor(destination)
	world.center_on(world.caret.y)
	world.scroll_y = world.target_y
	var away: float = world.scroll_y
	press(KEY_J)
	var sequence: Tween = world.departure
	sequence.pause()
	sequence.custom_step(0.36)
	assert(is_equal_approx(world.scroll_y,away))
	var last := away
	for i in 4:
		sequence.custom_step(0.08)
		world._process(0.08)
		assert(absf(world.scroll_y-home) < absf(last-home))
		assert(world.scroll_y != home and world.hero == start)
		assert(world.model.remaining.is_empty() and world.model.days == day)
		last = world.scroll_y
	press(KEY_K)
	assert(world.model.cursor == destination)
	sequence.custom_step(1.3)
	assert(world.departure == null and is_equal_approx(world.scroll_y,home))
	assert(world.hero == start and world.model.remaining.back() == destination)
	world._process(0.05)
	assert(world.hero != start and world.model.days == day)
	world.model.remaining.clear()
	world.hero = start
	world.progress = 0.0
	world.retainer.distance = 0.0
	world.scroll_y = home
	world.target_y = home

func check_signature_attacks(view: RefCounted) -> void:
	const Motion = preload("res://attack_motion.gd")
	const Signature = preload("res://signature_motion.gd")
	const Hip = preload("res://hip_art.gd")
	for job in ["Ashigaru","Samurai","Kensei","Scout","Shinobi","Spymaster"]:
		assert(Hip.carries(job))
	for job in ["Monk","Archer","Herbalist","Gunner"]:
		assert(not Hip.carries(job))
	# The free hand on the front-right sheet swings over the belt.
	# Keep the sash behind it on both contacts and the passing frame.
	for job in ["Hero","Ashigaru","Samurai","Kensei"]:
		for pose in [3,0,4]:
			var start := Hip.sash_start(1,pose,job)
			assert(start >= (-4 if pose == 3 else -3))
			assert(Hip.sash_start(7,pose,job) >= -3)
			if job == "Hero" and pose == 4:
				assert(start > 0)
	for facing in 8:
		var side := 1 if facing < 4 else -1
		assert(Hip.arm_side(facing,false) == side and Hip.arm_side(facing,true) == -side)
		var mount := Hip.mount(Vector2.ZERO,facing)
		for tick in 44:
			var travel := tick+0.5
			var lift := preload("res://gait.gd").torso_lift(travel,false)
			for walking in [false,true]:
				var belt := Hip.mount(Vector2.UP*lift,facing,travel,walking)
				assert(Hip.hand_center(belt) == (belt*Vector2(-3.5*Hip.SIZE,0)).round())
		assert(mount.origin.y == -16)
		var tip := Vector2(-28*Hip.SIZE,0)
		var march := Hip.mount(Vector2.ZERO,facing,11)
		var left := Hip.mount(Vector2.ZERO,facing,11,true)
		var right := Hip.mount(Vector2.ZERO,facing,33,true)
		assert(left.origin == mount.origin and right.origin == mount.origin)
		assert(Hip.mount(Vector2.ZERO,facing,44,true).is_equal_approx(mount))
		var span := (left*tip).distance_to(right*tip)
		assert(span > 1.3 and span < 2.3)
		assert((mount*tip).distance_to(march*tip) < (mount*tip).distance_to(left*tip))
		assert(Hip.hand_center(march).distance_to(Hip.hand_center(mount)) <= 1)
		var local := mount.affine_inverse()*Hip.hand_center(mount)
		assert(local.x < 0 and local.x > -5 and absf(local.y) <= 1)
		# Project anatomical left separately onto screen X and depth.
		var heading := Vector2.RIGHT.rotated(facing*PI/4)
		var anatomical_left := Vector2(heading.y,-heading.x)
		if absf(anatomical_left.x) > 0.01:
			assert(mount.origin.x*anatomical_left.x > 0)
		if absf(anatomical_left.y) > 0.01:
			assert(Hip.behind(facing) == (anatomical_left.y < 0))
		else:
			assert(Hip.behind(facing) == (heading.y < 0))
	const Field = preload("res://battlefield.gd")
	const Battle = preload("res://battle.gd")
	const House = preload("res://house.gd")
	for job in ["Samurai","Kensei","Shinobi","Spymaster"]:
		var kind := Motion.Style.SAMURAI if job in ["Samurai","Shinobi"] else Motion.Style.KENSEI
		assert(Motion.style(job,"Attack") == kind)
		assert(Motion.style(job,"Long shot") == Motion.Style.BOW)
		for item in Battle.Member.KITS[job].values():
			assert(Motion.style(job,item) == kind)
		for facing in Battle.DIRECTIONS:
			var base: Transform2D = view.attack_transform(Vector2(300,150),facing)
			var aim := Vector2(2,signi(facing.x+facing.y)).normalized()
			for i in 132:
				var t := i/60.0
				var pose := Signature.samurai_pose(aim,t,view.sword_art) if job in ["Samurai","Shinobi"] else Signature.kensei_pose(aim,t,view.sword_art)
				assert((base*pose).is_finite())
				if kind == Motion.Style.KENSEI and t >= Signature.GUIDE and t <= Signature.DOCK:
					var guide := Signature.guide_point(t,view.sword_art)
					assert((pose*guide).distance_to(Signature.sheath_anchor(t)) < 0.01)
		for rival in [true,false]:
			var h := House.new()
			var g := Battle.new(h,h.roster.slice(0,2),0,0)
			g.active = g.units[2 if rival else 1]
			g.active.member = Battle.Member.new("Test",job,h.rng)
			g.active.member.dexterity = 30
			g.earned_exp[g.active.member] = 0
			var field := Field.new(g)
			field.target = g.units[0 if rival else 2]
			field.target.pos = g.active.pos+Vector2i.RIGHT
			field.target.hp = 500
			field.skill = "Attack"
			var cues: Array[String] = []
			field.sound.connect(func(id: String) -> void: cues.append(id))
			field.windup()
			field.update(Motion.contact(kind)-0.01)
			assert(field.target.hp == 500 and cues == ["swing"])
			field.update(0.02)
			var hp := field.target.hp
			assert(hp < 500 and cues == ["swing","clash"])
			field.update(Motion.recovery(kind)-0.01)
			assert(field.mode == "Impact" and field.target.hp == hp)
	assert(Motion.style("Ashigaru","Attack") == Motion.Style.SWORD)
	for skill in ["Attack","Rush","Steal"]:
		assert(Motion.style("Scout",skill) == Motion.Style.SWORD)
	assert(Signature.exposure(0.0) == 0 and Signature.exposure(0.55) == 1)
	assert(Signature.exposure(Signature.CLOSED) == 0)
