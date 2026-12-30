class_name President
extends RefCounted
## رئيس النادي: مكتب للقرارات، وفي الماتش بيتفرج من المقصورة وله أزرار لوحده

const TICKETS := [["رخيصة", "الجماهير مبسوطة والإيراد أقل"], ["عادية", "متوازنة"], ["غالية", "إيراد أكتر والجماهير بتزعل"]]

static var next_ceo := false

## مهنتين منفصلين: المالك بفلوسه، والرئيس التنفيذي موظف بيدير
static func choose(ui, look: Callable) -> void:
	ui.screen("اختار مهنتك في الإدارة", "التشكيلة والخطة في الحالتين شغلة المدير الفني")
	var g: GridContainer = ui.grid(2)
	for o in [[false, "مالك النادي", "النادي ملكك ومعاك 100 مليون من جيبك\nتضخ فلوس وقت ما تحب وتحدد كل حاجة"],
			[true, "الرئيس التنفيذي", "موظف بمرتب، من غير فلوس خاصة\nتدير الخزنة وتطلب دعم من مجلس الإدارة لما الجماهير تبقى راضية"]]:
		var v: VBoxContainer = ui.card(g)
		ui.label(v, o[1], 28, ui.ACCENT)
		ui.label(v, o[2], 19)
		ui.primary(ui.button("اختار", func():
			next_ceo = o[0]
			look.call(true, func(): ui.choose_league("president")), v))
	ui.button("رجوع", ui.main_menu)

static func ticket() -> int:
	return int(Game.career.get("ticket", 1))

## بعد كل جولة: سعر التذكرة بيأثر على الخزنة والجماهير
static func tick() -> void:
	var c: Dictionary = Game.career
	var t := ticket() - 1
	if t != 0:
		Boss.money("tickets", maxi(t * maxi(1, Boss.match_income() / 3), -int(c.budget)))
		c.fans = clampi(int(c.fans) - t * 3, 0, 100)
	if int(c.fans) >= 75:
		c.morale = mini(100, int(c.morale) + 1)

## قرارات مرة واحدة في الجولة: [العنوان، التكلفة بالمليون، التأثير، النتيجة]
const ACTIONS := [
	["اجتماع مع الفريق ومكافأة", 5, {"morale": 8}, "اللاعيبة خرجوا من الاجتماع مولّعين."],
	["تذاكر مجانية لطلاب المدارس", 2, {"fans": 6}, "المدرجات اتملت ضحك وهتاف."],
	["تبرع خيري باسم النادي", 3, {"fans": 5, "morale": 3}, "النادي بقى حديث المدينة."],
	["معسكر في فندق خمس نجوم", 6, {"morale": 7, "fans": 1}, "الفريق رجع مرتاح."],
]

static func office(ui) -> void:
	var c: Dictionary = Game.career
	ui.screen("مكتب " + Game.board_title(), "الخزنة %d مليون • الجماهيرية %d%% • المعنويات %d%%" % [c.budget, c.fans, c.morale], Game.my_club())
	if ui.last_note:
		ui.text(ui.last_note, 22, ui.ACCENT)
		ui.last_note = ""
	var v: VBoxContainer = ui.card(ui.box)
	ui.label(v, "سعر التذكرة: %s — %s" % [TICKETS[ticket()][0], TICKETS[ticket()][1]], 22, ui.CYAN)
	var row: HBoxContainer = ui.hbox(v)
	for i in 3:
		var b: Button = ui.button(TICKETS[i][0], func():
			c.ticket = i
			Game.save()
			office(ui), row)
		if i == ticket():
			ui.primary(b)
	var key := "%d-%d" % [c.season, int(c.round)]
	if Game.is_board():
		var money: VBoxContainer = ui.card(ui.box)
		if Game.is_ceo():
			var asked: bool = c.get("asked_funds", -1) == c.season
			ui.label(money, "دعم من مجلس الإدارة: مرة في الموسم، ولازم الجماهيرية 60%", 19, ui.MUTED)
			var ask: Button = ui.button("اطلب 15 مليون", func():
				c.asked_funds = c.season
				Boss.money("board", 15)
				ui.last_note = "المجلس وافق على 15 مليون"
				Game.save()
				office(ui), money)
			ask.disabled = asked or int(c.fans) < 60
		else:
			ui.label(money, "فلوسك الخاصة: %.1f مليون" % c.get("wallet", 0.0), 19, ui.MUTED)
			var put: Button = ui.button("ضخ 10 مليون من جيبك في الخزنة", func():
				c.wallet -= 10
				Boss.money("board", 10)
				ui.last_note = "ضخيت 10 مليون في النادي"
				Game.save()
				office(ui), money)
			put.disabled = float(c.get("wallet", 0.0)) < 10
	var free: bool = c.get("office_at", "") != key
	ui.text("قرار واحد كل جولة" if free else "أخدت قرارك الجولة دي، استنى الماتش الجاي", 20, ui.GOLD)
	var g: GridContainer = ui.grid(2)
	for a in ACTIONS:
		var card: VBoxContainer = ui.card(g)
		ui.label(card, "%s\nالتكلفة %d مليون" % [a[0], a[1]], 21)
		var b: Button = ui.button("نفّذ القرار", func():
			if int(c.budget) < a[1]:
				ui.last_note = "الخزنة ما تكفيش"
			else:
				c.office_at = key
				Boss.money("board", -a[1])
				ui.last_note = a[3] + "  " + Game.apply(a[2])
				Game.news("رئيس النادي: " + a[0])
			office(ui), card)
		b.disabled = not free
	var cv: VBoxContainer = ui.card(ui.box)
	var line: HBoxContainer = ui.hbox(cv)
	var who: String = Game.coach_of(Game.my_club().name)
	line.add_child(Avatar.make(who, "#1c2438", 72))
	ui.label(line, "المدير الفني: " + who, 22, Color.WHITE, false)
	ui.button("أقيله وعيّن مدرب جديد", func(): hire(ui), cv)
	ui.button("ترتيب المدربين", func(): ranking(ui), cv)
	ui.button("رجوع", ui.hub)

## تلات مرشحين بأسعار ومستويات مختلفة
static func hire(ui) -> void:
	var c: Dictionary = Game.career
	ui.screen("مدرب جديد", "الخزنة %d مليون" % c.budget, Game.my_club())
	var mine: String = Game.my_club().name
	var pool := []
	for lg in Game.world.leagues:
		for club in lg.clubs:
			if club.name != mine and Game.coach_of(club.name) != "مدرب " + club.name:
				pool.append([Game.coach_of(club.name), int(club.str), club.name])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d-%d-%s" % [c.season, int(c.round), Game.coach_of(mine)])
	var g: GridContainer = ui.grid(3)
	for i in mini(3, pool.size()):
		var m: Array = pool.pop_at(rng.randi() % pool.size())
		var fee := maxi(1, int((m[1] - 60) / 3.0))
		var v: VBoxContainer = ui.card(g)
		var av := Avatar.make(m[0], "#1c2438", 100)
		av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(av)
		ui.label(v, m[0], 24, ui.ACCENT)
		ui.label(v, "آخر نادي: %s\nالمستوى %d • التكلفة %d مليون" % [m[2], m[1], fee], 18)
		var b: Button = ui.button("عيّنه", func():
			var hired: Dictionary = c.get("hired", {})
			hired[mine] = m[0]
			c.hired = hired
			Boss.money("board", -fee)
			c.morale = mini(100, int(c.morale) + clampi((m[1] - int(Game.my_club().str)) + 6, 0, 15))
			Game.news("رسمياً: %s مديراً فنياً لنادي %s" % [m[0], mine])
			Game.save()
			ui.last_note = "اتعين " + m[0]
			office(ui), v)
		b.disabled = int(c.budget) < fee
	ui.button("رجوع", func(): office(ui))

## ترتيب مدربين الدوري بيتحدث لوحده من جدول الترتيب
static func ranking(ui) -> void:
	var c: Dictionary = Game.career
	ui.screen("ترتيب المدربين", Game.league().name, Game.my_club())
	var v: VBoxContainer = ui.card(ui.box)
	var n := 1
	for i in Game.standings():
		var club: Dictionary = Game.league().clubs[i]
		var mine: bool = club.name == Game.my_club().name
		var who := "إنت" if mine and c.role == "manager" and not Game.is_board() else Game.coach_of(club.name)
		var t: Dictionary = c.table[i]
		var line: HBoxContainer = ui.hbox(v)
		line.add_child(Avatar.make(who, club.color, 40))
		ui.label(line, "%d.  %s  •  %s  •  %d نقطة (%d فوز)" % [n, who, club.name, t.pts, t.w], 18, ui.ACCENT if mine else Color.WHITE, false)
		n += 1
	ui.button("رجوع", ui.hub)

# ---------- المقصورة وقت الماتش ----------
## بنقوّي نسخة من بيانات لاعيبتك للماتش ده بس، من غير ما نلمس بيانات المسيرة
static func _boost(m: Node, side: int, by: int) -> void:
	for p in m.players:
		if p.side != side:
			continue
		var d: Dictionary = p.data.duplicate()
		for k in ["rating", "pace", "shoot", "pass", "dribble", "defend"]:
			if d.has(k):
				d[k] = int(d[k]) + by
		p.data = d

## أزرار رئيس النادي تحت الشاشة
static func box(line: Control, view: Vector2) -> void:
	var m: Node = line.m
	var side: int = m.cfg.human
	var y := view.y - 66.0
	if m.lbl_name: # الرئيس مبيتحكمش في لاعب، فمفيش اسم تحت
		m.lbl_name.visible = false
	var bonus: Button = line._pill("مكافأة فوز (٣ م)", Vector2(22, y), 200, func(): pass, Color("#ffc857"))
	bonus.pressed.connect(func():
		var c: Dictionary = Game.career
		if int(c.budget) < 3:
			line.push("الخزنة ما تكفيش المكافأة", true)
			return
		Boss.money("board", -3)
		_boost(m, side, 4)
		bonus.disabled = true
		bonus.text = "المكافأة اتوعدت ✔"
		line.push("الرئيس بيوعد اللاعيبة بمكافأة لو كسبوا!", true))
	var orders := ["دافعوا", "العبوا متوازن", "هاجموا"]
	var order: Button = line._pill("للمدرب: " + orders[int(m.cfg.teams[side].get("tactic", 1))], Vector2(234, y), 220, func(): pass)
	order.pressed.connect(func():
		var t: int = (int(m.cfg.teams[side].get("tactic", 1)) + 1) % 3
		m.cfg.teams[side].tactic = t
		order.text = "للمدرب: " + orders[t]
		line.push("رسالة من المقصورة للمدير الفني: " + orders[t], true))
	var wave: Button = line._pill("حيّي الجماهير", Vector2(466, y), 190, func(): pass, Color("#2ff0a8"))
	wave.pressed.connect(func():
		Game.career.fans = mini(100, int(Game.career.fans) + 3)
		wave.disabled = true
		m.crowd_mat.set_shader_parameter("excite", 1.0)
		_boost(m, side, 1)
		line.push("الرئيس بيحيّي المدرج والجماهير بتهتف باسم النادي!", true))
