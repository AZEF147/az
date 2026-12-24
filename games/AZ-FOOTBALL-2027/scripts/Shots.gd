extends Node
## اختبار آلي: يلتقط صور شاشة (--shots)

func _ready() -> void:
	run.call_deferred()

func snap(n: String) -> void:
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % n)

func run() -> void:
	var ui = get_parent()
	await snap("s01_menu")
	ui.choose_club("player", 1)
	await snap("s02_clubs")
	var bar: int = Game.world.leagues[1].clubs.map(func(c): return c.name).find("FC Barcelona")
	var n := Game.negotiation("first", 1, bar, 6, 3, 1, 58)
	ui.negotiate(n, {"pname": "أحمد", "pos": "FW", "agent": 1})
	await snap("s03_nego")
	ui.signing(n, {"pname": "أحمد", "pos": "FW", "agent": 1})
	await snap("s04_sign")
	Game.new_career("player", 1, bar, "أحمد", "FW")
	Game.career.agent = 1
	Game.sign_contract(n)
	ui.hub()
	await snap("s05_coach")
	Game.career.talk = "after_goal"
	ui.hub()
	await snap("s06_press")
	Game.career.talk = ""
	ui.hub()
	await snap("s07_hub")
	Game.career.events = ["boot"]
	ui.hub()
	await snap("s11_event")
	Game.apply(Events.get_event("player", "boot")[3][0][1])
	Game.career.events = []
	Game.career.callup = true
	ui.hub()
	await snap("s12_callup")
	ui.shop()
	await snap("s13_shop")
	Game.career.callup = false
	Game.career.trust = 80
	ui.play_career()
	var m = ui.match_node
	m.cfg["auto"] = true
	await get_tree().create_timer(1.5).timeout
	await snap("s14_intro")
	m.intro_t = 0.0
	m.lbl_msg.text = ""
	await get_tree().create_timer(4.0).timeout
	await snap("s08_match")
	var result := []
	m.finished.connect(func(sc, _g): result.append_array(sc))
	m.set_physics_process(false)
	var f := 0
	while m.celeb_t <= 0.0 and not m.done and f < 40000:
		m._physics_process(1.0 / 60.0)
		f += 1
	for i in 130:
		m._physics_process(1.0 / 60.0)
	await snap("s15_goal")
	while not m.done:
		m._physics_process(1.0 / 60.0)
	while result.is_empty():
		await get_tree().create_timer(1.0).timeout
	print("FULL MATCH RESULT ", result)
	for i in 40:
		if Game.season_over():
			Game.next_season()
		if Game.career.events.size() > 0:
			Game.apply(Events.get_event("player", Game.career.events.pop_front())[3][0][1])
		Game.career.talk = ""
		Game.finish_round([2, 0], 1, 90)
	Game.career.talk = ""
	ui.offers()
	await snap("s09_offers")
	if Game.career.offers.size() > 0:
		var o: Dictionary = Game.career.offers[0]
		var k := Game.negotiation(o.kind, int(o.league), int(o.club), o.wage, o.years, 1, Game.me().rating)
		print("GREEDY ", Game.submit(k.merged({"wage": 999}, true)).result)
		Game.sign_contract(k)
		print("SIGNED ", Game.my_club().name, " talk=", Game.career.talk, " mine=", Game.career.squad.filter(func(q): return q.has("me")).size())
	ui.choose_nation()
	await snap("s10_nations")
	print("LOAD ", Game.load_career(), " awards=", Game.career.awards.size(), " fans=", Game.career.fans)
	Game.career.callup = true
	ui.play_international()
	ui.match_node.cfg["auto"] = true
	ui.match_node.set_physics_process(false)
	while ui.match_node and not ui.match_node.done:
		ui.match_node._physics_process(1.0 / 60.0)
	await get_tree().create_timer(5.0).timeout
	print("INTL caps=", Game.career.caps)
	get_tree().quit()
