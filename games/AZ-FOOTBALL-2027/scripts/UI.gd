extends Node
## كل القوائم

var layer: CanvasLayer
var box: VBoxContainer
var theme := Theme.new()
var cup := {}
var last_note := ""
var match_node: Node3D

func _ready() -> void:
	theme.default_font = load("res://fonts/DejaVuSans.ttf")
	theme.default_font_size = 24
	for st in [["normal", "#16324f"], ["hover", "#1f4a75"], ["pressed", "#22a35a"], ["focus", "#00000000"]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(st[1])
		sb.set_corner_radius_all(12)
		sb.set_content_margin_all(12)
		theme.set_stylebox(st[0], "Button", sb)
		if st[0] != "focus":
			theme.set_stylebox(st[0], "OptionButton", sb)
	var args := OS.get_cmdline_user_args()
	if "--shots" in args:
		add_child(load("res://scripts/Shots.gd").new())
	main_menu()

# ---------- أدوات ----------
func screen(title: String, sub := "") -> void:
	if layer:
		layer.queue_free()
	layer = CanvasLayer.new()
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color("#08121f")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.theme = theme
	layer.add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 180)
	for s in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 24)
	sc.add_child(m)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	m.add_child(box)
	text(title, 40, Color("#35d07f"))
	if sub:
		text(sub, 22, Color("#9fb3c8"))

func text(t: String, size := 24, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l

func button(t: String, cb: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size.y = 58
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(cb)
	(parent if parent else box).add_child(b)
	return b

func grid(cols: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.layout_direction = Control.LAYOUT_DIRECTION_RTL
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	box.add_child(g)
	return g

# ---------- القوائم ----------
func main_menu() -> void:
	screen("AZ FOOTBALL 2027", "AZ FUTURE STUDIO")
	if Game.load_career():
		button("متابعة المسيرة: " + Game.my_club().name, hub)
	button("مسيرة لاعب", func(): choose_league("player"))
	button("مسيرة مدرب", func(): choose_league("manager"))
	button("كأس العالم", choose_nation)
	button("مباراة ودية", friendly)

func choose_league(role: String) -> void:
	screen("اختر الدوري")
	var g := grid(3)
	for i in Game.world.leagues.size():
		button(Game.world.leagues[i].name, func(): choose_club(role, i), g)
	button("رجوع", main_menu)

func choose_club(role: String, li: int) -> void:
	screen("اختر النادي", Game.world.leagues[li].name)
	var g := grid(3)
	var clubs: Array = Game.world.leagues[li].clubs
	for i in clubs.size():
		button("%s  (%d)" % [clubs[i].name, clubs[i].str], func():
			if role == "player":
				create_player(li, i)
			else:
				Game.new_career("manager", li, i, "", "")
				hub(), g)
	button("رجوع", func(): choose_league(role))

func create_player(li: int, ci: int) -> void:
	screen("اصنع لاعبك", "تبدأ ناشئاً عمره 17 سنة وتقييمه 58")
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "اسم اللاعب"
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size.y = 58
	box.add_child(name_edit)
	text("المركز")
	var g := grid(3)
	for pos in ["FW", "MF", "DF"]:
		button(Game.POS_AR[pos], func():
			var n := name_edit.text.strip_edges()
			contract(li, ci, n if n else "لاعب AZ", pos), g)
	button("رجوع", func(): choose_club("player", li))

func contract(li: int, ci: int, pname: String, pos: String) -> void:
	screen("عقد احترافي", Game.world.leagues[li].clubs[ci].name)
	text("اللاعب: %s\nالمركز: %s\nالمدة: 3 مواسم\nالراتب: 8 آلاف يورو أسبوعياً" % [pname, Game.POS_AR[pos]], 28)
	button("توقيع العقد", func():
		Game.new_career("player", li, ci, pname, pos)
		hub())
	button("رجوع", func(): create_player(li, ci))

func interview() -> void:
	var d := Game.dialogue(Game.career.talk)
	screen("مقابلة مع " + d.who)
	text(d.q, 30, Color("#ffd54a"))
	for a in d.answers:
		button(a[0], func():
			Game.answer(a)
			screen("مقابلة مع " + d.who)
			text(a[4], 30)
			text("ثقة %s: %d/100  •  المعنويات: %d/100" % ["المدرب" if Game.career.role == "player" else "الإدارة", Game.career.trust, Game.career.morale])
			button("متابعة", hub))

func hub() -> void:
	var c := Game.career
	if c.talk != "":
		interview()
		return
	var clubs: Array = Game.league().clubs
	var rank: int = Game.standings().find(int(c.club)) + 1
	screen(Game.my_club().name, "%s  •  الموسم %d  •  المركز %d  •  البطولات %d" % [Game.league().name, c.season, rank, c.trophies])
	if last_note:
		text(last_note, 24, Color("#ffd54a"))
		last_note = ""
	if c.role == "player":
		var p := Game.me()
		text("%s — %s — التقييم %d — العمر %d\nمباريات %d  •  أهداف %d  •  الفورمة %.1f\nالعقد %d مواسم  •  الراتب %d ألف  •  الرصيد %d ألف" % [p.name, Game.POS_AR[p.pos], p.rating, p.age, p.apps, p.goals, Game.form(), p.years, p.wage, p.money])
		var sel: String = {"start": "أساسي", "bench": "احتياطي (تدخل في الدقيقة 60)", "out": "خارج القائمة"}[Game.selection()]
		text("ثقة المدرب %d/100  •  وضعك: %s" % [c.trust, sel], 22, Color("#35d07f"))
	else:
		text("تقييم الفريق %d  •  الميزانية %d مليون\nثقة الإدارة %d/100  •  معنويات الفريق %d/100" % [Game.team_rating(c.squad), c.budget, c.trust, c.morale])
		if c.trust <= 10:
			text("تمت إقالتك!", 34, Color("#ff5a5a"))
			button("ابحث عن نادٍ جديد", func(): choose_league("manager"))
			button("القائمة الرئيسية", main_menu)
			return
	if Game.season_over():
		text("انتهى الموسم! البطل: %s" % clubs[Game.standings()[0]].name, 30, Color("#ffd54a"))
		button("بدء موسم جديد", func():
			Game.next_season()
			hub())
	elif Game.cup_due():
		var opp: Dictionary = clubs[Game.cup_opponent()]
		text("الكأس — %s:  %s  ×  %s" % [Game.cup_name(), Game.my_club().name, opp.name], 28)
		button("العب مباراة الكأس", play_cup)
		button("محاكاة", func():
			var s := Game.sim_score(Game.team_rating(c.squad), int(opp.str))
			Game.cup_result(s[0], s[1])
			hub())
	else:
		var m := Game.my_match()
		text("الجولة %d من %d:  %s  ×  %s" % [c.round + 1, c.fixtures.size(), clubs[m[0]].name, clubs[m[1]].name], 28)
		if c.role != "player" or Game.selection() != "out":
			button("العب المباراة", play_career)
		button("محاكاة المباراة", sim_round)
	if c.role == "player":
		if c.offers.size() > 0:
			button("عروض الانتقال (%d)" % c.offers.size(), offers)
		button("تطوير اللاعب (%d نقطة)" % Game.me().points, training)
		button("طلب مقابلة المدرب", func():
			if c.since_talk >= 1:
				c.talk = "bench" if c.trust < 45 else "training"
				hub()
			else:
				last_note = "المدرب: لسه متكلمين، العب مباراة الأول."
				hub())
	else:
		button("التشكيلة والخطة", squad)
		button("سوق الانتقالات", market)
	button("ترتيب الدوري", table)
	button("الأخبار والسجل", news_screen)
	button("القائمة الرئيسية", main_menu)

func sim_round() -> void:
	var c := Game.career
	var m := Game.my_match()
	var s := Game.sim_score(Game.club_strength(m[0]), Game.club_strength(m[1]))
	var mine: int = s[0] if m[0] == int(c.club) else s[1]
	var goals := 0
	var minutes := 90
	if c.role == "player":
		minutes = {"start": 90, "bench": 30, "out": 0}[Game.selection()]
		var chance: float = {"FW": 0.3, "MF": 0.14, "DF": 0.05, "GK": 0.0}[Game.me().pos] * minutes / 90.0
		for i in mine:
			if randf() < chance:
				goals += 1
	last_note = "%d - %d  %s" % [s[0], s[1], Game.finish_round(s, goals, minutes)]
	if c.role == "player":
		Game.place_me()
	hub()

func offers() -> void:
	screen("عروض الانتقال", "راتبك الحالي %d ألف" % Game.me().wage)
	for o in Game.career.offers:
		var club: Dictionary = Game.world.leagues[int(o.league)].clubs[int(o.club)]
		text("%s (%s) — تقييم %d — راتب %d ألف — %d مواسم" % [club.name, Game.world.leagues[int(o.league)].name, club.str, o.wage, o.years])
		var g := grid(3)
		button("قبول وتوقيع", func():
			Game.accept_offer(o)
			hub(), g)
		button("طلب راتب أعلى", func():
			if o.asked:
				return
			o.asked = true
			if randf() < 0.55:
				o.wage = int(o.wage * 1.25) + 1
			else:
				Game.career.offers.erase(o)
				Game.news("%s سحب عرضه." % club.name)
			Game.save()
			offers(), g)
		button("رفض", func():
			Game.career.offers.erase(o)
			Game.save()
			offers(), g)
	button("رجوع", hub)

func news_screen() -> void:
	screen("الأخبار والسجل")
	for t in Game.career.history:
		text(t, 24, Color("#ffd54a"))
	for t in Game.career.news:
		text(t, 22)
	button("رجوع", hub)

func table() -> void:
	screen("ترتيب الدوري")
	var g := grid(8)
	for h in ["#", "النادي", "لعب", "فوز", "تعادل", "خسارة", "الأهداف", "نقاط"]:
		_cell(g, h, Color("#35d07f"))
	var i := 1
	for id in Game.standings():
		var t: Dictionary = Game.career.table[id]
		var col := Color("#ffd54a") if id == int(Game.career.club) else Color.WHITE
		for v in [i, Game.league().clubs[id].name, t.p, t.w, t.d, t.l, "%d:%d" % [t.gf, t.ga], t.pts]:
			_cell(g, str(v), col)
		i += 1
	button("رجوع", hub)

func _cell(g: GridContainer, t: String, c: Color) -> void:
	var l := Label.new()
	l.text = t
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_color", c)
	g.add_child(l)

func training() -> void:
	var p := Game.me()
	screen("تطوير اللاعب", "النقاط: %d  •  الخبرة %d/%d" % [p.points, p.xp, Game.xp_need()])
	for a in Game.ATTRS:
		button("%s: %d   (+1)" % [a[1], p[a[0]]], func():
			Game.upgrade(a[0])
			training())
	button("رجوع", hub)

func squad(selected := -1) -> void:
	var c := Game.career
	screen("التشكيلة والخطة", "اضغط لاعبين للتبديل بينهما — أول 11 أساسيون")
	var g := grid(2)
	button("الخطة: " + c.formation, func():
		var k: Array = Game.FORMATIONS.keys()
		c.formation = k[(k.find(c.formation) + 1) % k.size()]
		Game.save()
		squad(), g)
	button("الأسلوب: " + ["دفاعي", "متوازن", "هجومي"][c.tactic], func():
		c.tactic = (int(c.tactic) + 1) % 3
		Game.save()
		squad(), g)
	var list := grid(2)
	for i in c.squad.size():
		var p: Dictionary = c.squad[i]
		var mark := "✔ " if i == selected else ("● " if i < 11 else "○ ")
		button("%s%s | %s | %d" % [mark, p.name, Game.POS_AR[p.pos], p.rating], func():
			if selected < 0:
				squad(i)
			else:
				var tmp: Dictionary = c.squad[selected]
				c.squad[selected] = c.squad[i]
				c.squad[i] = tmp
				Game.save()
				squad(), list)
	button("رجوع", hub)

func market(offers := []) -> void:
	var c := Game.career
	if offers.is_empty():
		var pool := []
		for li in Game.world.leagues.size():
			for ci in Game.world.leagues[li].clubs.size():
				if li != int(c.league) or ci != int(c.club):
					for p in Game.world.leagues[li].clubs[ci].players:
						if p.rating >= Game.team_rating(c.squad) - 3:
							var q: Dictionary = p.duplicate()
							q.club = Game.world.leagues[li].clubs[ci].name
							q.rating = int(q.rating)
							q.age = int(q.age)
							pool.append(q)
		pool.shuffle()
		offers.append_array(pool.filter(func(p): return Game.price(p) <= c.budget).slice(0, 7))
		offers.append_array(pool.slice(0, 3))
	screen("سوق الانتقالات", "الميزانية: %d مليون" % c.budget)
	text("للشراء (يحل محل أضعف لاعب في نفس المركز)")
	for o in offers:
		button("شراء %s (%s) | %s | %d | عمر %d | %d م" % [o.name, o.club, Game.POS_AR[o.pos], o.rating, o.age, Game.price(o)], func():
			if c.budget < Game.price(o):
				return
			var worst := -1
			for i in c.squad.size():
				if c.squad[i].pos == o.pos and (worst < 0 or c.squad[i].rating < c.squad[worst].rating):
					worst = i
			c.budget += int(Game.price(c.squad[worst]) / 2.0) - Game.price(o)
			c.squad[worst] = o
			offers.erase(o)
			Game.save()
			market(offers))
	button("رجوع", hub)

# ---------- المباريات ----------
func start_match(cfg: Dictionary, on_end: Callable) -> void:
	layer.queue_free()
	layer = null
	match_node = load("res://scripts/Match.gd").new()
	match_node.cfg = cfg
	add_child(match_node)
	match_node.finished.connect(func(s, g):
		match_node.queue_free()
		on_end.call(s, g))

## يبني إعدادات مباراة ناديي ضد خصم
func club_cfg(opp: Dictionary, human: int) -> Dictionary:
	var c := Game.career
	var mine: Dictionary = Game.my_club()
	var my_team := {"name": mine.name, "color": mine.color, "squad": c.squad, "formation": c.formation, "tactic": c.tactic}
	var other := {"name": opp.name, "color": opp.color, "squad": Game.squad_from(opp.players, int(opp.str))}
	var cfg := {"teams": [my_team, other] if human == 0 else [other, my_team], "human": human, "lock": c.role == "player", "minutes": 5}
	if c.role == "player" and Game.selection() == "bench":
		var s := Game.sim_score(Game.club_strength(int(c.club)), int(opp.str))
		var mg := int(s[0] * 0.6)
		var og := int(s[1] * 0.6)
		cfg.start_clock = 60.0
		cfg.start_score = [mg, og] if human == 0 else [og, mg]
		var sq: Array = c.squad.duplicate()
		var slot: int = {"GK": 0, "DF": 4, "MF": 8, "FW": 10}[Game.me().pos]
		sq.erase(Game.me())
		sq.insert(slot, Game.me())
		my_team.squad = sq
	return cfg

func play_career() -> void:
	var c := Game.career
	if c.role == "player":
		Game.place_me()
	var m := Game.my_match()
	var human := 0 if m[0] == int(c.club) else 1
	var cfg := club_cfg(Game.league().clubs[m[1 - human]], human)
	start_match(cfg, func(s, g):
		last_note = "%d - %d  %s" % [s[0], s[1], Game.finish_round(s, g, 30 if cfg.has("start_clock") else 90)]
		if c.role == "player":
			Game.place_me()
		hub())

func play_cup() -> void:
	if Game.career.role == "player":
		Game.place_me()
	var cfg := club_cfg(Game.league().clubs[Game.cup_opponent()], 0)
	cfg.lock = Game.career.role == "player" and Game.selection() != "out"
	start_match(cfg, func(s, _g):
		Game.cup_result(s[0], s[1])
		hub())

func nation_team(n: Dictionary) -> Dictionary:
	return {"name": n.name, "color": n.color, "squad": Game.squad_from(n.players, int(n.str))}

func friendly() -> void:
	var a: Dictionary = Game.pick(Game.world.nations.slice(0, 16))
	var b: Dictionary = Game.pick(Game.world.nations.slice(0, 16).filter(func(x): return x.name != a.name))
	start_match({"teams": [nation_team(a), nation_team(b)], "human": 0, "minutes": 5}, func(s, _g):
		screen("النتيجة", "%s  %d - %d  %s" % [a.name, s[0], s[1], b.name])
		button("القائمة الرئيسية", main_menu))

func choose_nation() -> void:
	screen("كأس العالم", "الأدوار الإقصائية — 16 منتخباً")
	var g := grid(4)
	for n in Game.world.nations:
		button("%s ★%d" % [n.name, n.str], func():
			var others: Array = Game.world.nations.filter(func(x): return x.name != n.name)
			others.shuffle()
			cup = {"me": n, "teams": [n] + others.slice(0, 15), "log": ""}
			cup_screen(), g)
	button("رجوع", main_menu)

func cup_screen() -> void:
	var names: Dictionary = {16: "دور الـ16", 8: "ربع النهائي", 4: "نصف النهائي", 2: "النهائي"}
	if cup.teams.size() == 1:
		screen("البطل: " + cup.teams[0].name, cup.log)
		button("القائمة الرئيسية", main_menu)
		return
	screen(names[cup.teams.size()], cup.log)
	var mine: Dictionary = cup.me
	var opp: Dictionary = cup.teams[1]
	text("%s  ×  %s" % [mine.name, opp.name], 32)
	button("العب المباراة (3D)", func():
		start_match({"teams": [nation_team(mine), nation_team(opp)], "human": 0, "minutes": 5}, func(s, _g): cup_round(s)))
	button("محاكاة", func(): cup_round(Game.sim_score(mine.str, opp.str)))
	button("انسحاب", main_menu)

func cup_round(s: Array) -> void:
	var mine: Dictionary = cup.teams[0]
	var won: bool = s[0] > s[1] or (s[0] == s[1] and randf() < 0.5)
	var line := "%s %d - %d %s%s" % [mine.name, s[0], s[1], cup.teams[1].name, " (ركلات ترجيح)" if s[0] == s[1] else ""]
	if not won:
		screen("خرجت من البطولة", line)
		button("القائمة الرئيسية", main_menu)
		return
	var next := [mine]
	for i in range(2, cup.teams.size(), 2):
		var a: Dictionary = cup.teams[i]
		var b: Dictionary = cup.teams[i + 1]
		var r := Game.sim_score(a.str, b.str)
		next.append(a if r[0] > r[1] or (r[0] == r[1] and randf() < 0.5) else b)
	cup.teams = next
	cup.log = "آخر نتيجة: " + line
	cup_screen()
