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
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--nettest="):
			await nettest(ui, a.trim_prefix("--nettest="))
			get_tree().quit()
			return
	if "--balance" in OS.get_cmdline_user_args():
		await balance(ui)
		get_tree().quit()
		return
	await get_tree().create_timer(1.4).timeout
	await snap("s00a_intro")
	await get_tree().create_timer(2.6).timeout
	await snap("s00_title")
	for n in ui.layer.get_child(0).get_children():
		if not n is SubViewportContainer:
			n.visible = false
	await get_tree().create_timer(0.3).timeout
	await snap("art_clean")
	ui.main_menu()
	await snap("s01_menu")
	Settings.page(ui)
	await snap("x1_settings")
	Settings.guide(ui)
	await snap("y5_guide")
	Settings.privacy(ui)
	await snap("x2_privacy")
	Settings.about(ui)
	await snap("x3_about")
	Arena.page(ui)
	await snap("s01b_events")
	ui.main_menu()
	ui.create_player()
	await snap("s02_create")
	ui.trial = {"pname": "أحمد", "pos": "FW", "nation": "مصر", "drill": 0, "goals": 0, "win": 0}
	ui.choose_academy()
	await snap("s16_academy")
	ui.trial.academy = ui.ACADEMIES[0]
	ui.academy_hub()
	ui.play_drill()
	var d = ui.match_node
	await get_tree().create_timer(1.2).timeout
	await snap("s17_drill")
	d.set_physics_process(false)
	var guard := 0
	while not d.done and guard < 6000:
		if d.owner_p == d.locked() and d.pause_t <= 0.0 and d.drill_t < 0.0:
			d.shoot(d.locked(), 0.5, randf_range(-1, 1))
		d._physics_process(1.0 / 60.0)
		guard += 1
	await get_tree().create_timer(3.0).timeout
	print("DRILL goals=", ui.trial.drill, " step=", ui.trial.step)
	ui.trial.step = 2
	ui.trial.goals = 1
	ui.academy_hub()
	await snap("s18_report")
	ui.trial.agent = 1
	ui.show_trial_offers()
	await snap("s19_offers")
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
	await snap("s26_plan")
	Game.career.season_plan = "scorer"
	ui.hub()
	await snap("s07_hub")
	ui.activities()
	await snap("s27_week")
	ui.phone()
	await snap("s33_phone")
	Profile.phone(ui, "bank")
	await snap("s40_bank")
	Profile.show(ui)
	await snap("s41_profile")
	Game.career.titles = [{"kind": "league", "season": 1, "club": "x"}, {"kind": "cup", "season": 1, "club": "x"}, {"kind": "ucl", "season": 2, "club": "x"}, {"kind": "boot", "season": 2, "club": "x"}, {"kind": "ball", "season": 2, "club": "x"}, {"kind": "young", "season": 1, "club": "x"}]
	Profile.show(ui)
	await snap("s42_titles")
	for sc in ui.find_children("*", "ScrollContainer", true, false):
		sc.scroll_vertical = 420
	await get_tree().process_frame
	await snap("s42b_titles")
	Game.career.titles = []
	ui.celebrate("league")
	await get_tree().create_timer(3.5).timeout
	await snap("s43_party")
	ui.league_tab = 2
	ui.league_page()
	await snap("s44_assists")
	ui.play_career()
	var sm = ui.match_node
	sm.intro_t = 0.0
	sm.pause_t = 0.0
	var shot_i := 34
	for type in ["corner", "free", "throw", "penalty"]:
		var sd: int = sm.human_side()
		var at: Vector3 = {"corner": Vector3((sm.HL - 0.3) * sm.dir(sd), 0, -(sm.HW - 0.3)), "free": Vector3((sm.HL - 23.0) * sm.dir(sd), 0, 4), "throw": Vector3(10, 0, sm.HW + 0.25), "penalty": Vector3((sm.HL - 11.0) * sm.dir(sd), 0, 0)}[type]
		sm.ball.position = at
		sm._set_piece(type, sd, at)
		await get_tree().create_timer(1.0 if type == "throw" else 2.6).timeout
		await snap("s%d_%s" % [shot_i, type])
		shot_i += 1
	sm._foul(sm.team(1 - sm.human_side())[5], sm.locked())
	sm._show_card(Color("#ffd400"))
	await get_tree().create_timer(0.7).timeout
	await snap("s38_card")
	sm.queue_free()
	ui.match_node = null
	ui.screen("x")
	ui.market()
	await snap("s28_market")
	ui.m_filter.q = "mbappe"
	ui.market()
	await snap("s29_search")
	ui.m_filter.q = ""
	Game.career.events = ["boot"]
	ui.hub()
	await snap("s11_event")
	Game.apply(Events.get_event("boot")[3][0][1])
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
	var pm := PreMatch.make(m.cfg, [0, 1].map(func(s): return m.team(s).map(func(p): return p.data)))
	m.hud.add_child(pm)
	m.lbl_msg.text = ""
	await snap("s14b_lineups")
	pm.queue_free()
	m.intro_t = 0.0
	for v in [Vector3.ZERO, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD]:
		m.do_skill(m.locked(), v)
	m.lbl_msg.text = ""
	await get_tree().create_timer(4.0).timeout
	m.bug.flash("%s  23'" % m.team(1)[6].data.name, Color(m.cfg.teams[1].color), "red")
	m.bug.reds = [0, 1]
	await snap("s08_match")
	var result := []
	m.finished.connect(func(sc, _g): result.append_array(sc))
	m.coaches.instruct(0)
	await get_tree().create_timer(1.2).timeout
	await snap("y1_instruct")
	m.set_physics_process(false)
	var f := 0
	while m.celeb_t <= 0.0 and not m.done and f < 40000:
		m._physics_process(1.0 / 60.0)
		f += 1
	for i in 130:
		m._physics_process(1.0 / 60.0)
	await snap("s15_goal")
	m.coaches.goal(0)
	await get_tree().create_timer(0.8).timeout
	m.coaches.goal_cut(0)
	await snap("y2_goal")
	m.done = true
	m.score = [2, 1]
	m.coaches.ceremony()
	await get_tree().create_timer(1.6).timeout
	await snap("y3_win")
	await get_tree().create_timer(7.2).timeout
	await snap("y4_shake")
	if is_instance_valid(m): # ممكن الحفل يخلص لوحده والماتش يتقفل
		m.coaches._finish()
		m.done = false
		m.coaches.cine = false
		while not m.done:
			m._physics_process(1.0 / 60.0)
	while result.is_empty():
		await get_tree().create_timer(1.0).timeout
	print("FULL MATCH RESULT ", result)
	for i in 40:
		if Game.season_over():
			ui.season_report()
			await snap("s30_report")
			Plus.claim()
			Game.next_season()
			print("POINTS ", Game.me().points)
		Game.career.season_plan = "scorer"
		if Game.career.events.size() > 0:
			Game.apply(Events.get_event(Game.career.events.pop_front())[3][0][1])
		Game.career.talk = ""
		Game.finish_round([2, 0], 1, 90)
	Game.career.talk = ""
	Game.career.talk = ""
	Game.career.events = []
	ui.hub()
	await snap("s20_press")
	ui.press_cat = "opinion"
	ui.press(0)
	await snap("x4_opinion")
	ui.press_cat = ""
	var radar_at := 0
	for k in Game.career.press.size():
		if Game.career.press[k].has("radar"):
			radar_at = k
			break
	ui.press(radar_at)
	ui.layer.get_child(0).get_child(0).set_deferred("scroll_vertical", 300)
	await snap("x5_radar")
	ui.offers()
	await snap("x6_offers")
	var was: Dictionary = Game.career.duplicate(true)
	Game.career.role = "manager"
	Game.career.trust = 80
	Jobs.make()
	Jobs.page(ui)
	await snap("x7_jobs")
	Game.career = was
	ui.press(1)
	await snap("s21_press2")
	ui.hub()
	await snap("s22_hub")
	ui.my_page()
	await snap("s23_me")
	ui.league_page()
	await snap("s24_league")
	ui.scorers()
	await snap("s25_scorers")
	print("PRESS ", Game.career.press.size(), " top=", Game.top_scorers(3))
	ui.offers()
	await snap("s09_offers")
	if Game.career.offers.size() > 0:
		var o: Dictionary = Game.career.offers[0]
		var k := Game.negotiation(o.kind, int(o.league), int(o.club), o.wage, o.years, 1, Game.me().rating)
		print("GREEDY ", Game.submit(k.merged({"wage": 999}, true)).result)
		Game.sign_contract(k)
		print("SIGNED ", Game.my_club().name, " talk=", Game.career.talk, " mine=", Game.career.squad.filter(func(q): return q.has("me")).size())
	Game.career.season_plan = "rock"
	ui.my_page()
	await snap("s31_me")
	print("LOANREQ ", Plus.loan_offers())
	var lo: Array = Game.career.offers.filter(func(o): return o.kind == "loan")
	if lo.size() > 0:
		var home: String = Game.my_club().name
		var ln := Game.negotiation("loan", int(lo[0].league), int(lo[0].club), lo[0].wage, 1, 1, Game.me().rating)
		Game.sign_contract(ln)
		var away: String = Game.my_club().name
		Game.next_season()
		print("LOAN ", home, " -> ", away, " -> ", Game.my_club().name)
	var keep := Game.career.duplicate(true)
	Game.new_career("manager", 1, 0, "", "")
	Game.career.budget = 500
	var all := Plus.pool()
	var free: Dictionary = all.filter(func(p): return p.status == "free")[0]
	var lp: Dictionary = all.filter(func(p): return p.status == "loan")[0]
	var before: int = Game.career.squad.size()
	print("POOL ", all.size(), " | ", Plus.sign_player(free, false), " | ", Plus.sign_player(lp, true), " | ", Plus.release(14, false), " | ", Plus.release(14, true), " size ", before, "->", Game.career.squad.size())
	ui.my_players()
	await snap("s32_sell")
	ui.hub()
	Game.career.meeting = false
	Game.career.talk = ""
	Game.career.events = []
	Game.career.fresh = false
	ui.hub()
	await snap("s45_mhub")
	ui.squad(6)
	await snap("s46_lineup")
	ui.contracts()
	await snap("s47_contracts")
	Game.career.trust = 100
	print("REQUEST ", Boss.request("signing"), " | ", Boss.request("budget"))
	Game.career.asked_at = -99
	ui.requests()
	await snap("s62_requests")
	Game.career.meeting = true
	ui.hub()
	await snap("s48_meeting")
	Game.career.meeting = false
	Boss.renew(Boss.expiring()[0] if Boss.expiring().size() > 0 else Game.career.squad[1], 3, 500)
	Game.career.meeting = false
	Game.career.events = []
	Game.career.talk = ""
	Game.career.fresh = false
	Game.settings.reward_last = -10
	ui.hub()
	await snap("u01_home")
	ui.table()
	await snap("u02_table")
	Tables.squad_list(ui)
	await snap("u03_squad")
	ui.squad()
	await snap("u04_lineup")
	City.open(ui)
	await get_tree().create_timer(0.5).timeout
	await snap("u05_city")
	City.open(ui, "stadium")
	await get_tree().create_timer(0.3).timeout
	await snap("u06_upgrade")
	print("CITY ", City.upgrade("stadium"), " | ", Dash.claim(), " | ", Game.career.ledger)
	ui.finances()
	await snap("u07_money")
	Tables.calendar(ui)
	await snap("u08_calendar")
	ui.market()
	await snap("u09_market")
	Dash.rewards(ui)
	await get_tree().create_timer(0.3).timeout
	Screens.world(ui, 2)
	Screens.add_wire()
	Screens.world(ui, 2)
	await snap("u1_world")
	Screens.world(ui, 1)
	await snap("u2_stats")
	Game.news("وصلك 2 عرض انتقال!")
	Screens.inbox(ui)
	await snap("u3_inbox")
	Screens.training(ui)
	await snap("u4_training")
	Screens._run_drill(ui)
	await snap("u5_drill")
	Screens.fixtures(ui)
	await snap("u6_fixtures")
	Screens.channel(ui)
	await snap("u7_channel")
	Screens.gift(ui)
	await snap("u8_gift")
	var keep_round: int = Game.career.round
	Game.career.round = 0
	Game.career.pre = {}
	ui.hub()
	await snap("u9_pre")
	print("PRE ", Game.pre_due(), " ", Game.career.pre.games.map(func(g): return g.kind), " ", Game.cup_name())
	Game.career.round = keep_round
	var keep_c: Dictionary = Game.career.duplicate(true)
	ui.choose_league("manager")
	await snap("v1_leagues")
	Settings.page(ui)
	await snap("v2_settings")
	Career.squad_page(ui, 0)
	await snap("v3_squad")
	Career.squad_page(ui, 2)
	await snap("v4_academy")
	Career.player_card(ui, Game.academy()[0], 2)
	await snap("v5_card")
	Game.reset_world()
	Game.new_career("player", 1, 0, "أحمد", "FW")
	if true:
		Game.career.me.age = 34
		Career.retire_page(ui)
		await snap("v6_retire")
		Game.retire()
		print("RETIRED ", Game.career.role, " offers=", Game.career.job_offers.size(), " squad=", Game.career.squad.size())
		Jobs.page(ui)
		await snap("v7_jobs")
		Jobs.accept(ui, Game.career.job_offers[0])
	Game.career.club_since = -5
	Game.career.trust = 80
	Game.career.wallet = 500.0
	Career.club_page(ui)
	await snap("v8_club")
	Game.buy_club()
	Career.club_page(ui)
	await snap("v9_owner")
	Career.presser(ui, 2, 0)
	await snap("v10_presser")
	Career.explore(ui)
	await snap("v11_explore")
	Career.explore_club(ui, 0, 2)
	await snap("v12_club")
	Career.explore_club(ui, 0, 2, 1)
	await snap("v13_acad")
	var cp: Dictionary = Game.world.leagues[0].clubs[2].players[0]
	Tables.offer(ui, {"name": cp.name, "pos": cp.pos, "rating": int(cp.rating), "age": int(cp.age), "club": Game.world.leagues[0].clubs[2].name, "color": "#cc0000", "li": 0, "ci": 2, "status": "club"})
	await snap("v14_offer")
	Game.career.month_season = 0
	Game.career.monthly = {"month": "أغسطس", "winners": {"player": {"name": "Test", "club": "X", "me": true}, "keeper": {"name": "Test", "club": "X", "me": false},
		"coach": {"name": "Test", "club": "X", "me": false}, "president": {"name": "Test", "club": "X", "me": false}}}
	Monthly.page(ui)
	await snap("v16_month")
	ui.choose_league("manager")
	await snap("v17_leagues")
	for yr in 3:
		var tier_was: String = Game.league().id
		Game.next_season()
		print("SEASON ", tier_was, " -> ", Game.league().id, " ", Game.my_club().name, " clubs=", Game.world.leagues.map(func(l): return l.clubs.size()).reduce(func(a, b): return a + b), " owner=", Game.is_owner())
		if not Game.career.get("gala", []).is_empty():
			Awards.gala(ui, 0)
			await snap("v15_gala")
			print("GALA ", Game.career.gala.map(func(a): return [a.title, a.top[0].name if a.top else "-"]))
	var bad: Array = Game.world.leagues.filter(func(l): return l.clubs.size() % 2 != 0).map(func(l): return l.id)
	print("ODD ", bad)
	Game.load_career()
	print("LOAD2 ", Game.league().id, " ", Game.my_club().name)
	for l in Game.world.leagues:
		if l.has("up"):
			var i: int = Game.world.leagues.find(l)
			Game.new_career("manager", i, 0, "", "")
			Game.finish_round([1, 0])
			print("TIER ", l.id, " ", Game.cup_title(), " r=", Game.career.round)
	Game.career = keep_c
	Game.save()
	Game.apply_pyramid()
	Dash.rewards(ui)
	await snap("u10_rewards")
	ui.hub()
	Shell.drawer(ui)
	await get_tree().create_timer(0.4).timeout
	await snap("u11_drawer")
	ui.main_menu()
	await get_tree().create_timer(0.4).timeout
	await snap("u12_menu")
	ui.hub()
	ui.watch = true
	ui.play_career()
	var wm = ui.match_node
	wm.intro_t = 0.0
	wm.pause_t = 0.0
	wm.sim_speed = 4
	await get_tree().create_timer(6.0).timeout
	await snap("s49_watch")
	wm.sim_speed = 1
	wm.line_up.open_subs()
	await snap("s50_subs")
	wm.substitute(wm.cfg.human, 9, wm.bench(wm.cfg.human)[0])
	wm.line_up.close_subs()
	wm._half_time()
	await get_tree().create_timer(1.0).timeout
	await snap("s60_dressing")
	wm.line_up.dressing.team_talk("fire")
	wm.line_up.dressing.refresh(3)
	await get_tree().create_timer(0.5).timeout
	await snap("s61_talk")
	wm.line_up.dressing.player_talk(3, "trust")
	await get_tree().create_timer(0.4).timeout
	await snap("s63_after")
	wm.line_up.open_subs()
	wm.line_up.close_subs()
	wm.line_up.dressing.done.emit()
	wm.kickoff(1)
	for cm in 4:
		Game.settings.cam = cm + 1
		await get_tree().create_timer(1.2).timeout
		await snap("s5%d_cam%d" % [cm + 1, cm + 1])
	Game.settings.cam = 0
	wm.cfg.report = true
	wm.score = [2, 1]
	wm.goal_log = [[0, wm.team(0)[9].data.name, wm.team(0)[7].data.name, 23], [1, wm.team(1)[-1].data.name, "", 51], [0, wm.team(0)[-1].data.name, "", 77]]
	wm._praise(wm.team(0)[9].data.name, 3.0)
	wm.events = [[34, 1, "yellow", wm.team(1)[5].data.name], [60, 0, "in", wm.team(0)[8].data.name], [60, 0, "out", wm.team(0)[6].data.name]]
	wm.shot_n = [9, 4]
	wm.target_n = [5, 2]
	wm.corners = [4, 1]
	wm.poss = [58.0, 42.0]
	wm.clock = 89.9
	wm._skip()
	await get_tree().create_timer(0.4).timeout
	var rep: Report = wm.hud.get_children().filter(func(n): return n is Report)[0]
	await snap("r00_cover")
	rep.open()
	await get_tree().create_timer(0.4).timeout
	await snap("r01_summary")
	rep.show_tab(1)
	await snap("r02_lineups")
	rep.show_tab(2)
	await snap("r03_ratings")
	rep.show_tab(3)
	await snap("r04_stats")
	rep.show_tab(4)
	await snap("r05_heat")
	rep.done.emit()
	await get_tree().create_timer(0.3).timeout
	print("MANAGER goals_log ", Game.top_scorers(2), " assists ", Game.top_assists(2), " record ", Game.career.record, " budget ", Game.career.budget)
	Game.next_season()
	print("AFTER SEASON size ", Game.career.squad.size(), " loaned=", Game.career.loaned.size())
	Game.career = was
	Game.save()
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

## إحصاء سريع لواقعية المباريات
func balance(ui) -> void:
	var tot := {}
	for n in 12:
		var nations: Array = Game.world.nations
		ui.screen("x")
		ui.start_match({"teams": [ui.nation_team(nations[n % 8]), ui.nation_team(nations[(n + 3) % 8])], "human": 0, "minutes": 5, "auto": true, "weather": 0}, func(_s, _g): pass)
		var m = ui.match_node
		m.intro_t = 0.0
		m.set_physics_process(false)
		var types := {}
		var last := {}
		var f := 0
		var stuck := 0.0
		while not m.done and f < 60000:
			if m.celeb_t > 0.0:
				m.celeb_t = 0.0
				m.replay = []
				m.history = []
				m.kickoff(m.after_replay)
			m._physics_process(1.0 / 60.0)
			if not m.sp.is_empty() and m.sp != last:
				types[m.sp.type] = types.get(m.sp.type, 0) + 1
			last = m.sp
			f += 1
		for k in types:
			tot[k] = tot.get(k, 0) + types[k]
		for k in [["goals", m.score[0] + m.score[1]], ["shots", m.shots], ["on", m.on_target], ["saves", m.saves], ["fouls", m.fouls[0] + m.fouls[1]], ["done", int(m.done)]]:
			tot[k[0]] = tot.get(k[0], 0) + k[1]
		m.queue_free()
		await get_tree().process_frame
		ui.match_node = null
	print("BALANCE per 12 matches ", tot)

## ماتش أونلاين بين نسختين من اللعبة (محتاج سيرفر: --server=ws://...)
func nettest(ui, role: String) -> void:
	Engine.max_fps = 60
	RenderingServer.render_loop_enabled = false # من غير رسم إلا وقت الصور
	await get_tree().create_timer(1.0 if role == "host" else 4.0).timeout
	if role == "host":
		seed(1)
		Lobby.host(ui, 0, 0)
		var f := FileAccess.open("/tmp/az_room", FileAccess.WRITE)
		f.store_string("127.0.0.1")
		f.close()
	else:
		Lobby.guest(ui, FileAccess.get_file_as_string("/tmp/az_room"), 0, 1)
	var wait := 0
	while not is_instance_valid(ui.match_node) and wait < 200:
		await get_tree().create_timer(0.1).timeout
		wait += 1
	print("NET ", role, " match=", is_instance_valid(ui.match_node))
	if not is_instance_valid(ui.match_node):
		return
	var m = ui.match_node
	await get_tree().create_timer(2.0).timeout
	await netsnap("n_%s_lineups" % role)
	await get_tree().create_timer(14.0).timeout
	# نضغط جري وتمرير وتسديد ونتأكد إنها وصلت
	m.pad.stick_vec = Vector2(1.0 if role == "host" else -1.0, 0.0)
	for i in 6:
		m.pad.tapped["pass"] = true
		m.pad.shot_power = 0.6
		await get_tree().create_timer(1.0).timeout
	m.pad.stick_vec = Vector2.ZERO
	await netsnap("n_%s_play" % role)
	var at: Array = m.players.slice(0, 3).map(func(p): return Vector2(p.position.x, p.position.z).snapped(Vector2.ONE))
	print("NET ", role, " clock=", snappedf(m.clock, 1.0), " score=", m.score, " players=", m.players.size(), " ball=", m.ball.position.snapped(Vector3.ONE), " p=", at)
	if role == "host":
		m.half = 2
		m.clock = 89.9
	var until := 0
	while is_instance_valid(ui.match_node) and until < 250 and not _report(m):
		await get_tree().create_timer(0.2).timeout
		until += 1
	await get_tree().create_timer(0.5).timeout
	await netsnap("n_%s_end" % role)
	print("NET ", role, " end report=", _report(m), " score=", m.score if is_instance_valid(m) else [])
	await get_tree().create_timer(3.0).timeout

func _report(m) -> bool:
	return is_instance_valid(m) and m.hud.get_children().any(func(c): return c is Report)

func netsnap(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://%s.png" % n)
	RenderingServer.render_loop_enabled = false
