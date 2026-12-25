extends Node
## كل القوائم والمشاهد

var layer: CanvasLayer
var box: VBoxContainer
var theme := Theme.new()
var cup := {}
var last_note := ""
var match_node: Node3D
var scene3d: Control

const ACCENT := Color("#c8ff2e")
const CYAN := Color("#27e0ff")
const PINK := Color("#ff3d81")
const GOLD := Color("#ffd54a")
const MUTED := Color("#a3a9c7")
const INK := Color("#0a0a14")

func _sb(bg: Color, border: Color, left := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(16)
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.border_width_left = maxi(1, left)
	sb.border_width_right = maxi(1, left)
	sb.set_content_margin_all(10)
	sb.anti_aliasing = true
	return sb

func _ready() -> void:
	theme.default_font = load("res://fonts/ui.tres")
	theme.default_font_size = 22
	theme.set_stylebox("normal", "Button", _sb(Color(1, 1, 1, 0.07), Color(1, 1, 1, 0.14)))
	theme.set_stylebox("hover", "Button", _sb(Color(1, 1, 1, 0.12), Color(ACCENT, 0.7)))
	theme.set_stylebox("pressed", "Button", _sb(ACCENT, ACCENT))
	theme.set_stylebox("disabled", "Button", _sb(Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.06)))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("normal", "LineEdit", _sb(Color(1, 1, 1, 0.09), Color(ACCENT, 0.6)))
	theme.set_color("font_pressed_color", "Button", INK)
	theme.set_color("font_hover_pressed_color", "Button", INK)
	if "--shots" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/Shots.gd").new())
	main_menu()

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

func card(parent: Node, color := Color(0.09, 0.08, 0.17, 0.82)) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 10
	sb.border_color = Color(1, 1, 1, 0.12)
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
	b.add_theme_stylebox_override("normal", _sb(Color(color, 0.14), Color(color, 0.55)))
	b.add_theme_stylebox_override("hover", _sb(Color(color, 0.26), color))
	b.add_theme_stylebox_override("pressed", _sb(Color(color, 0.45), Color.WHITE))
	var ic := Look.make(icon, color)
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
func main_menu() -> void:
	screen("AZ FOOTBALL 2027", "AZ FUTURE STUDIO")
	if Game.load_career():
		club_button(box, Game.my_club(), "متابعة المسيرة — " + Game.my_club().name, hub)
	var g := grid(4)
	tile(g, "مسيرة لاعب", "player", create_player, 250)
	tile(g, "مسيرة مدرب", "manager", func(): choose_league("manager"), 250, CYAN)
	tile(g, "كأس العالم", "cup", choose_nation, 250, GOLD)
	tile(g, "مباراة ودية", "ball", friendly, 250, PINK)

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
	if c.talk != "":
		interview()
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
	var m_card := card(box)
	if Game.season_over():
		label(m_card, "انتهى الموسم", 28, GOLD)
		label(m_card, "البطل: %s" % clubs[Game.standings()[0]].name)
		primary(button("بدء موسم جديد", func():
			Game.next_season()
			hub(), m_card))
	else:
		var is_cup := Game.cup_due()
		var pair: Array
		if is_cup:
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
			primary(button("العب المباراة", play_cup if is_cup else play_career, row))
		button("محاكاة", func():
			if is_cup:
				var sc := Game.sim_score(Game.team_rating(c.squad), int(pair[1].str))
				Game.cup_result(sc[0], sc[1])
				hub()
			else:
				sim_round(), row)
	if c.role == "player":
		var p := Game.me()
		var sel: String = {"start": "أساسي", "bench": "احتياطي", "out": "خارج القائمة"}[Game.selection()]
		if c.injury > 0:
			sel = "مصاب (%d)" % c.injury
		if c.suspended > 0:
			sel = "موقوف"
		var line := hbox()
		for item in [["التقييم", str(p.rating)], ["الوضع", sel], ["ثقة المدرب", str(c.trust)], ["الأهداف", str(p.goals)]]:
			var v := card(line)
			label(v, item[1], 24, ACCENT)
			label(v, item[0], 17, MUTED)
	tabs(0)

## شريط من أربع تبويبات فقط
func tabs(active_i: int) -> void:
	var items := [["الرئيسية", hub], ["الصحافة", func(): press(0)], ["مسيرتي" if Game.career.role == "player" else "النادي", my_page], ["الدوري", league_page]]
	nav_bar(items)
	var row: Node = layer.get_child(0).get_child(1).get_child(0)
	primary(row.get_child(active_i)).custom_minimum_size.y = 56

func _big(parent: Node, t: String, cb: Callable) -> void:
	button(t, cb, parent).custom_minimum_size.y = 74

func my_page() -> void:
	var c := Game.career
	screen("مسيرتي" if c.role == "player" else "النادي", Game.my_club().name, Game.my_club())
	if c.role == "player":
		var p := Game.me()
		var v := card(box)
		label(v, "%s — %s — %d سنة — %s" % [p.name, Game.POS_AR[p.pos], p.age, c.nation], 24)
		label(v, "عقد %d سنة • %d ألف أسبوعياً • رصيد %d ألف • فورمة %.1f • إنذارات %d" % [p.years, p.wage, p.money, Game.form(), c.yellows], 19, MUTED)
		for a in Game.ATTRS:
			_bar(v, a[1], p[a[0]])
		_bar(v, "الجماهيرية", c.fans)
	var g := grid(3)
	if c.role == "player":
		_big(g, "العقود والعروض (%d)" % c.offers.size(), offers)
		_big(g, "التدريب (%d نقطة)" % Game.me().points, training)
		_big(g, "مقابلة المدرب", ask_coach)
		_big(g, "وكيل أعمالي", agent_screen)
		_big(g, "المتجر", shop)
		_big(g, "الجوائز والمنتخب", trophies)
	else:
		_big(g, "التشكيلة والخطة", squad)
		_big(g, "سوق الانتقالات", market)
	_big(g, "خروج للقائمة", main_menu)
	tabs(2)

func league_page() -> void:
	screen(Game.league().name, Press.date(Game.career.season, int(Game.career.round)))
	var g := grid(2)
	_big(g, "ترتيب الدوري", table)
	_big(g, "الهدافين", scorers)
	_big(g, "سجل الأخبار", news_screen)
	var v := card(box)
	var i := 1
	for id in Game.standings().slice(0, 5):
		label(v, "%d.  %s  —  %d نقطة" % [i, Game.league().clubs[id].name, Game.career.table[id].pts], 21, GOLD if id == int(Game.career.club) else Color.WHITE)
		i += 1
	tabs(3)

func scorers() -> void:
	screen("هدافو الدوري", Game.league().name)
	var v := card(box)
	var list := Game.top_scorers(12)
	if list.is_empty():
		label(v, "لسه الموسم في أوله", 22, MUTED)
	for i in list.size():
		var mine: bool = Game.career.role == "player" and list[i][0] == Game.me().name
		label(v, "%d.  %s  (%s)  —  %d" % [i + 1, list[i][0], list[i][1], list[i][2]], 21, GOLD if mine else Color.WHITE)
	button("رجوع", league_page)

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
	if Game.career.offers.is_empty():
		text("لا توجد عروض الآن. العروض تصل في منتصف الموسم وبدايته حسب مستواك ووكيلك.", 22, MUTED)
	for o in Game.career.offers:
		var li := int(o.league)
		var club: Dictionary = Game.world.leagues[li].clubs[int(o.club)]
		var title: String = "تجديد العقد — " if o.kind == "renew" else "عرض من "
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

func table() -> void:
	screen("ترتيب الدوري", Game.league().name)
	var g := grid(9)
	for h in ["#", " ", "النادي", "لعب", "فوز", "تعادل", "خسارة", "الأهداف", "نقاط"]:
		_cell(g, h, ACCENT)
	var i := 1
	for id in Game.standings():
		var t: Dictionary = Game.career.table[id]
		var club: Dictionary = Game.league().clubs[id]
		var col := GOLD if id == int(Game.career.club) else Color.WHITE
		_cell(g, str(i), col)
		g.add_child(Crest.make(club.name, club.color, 30))
		for v in [club.name, t.p, t.w, t.d, t.l, "%d:%d" % [t.gf, t.ga], t.pts]:
			_cell(g, str(v), col)
		i += 1
	button("رجوع", hub)

func _cell(g: GridContainer, t: String, c: Color) -> void:
	label(g, t, 20, c, false).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func training() -> void:
	var p := Game.me()
	screen("تطوير اللاعب", "النقاط: %d  •  الخبرة %d/%d  •  التطور بطيء زي الحقيقة" % [p.points, p.xp, Game.xp_need()])
	button("شدة التدريب: %s (المكثف أسرع لكن إصاباته أكتر)" % Game.PLANS[Game.career.plan], func():
		Game.career.plan = (Game.career.plan + 1) % 3
		Game.save()
		training())
	for a in Game.ATTRS:
		button("%s: %d   (+1)" % [a[1], p[a[0]]], func():
			Game.upgrade(a[0])
			training())
	button("رجوع", hub)

func squad(selected := -1) -> void:
	var c := Game.career
	screen("التشكيلة والخطة", "اضغط لاعبين للتبديل بينهما — أول 11 أساسيون", Game.my_club())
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

func market(list := []) -> void:
	var c := Game.career
	if list.is_empty():
		var pool := []
		for li in Game.world.leagues.size():
			for ci in Game.world.leagues[li].clubs.size():
				if li != int(c.league) or ci != int(c.club):
					var club: Dictionary = Game.world.leagues[li].clubs[ci]
					for p in club.players:
						if p.rating >= Game.team_rating(c.squad) - 3:
							var q: Dictionary = p.duplicate()
							q.club = club.name
							q.color = club.color
							q.rating = int(q.rating)
							q.age = int(q.age)
							pool.append(q)
		pool.shuffle()
		list.append_array(pool.filter(func(p): return Game.price(p) <= c.budget).slice(0, 7))
		list.append_array(pool.slice(0, 3))
	screen("سوق الانتقالات", "الميزانية: %d مليون" % c.budget, Game.my_club())
	text("اللاعب المشترى يحل محل أضعف لاعب في مركزه")
	for o in list:
		club_button(box, {"name": o.club, "color": o.color}, "شراء %s (%s) | %s | %d | عمر %d | %d م" % [o.name, o.club, Game.POS_AR[o.pos], o.rating, o.age, Game.price(o)], func():
			if c.budget < Game.price(o):
				return
			var worst := -1
			for i in c.squad.size():
				if c.squad[i].pos == o.pos and (worst < 0 or c.squad[i].rating < c.squad[worst].rating):
					worst = i
			c.budget += int(Game.price(c.squad[worst]) / 2.0) - Game.price(o)
			c.squad[worst] = o
			list.erase(o)
			Game.news("تعاقدنا مع %s" % o.name)
			Game.save()
			market(list))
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
		var me_p: Footballer = match_node.locked()
		var cards: int = me_p.data_cards if me_p else 0
		last_note = "%d - %d  %s" % [s[0], s[1], Game.finish_round(s, g, 30 if cfg.has("start_clock") else 90)]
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
