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

## بعد الماتش: المدرب الكسبان بيطلع مؤتمر صحفي
static func after_match(ui, gf: int, ga: int) -> void:
	ui.hub()
	var c: Dictionary = Game.career
	var score := "%d-%d" % [gf, ga]
	if c.role == "player" and gf != ga and (gf > ga or int(c.round) % 2 == 0):
		Interviews.start(ui, "player", "win" if gf > ga else "lose", "مقابلة على أرض الملعب  •  " + score, ui.hub)
	elif Game.is_owner() and gf != ga:
		Interviews.start(ui, "president", "win" if gf > ga else "lose", "لقاء رئيس النادي  •  " + score, ui.hub)
	elif c.role == "manager" and not Game.is_owner() and gf > ga:
		presser(ui, gf, ga)

const QUESTIONS := [
	["مبروك الفوز. إيه مفتاح الماتش النهارده؟", [
		["اللعيبة نفذت التعليمات بالحرف", 1, 6, "كلام هيفرّح أوضة اللبس."],
		["الخطة كانت واضحة من أول دقيقة", 3, 0, "الإدارة بتحب المدرب اللي عارف بيعمل إيه."],
		["الجمهور هو اللي كسّبنا", 1, 3, "الجماهير هتفتكرلك الجملة دي."]]],
	["هل الفريق ده يقدر ينافس على البطولة؟", [
		["أيوه، وده هدفنا المعلن", 2, 4, "وعد كبير، والكل هيحاسبك عليه."],
		["بنفكر ماتش بماتش", 3, 0, "رد هادي وعاقل."],
		["لسه محتاجين صفقات", 0, -4, "بعض اللعيبة زعلوا من التصريح."]]],
	["فيه لاعب خطف الأنظار النهارده؟", [
		["الفوز للمجموعة كلها", 1, 5, "الفريق كله مبسوط."],
		["النجم بتاعنا عمل الفرق", 0, 2, "النجم مبسوط والباقي أقل."],
		["لسه عندنا أحسن من كده", 3, -2, "الإدارة معجبة بطموحك."]]]]

static func presser(ui, gf: int, ga: int, step := 0) -> void:
	var c: Dictionary = Game.career
	if step >= 2:
		ui.hub()
		return
	var q: Array = QUESTIONS[(int(c.round) + step) % QUESTIONS.size()]
	var v = ui.scene_screen("press", Color(Game.my_club().color), "المؤتمر الصحفي  •  فوز %d-%d" % [gf, ga])
	ui.label(v, q[0], 25, ui.GOLD)
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 8)
	v.add_child(holder)
	for a in q[1]:
		ui.button(a[0], func():
			c.trust = clampi(c.trust + a[1], 0, 100)
			c.morale = clampi(c.morale + a[2], 10, 100)
			Game.save()
			for n in holder.get_children():
				n.queue_free()
			ui.scene3d.say()
			ui.label(holder, a[3], 24)
			ui.button("السؤال الجاي" if step == 0 else "إنهاء المؤتمر", func(): presser(ui, gf, ga, step + 1), holder), holder).custom_minimum_size.y = 48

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
	if p.has("me"):
		return [p.pace, p.shoot, p["pass"], p.dribble]
	var bias: Array = {"GK": [-18, -30, -6, -20], "DF": [-2, -16, -4, -8], "MF": [0, -4, 5, 3], "FW": [5, 5, -6, 3]}[p.pos]
	var h: int = str(p.name).hash()
	return range(4).map(func(i): return clampi(int(p.rating) + bias[i] + (h >> (i * 4)) % 9 - 4, 25, 99))

static func player_card(ui, p: Dictionary, tab: int) -> void:
	var c: Dictionary = Game.career
	ui.screen("", "", Game.my_club())
	var r := int(p.rating)
	var gold := Color("#f4cf6a") if r >= 80 else (Color("#d8dde8") if r >= 68 else Color("#d79a6a"))
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.17, 0.98)
	sb.border_color = gold
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(34)
	sb.corner_radius_bottom_left = 120
	sb.corner_radius_bottom_right = 120
	sb.shadow_color = Color(gold, 0.35)
	sb.shadow_size = 18
	sb.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size.x = 380
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui.box.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var face := Avatar.make(p.name, Game.my_club().color, 130)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(PlayerCard._text("%d  %s" % [r, Game.POS_AR[p.pos]], 44, gold))
	v.add_child(face)
	v.add_child(PlayerCard._text(str(p.name), 28, Color.WHITE))
	v.add_child(PlayerCard._text("%d سنة  •  %s" % [p.age, Game.my_club().name], 17, Color("#aab4d4")))
	var s := stats_of(p)
	var g := GridContainer.new()
	g.columns = 2
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", 46)
	v.add_child(g)
	for i in 4:
		var stat := PlayerCard._text("%s  %d" % [["السرعة", "التسديد", "التمرير", "المراوغة"][i], s[i]], 22, gold)
		stat.custom_minimum_size.x = 140
		g.add_child(stat)
	if p.has("potential"):
		v.add_child(PlayerCard._text("أقصى مستوى متوقع %d" % p.potential, 17, Color("#2ff0a8")))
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
