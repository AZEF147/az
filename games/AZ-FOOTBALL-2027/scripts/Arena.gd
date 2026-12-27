class_name Arena
extends RefCounted
## أحداث وبطولات سريعة، وصورها متصورة من جوه اللعبة

const BIG := ["Real Madrid", "Barcelona", "Manchester City", "Liverpool", "Bayern", "Paris Saint-Germain", "FC Internazionale", "Arsenal",
	"Juventus", "AC Milan", "Atlético de Madrid", "Manchester United", "Chelsea", "Dortmund", "Al Ahly", "Zamalek"]
static var run := {} # بطولة كأس AZ الشغالة

static func club(key: String) -> Dictionary:
	for l in Game.world.leagues:
		for c in l.clubs:
			if key in str(c.name):
				return c
	return Game.world.leagues[0].clubs[0]

static func team(c: Dictionary) -> Dictionary:
	return {"name": c.name, "color": c.color, "squad": Game.squad_from(c.players, int(c.str)), "formation": "4-4-2", "tactic": 1}

static func _card(ui, art: String, title: String, info: String, action: String, cb: Callable) -> void:
	var v: VBoxContainer = ui.card(ui.box)
	var pic := TextureRect.new()
	pic.texture = load("res://art/%s.png" % art)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(0, 250)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(pic)
	ui.label(v, title, 30, ui.GOLD)
	ui.label(v, info, 19, ui.MUTED)
	ui.primary(ui.button(action, cb, v))

static func page(ui) -> void:
	Game.reset_world()
	ui.in_career = false
	var week := int(Time.get_unix_time_from_system() / 604800.0)
	ui.screen("أحداث وبطولات", "انتصاراتك في الأحداث: %d" % int(Game.settings.get("event_wins", 0)))
	ui.button("‹ رجوع", ui.main_menu, ui.box)
	var a := club(BIG[week % BIG.size()])
	var b := club(BIG[(week + 5) % BIG.size()])
	_card(ui, "ev_week", "تحدي الأسبوع", "%s ضد %s. بيتغير كل أسبوع." % [a.name, b.name], "العب بـ %s" % a.name,
		func(): _play(ui, a, b, {"comp": "تحدي الأسبوع"}))
	_card(ui, "ev_cup", "كأس AZ للأندية", "8 أندية كبار، خروج المغلوب: ربع ونص ونهائي.", "كمّل البطولة" if not run.is_empty() else "ابدأ البطولة",
		func(): cup(ui))
	_card(ui, "ev_comeback", "الريمونتادا", "الدقيقة 60 وأنت خسران 2-0. اقلب الماتش.", "اقبل التحدي",
		func(): _play(ui, b, a, {"comp": "تحدي الريمونتادا", "start_clock": 60.0, "start_score": [0, 2]}))
	var ahly := club("Al Ahly")
	var zamalek := club("Zamalek")
	_card(ui, "ev_derby", "ديربي القاهرة", "%s ضد %s." % [ahly.name, zamalek.name], "العب الديربي",
		func(): _play(ui, ahly, zamalek, {"comp": "ديربي القاهرة"}))

static func _play(ui, mine: Dictionary, other: Dictionary, extra: Dictionary, after := Callable()) -> void:
	var cfg := {"teams": [team(mine), team(other)], "human": 0, "minutes": 5}
	cfg.merge(extra)
	ui.start_match(cfg, func(s, _g):
		var won: bool = s[0] > s[1]
		if won:
			Game.settings.event_wins = int(Game.settings.get("event_wins", 0)) + 1
			Game.save_settings()
		if after.is_valid():
			after.call(s)
			return
		ui.screen("كسبت التحدي!" if won else "النتيجة", "%s  %d - %d  %s" % [mine.name, s[0], s[1], other.name])
		ui.button("رجوع للأحداث", func(): page(ui)))

static func cup(ui) -> void:
	if run.is_empty():
		ui.screen("كأس AZ للأندية", "اختار ناديك")
		ui.button("‹ رجوع", func(): page(ui), ui.box)
		var list := BIG.duplicate()
		list.shuffle()
		list = list.slice(0, 8)
		var g: GridContainer = ui.grid(4)
		for key in list:
			var c := club(key)
			ui.club_button(g, c, str(c.name), func():
				run = {"mine": key, "left": list.filter(func(k): return k != key), "round": 0}
				cup(ui))
		return
	var names := ["ربع النهائي", "نصف النهائي", "النهائي"]
	var r: int = run.round
	var mine := club(run.mine)
	var other := club(run.left[0])
	ui.screen(names[r], "%s ضد %s" % [mine.name, other.name])
	var t := Trophy.make("cup", 190)
	t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui.box.add_child(t)
	ui.primary(ui.button("العب " + names[r], func():
		_play(ui, mine, other, {"comp": "كأس AZ — " + names[r]}, func(s):
			var pens: bool = s[0] == s[1]
			var won: bool = s[0] > s[1] or (pens and randf() < 0.5)
			var note := "%d - %d%s" % [s[0], s[1], "  (ضربات ترجيح)" if pens else ""]
			if not won or r == 2:
				run = {}
				ui.screen("مبروك، كأس AZ بتاعك!" if won else "خرجت من البطولة", note)
				if won:
					var cupw := Trophy.make("cup", 260)
					cupw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
					ui.box.add_child(cupw)
				ui.button("رجوع للأحداث", func(): page(ui))
				return
			run.round = r + 1
			run.left = run.left.slice(1)
			run.left.shuffle()
			cup(ui)), ui.box))
	ui.button("رجوع للأحداث", func(): page(ui))
