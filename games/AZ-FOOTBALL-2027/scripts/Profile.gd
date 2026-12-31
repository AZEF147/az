class_name Profile
extends RefCounted
## بروفايل اللاعب/المدرب وموبايل اللاعب

static func level(rating: int) -> String:
	for l in [[88, "أسطورة"], [82, "نجم عالمي"], [75, "نجم الفريق"], [68, "لاعب أساسي"], [62, "موهبة واعدة"]]:
		if rating >= l[0]:
			return l[1]
	return "ناشئ"

static func story() -> String:
	var c: Dictionary = Game.career
	var m: Dictionary = Game.me()
	var s := "%s، %s من %s. بدأ الحكاية في أكاديمية صغيرة، ووقّع أول عقد وهو عنده 17 سنة." % [m.name, Game.POS_AR[m.pos], c.nation]
	s += " دلوقتي %d سنة، ولعب %d مباراة سجل فيها %d وصنع %d." % [m.age, m.apps, m.goals, m.get("assists", 0)]
	if c.titles.size() > 0:
		s += " في دولابه %d لقب." % c.titles.size()
	else:
		s += " لسه بيدور على أول لقب."
	if c.caps > 0:
		s += " مثّل منتخب بلاده %d مرة." % c.caps
	return s

static func show(ui) -> void:
	var c: Dictionary = Game.career
	var player: bool = c.role == "player"
	ui.screen("البروفايل", Game.my_club().name, Game.my_club())
	var top: Node = ui.card(ui.box)
	var row: Node = ui.hbox(top)
	if player:
		var m: Dictionary = Game.me()
		var model := Appearance.view(Color(Game.my_club().color), false) # نفس المجسم اللي اخترته
		model.custom_minimum_size = Vector2(150, 230)
		row.add_child(model)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		ui.label(info, m.name, 38)
		ui.label(info, "%s • %d سنة • %s%s" % [Game.POS_AR[m.pos], m.age, c.nation, " • كابتن" if c.captain else ""], 20, ui.MUTED)
		ui.label(info, "%s  (التقييم %d)" % [level(m.rating), m.rating], 26, ui.ACCENT)
		var bar := ProgressBar.new()
		bar.min_value = 55
		bar.max_value = 92
		bar.value = m.rating
		bar.show_percentage = false
		bar.custom_minimum_size.y = 14
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(1, 1, 1, 0.14)
		bg.set_corner_radius_all(7)
		var fill: StyleBoxFlat = bg.duplicate()
		fill.bg_color = Color("#2ff0a8")
		bar.add_theme_stylebox_override("background", bg)
		bar.add_theme_stylebox_override("fill", fill)
		info.add_child(bar)
		var stats: Node = ui.hbox()
		for it in [["مباريات", m.apps], ["أهداف", m.goals], ["صناعة", m.get("assists", 0)], ["رجل المباراة", m.get("motm", 0)], ["دولي", c.caps], ["متابعين", c.followers]]:
			var v: Node = ui.card(stats)
			ui.label(v, str(it[1]), 28, ui.ACCENT)
			ui.label(v, it[0], 16, ui.MUTED)
		var st: Node = ui.card(ui.box)
		ui.label(st, "حكايتي", 24, ui.GOLD)
		ui.label(st, story(), 21)
	else:
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		ui.label(v, "المدير الفني", 34)
		ui.label(v, "فوز %d  •  تعادل %d  •  خسارة %d" % [c.record[0], c.record[1], c.record[2]], 24, ui.ACCENT)
		ui.label(v, "مواسم: %d  •  ثقة الإدارة: %d" % [c.season, c.trust], 20, ui.MUTED)
	var links: Node = ui.grid(4, ui.box)
	if player:
		pic(ui, links, "training", "التدريب", ui.training)
		pic(ui, links, "offers", "العقود والعروض", ui.offers)
		pic(ui, links, "talk", "مقابلة المدرب", ui.ask_coach)
		pic(ui, links, "agent", "وكيلي", ui.agent_screen)
		pic(ui, links, "shop", "المتجر", ui.shop)
		pic(ui, links, "sponsors", "الرعاة", ui.sponsors_screen)
		pic(ui, links, "traits", "المهارات", ui.traits_screen)
		pic(ui, links, "phone", "موبايلي", ui.phone)
	else:
		pic(ui, links, "tactics", "التشكيلة والخطة", ui.squad)
		pic(ui, links, "market", "سوق الانتقالات", ui.market)
		pic(ui, links, "finance", "المالية", ui.finances)
		pic(ui, links, "squad", "قائمة الفريق", func(): Career.squad_page(ui))
	var tr: Node = ui.card(ui.box)
	ui.label(tr, "الألقاب", 24, ui.GOLD)
	if c.titles.is_empty():
		ui.label(tr, "الدولاب لسه فاضي. أول لقب في انتظارك.", 20, ui.MUTED)
		var ghost: Node = ui.hbox(tr)
		for k in ["league", "cup", "super", "ucl", "boot", "ball", "young"]:
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ghost.add_child(col)
			var icon := Trophy.make(k, 90)
			icon.modulate = Color(0.45, 0.45, 0.6, 0.45)
			col.add_child(icon)
			ui.label(col, Trophy.NAMES[k], 15, ui.MUTED)
	else:
		var g: Node = ui.grid(6, tr)
		for title in c.titles:
			var col := VBoxContainer.new()
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			g.add_child(col)
			col.add_child(Trophy.make(title.kind, 100))
			ui.label(col, "%s\nموسم %d" % [title.get("name", Trophy.NAMES[title.kind]), title.season], 16)
	var path: Node = ui.card(ui.box)
	ui.label(path, "مسيرتي", 24, ui.GOLD)
	var lines: Array = c.history + c.moves
	if lines.is_empty():
		lines = ["موسم 1: البداية مع " + Game.my_club().name]
	for l in lines:
		ui.label(path, "●  " + str(l), 19)
	for a in c.awards.slice(0, 8):
		ui.label(path, "★  " + str(a), 17, ui.MUTED)
	ui.button("رجوع", ui.my_page)

# ---------- الموبايل ----------
const POSTS := [["صورة من التمرين", 180, {"trust": 1, "fans": 1}], ["فيديو مهارات", 420, {"fans": 3, "trust": -1}], ["رسالة للجماهير", 260, {"fans": 2, "morale": 3}]]
const CHATS := [
	["ماما", "طمني عليك يا حبيبي، بتاكل كويس؟", ["أنا تمام وبحبك", {"morale": 6}], ["مشغول دلوقتي", {"morale": -3}]],
	["الكابتن", "في عشا للفريق النهارده، جاي؟", ["أكيد جاي", {"trust": 2, "morale": 3}], ["هنام بدري", {"energy": 8}]],
	["وكيلي", "في برنامج عايز يستضيفك.", ["وافق", {"fans": 4, "energy": -6}], ["ارفض بلطف", {"trust": 2}]],
	["صاحب الطفولة", "وحشتنا! تعالى ماتش خماسي.", ["جاي", {"morale": 8, "energy": -12}], ["مقدرش، عندي ماتش", {"trust": 2}]],
	["مدرب الأحمال", "حاسس بإيه بعد آخر ماتش؟", ["محتاج استشفاء", {"energy": 14}], ["جاهز لأي حاجة", {"trust": 3, "energy": -4}]]]
const APPS := [["chat", "الرسايل", "#22c55e"], ["social", "تواصل", "#e1306c"], ["news", "الأخبار", "#ef4444"],
	["agent", "وكيلي", "#3b82f6"], ["bank", "البنك", "#f59e0b"], ["profile", "بروفايلي", "#8b5cf6"]]

static func _flat(col: Color, radius: int, pad := 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb

static func _tap(ui, parent: Node, t: String, col: Color, cb: Callable, h := 46) -> Button:
	var b: Button = ui.button(t, cb, parent)
	b.custom_minimum_size.y = h
	b.add_theme_font_size_override("font_size", 18)
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, _flat(col.darkened(0.2) if st == "pressed" else (Color(col, 0.35) if st == "disabled" else col), 14, 6))
	return b

## جهاز موبايل طولي بإطار وشاشة
static func phone(ui, app := "") -> void:
	var c: Dictionary = Game.career
	ui.screen("")
	ui.box.get_parent().add_theme_constant_override("margin_top", 0)
	for i in ui.box.get_child_count():
		ui.box.get_child(i).visible = false
	var view: Vector2 = ui.get_viewport().get_visible_rect().size
	var body := PanelContainer.new()
	var frame := _flat(Color("#050507"), 54, 12)
	frame.border_color = Color("#6b6f86")
	frame.set_border_width_all(4)
	frame.shadow_color = Color(0, 0, 0, 0.6)
	frame.shadow_size = 18
	body.add_theme_stylebox_override("panel", frame)
	body.custom_minimum_size = Vector2(390, view.y - 56)
	body.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ui.box.add_child(body)
	var glass := PanelContainer.new()
	glass.add_theme_stylebox_override("panel", _flat(Color("#141233"), 42, 14))
	body.add_child(glass)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	glass.add_child(v)
	var status: Node = ui.hbox(v)
	var now := Time.get_time_dict_from_system()
	ui.label(status, "%02d:%02d" % [now.hour, now.minute], 16)
	var notch := Panel.new()
	notch.add_theme_stylebox_override("panel", _flat(Color.BLACK, 14))
	notch.custom_minimum_size = Vector2(130, 26)
	status.add_child(notch)
	ui.label(status, "%d%% ▮" % c.energy, 16)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var screen_box := VBoxContainer.new()
	screen_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	screen_box.add_theme_constant_override("separation", 10)
	sc.add_child(screen_box)
	if ui.last_note:
		ui.label(screen_box, ui.last_note, 17, ui.ACCENT)
		ui.last_note = ""
	match app:
		"":
			ui.label(screen_box, Press.date(c.season, int(c.round)), 18, ui.MUTED)
			ui.label(screen_box, Game.me().name, 28)
			var g: Node = ui.grid(3, screen_box)
			for a in APPS:
				var cell := VBoxContainer.new()
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				g.add_child(cell)
				_tap(ui, cell, {"chat": "✉", "social": "♥", "news": "≡", "agent": "☎", "bank": "$", "profile": "☺"}[a[0]], Color(a[2]), func():
					if a[0] == "profile":
						show(ui)
					else:
						phone(ui, a[0]), 86).add_theme_font_size_override("font_size", 38)
				ui.label(cell, a[1], 15)
		"social":
			ui.label(screen_box, "صفحتي  •  %d متابع" % c.followers, 22, ui.GOLD)
			var fresh: bool = c.posted != Plus.week_key()
			for post in POSTS:
				_tap(ui, screen_box, "انشر: " + post[0], Color("#b02a63"), func():
					c.posted = Plus.week_key()
					var gain: int = int(post[1] * (1.0 + c.fans / 25.0) * randf_range(0.7, 1.4))
					c.followers += gain
					ui.last_note = "+%d متابع  •  %s" % [gain, Game.apply(post[2])]
					phone(ui, "social")).disabled = not fresh
			if not fresh:
				ui.label(screen_box, "نشرت الأسبوع ده خلاص", 16, ui.MUTED)
		"chat":
			var chat: Array = CHATS[(int(c.season) * 7 + int(c.round)) % CHATS.size()]
			ui.label(screen_box, chat[0], 22, ui.CYAN)
			var bubble := PanelContainer.new()
			bubble.add_theme_stylebox_override("panel", _flat(Color("#2b2860"), 18, 12))
			screen_box.add_child(bubble)
			ui.label(bubble, chat[1], 21)
			if c.get("replied", "") == Plus.week_key():
				ui.label(screen_box, "✓✓ رديت", 18, ui.MUTED)
			else:
				for opt in [chat[2], chat[3]]:
					_tap(ui, screen_box, opt[0], Color("#16794a"), func():
						c.replied = Plus.week_key()
						ui.last_note = Game.apply(opt[1])
						phone(ui, "chat"))
		"news":
			for art in c.press.slice(0, 6):
				_tap(ui, screen_box, art.head, Color("#2b2860"), func(): ui.press(c.press.find(art))).clip_text = true
		"agent":
			var ag: Dictionary = Game.AGENTS[c.agent]
			ui.label(screen_box, ag.name, 24, ui.GOLD)
			ui.label(screen_box, "%s\nالعمولة %d%%  •  عروض حالياً: %d" % [ag.info, ag.fee, c.offers.size()], 18)
			_tap(ui, screen_box, "العقود والعروض", Color("#1d4ed8"), ui.offers)
			_tap(ui, screen_box, "تغيير الوكيل", Color("#2b2860"), ui.agent_screen)
		"bank":
			var m: Dictionary = Game.me()
			ui.label(screen_box, "رصيدك", 18, ui.MUTED)
			ui.label(screen_box, "%d ألف" % m.money, 44, ui.ACCENT)
			ui.label(screen_box, "الراتب الأسبوعي: %d ألف\nالراعي: %s\nالشرط الجزائي: %d مليون" % [m.wage, c.sponsor.get("name", "مفيش"), m.clause], 19)
			_tap(ui, screen_box, "المتجر", Color("#b45309"), ui.shop)
	var bar: Node = ui.hbox(v)
	_tap(ui, bar, "⌂ الرئيسية", Color("#2b2860"), func(): phone(ui))
	_tap(ui, bar, "قفل الموبايل", Color("#2b2860"), ui.hub)

## زرار صغير بصورة
static func pic(ui: Node, grid: Node, art: String, title: String, cb: Callable) -> void:
	var b: Button = ui.button("", cb, grid)
	b.custom_minimum_size = Vector2(0, 150)
	b.clip_contents = true
	var img := TextureRect.new()
	img.texture = load("res://art/btn_%s.jpg" % art)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(img)
	img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top"]:
		img.set("offset_" + side, 4)
	for side in ["right", "bottom"]:
		img.set("offset_" + side, -4)
	var l := Label.new()
	l.text = title
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", load("res://fonts/bold.tres"))
	l.add_theme_font_size_override("font_size", 19)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.02, 0.04, 0.1, 0.82)
	back.set_content_margin_all(4)
	l.add_theme_stylebox_override("normal", back)
	b.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.offset_left = 4
	l.offset_right = -4
	l.offset_bottom = -4

## كارت لاعب من قايمة الفريق
static func card(ui: Node, p: Dictionary) -> void:
	ui.screen("")
	ui.rail("team", "squad")
	var v: VBoxContainer = ui.card(ui.box)
	var av := Avatar.make(p.name, Game.my_club().color, 130)
	av.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(av)
	ui.label(v, p.name, 30)
	ui.label(v, "%s • %d سنة • تقييم %d • قيمته %d مليون" % [Game.POS_AR[p.pos], p.get("age", 20), p.rating, Game.price(p)], 20, Color("#2ff0a8"))
	if not p.has("me"):
		ui.label(v, "الراتب %d ألف • باقي في العقد %d سنة • %s" % [p.get("wage", Boss.wage_of(p)), p.get("contract", 1), p.get("role", Boss.ROLES[p.pos][0])], 19)
	var goals: int = Game.career.scorers.get(p.name, [0, 0])[1] if Game.career.scorers.get(p.name) is Array else 0
	ui.label(v, "أهداف الموسم %d" % goals, 19, Color("#ffc857"))
	var links: Node = ui.grid(4, ui.box)
	if p.has("me"):
		pic(ui, links, "profile", "بروفايلي", func(): show(ui))
		pic(ui, links, "training", "التدريب", ui.training)
		pic(ui, links, "offers", "العقود والعروض", ui.offers)
		pic(ui, links, "phone", "موبايلي", ui.phone)
	elif Game.career.role == "manager":
		pic(ui, links, "renew", "تجديد العقد", ui.contracts)
		pic(ui, links, "sell", "بيع أو إعارة", ui.my_players)
		pic(ui, links, "tactics", "التشكيلة", ui.squad)
		pic(ui, links, "market", "سوق الانتقالات", ui.market)
	pic(ui, links, "squad", "رجوع للفريق", func(): Tables.squad_list(ui))
