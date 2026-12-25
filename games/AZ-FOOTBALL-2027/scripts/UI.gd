extends Node
## كل القوائم والمشاهد

var layer: CanvasLayer
var box: VBoxContainer
var theme := Theme.new()
var cup := {}
var last_note := ""
var match_node: Node3D
var scene3d: Control

const ACCENT := Color("#2ff0a8")
const CYAN := Color("#52c7ff")
const PINK := Color("#ff6f91")
const GOLD := Color("#ffc857")
const MUTED := Color("#b9b4dc")
const INK := Color("#14112e")
const NAVY := Color(0.2, 0.17, 0.42, 0.96)

## أزرار مستديرة ناعمة بظل خفيف
func _sb(bg: Color, border: Color, left := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(20)
	sb.corner_detail = 10
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.border_width_left = maxi(1, left)
	sb.set_content_margin_all(12)
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 4)
	sb.anti_aliasing = true
	return sb

func _ready() -> void:
	theme.default_font = load("res://fonts/ui.tres")
	theme.default_font_size = 22
	theme.set_stylebox("normal", "Button", _sb(NAVY, Color(1, 1, 1, 0.1)))
	theme.set_stylebox("hover", "Button", _sb(NAVY.lightened(0.12), Color(ACCENT, 0.8)))
	theme.set_stylebox("pressed", "Button", _sb(ACCENT, ACCENT))
	theme.set_stylebox("disabled", "Button", _sb(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.06)))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("normal", "LineEdit", _sb(Color(1, 1, 1, 0.09), Color(ACCENT, 0.6)))
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_color("font_hover_pressed_color", "Button", INK)
	if "--shots" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/Shots.gd").new())
	title_screen()

## زر رئيسي بارز
func primary(b: Button, col := ACCENT) -> Button:
	b.add_theme_stylebox_override("normal", _sb(col, col))
	b.add_theme_stylebox_override("hover", _sb(col.lightened(0.2), Color.WHITE))
	b.add_theme_stylebox_override("pressed", _sb(Color.WHITE, col))
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, INK)
	b.add_theme_font_override("font", load("res://fonts/bold.tres"))
	b.custom_minimum_size.y = 62
	return b

# ---------- أدوات ----------
func _clear() -> void:
	if layer:
		layer.queue_free()
	layer = CanvasLayer.new()
	add_child(layer)
	scene3d = null
	tab_i = -1

func screen(title: String, sub := "", club := {}) -> void:
	_clear()
	var bg := Look.make("bg", Color(club.color) if club.has("color") else ACCENT)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.theme = theme
	layer.add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for s in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 70)
	for s in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 18)
	sc.add_child(m)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	m.add_child(box)
	var head := hbox()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	if club.has("color"):
		head.add_child(Crest.make(club.name, club.color, 76))
	var v := VBoxContainer.new()
	head.add_child(v)
	label(v, title, 36, Color.WHITE, false)
	if sub:
		label(v, sub, 18, MUTED, false)
	v.get_child(0).add_theme_font_override("font", load("res://fonts/bold.tres"))
	var line := ColorRect.new()
	line.color = ACCENT
	line.custom_minimum_size = Vector2(120, 4)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(line)
	box.modulate.a = 0.0
	box.create_tween().tween_property(box, "modulate:a", 1.0, 0.22)

func label(parent: Node, t: String, size := 22, color := Color.WHITE, wrap := true) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l

func text(t: String, size := 22, color := Color.WHITE) -> Label:
	return label(box, t, size, color)

func button(t: String, cb: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size.y = 54
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(cb)
	b.button_down.connect(func():
		b.pivot_offset = b.size / 2.0
		b.create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.07))
	b.button_up.connect(func(): b.create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	(parent if parent else box).add_child(b)
	return b

func hbox(parent: Node = null) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.layout_direction = Control.LAYOUT_DIRECTION_RTL
	h.add_theme_constant_override("separation", 14)
	(parent if parent else box).add_child(h)
	return h

func grid(cols: int, parent: Node = null) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.layout_direction = Control.LAYOUT_DIRECTION_RTL
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	(parent if parent else box).add_child(g)
	return g

func card(parent: Node, color := Color(0.13, 0.11, 0.29, 0.94)) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(24)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 10
	sb.border_color = Color(1, 1, 1, 0.09)
	sb.set_border_width_all(1)
	sb.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	p.add_child(v)
	return v

func tile(parent: Node, t: String, icon: String, cb: Callable, h := 120.0, color := ACCENT) -> Button:
	var b := button("", cb, parent)
	b.custom_minimum_size.y = h
	var deep := color.darkened(0.45)
	b.add_theme_stylebox_override("normal", _sb(deep, Color(color, 0.9)))
	b.add_theme_stylebox_override("hover", _sb(deep.lightened(0.12), Color.WHITE))
	b.add_theme_stylebox_override("pressed", _sb(color, Color.WHITE))
	var ic := Look.make(icon, Color.WHITE)
	b.add_child(ic)
	ic.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ic.offset_left = -h * 0.27
	ic.offset_right = h * 0.27
	ic.offset_top = h * 0.09
	ic.offset_bottom = h * 0.63
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", 23)
	l.add_theme_font_override("font", load("res://fonts/bold.tres"))
	b.add_child(l)
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -52
	l.offset_bottom = -8
	return b

func club_button(parent: Node, club: Dictionary, t: String, cb: Callable) -> void:
	var b := button(t, cb, parent)
	b.custom_minimum_size.y = 64
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_theme_font_size_override("font_size", 18)
	for st in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = theme.get_stylebox(st, "Button").duplicate()
		sb.content_margin_left = 60
		sb.content_margin_right = 60
		b.add_theme_stylebox_override(st, sb)
	var c := Crest.make(club.name, club.color, 46)
	c.position = Vector2(10, 9)
	b.add_child(c)

# ---------- القوائم ----------
func title_screen() -> void:
	_clear()
	var intro := Intro.new()
	intro.theme = theme
	layer.add_child(intro)
	intro.start.connect(main_menu)

var news_line := ""

func main_menu() -> void:
	screen("AZ FOOTBALL 2027", news_line if news_line else "Az future studio")
	var list: Array = []
	if Game.load_career():
		list.append({"title": "▶ متابعة المسيرة", "sub": Game.my_club().name, "art": "stadium", "color": ACCENT, "cb": hub})
	list.append({"title": "كن أسطورة", "sub": "ابدأ من الأكاديمية لحد القمة", "art": "player", "color": Color("#16c98d"), "cb": create_player})
	list.append({"title": "المدير الفني", "sub": "تشكيلة وعقود وغرفة لبس", "art": "manager", "color": Color("#4c7dff"), "cb": func(): choose_league("manager")})
	list.append({"title": "كأس العالم", "sub": "اختار منتخبك", "art": "cup", "color": GOLD, "cb": choose_nation})
	list.append({"title": "مباراة ودية", "sub": "العب على طول", "art": "match", "color": PINK, "cb": friendly})
	box.add_child(Carousel.make(list, Vector2(470, 340), "menu"))
	var row := hbox()
	primary(button("🌐 أونلاين: الترتيب والحفظ", online, row), CYAN)
	button("حجم أزرار اللعب: " + {0.85: "صغير", 1.0: "وسط", 1.15: "كبير"}.get(snappedf(Game.settings.btn, 0.01), "وسط"), func():
		var sizes := [0.85, 1.0, 1.15]
		Game.settings.btn = sizes[(sizes.find(snappedf(Game.settings.btn, 0.01)) + 1) % 3]
		Game.save_settings()
		main_menu(), row)
	if not news_line and DisplayServer.get_name() != "headless":
		Cloud.call_api(self, "/v1/config", null, func(d):
			if d.has("message"):
				news_line = str(d.message).left(90))

# ---------- أونلاين ----------
var online_note := ""

func online() -> void:
	screen("أونلاين", "سيرفر AZ المجاني")
	var has := Game.load_career()
	if online_note:
		text(online_note, 22, GOLD)
	var tools := card(box)
	if has:
		var row := hbox(tools)
		primary(button("ارفع نتيجتي للترتيب", func():
			Cloud.call_api(self, "/v1/score", Cloud.score(), func(d):
				online_note = "نتيجتك اترفعت" if d.has("ok") else "مقدرناش نوصل للسيرفر، شوف النت"
				online()), row))
		button("احفظ نسخة أونلاين", func():
			Cloud.call_api(self, "/v1/save", {"code": Game.settings.get("save_code", ""), "data": Cloud.pack_career()}, func(d):
				if d.has("code"):
					Game.settings.save_code = d.code
					Game.save_settings()
					online_note = "اتحفظت. اكتب الكود ده عندك: " + str(d.code)
				else:
					online_note = "الحفظ ما نجحش، شوف النت"
				online()), row)
		label(tools, "اسم لاعبك هيظهر للكل في الترتيب. كود الحفظ خاص بيك، متديهوش لحد.", 17, MUTED)
	var restore := hbox(tools)
	var field := LineEdit.new()
	field.placeholder_text = "اكتب كود الحفظ (هيمسح مسيرتك الحالية)"
	field.max_length = 12
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restore.add_child(field)
	button("استرجع", func():
		var code := field.text.strip_edges().to_upper()
		if code.length() != 12 or not code.is_valid_identifier() and not code.substr(1).is_valid_identifier():
			online_note = "الكود 12 حرف ورقم"
			online()
			return
		Cloud.call_api(self, "/v1/save/" + code, null, func(d):
			if d.has("data") and Cloud.unpack_career(str(d.data)):
				Game.settings.save_code = code
				Game.save_settings()
				online_note = "رجعنا مسيرتك"
			else:
				online_note = "مفيش حفظ بالكود ده"
			online()), restore)
	var top := card(box)
	label(top, "الترتيب العالمي", 26, GOLD)
	var wait := label(top, "بنحمّل…", 20, MUTED)
	Cloud.call_api(self, "/v1/top", null, func(d):
		if not is_instance_valid(wait):
			return
		var rows: Array = d.get("top", [])
		wait.text = "" if rows.size() > 0 else ("لسه مفيش حد. كن الأول!" if d.has("top") else "مفيش اتصال بالسيرفر")
		for i in rows.size():
			var r: Dictionary = rows[i]
			label(top, "%d.  %s  •  %s  •  %d نقطة  •  %d لقب" % [i + 1, r.name, r.club, int(r.points), int(r.titles)], 20))
	button("رجوع", func():
		online_note = ""
		main_menu())

func choose_league(role: String) -> void:
	screen("اختر الدوري")
	var g := grid(3)
	for i in Game.world.leagues.size():
		button(Game.world.leagues[i].name, func(): choose_club(role, i), g).custom_minimum_size.y = 80
	button("رجوع", main_menu)

func choose_club(role: String, li: int) -> void:
	screen("اختر النادي", Game.world.leagues[li].name)
	var g := grid(3)
	var clubs: Array = Game.world.leagues[li].clubs
	for i in clubs.size():
		club_button(g, clubs[i], "%s  (%d)" % [clubs[i].name, clubs[i].str], func():
			Game.new_career("manager", li, i, "", "")
			hub())
	button("رجوع", func(): choose_league(role))

const ACADEMIES := [
	{"name": "أكاديمية AZ للمواهب", "color": "#1f9d55", "attr": "dribble", "info": "تركيز على المهارة والمراوغة"},
	{"name": "أكاديمية نجوم النيل", "color": "#c8102e", "attr": "shoot", "info": "مدرسة هدافين"},
	{"name": "أكاديمية المستقبل", "color": "#1746a2", "attr": "pace", "info": "لياقة وسرعة"}]
var trial := {}

func create_player() -> void:
	screen("اصنع لاعبك", "عمرك 17 سنة ومفيش نادي لسه. ابدأ من أكاديمية وخلّي الكشافين يشوفوك")
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "اسم اللاعب"
	name_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_edit.custom_minimum_size.y = 54
	box.add_child(name_edit)
	var nats: Array = Game.world.nations.map(func(x): return x.name)
	var pick := {"i": maxi(0, nats.find("مصر"))}
	var nb := button("الجنسية: %s (اضغط للتغيير)" % nats[pick.i], func(): pass)
	nb.pressed.connect(func():
		pick.i = (pick.i + 1) % nats.size()
		nb.text = "الجنسية: %s (اضغط للتغيير)" % nats[pick.i])
	text("المركز", 24, ACCENT)
	var g := grid(3)
	for pos in ["FW", "MF", "DF"]:
		button(Game.POS_AR[pos], func():
			var n := name_edit.text.strip_edges()
			trial = {"pname": n if n else "لاعب AZ", "pos": pos, "nation": nats[pick.i], "drill": 0, "goals": 0, "win": 0}
			choose_academy(), g)
	button("رجوع", main_menu)

func choose_academy() -> void:
	screen("اختر الأكاديمية", "هتتمرن فيها وتلعب مباراة اختبار قدام الكشافين")
	var g := grid(3)
	for a in ACADEMIES:
		var v := card(g)
		var cr := Crest.make(a.name, a.color, 90)
		cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(cr)
		label(v, a.name, 24, GOLD)
		label(v, a.info, 18, MUTED)
		primary(button("انضم", func():
			trial.academy = a
			academy_hub(), v))
	button("رجوع", create_player)

func academy_hub() -> void:
	var a: Dictionary = trial.academy
	screen(a.name, "%s • %s • 17 سنة" % [trial.pname, Game.POS_AR[trial.pos]], a)
	var v := card(box)
	var step: int = trial.get("step", 0)
	if step == 0:
		label(v, "المدرب: ورّيني تسديدك. خمس كرات قدام الحارس.", 26)
		label(v, "حرّك بالعصا، واضغط مطوّل على «تسديد» للقوة. R2 مع التسديد = مقوسة.", 19, MUTED)
		primary(button("ابدأ تمرين التسديد", play_drill, v))
		button("تخطي (محاكاة)", func():
			trial.drill = randi_range(1, 4)
			trial.step = 1
			academy_hub(), v)
	elif step == 1:
		label(v, "نتيجة التمرين: %d من 5" % trial.drill, 28, ACCENT)
		label(v, "دلوقتي مباراة الاختبار. فيه كشافين من أندية كتير في المدرج.", 22)
		primary(button("العب مباراة الاختبار", play_trial, v))
		button("تخطي (محاكاة)", func():
			trial.goals = 1 if randf() < 0.4 else 0
			trial.win = randi() % 2
			trial.step = 2
			academy_hub(), v)
	else:
		var total := scout_score()
		label(v, "تقرير الكشافين", 30, GOLD)
		label(v, "التمرين %d/5  •  أهدافك في الاختبار %d" % [trial.drill, trial.goals], 22)
		label(v, "التقييم: " + ("موهبة استثنائية! الكبار بيتخانقوا عليك" if total >= 7 else ("موهبة واعدة" if total >= 4 else "محتاج شغل، بس فيه أندية مستعدة تديك فرصة")), 24, ACCENT)
		primary(button("اختر وكيل أعمالك وشوف العروض", choose_agent, v))

func scout_score() -> int:
	return trial.drill + trial.goals * 2 + trial.win

func _academy_team(a: Dictionary, mine: bool) -> Dictionary:
	var sq := Game.squad_from([], 70)
	if mine:
		sq[{"DF": 4, "MF": 8, "FW": 10}[trial.pos]] = {"name": trial.pname, "pos": trial.pos, "rating": 64, "age": 17, "me": true,
			"pace": 66, "shoot": 64, "pass": 62, "dribble": 66}
	return {"name": a.name, "color": a.color, "squad": sq}

func play_drill() -> void:
	start_match({"teams": [_academy_team(trial.academy, true), _academy_team({"name": "الحارس", "color": "#444b66"}, false)],
		"human": 0, "lock": true, "drill": true, "weather": 0}, func(s, _g):
		trial.drill = s[0]
		trial.step = 1
		academy_hub())

func play_trial() -> void:
	var other: Dictionary = Game.pick(ACADEMIES.filter(func(x): return x.name != trial.academy.name))
	start_match({"teams": [_academy_team(trial.academy, true), _academy_team(other, false)], "human": 0, "lock": true, "minutes": 3}, func(s, g):
		trial.goals = g
		trial.win = 1 if s[0] > s[1] else 0
		trial.step = 2
		academy_hub())

## عروض الأندية حسب أدائك (تتولد مرة واحدة)
func trial_offers() -> Array:
	if trial.has("offers"):
		return trial.offers
	var total := scout_score()
	var lo: int = 62 if total < 4 else (69 if total < 7 else 76)
	var pool := []
	var local := []
	var nation_en: Array = Game.world.nations.filter(func(x): return x.name == trial.nation).map(func(x): return x.en)
	for li in Game.world.leagues.size():
		var lg: Dictionary = Game.world.leagues[li]
		for ci in lg.clubs.size():
			var st := int(lg.clubs[ci].str)
			if st >= lo and st <= lo + 9:
				pool.append([li, ci])
			if lg.country in nation_en and st <= lo + 12:
				local.append([li, ci])
	pool.shuffle()
	local.shuffle()
	var chosen: Array = local.slice(0, 1) + pool.slice(0, 3 if total < 4 else 4)
	trial.offers = []
	for o in chosen:
		var st := int(Game.world.leagues[o[0]].clubs[o[1]].str)
		trial.offers.append({"league": o[0], "club": o[1], "wage": maxi(3, (st - 58) / 3 + total / 2), "years": randi_range(2, 4)})
	return trial.offers

func show_trial_offers() -> void:
	screen("العروض وصلت!", "اختار بعناية: النادي الكبير دكّته طويلة، والصغير يديك دقايق أكتر")
	var list := trial_offers()
	if list.is_empty():
		text("كل العروض اتسحبت. الكشافين هيرجعوا يشوفوك.", 24, MUTED)
		primary(button("اختبار جديد", func():
			trial.step = 0
			trial.erase("offers")
			academy_hub()))
	for o in list:
		var lg: Dictionary = Game.world.leagues[o.league]
		var club: Dictionary = lg.clubs[o.club]
		club_button(box, club, "%s (%s) — تقييم %d — %d ألف أسبوعياً — %d سنوات" % [club.name, lg.name, club.str, o.wage, o.years], func():
			if not o.has("nego"):
				o.nego = Game.negotiation("first", o.league, o.club, o.wage, o.years, trial.agent, 60)
			negotiate(o.nego, trial))

func choose_agent() -> void:
	screen("اختر وكيل أعمالك", "الوكيل يفاوض عنك ويجيب العروض وياخد نسبة")
	var g := grid(3)
	for i in Game.AGENTS.size():
		var a: Dictionary = Game.AGENTS[i]
		var v := card(g)
		label(v, a.name, 26, GOLD)
		label(v, a.info, 19, MUTED)
		label(v, "العمولة %d%%  •  التفاوض %s" % [a.fee, "★".repeat(a.skill)], 20)
		button("وقّع معه", func():
			trial.agent = i
			trial.erase("offers")
			show_trial_offers(), v)
	button("رجوع", academy_hub)

# ---------- المفاوضات والتوقيع ----------
func negotiate(n: Dictionary, newp := {}, msg := "") -> void:
	var agent_i: int = newp.agent if newp.has("agent") else Game.career.agent
	var agent: Dictionary = Game.AGENTS[agent_i]
	screen("مفاوضات العقد", "%s  •  وكيلك: %s (%d%%)" % [n.name, agent.name, agent.fee], n)
	var say: String = msg if msg else "وكيلك: عرضهم %d ألف أسبوعياً. ممكن نطلب أكتر، بس من غير مبالغة." % n.wage
	text(say, 23, GOLD)
	var v := card(box)
	_stepper(v, n, "wage", "الراتب الأسبوعي (ألف)", 1 if n.wage < 30 else 5, 1, 999, newp)
	_stepper(v, n, "bonus", "منحة التوقيع (ألف)", 5, 0, 9999, newp)
	_stepper(v, n, "years", "مدة العقد (سنوات)", 1, 1, n.max_years, newp)
	var h := hbox(v)
	label(h, "دورك في الفريق", 22, MUTED)
	button(Game.ROLES[n.role], func():
		n.role = (n.role + 1) % 3
		negotiate(n, newp), h)
	label(v, "الشرط الجزائي: %d مليون  •  صبر النادي: %s" % [n.clause, "●".repeat(n.patience)], 20, MUTED)
	var g := grid(2)
	button("قدّم العرض للنادي", func():
		var r := Game.submit(n)
		if r.result == "accept":
			signing(n, newp)
		elif r.result == "walk":
			screen("انتهت المفاوضات", r.msg)
			if newp.has("agent"):
				newp.offers = newp.get("offers", []).filter(func(o): return not (o.league == n.league and o.club == n.club))
				button("باقي العروض", show_trial_offers)
			else:
				Game.career.offers = Game.career.offers.filter(func(o): return not (int(o.league) == int(n.league) and int(o.club) == int(n.club)))
				Game.save()
				button("متابعة", hub)
		else:
			negotiate(n, newp, r.msg), g)
	button("انسحاب", func():
		if newp.has("agent"):
			show_trial_offers()
		else:
			offers(), g)

func _stepper(v: Node, n: Dictionary, key: String, title: String, step: int, lo: int, hi: int, newp: Dictionary) -> void:
	var h := hbox(v)
	label(h, title, 22, MUTED)
	button("−", func():
		n[key] = maxi(lo, n[key] - step)
		negotiate(n, newp), h)
	label(h, str(n[key]), 30)
	button("+", func():
		n[key] = mini(hi, n[key] + step)
		negotiate(n, newp), h)

func signing(n: Dictionary, newp: Dictionary) -> void:
	var v := scene_screen("office", Color(n.color), "توقيع العقد — " + n.name)
	label(v, "الراتب %d ألف أسبوعياً • %d سنوات • منحة %d ألف • %s • شرط جزائي %d م" % [n.wage, n.years, n.bonus, Game.ROLES[n.role], n.clause], 19, GOLD)
	var pad = load("res://scripts/SignPad.gd").new()
	v.add_child(pad)
	var note := label(v, "", 18, Color("#ff8a8a"))
	var g := grid(2, v)
	button("توقيع رسمي", func():
		if not pad.signed():
			note.text = "لازم توقّع على الورقة الأول"
			return
		if newp.has("agent"):
			Game.new_career("player", n.league, n.club, newp.pname, newp.pos)
			Game.career.agent = newp.agent
			Game.career.nation = newp.get("nation", "مصر")
			if newp.has("academy"):
				Game.me()[newp.academy.attr] += 4
				Game.recalc()
				Game.news("تخرجت من %s ووقّعت أول عقد احترافي" % newp.academy.name)
		Game.sign_contract(n)
		hub(), g)
	button("مسح التوقيع", pad.clear, g)

# ---------- المقابلات 3D ----------
func scene_screen(kind: String, color: Color, title: String) -> VBoxContainer:
	_clear()
	var root := Control.new()
	root.theme = theme
	layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sc = load("res://scripts/Scene3D.gd").new()
	sc.kind = kind
	sc.accent = color
	root.add_child(sc)
	scene3d = sc
	var top := label(root, title, 30, Color.WHITE, false)
	top.add_theme_constant_override("outline_size", 10)
	top.add_theme_color_override("font_outline_color", Color.BLACK)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 8
	var holder := MarginContainer.new()
	root.add_child(holder)
	holder.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	holder.grow_vertical = Control.GROW_DIRECTION_BEGIN
	for s in ["left", "right"]:
		holder.add_theme_constant_override("margin_" + s, 150)
	holder.add_theme_constant_override("margin_bottom", 10)
	return card(holder, Color(0.03, 0.06, 0.13, 0.9))

func interview() -> void:
	var d := Game.dialogue(Game.career.talk)
	var kind: String = "press" if d.who == "صحفي" else ("office" if d.who == "رئيس النادي" else "coach")
	var v := scene_screen(kind, Color(Game.my_club().color), "المؤتمر الصحفي" if kind == "press" else "مقابلة مع " + d.who)
	label(v, d.q, 25, GOLD)
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 8)
	v.add_child(holder)
	for a in d.answers:
		button(a[0], func():
			Game.answer(a)
			for c in holder.get_children():
				c.queue_free()
			scene3d.say()
			label(holder, a[4], 26)
			label(holder, "ثقة %s %d/100  •  المعنويات %d/100" % ["المدرب" if Game.career.role == "player" else "الإدارة", Game.career.trust, Game.career.morale], 20, MUTED)
			button("متابعة", hub, holder), holder).custom_minimum_size.y = 48

# ---------- المركز ----------
func hub() -> void:
	var c := Game.career
	Plus.ensure()
	Boss.ensure()
	if Game.season_over() and c.partied != c.season and Game.standings()[0] == int(c.club):
		c.partied = c.season
		c.party = "league"
	if c.party != "":
		celebrate(c.party)
		return
	if c.role == "manager" and c.meeting:
		meeting()
		return
	if c.talk != "":
		interview()
		return
	if c.role == "player" and c.season_plan == "" and not Game.season_over():
		plan_screen()
		return
	if c.events.size() > 0:
		event_screen()
		return
	if c.fresh:
		c.fresh = false
		Game.save()
		press(0)
		return
	var clubs: Array = Game.league().clubs
	var mine: Dictionary = Game.my_club()
	var rank: int = Game.standings().find(int(c.club)) + 1
	screen(mine.name, "%s  •  %s  •  المركز %d" % [Press.date(c.season, int(c.round)), Game.league().name, rank], mine)
	if last_note:
		text(last_note, 22, GOLD)
		last_note = ""
	if c.role == "manager" and c.trust <= 10:
		text("تمت إقالتك!", 34, Color("#ff5a5a"))
		button("ابحث عن نادٍ جديد", func(): choose_league("manager"))
		button("القائمة الرئيسية", main_menu)
		return
	if c.role == "player" and c.callup:
		var nat := card(box, Color(CYAN, 0.12))
		label(nat, "استدعاء دولي من منتخب %s" % c.nation, 23, CYAN)
		var row := hbox(nat)
		primary(button("العب", play_international, row), CYAN)
		button("اعتذار", func():
			c.callup = false
			last_note = Game.apply({"fans": -6, "trust": 3})
			hub(), row)
	if c.press.size() > 0:
		var tick := button("عاجل  |  " + str(c.press[0].head), func(): press(0))
		tick.clip_text = true
		tick.add_theme_color_override("font_color", PINK)
	var split := hbox()
	var main_col := VBoxContainer.new()
	main_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_col.add_theme_constant_override("separation", 10)
	split.add_child(main_col)
	mini_table(split)
	var m_card := card(main_col)
	if Game.season_over():
		label(m_card, "انتهى الموسم", 28, GOLD)
		label(m_card, "البطل: %s" % clubs[Game.standings()[0]].name)
		if c.role == "player":
			primary(button("تقرير نهاية الموسم ونقاط التطوير", season_report, m_card))
		else:
			primary(button("بدء موسم جديد", func():
				Game.next_season()
				hub(), m_card))
	else:
		var is_cup := Game.cup_due()
		var is_ucl := not is_cup and Game.ucl_due()
		var pair: Array
		if is_ucl:
			var o: Array = Game.ucl_opponent()
			pair = [mine, Game.world.leagues[o[0]].clubs[o[1]]]
			label(m_card, "دوري الأبطال — " + ["دور الـ16", "ربع النهائي", "نصف النهائي", "النهائي"][int(c.ucl.stage)], 21, CYAN)
		elif is_cup:
			pair = [mine, clubs[Game.cup_opponent()]]
			label(m_card, "الكأس — " + Game.cup_name(), 21, GOLD)
		else:
			var m := Game.my_match()
			pair = [clubs[m[0]], clubs[m[1]]]
			label(m_card, "الجولة %d من %d" % [c.round + 1, c.fixtures.size()], 21, MUTED)
		var vs := hbox(m_card)
		for i in 2:
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vs.add_child(col)
			var cr := Crest.make(pair[i].name, pair[i].color, 64)
			cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			col.add_child(cr)
			label(col, pair[i].name, 20)
			if i == 0:
				label(vs, "VS", 30, MUTED, false)
		var row := hbox(m_card)
		if c.role != "player" or Game.selection() != "out":
			var play: Callable = play_ucl if is_ucl else (play_cup if is_cup else play_career)
			primary(button("العب المباراة", play, row))
			if c.role == "manager":
				button("اتفرج من الدكة", func():
					watch = true
					play.call(), row)
		button("محاكاة", func():
			if is_ucl:
				var sc := Game.sim_score(Game.team_rating(c.squad), int(pair[1].str))
				Game.ucl_result(sc[0], sc[1])
				hub()
			elif is_cup:
				var sc := Game.sim_score(Game.team_rating(c.squad), int(pair[1].str))
				Game.cup_result(sc[0], sc[1])
				hub()
			else:
				sim_round(), row)
	if c.role == "manager":
		var ex := Boss.expiring()
		if ex.size() > 0:
			var warn := button("⚠ %d عقود بتنتهي آخر الموسم — جدّد قبل ما يمشوا" % ex.size(), contracts, main_col)
			warn.add_theme_color_override("font_color", GOLD)
		var info := hbox(main_col)
		for item in [["الميزانية", "%d م" % c.budget], ["الرواتب", "%d/%d" % [Boss.wage_bill(), c.wage_cap]], ["ثقة الإدارة", str(c.trust)], ["المعنويات", str(c.morale)]]:
			var v := card(info)
			label(v, item[1], 24, ACCENT)
			label(v, item[0], 17, MUTED)
		var tools := hbox(main_col)
		button("التشكيلة والأدوار", squad, tools)
		button("طلباتي من الإدارة", requests, tools)
		if c.acted != Plus.week_key() and not Game.season_over():
			primary(button("تدريب الأسبوع", team_training, tools), CYAN)
	if c.role == "player":
		var p := Game.me()
		var sel: String = {"start": "أساسي", "bench": "احتياطي", "out": "خارج القائمة"}[Game.selection()]
		if c.injury > 0:
			sel = "مصاب (%d)" % c.injury
		if c.suspended > 0:
			sel = "موقوف"
		if c.energy < 45 and c.injury == 0:
			label(main_col, "المدرب: شكلك مرهق، هريّحك المرة دي. اعمل راحة واستشفاء.", 19, GOLD)
		var line := hbox(main_col)
		for item in [["التقييم", str(p.rating)], ["الوضع", sel], ["الطاقة", "%d%%" % c.energy], ["ثقة المدرب", str(c.trust)], ["الأهداف", str(p.goals)]]:
			var v := card(line)
			label(v, item[1], 24, ACCENT)
			label(v, item[0], 17, MUTED)
		if not Game.season_over():
			var wk := hbox(main_col)
			if c.acted != Plus.week_key():
				primary(button("نشاط الأسبوع", activities, wk), CYAN)
			button("أهداف الموسم", goals_screen, wk)
			button("موبايلي", phone, wk)
	tabs(0)

func mini_table(parent: Node) -> void:
	var v := card(parent)
	var holder: Control = v.get_parent()
	holder.size_flags_horizontal = Control.SIZE_SHRINK_END
	holder.custom_minimum_size.x = 390
	label(v, "جدول الدوري", 21, ACCENT)
	var ids: Array = Game.standings()
	var me_i: int = ids.find(int(Game.career.club))
	var show := [0, 1, 2, 3]
	for i in [me_i - 1, me_i, me_i + 1, 4, 5]:
		if i >= 0 and i < ids.size() and i not in show and show.size() < 6:
			show.append(i)
	show.sort()
	var g := grid(5, v)
	for h in ["#", "النادي", "لعب", "فرق", "نقاط"]:
		_cell(g, h, MUTED)
	for i in show:
		var t: Dictionary = Game.career.table[ids[i]]
		var col := ACCENT if i == me_i else Color.WHITE
		_cell(g, str(i + 1), col)
		var nm := label(g, Game.league().clubs[ids[i]].name, 17, col, false)
		nm.custom_minimum_size.x = 190
		nm.clip_text = true
		for x in [t.p, t.gf - t.ga, t.pts]:
			_cell(g, str(x), col)
	button("الجدول كامل", table, v).custom_minimum_size.y = 36

## شريط من أربع تبويبات فقط
func tabs(active_i: int) -> void:
	var items := [["الرئيسية", hub], ["الصحافة", func(): press(0)], ["مسيرتي" if Game.career.role == "player" else "النادي", my_page], ["الدوري", league_page]]
	nav_bar(items)
	tab_i = active_i
	var row: Node = layer.get_child(0).get_child(1).get_child(0)
	primary(row.get_child(active_i)).custom_minimum_size.y = 56

const ART := [["تشكيلة", "manager", "#4c7dff"], ["طلباتي", "manager", "#9b5cff"], ["مقابلة", "manager", "#4c7dff"], ["سوق", "stadium", "#19c98a"], ["قاعدة", "stadium", "#19c98a"],
	["تدريب", "player", "#16c98d"], ["جوائز", "cup", "#ffb020"], ["ألقاب", "cup", "#ffb020"], ["عقود", "manager", "#ff6f91"], ["مالية", "stadium", "#ffb020"], ["أهداف", "match", "#ff6f91"],
	["مهارات", "match", "#52c7ff"], ["موبايل", "player", "#9b5cff"]]

var tab_i := -1
var swipe_from := Vector2.INF

## سحبة يمين/شمال تنقل بين الرئيسية والصحافة ومسيرتي والدوري
func _input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if e.pressed:
		swipe_from = e.position
		return
	var d: Vector2 = e.position - swipe_from
	swipe_from = Vector2.INF
	if tab_i < 0 or not d.is_finite() or absf(d.x) < 260.0 or absf(d.y) > 90.0:
		return
	var next := clampi(tab_i + (1 if d.x > 0.0 else -1), 0, 3) # من الشمال لليمين = اللي بعده (عربي)
	if next != tab_i:
		get_viewport().set_input_as_handled()
		_go_tab.call_deferred(next)

func _go_tab(i: int) -> void:
	[hub, func(): press(0), my_page, league_page][i].call()

func _big(list: Array, t: String, cb: Callable) -> void:
	var art := "player"
	var col := "#2ff0a8"
	for a in ART:
		if a[0] in t:
			art = a[1]
			col = a[2]
			break
	list.append({"title": t, "sub": "اسحب للمزيد", "art": art, "color": Color(col), "cb": cb})

func my_page() -> void:
	var c := Game.career
	screen("مسيرتي" if c.role == "player" else "النادي", Game.my_club().name, Game.my_club())
	if c.role == "player":
		var p := Game.me()
		var v := card(box)
		var who := hbox(v)
		who.add_child(Avatar.make(p.name, Game.my_club().color, 96))
		var extra: Array = c.traits.map(func(t): return Plus.TRAITS[t].name)
		if c.captain:
			extra.push_front("كابتن الفريق")
		label(who, "  •  ".join(extra) if extra else "لسه بتبني اسمك", 20, ACCENT)
		label(v, "%s — %s — %d سنة — %s" % [p.name, Game.POS_AR[p.pos], p.age, c.nation], 24)
		label(v, "عقد %d سنة • %d ألف أسبوعياً • رصيد %d ألف • فورمة %.1f • إنذارات %d" % [p.years, p.wage, p.money, Game.form(), c.yellows], 19, MUTED)
		for a in Game.ATTRS:
			_bar(v, a[1], p[a[0]])
		_bar(v, "الطاقة", c.energy)
		_bar(v, "الجماهيرية", c.fans)
	var g: Array = []
	if c.role == "player":
		_big(g, "العقود والعروض (%d)" % c.offers.size(), offers)
		_big(g, "التدريب (%d نقطة)" % Game.me().points, training)
		_big(g, "مقابلة المدرب", ask_coach)
		_big(g, "وكيل أعمالي", agent_screen)
		_big(g, "المتجر", shop)
		_big(g, "الجوائز والمنتخب", trophies)
		_big(g, "أهداف الموسم", goals_screen)
		_big(g, "الرعاة", sponsors_screen)
		_big(g, "المهارات الخاصة", traits_screen)
		_big(g, "اطلب إعارة", func():
			var n := Plus.loan_offers()
			last_note = "وصلك %d عروض إعارة" % n
			offers())
		_big(g, "قاعدة اللاعبين", market)
		_big(g, "البروفايل والألقاب", func(): Profile.show(self))
		_big(g, "موبايلي", phone)
	else:
		_big(g, "التشكيلة والخطة", squad)
		_big(g, "سوق الانتقالات", market)
		_big(g, "بيع وإعارة لاعبيك", my_players)
		_big(g, "العقود والتجديد", contracts)
		_big(g, "طلباتي من الإدارة", requests)
		_big(g, "المالية", finances)
		_big(g, "سجلي وألقابي", func(): Profile.show(self))
	_big(g, "خروج للقائمة", main_menu)
	box.add_child(Carousel.make(g, Vector2(390, 260), "club_" + c.role))
	tabs(2)

var league_tab := 0

func league_page() -> void:
	screen(Game.league().name, Press.date(Game.career.season, int(Game.career.round)))
	var top := hbox()
	var names := ["الترتيب", "الهدافين", "صناع اللعب", "أفضل لاعب"]
	for i in names.size():
		var b := button(names[i], func():
			league_tab = i
			league_page(), top)
		if i == league_tab:
			primary(b)
	var v := card(box)
	if league_tab == 0:
		var g := grid(9, v)
		for h in ["#", " ", "النادي", "لعب", "فوز", "تعادل", "خسارة", "الأهداف", "نقاط"]:
			_cell(g, h, ACCENT)
		var i := 1
		for id in Game.standings():
			var t: Dictionary = Game.career.table[id]
			var club: Dictionary = Game.league().clubs[id]
			var col := GOLD if id == int(Game.career.club) else Color.WHITE
			_cell(g, str(i), col)
			g.add_child(Crest.make(club.name, club.color, 30))
			for x in [club.name, t.p, t.w, t.d, t.l, "%d:%d" % [t.gf, t.ga], t.pts]:
				_cell(g, str(x), col)
			i += 1
	else:
		var list: Array = [Game.top_scorers(15), Game.top_assists(15), Game.best_players(15)][league_tab - 1]
		var unit: String = ["هدف", "صناعة", "نقطة تقييم"][league_tab - 1]
		if list.is_empty():
			label(v, "لسه الموسم في أوله", 22, MUTED)
		for i in list.size():
			var mine: bool = Game.career.role == "player" and list[i][0] == Game.me().name
			var row := hbox(v)
			label(row, str(i + 1), 24, ACCENT, false).custom_minimum_size.x = 50
			row.add_child(Avatar.make(list[i][0], Game.my_club().color, 52))
			label(row, "%s\n%s" % [list[i][0], list[i][1]], 19, GOLD if mine else Color.WHITE)
			label(row, "%d %s" % [list[i][2], unit], 22, ACCENT, false).custom_minimum_size.x = 170
	button("سجل الأخبار", news_screen)
	tabs(3)

func table() -> void:
	league_tab = 0
	league_page()

func scorers() -> void:
	league_tab = 1
	league_page()

# ---------- الصحافة ----------
func _ink(parent: Node, t: String, size_: int, col: Color, heavy := false) -> Label:
	var l := label(parent, t, size_, col)
	if heavy:
		l.add_theme_font_override("font", load("res://fonts/bold.tres"))
	return l

func _rule(parent: Node, col: Color, h := 2) -> void:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size.y = h
	parent.add_child(r)

## صفحة أولى لكل خبر، والتقليب بالأزرار أو بالسحب
func press(i: int) -> void:
	var list: Array = Game.career.press
	screen("صحافة الرياضة")
	if list.is_empty():
		text("مفيش أخبار لسه. العب أول مباراة.", 24, MUTED)
		tabs(1)
		return
	i = posmod(i, list.size())
	var a: Dictionary = list[i]
	var paper: Dictionary = Press.PAPERS[a.paper]
	var pc := Color(paper.color)
	var ink := Color("#16130f")
	var page := card(box, Color("#f3efe4"))
	var mast := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = pc
	sb.set_content_margin_all(4)
	mast.add_theme_stylebox_override("panel", sb)
	page.add_child(mast)
	_ink(mast, paper.name, 28, Color.WHITE, true)
	_ink(page, "%s  •  %s  •  صفحة %d من %d" % [a.get("date", ""), paper.motto, i + 1, list.size()], 15, Color("#6b6558"))
	_rule(page, ink, 3)
	_ink(page, a.tag, 18, pc, true)
	_ink(page, a.head, 27, ink, true)
	_rule(page, Color("#bdb6a4"), 1)
	var row := hbox(page)
	if a.crest != "":
		var photo := PanelContainer.new()
		var ps := StyleBoxFlat.new()
		ps.bg_color = Color(a.color).darkened(0.35)
		ps.set_content_margin_all(8)
		photo.add_theme_stylebox_override("panel", ps)
		photo.add_child(Crest.make(a.crest, a.color, 72))
		row.add_child(photo)
	_ink(row, a.body, 22, ink).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nav := hbox()
	button("الخبر السابق", func(): press(i - 1), nav)
	primary(button("الخبر التالي", func(): press(i + 1), nav))
	page.modulate.a = 0.0
	page.create_tween().tween_property(page, "modulate:a", 1.0, 0.25)
	var sc: ScrollContainer = layer.get_child(0).get_child(0)
	var from := {"x": -1.0}
	sc.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				from.x = e.position.x
			elif from.x >= 0.0 and absf(e.position.x - from.x) > 120.0:
				press(i + (1 if e.position.x > from.x else -1)))
	tabs(1)

func ask_coach() -> void:
	var c := Game.career
	if c.since_talk >= 1:
		c.talk = "bench" if c.trust < 45 else "training"
	else:
		last_note = "المدرب: لسه متكلمين، العب مباراة الأول."
	hub()

## شريط ثابت أسفل الشاشة
func nav_bar(items: Array) -> void:
	var bg: Control = layer.get_child(0)
	(bg.get_child(0) as ScrollContainer).offset_bottom = -82
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.08, 0.96)
	sb.border_color = Color(ACCENT, 0.6)
	sb.border_width_top = 2
	sb.set_content_margin_all(10)
	panel.add_theme_stylebox_override("panel", sb)
	bg.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_top = -82
	var row := hbox(panel)
	row.add_theme_constant_override("separation", 8)
	for it in items:
		var btn := button(it[0], it[1], row)
		btn.add_theme_font_size_override("font_size", 18)
		btn.custom_minimum_size.y = 56

# ---------- الأحداث ----------
func event_screen() -> void:
	var c := Game.career
	var e := Events.get_event(c.role, c.events[0])
	if e.is_empty():
		c.events.pop_front()
		hub()
		return
	screen(e[1], "حدث جديد • " + e[0], Game.my_club())
	var v := card(box)
	label(v, e[2], 27)
	for ch in e[3]:
		button(ch[0], func():
			c.events.pop_front()
			var effect := Game.apply(ch[1])
			screen(e[1], e[0], Game.my_club())
			var r := card(box)
			label(r, ch[2], 30, GOLD)
			if effect:
				label(r, effect, 22, ACCENT)
			primary(button("متابعة", hub)), v).custom_minimum_size.y = 60

func shop() -> void:
	screen("المتجر والحياة", "رصيدك %d ألف" % Game.me().money, Game.my_club())
	var g := grid(3)
	for id in Events.ITEMS:
		var it: Array = Events.ITEMS[id]
		var v := card(g)
		label(v, it[0], 25, GOLD)
		label(v, it[2], 18, MUTED)
		if id in Game.career.items:
			label(v, "تملكه", 22, ACCENT)
		else:
			var b := button("شراء — %d ألف" % it[1], func():
				Game.buy(id)
				shop(), v)
			b.disabled = Game.me().money < it[1]
	button("رجوع", hub)

func trophies() -> void:
	var c := Game.career
	screen("الجوائز والمنتخب", "%s • %d مباراة دولية • %d هدف دولي" % [c.nation, c.caps, c.ngoals], Game.my_club())
	if c.awards.is_empty():
		text("لسه مفيش جوائز. اتألق وهتيجي.", 24, MUTED)
	for a in c.awards:
		text("★ " + a, 25, GOLD)
	button("رجوع", hub)

func play_international() -> void:
	var c := Game.career
	var mine: Dictionary = Game.world.nations.filter(func(x): return x.name == c.nation)[0]
	var other: Dictionary = Game.pick(Game.world.nations.slice(0, 24).filter(func(x): return x.name != c.nation))
	var a := nation_team(mine)
	var star: Dictionary = Game.me().duplicate()
	a.squad[{"GK": 0, "DF": 4, "MF": 8, "FW": 10}[star.pos]] = star
	start_match({"teams": [a, nation_team(other)], "human": 0, "lock": true, "minutes": 5}, func(s, g):
		Game.international(s[0], s[1], g)
		last_note = "دولي: %d - %d" % [s[0], s[1]]
		hub())

func _bar(parent: Node, t: String, value: int) -> void:
	var h := hbox(parent)
	var l := label(h, t, 18, MUTED, false)
	l.custom_minimum_size.x = 130
	var bar := ProgressBar.new()
	bar.max_value = 99
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size.y = 12
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.1)
	bg.set_corner_radius_all(6)
	var fill := bg.duplicate()
	fill.bg_color = ACCENT if value >= 70 else (GOLD if value >= 55 else Color("#ff6b5a"))
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	h.add_child(bar)
	label(h, str(value), 19, Color.WHITE, false).custom_minimum_size.x = 40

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
	if c.role == "player" and minutes > 0 and randf() < 0.1:
		Game.book(1)
	last_note = "%d - %d  %s" % [s[0], s[1], Game.finish_round(s, goals, minutes)]
	if c.role == "player":
		Game.place_me()
	hub()

func offers() -> void:
	screen("العروض والعقود", "راتبك الحالي %d ألف — المتبقي %d سنة" % [Game.me().wage, Game.me().years])
	if last_note:
		text(last_note, 22, GOLD)
		last_note = ""
	if Game.career.offers.is_empty():
		text("لا توجد عروض الآن. العروض تصل في منتصف الموسم وبدايته حسب مستواك ووكيلك.", 22, MUTED)
	for o in Game.career.offers:
		var li := int(o.league)
		var club: Dictionary = Game.world.leagues[li].clubs[int(o.club)]
		var title: String = {"renew": "تجديد العقد — ", "loan": "إعارة إلى "}.get(o.kind, "عرض من ")
		club_button(box, club, "%s%s (%s) — %d ألف — %d سنوات — تفاوض" % [title, club.name, Game.world.leagues[li].name, o.wage, o.years], func():
			if not o.has("nego"):
				o.nego = Game.negotiation(o.kind, li, int(o.club), o.wage, o.years, Game.career.agent, Game.me().rating)
			negotiate(o.nego))
	button("رجوع", hub)

func agent_screen() -> void:
	screen("وكيل أعمالي", "تغيير الوكيل يؤثر على العروض والمفاوضات والعمولة")
	var g := grid(3)
	for i in Game.AGENTS.size():
		var a: Dictionary = Game.AGENTS[i]
		var v := card(g)
		label(v, a.name, 26, GOLD)
		label(v, a.info, 19, MUTED)
		label(v, "العمولة %d%%  •  %s" % [a.fee, "★".repeat(a.skill)], 20)
		if i == Game.career.agent:
			label(v, "وكيلك الحالي", 22, ACCENT)
		else:
			button("تعاقد", func():
				Game.career.agent = i
				Game.save()
				agent_screen(), v)
	button("رجوع", hub)

func news_screen() -> void:
	screen("الأخبار والسجل")
	for t in Game.career.history:
		text(t, 24, GOLD)
	for t in Game.career.news:
		text(t, 21)
	button("رجوع", hub)

func _cell(g: GridContainer, t: String, c: Color) -> void:
	label(g, t, 20, c, false).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func training() -> void:
	var p := Game.me()
	screen("تطوير اللاعب", "النقاط المتاحة: %d  •  النقاط بتنزل آخر الموسم" % p.points)
	button("شدة التدريب: %s (المكثف أسرع لكن إصاباته أكتر)" % Game.PLANS[Game.career.plan], func():
		Game.career.plan = (Game.career.plan + 1) % 3
		Game.save()
		training())
	for a in Game.ATTRS:
		button("%s: %d   (+1)" % [a[1], p[a[0]]], func():
			Game.upgrade(a[0])
			training())
	button("رجوع", hub)

## التشكيلة على الملعب: اضغط لاعبين للتبديل، واختار دور كل واحد
func squad(selected := -1) -> void:
	var c := Game.career
	screen("التشكيلة والأدوار", "اضغط لاعب ثم لاعب تاني للتبديل بينهم", Game.my_club())
	var opts := hbox()
	button("الخطة: " + c.formation, func():
		var k: Array = Game.FORMATIONS.keys()
		c.formation = k[(k.find(c.formation) + 1) % k.size()]
		Game.save()
		squad(), opts)
	button("الأسلوب: " + ["دفاعي", "متوازن", "هجومي"][c.tactic], func():
		c.tactic = (int(c.tactic) + 1) % 3
		Game.save()
		squad(), opts)
	var swap := func(i: int):
		if selected < 0 or selected == i:
			squad(-1 if selected == i else i)
			return
		var tmp: Dictionary = c.squad[selected]
		c.squad[selected] = c.squad[i]
		c.squad[i] = tmp
		Game.save()
		squad()
	var pitch := Control.new()
	pitch.custom_minimum_size = Vector2(0, 470)
	box.add_child(pitch)
	pitch.draw.connect(func():
		var sz := pitch.size
		pitch.draw_rect(Rect2(Vector2.ZERO, sz), Color("#1e7a3c"))
		for i in 8:
			if i % 2 == 0:
				pitch.draw_rect(Rect2(sz.x * i / 8.0, 0, sz.x / 8.0, sz.y), Color(1, 1, 1, 0.05))
		var line := Color(1, 1, 1, 0.45)
		pitch.draw_rect(Rect2(8, 8, sz.x - 16, sz.y - 16), line, false, 3.0)
		pitch.draw_line(Vector2(sz.x * 0.86, 8), Vector2(sz.x * 0.86, sz.y - 8), line, 3.0)
		pitch.draw_arc(Vector2(sz.x * 0.86, sz.y / 2), 70, PI / 2, PI * 1.5, 40, line, 3.0)
		pitch.draw_rect(Rect2(8, sz.y * 0.24, sz.x * 0.1, sz.y * 0.52), line, false, 3.0))
	var f: Array = Game.FORMATIONS[c.formation]
	var spots := [Vector2(0.07, 0.5)]
	for k in 3:
		for i in int(f[k]):
			spots.append(Vector2([0.27, 0.51, 0.76][k], lerpf(0.1, 0.9, (i + 0.5) / float(f[k]))))
	var width: float = get_viewport().get_visible_rect().size.x - 140.0
	for i in 11:
		var p: Dictionary = c.squad[i]
		var b := PlayerCard.make(p, Game.my_club().color, -1.0, i == selected, true)
		b.pressed.connect(func(): swap.call(i))
		pitch.add_child(b)
		b.size = Vector2(158, 68)
		b.position = Vector2(spots[i].x * width - 79, spots[i].y * 470 - 34)
	if selected >= 0 and not c.squad[selected].has("me"):
		var p: Dictionary = c.squad[selected]
		var rv := card(box)
		label(rv, "دور %s" % p.name, 21, GOLD)
		var rr := hbox(rv)
		for role in Boss.ROLES[p.pos]:
			var b := button(role, func():
				p.role = role
				Game.save()
				squad(selected), rr)
			if p.get("role", Boss.ROLES[p.pos][0]) == role:
				primary(b)
	label(box, "الدكة", 22, GOLD)
	var list := grid(3)
	for i in range(11, c.squad.size()):
		var p: Dictionary = c.squad[i]
		var b := PlayerCard.make(p, Game.my_club().color, -1.0, i == selected)
		b.pressed.connect(func(): swap.call(i))
		list.add_child(b)
	button("رجوع", hub)

# ---------- المدرب: عقود ومالية واجتماعات وتدريب ----------
func contracts() -> void:
	var c := Game.career
	screen("العقود والتجديد", "الميزانية %d م  •  الرواتب %d من %d ألف" % [c.budget, Boss.wage_bill(), c.wage_cap], Game.my_club())
	if last_note:
		text(last_note, 22, GOLD)
		last_note = ""
	var list: Array = c.squad.filter(func(p): return not p.has("me") and not p.get("loan", false))
	list.sort_custom(func(a, b): return a.get("contract", 2) < b.get("contract", 2))
	var g := grid(2)
	for p in list:
		var soon: bool = int(p.contract) <= 1
		var v := card(g, Color(0.4, 0.16, 0.2, 0.94) if soon else Color(0.13, 0.11, 0.29, 0.94))
		var row := hbox(v)
		row.add_child(Avatar.make(p.name, Game.my_club().color, 72))
		label(row, "%s\n%s • %d • %d سنة\nراتب %d ألف • باقي %d سنة%s" % [p.name, Game.POS_AR[p.pos], p.rating, p.age, p.wage, p.contract, "  ⚠" if soon else ""], 18)
		var t := Boss.renew_terms(p)
		var act := hbox(v)
		for years in [2, 4]:
			button("جدّد %d سنين: %d ألف" % [years, t.wage], func():
				last_note = Boss.renew(p, years, t.wage)
				contracts(), act).add_theme_font_size_override("font_size", 16)
	button("رجوع", my_page)

func finances() -> void:
	var c := Game.career
	screen("المالية", "أرقام تقديرية مبنية على قوة النادي", Game.my_club())
	var v := card(box)
	for line in [["ميزانية الانتقالات", "%d مليون" % c.budget], ["فاتورة الرواتب الأسبوعية", "%d ألف" % Boss.wage_bill()], ["سقف الرواتب", "%d ألف" % c.wage_cap],
			["دخل المباراة على ملعبك", "%d مليون" % Boss.match_income()], ["قيمة قائمتك", "%d مليون" % c.squad.reduce(func(a, p): return a + Game.price(p), 0)]]:
		var row := hbox(v)
		label(row, line[0], 23, MUTED)
		label(row, line[1], 26, ACCENT)
	button("رجوع", my_page)

func team_training() -> void:
	screen("تدريب الأسبوع", "اختار تركيز الفريق", Game.my_club())
	var g := grid(4)
	for d in Boss.DRILLS:
		var v := card(g)
		label(v, d[0], 22, ACCENT)
		label(v, d[1], 17, MUTED)
		button("ابدأ", func():
			last_note = Boss.train(d)
			hub(), v)
	button("رجوع", hub)

func requests() -> void:
	var c := Game.career
	screen("طلبات المدير الفني", "ثقة الإدارة %d/100  •  الميزانية %d م  •  سقف الرواتب %d" % [c.trust, c.budget, c.wage_cap], Game.my_club())
	if last_note:
		text(last_note, 23, GOLD)
		last_note = ""
	var wait := Boss.request_wait()
	if wait > 0:
		text("تقدر تطلب تاني بعد %d جولات" % wait, 20, MUTED)
	var g := grid(2)
	for r in Boss.REQUESTS:
		var v := card(g)
		label(v, r[1], 23, ACCENT)
		label(v, r[2] + (" (%s)" % Game.POS_AR[Boss.weakest_pos()] if r[0] == "signing" else ""), 18, MUTED)
		var b := button("قدّم الطلب", func():
			last_note = Boss.request(r[0])
			requests(), v)
		b.disabled = wait > 0
	button("رجوع", hub)

## اجتماع مع الإدارة: خمس دقايق بالظبط
func meeting(step := 0, left := 300.0) -> void:
	var c := Game.career
	if step >= Boss.TOPICS.size() or left <= 0.0:
		c.meeting = false
		if left <= 0.0:
			c.trust = clampi(c.trust - 3, 0, 100)
		Game.news("اجتماع الإدارة انتهى • الثقة %d • الميزانية %d م" % [c.trust, c.budget])
		Game.save()
		last_note = "انتهى الاجتماع. ثقة الإدارة %d/100" % c.trust
		hub()
		return
	var v := scene_screen("office", Color(Game.my_club().color), "اجتماع الإدارة")
	var clock := label(v, "", 30, GOLD)
	label(v, "البند %d من %d" % [step + 1, Boss.TOPICS.size()], 18, MUTED)
	label(v, Boss.TOPICS[step][0], 25)
	var state := {"left": left}
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	clock.add_child(timer)
	var draw_clock := func(): clock.text = "الوقت %d:%02d" % [int(state.left) / 60, int(state.left) % 60]
	draw_clock.call()
	timer.timeout.connect(func():
		state.left -= 1.0
		draw_clock.call()
		if state.left <= 0.0:
			meeting(step, 0.0))
	for a in Boss.TOPICS[step][1]:
		button(a[0], func():
			var fx: Dictionary = a[1].duplicate()
			fx.erase("pressure")
			fx.erase("fans")
			Game.apply(fx)
			meeting(step + 1, state.left), v)


var m_filter := {"q": "", "kind": "all", "pos": "", "page": 0}

func market() -> void:
	var c := Game.career
	var manager: bool = c.role == "manager"
	screen("سوق الانتقالات" if manager else "قاعدة اللاعبين", ("الميزانية: %d مليون" % c.budget) if manager else "دوّر على أي لاعب، وخلي وكيلك يكلم ناديه", Game.my_club())
	if last_note:
		text(last_note, 22, ACCENT)
		last_note = ""
	var search := LineEdit.new()
	search.placeholder_text = "ابحث باسم اللاعب أو النادي (بالإنجليزي)"
	search.text = m_filter.q
	search.alignment = HORIZONTAL_ALIGNMENT_CENTER
	search.custom_minimum_size.y = 56
	box.add_child(search)
	var kinds := hbox()
	for k in [["all", "الكل"], ["free", "أحرار"], ["loan", "للإعارة"], ["young", "مواهب"]]:
		var b := button(k[1], func():
			m_filter.kind = k[0]
			m_filter.page = 0
			market(), kinds)
		if m_filter.kind == k[0]:
			primary(b).custom_minimum_size.y = 54
	var poss := hbox()
	for k in [["", "كل المراكز"], ["GK", "حارس"], ["DF", "دفاع"], ["MF", "وسط"], ["FW", "هجوم"]]:
		var b := button(k[1], func():
			m_filter.pos = k[0]
			m_filter.page = 0
			market(), poss)
		if m_filter.pos == k[0]:
			primary(b, CYAN).custom_minimum_size.y = 54
	var all := Plus.pool()
	all.sort_custom(func(a, b): return a.rating > b.rating)
	var results := VBoxContainer.new()
	results.add_theme_constant_override("separation", 10)
	box.add_child(results)
	_market_results(results, all)
	search.text_changed.connect(func(t):
		m_filter.q = t
		m_filter.page = 0
		_market_results(results, all))
	button("رجوع", my_page)

func _market_results(results: VBoxContainer, all: Array) -> void:
	for n in results.get_children():
		n.queue_free()
	var q := Plus.fold(m_filter.q.strip_edges())
	var list := all.filter(func(p):
		if m_filter.pos != "" and p.pos != m_filter.pos:
			return false
		if m_filter.kind == "free" and p.status != "free":
			return false
		if m_filter.kind == "loan" and p.status != "loan":
			return false
		if m_filter.kind == "young" and p.age > 21:
			return false
		return q == "" or q in Plus.fold(p.name) or q in Plus.fold(p.club))
	var pages: int = maxi(1, ceili(list.size() / 8.0))
	m_filter.page = clampi(m_filter.page, 0, pages - 1)
	label(results, "%d لاعب  •  صفحة %d من %d" % [list.size(), m_filter.page + 1, pages], 18, MUTED)
	var g := grid(2, results)
	for p in list.slice(m_filter.page * 8, m_filter.page * 8 + 8):
		_player_card(g, p)
	var nav := hbox(results)
	button("السابق", func():
		m_filter.page -= 1
		_market_results(results, all), nav)
	button("التالي", func():
		m_filter.page += 1
		_market_results(results, all), nav)

func _player_card(g: Node, p: Dictionary) -> void:
	var v := card(g)
	var row := hbox(v)
	row.add_child(Avatar.make(p.name, p.color, 92))
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var nm := label(info, p.name, 21, Color.WHITE, false)
	nm.clip_text = true
	nm.custom_minimum_size.x = 250
	var cl := label(info, p.club, 17, MUTED, false)
	cl.clip_text = true
	label(info, "%s • %d سنة • %d مليون" % [Game.POS_AR[p.pos], p.age, Game.price(p)], 17, MUTED, false)
	var badge := VBoxContainer.new()
	row.add_child(badge)
	label(badge, str(p.rating), 34, ACCENT, false)
	label(badge, {"free": "حر", "loan": "للإعارة", "club": ""}[p.status], 15, CYAN, false)
	var act := hbox(v)
	var act_done := func(msg: String):
		last_note = msg
		market()
	if Game.career.role == "manager":
		if p.status == "free":
			button("ضم مجاناً (%d م منحة)" % Plus.fee(p, false), func(): act_done.call(Plus.sign_player(p, false)), act)
		else:
			button("شراء %d م" % Plus.fee(p, false), func(): act_done.call(Plus.sign_player(p, false)), act)
			if p.status == "loan":
				button("استعارة %d م" % Plus.fee(p, true), func(): act_done.call(Plus.sign_player(p, true)), act)
	elif p.status != "free":
		button("خلي وكيلي يكلم النادي", func(): act_done.call(Plus.contact(p.li, p.ci)), act)

func my_players() -> void:
	var c := Game.career
	screen("بيع وإعارة", "الميزانية: %d مليون • القائمة %d لاعب" % [c.budget, c.squad.size()], Game.my_club())
	if last_note:
		text(last_note, 22, ACCENT)
		last_note = ""
	for p in c.loaned:
		text("معار للخارج: %s" % p.name, 20, MUTED)
	var g := grid(2)
	for i in c.squad.size():
		var p: Dictionary = c.squad[i]
		var v := card(g)
		var row := hbox(v)
		row.add_child(Avatar.make(p.name, Game.my_club().color, 72))
		label(row, "%s\n%s • %d • %d سنة%s" % [p.name, Game.POS_AR[p.pos], p.rating, p.age, " • مستعار" if p.get("loan", false) else ""], 19)
		var act := hbox(v)
		button("بيع %d م" % maxi(1, roundi(Game.price(p) * 0.8)), func():
			last_note = Plus.release(i, false)
			my_players(), act)
		button("إعارة", func():
			last_note = Plus.release(i, true)
			my_players(), act)
	button("رجوع", my_page)

# ---------- مسيرة اللاعب: خطة وأنشطة ----------
func plan_screen() -> void:
	screen("خطة الموسم %d" % Game.career.season, "اختار هدفك. كل ما تحقق أكتر، تاخد نقاط أكتر آخر الموسم", Game.my_club())
	var g := grid(3)
	for id in Plus.PLANS:
		var pl: Dictionary = Plus.PLANS[id]
		var v := card(g)
		label(v, pl.name, 25, ACCENT)
		label(v, pl.info, 17, MUTED)
		for goal in pl.goals:
			var t := Plus.target(goal)
			label(v, "%s: %s" % [goal[1], str(snappedf(t, 0.1))], 18)
		primary(button("أختار دي", func():
			Game.career.season_plan = id
			Game.career.stats = Plus.fresh_stats()
			Game.save()
			hub(), v))

func goals_screen() -> void:
	var c := Game.career
	screen("أهداف الموسم", Plus.PLANS[c.season_plan].name if c.season_plan != "" else "لسه مفيش خطة", Game.my_club())
	if c.season_plan != "":
		for o in Plus.objectives():
			var v := card(box)
			label(v, "%s %s:  %s من %s" % ["✔" if o[3] else "○", o[0], str(snappedf(o[1], 0.1)), str(snappedf(o[2], 0.1))], 23, ACCENT if o[3] else Color.WHITE)
	text("النقاط المتوقعة لو الموسم خلص دلوقتي: %d" % Plus.report().total, 22, CYAN)
	button("رجوع", hub)

func season_report() -> void:
	var r := Plus.report()
	screen("تقرير نهاية الموسم", "متوسط تقييمك %.1f في %d مباراة" % [Plus.value("avg"), Game.career.stats.apps], Game.my_club())
	if Game.career.season_plan != "":
		var o := card(box)
		for x in Plus.objectives():
			label(o, "%s %s:  %s من %s" % ["✔" if x[3] else "✘", x[0], str(snappedf(x[1], 0.1)), str(snappedf(x[2], 0.1))], 20, ACCENT if x[3] else MUTED)
	var v := card(box)
	for l in r.lines:
		label(v, "%s:  +%d" % [l[0], l[1]], 21)
	label(v, "المجموع: %d نقطة" % r.total, 30, ACCENT)
	primary(button("استلم النقاط ووزعها", func():
		Plus.claim()
		Game.next_season()
		training()))

func activities() -> void:
	screen("نشاط الأسبوع", "اختار حاجة واحدة قبل المباراة", Game.my_club())
	var g := grid(4)
	for a in Plus.ACTIVITIES:
		var v := card(g)
		label(v, a.name, 22, ACCENT)
		label(v, a.info, 16, MUTED)
		var b := button("نفّذ", func():
			last_note = Plus.do_activity(a)
			hub(), v)
		b.disabled = a.id == "ad" and Game.career.fans < 25
	button("رجوع", hub)

func phone() -> void:
	Profile.phone(self)

func sponsors_screen() -> void:
	screen("الرعاة", "جماهيريتك %d" % Game.career.fans, Game.my_club())
	var g := grid(3)
	for sp in Plus.SPONSORS:
		var v := card(g)
		label(v, sp.name, 26, ACCENT)
		label(v, "%d ألف للمباراة • %d ألف للهدف" % [sp.app, sp.goal], 18)
		label(v, "يحتاج جماهيرية %d" % sp.fans, 17, MUTED)
		if Game.career.sponsor.get("name", "") == sp.name:
			label(v, "عقدك الحالي", 20, CYAN)
		else:
			var b := button("وقّع", func():
				Game.career.sponsor = sp
				Game.news("عقد رعاية مع " + sp.name)
				Game.save()
				sponsors_screen(), v)
			b.disabled = Game.career.fans < sp.fans
	button("رجوع", my_page)

func traits_screen() -> void:
	screen("المهارات الخاصة", "كل مهارة %d نقاط • معاك %d" % [Plus.TRAIT_COST, Game.me().points], Game.my_club())
	var g := grid(3)
	for id in Plus.TRAITS:
		var t: Dictionary = Plus.TRAITS[id]
		var v := card(g)
		label(v, t.name, 26, ACCENT)
		label(v, t.info, 18, MUTED)
		if id in Game.career.traits:
			label(v, "مفعّلة", 20, CYAN)
		else:
			var b := button("فعّل", func():
				Plus.buy_trait(id)
				traits_screen(), v)
			b.disabled = Game.me().points < Plus.TRAIT_COST
	button("رجوع", my_page)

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
var watch := false # المدرب يتفرج والكمبيوتر يلعب

func play_ucl() -> void:
	if Game.career.role == "player":
		Game.place_me()
	var o: Array = Game.ucl_opponent()
	var cfg := club_cfg(Game.world.leagues[o[0]].clubs[o[1]], 0)
	cfg.derby = true
	cfg.lock = Game.career.role == "player" and Game.selection() != "out"
	start_match(cfg, func(s, _g):
		Game.ucl_result(s[0], s[1])
		hub())

func celebrate(kind: String) -> void:
	Game.career.party = ""
	Game.save()
	_clear()
	var p := Party.new()
	p.kind = kind
	p.club = Game.my_club()
	p.theme = theme
	layer.add_child(p)
	p.done.connect(hub)

func club_cfg(opp: Dictionary, human: int) -> Dictionary:
	var c := Game.career
	var mine: Dictionary = Game.my_club()
	var my_team := {"name": mine.name, "color": mine.color, "squad": c.squad, "formation": c.formation, "tactic": c.tactic}
	var other := {"name": opp.name, "color": opp.color, "squad": Game.squad_from(opp.players, int(opp.str))}
	var cfg := {"teams": [my_team, other] if human == 0 else [other, my_team], "human": human, "lock": c.role == "player", "minutes": 5}
	if c.role == "player":
		cfg.me_energy = c.energy
	else:
		cfg.manager = true
		cfg.auto = watch
		watch = false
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
		var me_p: Footballer = match_node.locked()
		var cards: int = me_p.data_cards if me_p else 0
		var minutes := 30 if cfg.has("start_clock") else 90
		var hurt: int = match_node.injured_games
		var best: String = match_node.man_of_match()
		c.match_log = {"goals": match_node.goal_log.duplicate(true), "motm": best}
		if match_node.sub_minute >= 0.0:
			minutes = maxi(1, int(match_node.sub_minute) - (60 if cfg.has("start_clock") else 0))
		last_note = "%d - %d  %s" % [s[0], s[1], Game.finish_round(s, g, minutes)]
		if hurt > 0:
			c.injury = maxi(c.injury, hurt)
			Game.news("إصابة خلال المباراة: غياب %d مباريات" % hurt)
			Game.save()
		if cards > 0:
			Game.book(cards)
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
		club_button(g, n, "%s (%d)" % [n.name, n.str], func():
			var others: Array = Game.world.nations.filter(func(x): return x.name != n.name)
			others.shuffle()
			cup = {"me": n, "teams": [n] + others.slice(0, 15), "log": ""}
			cup_screen())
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
