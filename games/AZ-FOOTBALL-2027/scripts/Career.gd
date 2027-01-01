class_name Career
extends RefCounted
## ملكية النادي، الاعتزال، المؤتمر الصحفي، قايمة الفريق وكروت اللعيبة

static func club_page(ui) -> void:
	var c: Dictionary = Game.career
	var owner := Game.is_owner() and not Game.is_ceo()
	ui.screen("نادي ملكك" if owner else "اشتري النادي", Game.my_club().name, Game.my_club())
	if ui.last_note:
		ui.text(ui.last_note, 22, ui.GOLD)
		ui.last_note = ""
	var v: VBoxContainer = ui.card(ui.box)
	ui.label(v, "فلوسك: %.1f مليون" % c.get("wallet", 0.0), 30, ui.ACCENT)
	ui.label(v, "مرتبك %d ألف في الأسبوع، وبيتحوش مع مكافآت آخر الموسم" % Game.salary(), 18, ui.MUTED)
	if owner:
		ui.label(v, "إنت المالك: مفيش إقالة ولا اجتماعات إدارة. ميزانية الانتقالات %d مليون" % c.budget, 20)
		var row: HBoxContainer = ui.hbox(v)
		for n in [5, 20]:
			var b: Button = ui.button("ضخ %d مليون في الميزانية" % n, func():
				c.wallet -= n
				c.budget += n
				Game.save()
				club_page(ui), row)
			b.disabled = float(c.get("wallet", 0.0)) < n
	else:
		ui.label(v, "سعر النادي: %d مليون" % Game.club_price(), 24)
		var why := Game.buy_block()
		if why:
			ui.label(v, why, 19, ui.MUTED)
		var b: Button = ui.button("اشتري النادي", func():
			Game.buy_club()
			ui.last_note = "مبروك! النادي بقى ملكك"
			club_page(ui), v)
		b.disabled = why != ""
	ui.button("رجوع", ui.my_page)

## اعتزال اللاعب: إجباري من 38 سنة واختياري من 30
static func retire_page(ui) -> void:
	var m := Game.me()
	var forced: bool = Game.career.get("retire_due", false)
	ui.screen("الاعتزال", "%s — %d سنة" % [m.name, m.age], Game.my_club())
	var v: VBoxContainer = ui.card(ui.box)
	ui.label(v, "%d مباراة  •  %d هدف  •  %d بطولة" % [m.apps, m.goals, Game.career.titles.size()], 28, ui.ACCENT)
	ui.label(v, "جه وقت تعلّق الجزمة. مشوارك الجاي على الخط كمدير فني." if forced else "لو اعتزلت دلوقتي هتكمل كمدير فني، ومش هينفع ترجع تلعب.", 20)
	ui.button("اعتزل وابقى مدرب", func():
		Game.retire()
		Jobs.page(ui), ui.box)
	ui.button("اعتزل وابقى مدير تنفيذي", func():
		Game.retire()
		Game.career.owner = Game.my_club().name
		Game.career.board_only = true
		Game.career.ceo = true
		Game.career.trust = 80
		Game.news("رسمياً: %s رئيساً تنفيذياً لنادي %s" % [Game.career.past.name, Game.my_club().name])
		Game.save()
		ui.hub(), ui.box)
	if not forced:
		ui.button("لسه بدري، رجوع", ui.my_page, ui.box)

## بعد الماتش: المقابلة حسب مهنتك ونتيجتك (وكل خمس جولات حوار تلفزيوني خاص)
static func after_match(ui, gf: int, ga: int, goals := 0) -> void:
	ui.hub()
	var c: Dictionary = Game.career
	var score := "%d-%d" % [gf, ga]
	var res := "win" if gf > ga else ("lose" if gf < ga else "draw")
	var special := int(c.round) % 5 == 4
	var who := "player" if c.role == "player" else ("president" if Game.is_owner() else "manager")
	var title: String = {"player": ["مقابلة على أرض الملعب", "المنطقة المختلطة", "لقاء بعد الصافرة"][int(c.round) % 3],
		"president": "لقاء رئيس النادي", "manager": "المؤتمر الصحفي"}[who]
	var kind := res
	if special:
		kind = "tv"
		title = "حوار تلفزيوني خاص"
		score = ""
	elif who == "player":
		if goals > 0:
			kind = "scorer"
		elif Game.me().pos == "GK" and ga == 0:
			kind = "clean"
		elif res == "draw" and int(c.round) % 2 == 1:
			return
	elif res == "draw" and int(c.round) % 2 == 1:
		return
	Interviews.start(ui, who, kind, title + ("  •  " + score if score else ""), ui.hub)

static func presser(ui, gf: int, ga: int) -> void:
	Interviews.start(ui, "manager", "win" if gf > ga else ("lose" if gf < ga else "draw"), "المؤتمر الصحفي  •  %d-%d" % [gf, ga], ui.hub)

# ---------- قايمة الفريق: أساسي، احتياطي، أكاديمية، إعارة ----------
static func squad_page(ui, tab := 0) -> void:
	var c: Dictionary = Game.career
	var boss: bool = c.role == "manager"
	ui.screen("قايمة الفريق", "دوس على أي لاعب تشوف كارته", Game.my_club())
	if ui.last_note:
		ui.text(ui.last_note, 21, ui.GOLD)
		ui.last_note = ""
	var names := ["الأساسي", "الاحتياطي", "الأكاديمية", "الإعارة"]
	Tables.tab_bar(ui, ui.box, names, tab, func(i): squad_page(ui, i))
	var list: Array = [c.squad.slice(0, 11), c.squad.slice(11), Game.academy(), c.get("loaned", [])][tab]
	if list.is_empty():
		ui.text("مفيش لعيبة معارة دلوقتي. تقدر تعير من «بيع وإعارة لاعبيك»." if tab == 3 else "مفيش لعيبة", 20, ui.MUTED)
	var g: GridContainer = ui.grid(8)
	for p in list:
		var t := PlayerCard.tile(p, Game.my_club().color)
		t.pressed.connect(func(): player_card(ui, p, tab))
		g.add_child(t)
	ui.button("رجوع", ui.my_page)

static func stats_of(p: Dictionary) -> Array:
	return Game.ATTRS.map(func(k): return int(Game.stat(p, k[0])))

static func player_card(ui, p: Dictionary, tab: int) -> void:
	var c: Dictionary = Game.career
	ui.screen("", "", Game.my_club())
	ui.box.add_child(StarCard.make(p, Game.my_club(), p.has("me")))
	if p.has("potential"):
		ui.text("أقصى مستوى متوقع %d" % p.potential, 19, Color("#2ff0a8"))
	if tab == 2 and c.role == "manager":
		var row: HBoxContainer = ui.hbox()
		ui.button("صعّده للفريق الأول", func():
			c.academy.erase(p)
			var q: Dictionary = p.duplicate()
			q.contract = 3
			q.wage = 3
			c.squad.append(q)
			Game.save()
			ui.last_note = "%s انضم للفريق الأول" % p.name
			squad_page(ui, 1), row)
		ui.button("إعارة لآخر الموسم", func():
			c.academy.erase(p)
			var q: Dictionary = p.duplicate()
			q.contract = 3
			q.wage = 3
			c.loaned.append(q)
			Game.save()
			ui.last_note = "%s خرج إعارة وهيرجع أحسن" % p.name
			squad_page(ui, 3), row)
	ui.button("رجوع", func(): squad_page(ui, tab))

# ---------- استكشاف كل الأندية: القوايم والأكاديميات وتقديم العروض ----------
static func explore(ui) -> void:
	ui.screen("استكشف الأندية", "اختار دوري، وبعدين نادي، وشوف أي لاعب وقدّم عرض", Game.my_club())
	var g: GridContainer = ui.grid(3)
	for li in Game.world.leagues.size():
		ui.button(Game.world.leagues[li].name, func(): explore_league(ui, li), g)
	ui.button("رجوع", ui.hub)

static func explore_league(ui, li: int) -> void:
	var l: Dictionary = Game.world.leagues[li]
	ui.screen(l.name, "%d نادي" % l.clubs.size(), Game.my_club())
	var g: GridContainer = ui.grid(3)
	for ci in l.clubs.size():
		ui.button("%s  •  %d" % [l.clubs[ci].name, l.clubs[ci].str], func(): explore_club(ui, li, ci), g)
	ui.button("رجوع", func(): explore(ui))

## ناشئين أي نادي: ثابتين طول الموسم
static func academy_of(club: Dictionary) -> Array:
	seed(hash("%s-%d" % [club.name, int(Game.career.season)]))
	var out := []
	for pos in ["GK", "DF", "DF", "MF", "MF", "MF", "FW", "FW"]:
		var p := Game.youth(pos, int(club.str))
		p.age = randi_range(16, 19)
		p.rating = clampi(p.rating - 4, 45, 75)
		p.potential = mini(92, p.rating + randi_range(8, 22))
		out.append(p)
	randomize()
	return out

static func explore_club(ui, li: int, ci: int, tab := 0) -> void:
	var c: Dictionary = Game.career
	var club: Dictionary = Game.world.leagues[li].clubs[ci]
	var mine := li == int(c.league) and ci == int(c.club)
	ui.screen(club.name, "%s  •  قوة %d" % [Game.world.leagues[li].name, club.str], club)
	Tables.tab_bar(ui, ui.box, ["الفريق الأول", "الأكاديمية"], tab, func(i): explore_club(ui, li, ci, i))
	var taken := {}
	if not mine:
		for p in c.squad + c.get("loaned", []):
			taken[p.name] = true
	var list: Array = (c.squad if mine else club.players) if tab == 0 else (Game.academy() if mine else academy_of(club))
	list = list.filter(func(p): return not taken.has(p.name))
	if tab == 0:
		list.sort_custom(func(a, b): return a.rating > b.rating)
	if list.is_empty():
		ui.text("مفيش بيانات لاعيبة للنادي ده", 20, ui.MUTED)
	var g: GridContainer = ui.grid(8)
	for p in list:
		var t := PlayerCard.tile(p, club.color)
		if mine:
			t.pressed.connect(func(): player_card(ui, p, tab * 2))
		else:
			var entry := {"name": p.name, "pos": p.pos, "rating": int(p.rating), "age": int(p.age), "club": club.name, "color": club.color, "li": li, "ci": ci, "status": "club"}
			t.pressed.connect(func(): Tables.offer(ui, entry))
		g.add_child(t)
	ui.button("رجوع", func(): explore_league(ui, li))
