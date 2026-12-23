extends Node
## كل القوائم

var layer: CanvasLayer
var box: VBoxContainer
var theme := Theme.new()
var cup := {}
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
	screen("AZ FOOTBALL 2027", "Az future studio — مسيرة كرة القدم ثلاثية الأبعاد")
	if Game.load_career():
		button("متابعة المسيرة", hub)
	button("مسيرة لاعب", func(): choose_league("player"))
	button("مسيرة مدرب", func(): choose_league("manager"))
	button("كأس المنتخبات", choose_nation)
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
		button("%s  ★%d" % [clubs[i].name, clubs[i].str], func():
			if role == "player":
				create_player(li, i)
			else:
				Game.new_career("manager", li, i, "", "")
				hub(), g)
	button("رجوع", func(): choose_league(role))

func create_player(li: int, ci: int) -> void:
	screen("اصنع لاعبك")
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
			Game.new_career("player", li, ci, n if n else "لاعب Az", pos)
			hub(), g)
	button("رجوع", func(): choose_club("player", li))

func me() -> Dictionary:
	for p in Game.career.squad:
		if p.has("me"):
			return p
	return {}

func hub() -> void:
	var c := Game.career
	var clubs: Array = Game.world.leagues[int(c.league)].clubs
	var rank: int = Game.standings().find(int(c.club)) + 1
	screen(clubs[int(c.club)].name, "الموسم %d  •  المركز %d  •  البطولات %d" % [c.season, rank, c.trophies])
	if c.role == "player":
		var p := me()
		text("%s — %s — التقييم %d — العمر %d\nمباريات %d  •  أهداف %d" % [p.name, Game.POS_AR[p.pos], p.rating, p.age, p.apps, p.goals])
	else:
		text("تقييم الفريق %d  •  الميزانية %d مليون" % [Game.team_rating(c.squad), c.budget])
	if Game.season_over():
		text("انتهى الموسم! البطل: %s" % clubs[Game.standings()[0]].name, 30, Color("#ffd54a"))
		button("بدء موسم جديد", func():
			Game.next_season()
			hub())
	else:
		var m := Game.my_match()
		text("الجولة %d من %d:  %s  ×  %s" % [c.round + 1, c.fixtures.size(), clubs[m[0]].name, clubs[m[1]].name], 28)
		button("العب المباراة (3D)", play_career)
		button("محاكاة المباراة", func():
			var s := Game.sim_score(Game.club_strength(m[0]), Game.club_strength(m[1]))
			var home: bool = m[0] == int(c.club)
			var mine: int = s[0] if home else s[1]
			var goals := 0
			if c.role == "player":
				for i in mine:
					if randf() < {"FW": 0.4, "MF": 0.2, "DF": 0.07}[me().pos]:
						goals += 1
			Game.finish_round(s, goals)
			hub())
	button("ترتيب الدوري", table)
	if c.role == "player":
		button("تطوير اللاعب (%d نقطة)" % me().points, training)
	else:
		button("التشكيلة والخطة", squad)
		button("سوق الانتقالات", market)
	button("القائمة الرئيسية", main_menu)

func table() -> void:
	screen("ترتيب الدوري")
	var g := grid(8)
	for h in ["#", "النادي", "لعب", "فوز", "تعادل", "خسارة", "الأهداف", "نقاط"]:
		_cell(g, h, Color("#35d07f"))
	var i := 1
	for id in Game.standings():
		var t: Dictionary = Game.career.table[id]
		var col := Color("#ffd54a") if id == int(Game.career.club) else Color.WHITE
		for v in [i, Game.world.leagues[int(Game.career.league)].clubs[id].name, t.p, t.w, t.d, t.l, "%d:%d" % [t.gf, t.ga], t.pts]:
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
	var p := me()
	screen("تطوير اللاعب", "النقاط المتاحة: %d  •  الخبرة %d/100" % [p.points, p.xp])
	for a in [["pace", "السرعة"], ["shoot", "التسديد"], ["pass", "التمرير"], ["dribble", "المراوغة"]]:
		button("%s: %d   (+1)" % [a[1], p[a[0]]], func():
			Game.upgrade(p, a[0])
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
		var country: String = Game.world.leagues[int(c.league)].country
		for i in 6:
			offers.append(Game.make_player(country, Game.pick(["GK", "DF", "MF", "FW"]), randi_range(68, 86)))
	screen("سوق الانتقالات", "الميزانية: %d مليون" % c.budget)
	text("للشراء (يحل محل أضعف لاعب في نفس المركز)")
	for o in offers:
		button("شراء %s | %s | %d | عمر %d | %d م" % [o.name, Game.POS_AR[o.pos], o.rating, o.age, Game.price(o)], func():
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

func play_career() -> void:
	var c := Game.career
	var lg: Dictionary = Game.world.leagues[int(c.league)]
	var m := Game.my_match()
	var teams := []
	var human := 0
	for side in 2:
		var club: Dictionary = lg.clubs[m[side]]
		if m[side] == int(c.club):
			human = side
			teams.append({"name": club.name, "color": club.color, "squad": c.squad, "formation": c.formation, "tactic": c.tactic})
		else:
			teams.append({"name": club.name, "color": club.color, "squad": Game.make_squad(lg.country, int(club.str))})
	start_match({"teams": teams, "human": human, "lock": c.role == "player", "minutes": 4}, func(s, g):
		Game.finish_round(s, g)
		hub())

func nation_team(n: Dictionary) -> Dictionary:
	return {"name": n.name, "color": n.color, "squad": Game.make_squad(n.name, int(n.str))}

func friendly() -> void:
	var a: Dictionary = Game.pick(Game.world.nations)
	var b: Dictionary = Game.pick(Game.world.nations.filter(func(x): return x.name != a.name))
	start_match({"teams": [nation_team(a), nation_team(b)], "human": 0, "minutes": 4}, func(s, _g):
		screen("النتيجة", "%s  %d - %d  %s" % [a.name, s[0], s[1], b.name])
		button("القائمة الرئيسية", main_menu))

func choose_nation() -> void:
	screen("كأس المنتخبات", "خروج المغلوب — 16 منتخباً")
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
		start_match({"teams": [nation_team(mine), nation_team(opp)], "human": 0, "minutes": 4}, func(s, _g): cup_round(s)))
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
