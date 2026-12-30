class_name RefCareer
## مسيرة حكم كرة القدم: من دوريات الدرجات الصغيرة لحد نهائي كأس العالم

const SAVE := "user://ref.dat"
const LEVELS := ["حكم درجة تالتة", "حكم درجة تانية", "حكم الدوري الممتاز", "حكم دولي", "حكم نهائيات كأس العالم"]
const FEES := [3, 8, 20, 45, 100] # ألف للماتش

static func load_data() -> Dictionary:
	if FileAccess.file_exists(SAVE):
		var d = FileAccess.open(SAVE, FileAccess.READ).get_var()
		if d is Dictionary:
			return d
	return {"level": 0, "matches": 0, "money": 0, "marks": [], "log": []}

static func store(d: Dictionary) -> void:
	FileAccess.open(SAVE, FileAccess.WRITE).store_var(d)

## ماتش على قد مستواك
static func fixture(level: int) -> Array:
	if level >= 3:
		var nations: Array = Game.world.nations.slice(0, 16)
		nations.shuffle()
		return [nations[0], nations[1]]
	var leagues: Array = Game.world.leagues.duplicate()
	var power := func(l: Dictionary) -> float:
		var sum := 0.0
		for c in l.clubs:
			sum += float(c.str)
		return sum / maxf(l.clubs.size(), 1.0)
	leagues.sort_custom(func(a, b): return power.call(a) < power.call(b))
	var third := leagues.size() / 3
	var league: Dictionary = leagues[level * third + randi() % third]
	var clubs: Array = league.clubs.duplicate()
	clubs.shuffle()
	return [clubs[0], clubs[1]]

static func page(ui) -> void:
	ui.in_career = false
	Game.reset_world()
	var d := load_data()
	var age := 20 + int(d.matches) / 10 # كل 10 ماتشات سنة
	if age >= 50:
		ui.screen("اعتزال الحكم", "وصلت 50 سنة")
		ui.text("أدرت %d ماتش وكسبت %d ألف. آخر مستوى: %s" % [d.matches, d.money, LEVELS[d.level]], 24)
		ui.button("ابدأ مسيرة حكم جديدة", func():
			store({"level": 0, "matches": 0, "money": 0, "marks": [], "log": []})
			page(ui))
		ui.button("رجوع", ui.main_menu)
		return
	ui.screen("مسيرة الحكم", "%s  •  %d سنة" % [LEVELS[d.level], age])
	if not d.has("next"):
		var pair := fixture(d.level)
		d.next = [pair[0], pair[1]]
		store(d)
	var marks: Array = d.marks
	var avg := 0.0
	for x in marks:
		avg += x / marks.size()
	var v: VBoxContainer = ui.card(ui.box)
	ui.label(v, "%s  ×  %s" % [d.next[0].name, d.next[1].name], 32, ui.ACCENT)
	ui.label(v, "مكافأة الماتش %d ألف" % FEES[d.level], 20, ui.MUTED)
	ui.primary(ui.button("انزل أدير الماتش", func(): play(ui), v))
	var s: VBoxContainer = ui.card(ui.box)
	ui.label(s, "ماتشات %d  •  رصيدك %d ألف  •  متوسط تقييمك %s" % [d.matches, d.money, "—" if marks.is_empty() else "%.1f" % avg], 22)
	if d.level < LEVELS.size() - 1:
		ui.label(s, "للترقية: 3 ماتشات بمتوسط 7 أو أكتر (عندك %d من 3)" % mini(marks.size(), 3), 18, ui.GOLD)
	for line in d.log.slice(0, 5):
		ui.label(s, line, 17, ui.MUTED)
	ui.button("إزاي تحكّم؟", func(): guide(ui), ui.box)
	ui.button("رجوع", ui.main_menu)

static func guide(ui) -> void:
	ui.screen("إزاي تحكّم")
	for line in ["حرّك نفسك بالعصاية وخليك قريب من الكورة. لو بعيد مش هتشوف الحالة كويس.",
			"لما تحصل حالة الماتش بيقف، وقدامك 12 ثانية تقرر.",
			"معاك 3 مراجعات فيديو في الماتش.",
			"القرار الغلط بيزوّد غضب الجمهور وبينزّل تقييمك."]:
		ui.label(ui.card(ui.box), line, 22)
	ui.button("رجوع", func(): page(ui))

static func play(ui) -> void:
	var d := load_data()
	if int(d.matches) % 3 == 2 and int(d.get("asked", -1)) != int(d.matches):
		d.asked = int(d.matches)
		store(d)
		Interviews.pre(ui, "referee", 0, "الحكم قبل الماتش", func(): play(ui))
		return
	var teams: Array = d.next.map(func(c): return ui.nation_team(c) if d.level >= 3 else Arena.team(c))
	var cfg := {"teams": teams, "human": 0, "minutes": 4, "ref": true, "auto": true, "lock": true}
	ui.start_match(cfg, func(score, _g): # الماتش لسه موجود لحد آخر الإطار
		finish(ui, ui.match_node.ref_panel.result(), score))

static func finish(ui, r: Dictionary, score: Array) -> void:
	var d := load_data()
	var calls: int = r.right + r.wrong
	var mark := clampf(4.0 + 6.0 * (float(r.right) / calls if calls else 0.5) - r.anger / 60.0, 1.0, 10.0)
	d.matches += 1
	d.money += FEES[d.level]
	d.marks.append(mark)
	d.log.push_front("%s %d - %d %s  •  تقييمك %.1f" % [d.next[0].name, score[0], score[1], d.next[1].name, mark])
	d.log = d.log.slice(0, 12)
	d.erase("next")
	var up := false
	if d.level < LEVELS.size() - 1 and d.marks.size() >= 3:
		var last: Array = d.marks.slice(-3)
		if (last[0] + last[1] + last[2]) / 3.0 >= 7.0:
			d.level += 1
			d.marks = []
			up = true
	store(d)
	ui.screen("تقرير لجنة الحكام", LEVELS[d.level])
	var v: VBoxContainer = ui.card(ui.box)
	ui.label(v, "%.1f" % mark, 72, ui.ACCENT if mark >= 7.0 else ui.GOLD)
	ui.label(v, "قرارات صح %d  •  غلط %d  •  إنذارات %d  •  طرد %d" % [r.right, r.wrong, r.yellows, r.reds], 22)
	if up:
		ui.label(v, "مبروك الترقية! بقيت %s" % LEVELS[d.level], 30, ui.GOLD)
	ui.primary(ui.button("مقابلة بعد الماتش", func():
		Interviews.start(ui, "referee", "good" if mark >= 7.0 else "bad", "الحكم قدام الإعلام", func(): page(ui)), v))
	ui.button("الماتش الجاي", func(): page(ui), v)
