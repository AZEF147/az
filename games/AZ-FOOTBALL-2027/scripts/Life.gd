class_name Life
extends RefCounted
## حياتي برة الملعب: البيت والنوم، الأكل والشرب، العربية، القهوة والمطعم، وأصحاب الموبايل
## كل حاجة مرة واحدة بين الماتش والماتش

## [الاسم، بنت؟، لبسه، شخصيته، جملته]
const FRIENDS := [
	["كريم", false, "#1d4ed8", "صاحب الطفولة، دمه خفيف", "فاكر لما كنا بنلعب في الشارع؟ دلوقتي بقيت نجم."],
	["مازن", false, "#0f766e", "مهووس خطط وتكتيك", "لو المدرب يلعب بتلات مدافعين هتكسبوا بسهولة."],
	["حسام", false, "#7c2d12", "صاحب مطعم وكريم", "تعالى المطعم في أي وقت، الأكل على حسابي المرة دي."],
	["ندى", true, "#be185d", "صحفية رياضية ذكية", "مش هاخد منك تصريحات النهارده، دي قعدة صحاب."],
	["سلمى", true, "#6d28d9", "دكتورة تغذية وهادية", "النوم والأكل الصح نص المستوى، متنساش."],
	["ليلى", true, "#c2410c", "مصورة بتحب السفر", "صورتك في آخر ماتش طلعت تحفة."],
]
## [الاسم، التمن بالألف، طاقة، معنويات]
const FOOD := [["فول وطعمية", 0, 8, 2], ["فراخ مشوية ورز", 1, 15, 3], ["سمك وسلطة", 2, 18, 3], ["كشري", 1, 10, 6], ["بيتزا", 1, 6, 8]]
const DRINK := [["مية", 0, 4, 0], ["عصير مانجا", 0, 6, 3], ["لبن", 0, 7, 1], ["شاي بالنعناع", 0, 3, 4], ["قهوة", 0, 8, 2]]
## [الاسم، التمن، معنويات، جماهيرية]
const CARS := [["عربية عملية", 40, 6, 0], ["سيدان فخمة", 150, 10, 3], ["سبورت حمرا", 400, 15, 8]]

static func data() -> Dictionary:
	var c: Dictionary = Game.career
	if not c.has("life"):
		c.life = {"when": "", "done": [], "bond": {}, "car": -1}
	var now := "%d-%d" % [int(c.season), int(c.round)]
	if c.life.when != now:
		c.life.when = now
		c.life.done = []
	return c.life

static func done(k: String) -> bool:
	return k in data().done

static func adult() -> bool:
	return Game.career.role != "player" or int(Game.me().age) >= 18

static func _pay(price: int) -> bool:
	if int(Game.me().money) < price:
		return false
	Game.me().money -= price
	return true

static func _gain(energy: int, morale: int, fans := 0) -> String:
	var c: Dictionary = Game.career
	c.energy = clampi(int(c.energy) + energy, 5, 100)
	c.morale = clampi(int(c.morale) + morale, 10, 100)
	c.fans = int(c.fans) + fans
	Game.save()
	var out := []
	if energy:
		out.append("الطاقة %+d" % energy)
	if morale:
		out.append("المعنويات %+d" % morale)
	if fans:
		out.append("الجماهيرية %+d" % fans)
	return "  •  ".join(out)

static func _screen(ui: Node, scene: String, title: String, note: String) -> VBoxContainer:
	var v: VBoxContainer = ui.scene_screen("life_" + scene, Color("#0f766e"), title)
	var c: Dictionary = Game.career
	var bars: HBoxContainer = ui.hbox(v)
	_meter(ui, bars, "الطاقة", int(c.energy), Color("#2ff0a8"))
	_meter(ui, bars, "المعنويات", int(c.morale), Color("#ffc857"))
	_meter(ui, bars, "اللياقة", int(data().get("fit", 0)) * 20, Color("#5cc8ff"))
	ui.label(bars, "رصيدك %d ألف" % int(Game.me().money), 18, ui.GOLD)
	if note:
		ui.label(v, note, 20)
	return v

static func _meter(ui: Node, row: Node, title: String, value: int, col: Color) -> void:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	row.add_child(box)
	ui.label(box, "%s %d" % [title, clampi(value, 0, 100)], 15, ui.MUTED)
	var bar := ProgressBar.new()
	bar.max_value = 100
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size.y = 10
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.16)
	bg.set_corner_radius_all(5)
	var fill: StyleBoxFlat = bg.duplicate()
	fill.bg_color = col
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	box.add_child(bar)

## تمرين الجيم: خمس مرات بتديك نقطة تدريب تحطها في مهاراتك
static func gym_day() -> String:
	var d := data()
	d.done.append("gym")
	d.fit = int(d.get("fit", 0)) + 1
	var text := _gain(-10, 3)
	if d.fit >= 5:
		d.fit = 0
		if Game.career.role == "player":
			Game.me().points += 1
			text += "  •  كسبت نقطة تدريب!"
		else:
			text += "  •  " + _gain(12, 4)
		Game.save()
	return text

static func gym(ui: Node, note := "") -> void:
	var v := _screen(ui, "gym", "الجيم", note if note else "كل ٥ تمرينات = نقطة تدريب تقوّي بيها لاعبك.")
	var row: HBoxContainer = ui.hbox(v)
	var b: Button = ui.primary(ui.button("ابدأ التمرين" if not done("gym") else "خلصت تمرين النهارده ✓", func():
		if not done("gym"):
			gym(ui, "تمرين جامد!  " + gym_day()), row))
	b.disabled = done("gym")
	ui.button("رجوع للبيت", func(): open(ui), row)

## البيت: الصفحة الرئيسية
static func open(ui: Node, note := "") -> void:
	var v := _screen(ui, "home", "بيتي", note if note else "نورت بيتك. تحب تعمل إيه؟")
	var row: HBoxContainer = ui.hbox(v)
	ui.primary(ui.button("نام وريّح" if not done("sleep") else "صحيت فايق ✓", func():
		if done("sleep"):
			return
		data().done.append("sleep")
		open(ui, "نمت نوم عميق.  " + _gain(30, 4)), row))
	ui.button("الأكل والشرب", func(): kitchen(ui), row)
	ui.button("عربيتي", func(): garage(ui), row)
	var row2: HBoxContainer = ui.hbox(v)
	ui.button("الجيم", func(): gym(ui), row2)
	var family: Button = ui.button("كلّم أهلك" if not done("family") else "كلمت أهلك ✓", func():
		if done("family"):
			return
		data().done.append("family")
		open(ui, "ماما دعتلك وبابا قالك إنه فخور بيك.  " + _gain(2, 8)), row2)
	family.disabled = done("family")
	var fans: Button = ui.button("قابل الجماهير" if not done("fans") else "وقّعت للجماهير ✓", func():
		if done("fans"):
			return
		data().done.append("fans")
		open(ui, "وقّعت أوتوجرافات واتصورت مع الأطفال.  " + _gain(-5, 4, 3)), row2)
	fans.disabled = done("fans")
	var row3: HBoxContainer = ui.hbox(v)
	ui.button("موبايلي: أصحابي", func(): friends(ui), row3)
	ui.button("رجوع", ui.hub, row3)

static func kitchen(ui: Node, note := "") -> void:
	var v := _screen(ui, "food", "السفرة", note if note else "اختار أكلة ومشروب")
	for list in [["meal", FOOD], ["drink", DRINK]]:
		var row: HBoxContainer = ui.hbox(v)
		for f in list[1]:
			var b: Button = ui.button("%s\n%s" % [f[0], "ببلاش" if f[1] == 0 else "%d ألف" % f[1]], func():
				if not _pay(f[1]):
					kitchen(ui, "الرصيد مش مكفي")
					return
				data().done.append(list[0])
				kitchen(ui, "بالهنا! %s.  %s" % [f[0], _gain(f[2], f[3])]), row)
			b.disabled = done(list[0])
	ui.button("رجوع للبيت", func(): open(ui), v)

static func garage(ui: Node, note := "") -> void:
	var have: int = int(data().car)
	var v := _screen(ui, "car%d" % have, "الجراج", note if note else ("معندكش عربية لسه" if have < 0 else "عربيتك: " + CARS[have][0]))
	var row: HBoxContainer = ui.hbox(v)
	for i in CARS.size():
		var car: Array = CARS[i]
		var b: Button = ui.button("%s\n%d ألف" % [car[0], car[1]], func():
			if not _pay(car[1]):
				garage(ui, "الرصيد مش مكفي، كمّل ماتشات")
				return
			data().car = i
			garage(ui, "مبروك العربية!  " + _gain(0, car[2], car[3])), row)
		b.disabled = have >= i
	var row2: HBoxContainer = ui.hbox(v)
	if have >= 0:
		var drive: Button = ui.primary(ui.button("اركب ولف بالعربية", func():
			data().done.append("drive")
			garage(ui, "لفة حلوة على الكورنيش.  " + _gain(-3, 6)), row2))
		drive.disabled = done("drive")
	ui.button("رجوع للبيت", func(): open(ui), row2)

static func friends(ui: Node, note := "") -> void:
	var v := _screen(ui, "phone", "أصحابي", note if note else "اختار حد تكلمه")
	var g: GridContainer = ui.grid(3, v)
	for i in FRIENDS.size():
		var f: Array = FRIENDS[i]
		ui.button("%s  %d♥\n%s" % [f[0], int(data().bond.get(f[0], 0)), f[3]], func(): meet(ui, i), g).add_theme_font_size_override("font_size", 16)
	ui.button("رجوع للبيت", func(): open(ui), v)

## مقابلة صاحب: قهوة أو مطعم، ولو كبير والصداقة قوية ممكن ميعاد محترم
static func meet(ui: Node, i: int, note := "", place := "cafe") -> void:
	var f: Array = FRIENDS[i]
	var v := _screen(ui, "%s%d" % [place, i], f[0], note if note else "«%s»" % f[4])
	var bond: int = int(data().bond.get(f[0], 0))
	var go := func(kind: String, price: int, where: String, say: String, energy: int, morale: int, plus: int):
		if not _pay(price):
			meet(ui, i, "الرصيد مش مكفي")
			return
		data().done.append("out")
		data().bond[f[0]] = bond + plus
		meet(ui, i, "%s\n%s" % [say, _gain(energy, morale)], where)
	var row: HBoxContainer = ui.hbox(v)
	var out := done("out")
	ui.primary(ui.button("قهوة سوا (١ ألف)", func():
		go.call("cafe", 1, "cafe", "قعدة رايقة على القهوة وضحك كتير.", -2, 7, 1), row)).disabled = out
	ui.button("عشا في المطعم (٣ ألف)", func():
		go.call("dinner", 3, "dinner", "عشا حلو وكلام من القلب.", 8, 9, 2), row).disabled = out
	if adult() and f[1] and bond >= 5:
		ui.button("ميعاد تعارف (٥ ألف)", func():
			go.call("date", 5, "dinner", "ميعاد هادي ومحترم، واتفقتوا تتقابلوا تاني.", 4, 14, 3), row).disabled = out
	if out:
		ui.label(v, "خرجت خلاص قبل الماتش ده، شوفهم بعد الماتش الجاي", 16, ui.MUTED)
	ui.button("رجوع للأصحاب", func(): friends(ui), v)

# ---------- المشاهد ----------
static func _cyl(sc, r: float, h: float, pos: Vector3, c: Color) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Footballer.mat(c)
	mi.position = pos
	sc.root.add_child(mi)

static func stage(sc) -> void:
	var k: String = sc.kind.trim_prefix("life_")
	var me_shirt := Color("#1d4ed8")
	var look: Dictionary = Game.settings.look
	sc.cam.position = Vector3(0.0, 1.75, 4.2)
	sc.cam.look_at(Vector3(0, 0.55, 0))
	if k.begins_with("car"):
		var have := int(k.trim_prefix("car"))
		var paint: Color = [Color("#8892a0"), Color("#e8e8ee"), Color("#2b3a55"), Color("#c81e1e")][have + 1]
		sc.box(Vector3(14, 0.1, 10), Vector3(0, -0.05, 0), Color("#2b2d33"))
		sc.box(Vector3(12, 4, 0.1), Vector3(0, 2, -1.9), Color("#4a3b32"))
		for i in 9:
			sc.box(Vector3(2.6, 0.05, 0.02), Vector3(0.5, 0.5 + i * 0.22, -1.83), Color("#2f261f"))
		if have >= 0:
			var low := 0.06 if have == 2 else 0.0
			sc.box(Vector3(2.4, 0.42, 1.0), Vector3(0.55, 0.52 - low, 0), paint)
			sc.box(Vector3(1.2, 0.36, 0.94), Vector3(0.4, 0.9 - low * 2.0, 0), paint)
			sc.box(Vector3(1.05, 0.26, 0.96), Vector3(0.4, 0.9 - low * 2.0, 0), Color("#1b2a3c"))
			for x in [-0.3, 1.4]:
				for z in [-0.48, 0.48]:
					_cyl(sc, 0.27, 0.16, Vector3(x, 0.27, z), Color("#0c0c0e"))
					sc.root.get_child(-1).rotation.x = PI / 2
					_cyl(sc, 0.14, 0.18, Vector3(x, 0.27, z), Color("#c9ced8"))
					sc.root.get_child(-1).rotation.x = PI / 2
			sc.box(Vector3(0.05, 0.1, 0.22), Vector3(1.76, 0.56 - low, 0.3), Color("#fff3b0"))
		sc.speaker = sc.person(me_shirt, Color("#20242c"), Vector3(-1.35, 0, 0.4), Vector3(0.3, 0, 1), false, look, false)
		return
	if k == "gym":
		sc.box(Vector3(14, 0.1, 10), Vector3(0, -0.05, 0), Color("#23262d"))
		sc.box(Vector3(12, 4, 0.1), Vector3(0, 2, -1.9), Color("#38465c"))
		sc.box(Vector3(3.4, 2.0, 0.05), Vector3(0.9, 1.5, -1.82), Color("#9fc3dc")) # مراية
		sc.label3("AZ GYM", Vector3(-1.7, 2.35, -1.8), 0.005, Color("#2ff0a8"))
		for row_ in 2: # حامل الأوزان
			sc.box(Vector3(1.6, 0.06, 0.3), Vector3(-1.9, 0.45 + row_ * 0.45, -1.5), Color("#15171c"))
			for i in 5:
				var x := -2.55 + i * 0.32
				_cyl(sc, 0.1 + row_ * 0.02, 0.07, Vector3(x, 0.58 + row_ * 0.45, -1.5), Color("#c81e3c") if i % 2 == 0 else Color("#1d4ed8"))
				sc.root.get_child(-1).rotation.x = PI / 2
		sc.box(Vector3(1.3, 0.12, 0.4), Vector3(1.3, 0.45, -0.4), Color("#101114")) # بنش وبار
		sc.box(Vector3(0.1, 0.42, 0.1), Vector3(1.3, 0.2, -0.4), Color("#8a909c"))
		sc.box(Vector3(1.7, 0.04, 0.04), Vector3(1.3, 0.92, -0.75), Color("#c9ced8"))
		for x in [0.55, 2.05]:
			_cyl(sc, 0.22, 0.09, Vector3(x, 0.92, -0.75), Color("#101114"))
			sc.root.get_child(-1).rotation.z = PI / 2
			sc.box(Vector3(0.06, 0.9, 0.06), Vector3(x + (0.14 if x > 1.0 else -0.14), 0.45, -0.75), Color("#8a909c"))
		sc.speaker = sc.person(me_shirt, Color("#20242c"), Vector3(-0.6, 0, 0.2), Vector3(0.3, 0, 1), false, look, false)
		sc.speaker.act("victory", 3.0)
		return
	if k == "home" or k == "food" or k == "phone":
		sc.box(Vector3(14, 0.1, 10), Vector3(0, -0.05, 0), Color("#4a3426"))
		sc.box(Vector3(12, 4, 0.1), Vector3(0, 2, -1.9), Color("#6e7f99"))
		sc.box(Vector3(1.5, 1.0, 0.05), Vector3(-1.9, 1.9, -1.82), Color("#10203a")) # شباك
		sc.box(Vector3(1.4, 0.9, 0.05), Vector3(-1.9, 1.9, -1.8), Color("#24508a"))
		sc.box(Vector3(0.05, 0.9, 0.06), Vector3(-1.9, 1.9, -1.78), Color("#f4f4f4"))
		sc.box(Vector3(1.6, 0.9, 0.07), Vector3(0.2, 1.75, -1.82), Color("#0c0c10")) # تليفزيون
		sc.box(Vector3(1.5, 0.8, 0.07), Vector3(0.2, 1.75, -1.8), Color("#2f7d43"))
		sc.box(Vector3(2.2, 0.4, 0.5), Vector3(0.2, 0.2, -1.6), Color("#5a3d28"))
		if k == "home": # سرير وكنبة
			sc.box(Vector3(1.9, 0.35, 1.1), Vector3(1.9, 0.3, -0.7), Color("#8a5a36"))
			sc.box(Vector3(1.85, 0.18, 1.05), Vector3(1.9, 0.56, -0.7), Color("#eef1f6"))
			sc.box(Vector3(1.2, 0.2, 1.07), Vector3(2.2, 0.6, -0.7), Color("#1d4ed8"))
			sc.box(Vector3(0.4, 0.16, 0.7), Vector3(1.2, 0.7, -0.7), Color("#ffffff"))
			sc.box(Vector3(0.1, 0.9, 1.1), Vector3(0.92, 0.55, -0.7), Color("#8a5a36"))
			sc.speaker = sc.person(me_shirt, Color("#20242c"), Vector3(-0.8, 0, 0.2), Vector3(0.3, 0, 1), false, look, false)
		else: # سفرة
			sc.box(Vector3(1.5, 0.07, 0.8), Vector3(0, 0.78, 0.25), Color("#8a5a36"))
			sc.box(Vector3(0.1, 0.75, 0.1), Vector3(-0.65, 0.38, 0.25), Color("#5a3d28"))
			sc.box(Vector3(0.1, 0.75, 0.1), Vector3(0.65, 0.38, 0.25), Color("#5a3d28"))
			for x in [-0.4, 0.05, 0.45]:
				_cyl(sc, 0.16, 0.025, Vector3(x, 0.83, 0.3), Color("#f8f8f8"))
				_cyl(sc, 0.09, 0.05, Vector3(x, 0.86, 0.3), [Color("#c9822b"), Color("#3f8f3a"), Color("#b8432f")][int(x * 2 + 1) % 3])
			_cyl(sc, 0.05, 0.16, Vector3(0.25, 0.9, 0.05), Color("#f2a71b"))
			sc.speaker = sc.person(me_shirt, Color("#20242c"), Vector3(-0.2, 0, -0.45), Vector3(0, 0, 1), true, look, false)
		return
	# قهوة أو مطعم
	var cafe := k.begins_with("cafe")
	var f: Array = FRIENDS[int(k.right(1))]
	sc.box(Vector3(14, 0.1, 10), Vector3(0, -0.05, 0), Color("#4a3426") if cafe else Color("#2a1f2b"))
	sc.box(Vector3(12, 4, 0.1), Vector3(0, 2, -1.9), Color("#6b4a32") if cafe else Color("#3b1420"))
	sc.label3("قهوة النجوم" if cafe else "مطعم الميدان", Vector3(0, 2.3, -1.8), 0.004, Color("#ffd86b"))
	for x in [-2.6, -1.3, 1.3, 2.6]:
		_cyl(sc, 0.09, 0.05, Vector3(x, 1.9, -1.7), Color("#ffe7a8"))
		sc.box(Vector3(0.02, 0.5, 0.02), Vector3(x, 2.18, -1.7), Color("#111111"))
	_cyl(sc, 0.42, 0.05, Vector3(0, 0.76, 0), Color("#b98a5a") if cafe else Color("#f4f4f4"))
	_cyl(sc, 0.05, 0.74, Vector3(0, 0.37, 0), Color("#2b2b30"))
	for x in [-0.17, 0.17]:
		_cyl(sc, 0.05 if cafe else 0.13, 0.1 if cafe else 0.025, Vector3(x, 0.84 if cafe else 0.8, 0.05), Color("#f8f8f8"))
	sc.person(me_shirt, Color("#20242c"), Vector3(-0.85, 0, 0.05), Vector3(1, 0, 0.45), true, look, false)
	sc.speaker = sc.person(Color(f[2]), Color("#1f2430"), Vector3(0.85, 0, 0.05), Vector3(-1, 0, 0.45), true, {}, false)
	if f[1]: # شعر طويل
		var at: Vector3 = sc.speaker.position
		sc.box(Vector3(0.1, 0.42, 0.26), at + Vector3(0.13, 1.08, -0.02), Color("#2a1a12"))
