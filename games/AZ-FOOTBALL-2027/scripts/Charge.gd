class_name Charge
extends RefCounted
## شحن الرصيد: اللاعب يحوّل كاش أو ماي فوري ويبعت كود الطلب واتساب، وصاحب اللعبة يرد بكود تفعيل
## كود التفعيل ثابت (بيتخزن هنا كبصمة مش كنص)، بيشحن الباقة المختارة ومرة واحدة بس لكل موبايل

const PHONE := "01033232430"
const WHATSAPP := "201033232430"
## [الاسم، السعر بالجنيه، فلوس اللاعب بالألف، ميزانية المدرب بالمليون، نقاط]
const PACKS := [["البرونزية", 25, 100, 5, 100], ["الفضية", 50, 250, 15, 250], ["الدهبية", 100, 600, 35, 600], ["الأسطورية", 200, 1500, 90, 1500]]
const CODE_HASH := "cc33094a7387ce3d490365843c457766c1c84609c26525f3af2a711490c197d1"

static func _data() -> Dictionary:
	var s: Dictionary = Game.settings
	if not s.has("device"):
		s.device = Crypto.new().generate_random_bytes(4).hex_encode().to_upper()
		s.points = 0
		s.req = {}
		Game.save_settings()
	return s

## كود طلب الباقة: رقمها + رقم الجهاز + رقم مرة واحدة
static func request(i: int) -> String:
	var s := _data()
	if not s.req.has(i):
		s.req[i] = "AZ%d-%s-%s" % [i + 1, s.device, Crypto.new().generate_random_bytes(3).hex_encode().to_upper()]
		Game.save_settings()
	return s.req[i]

static func used() -> bool:
	return bool(_data().get("code_used", false))

static func redeem(code: String, i: int) -> String:
	if code.strip_edges().to_lower().sha256_text() != CODE_HASH:
		return "كود التفعيل مش صح"
	if i < 0:
		return "اختار الباقة الأول وبعدين فعّل"
	if used():
		return "الكود اتستخدم على الموبايل ده قبل كده"
	var p: Array = PACKS[i]
	_data().code_used = true
	Game.settings.points = int(Game.settings.points) + p[4]
	var money := _money(p[2], p[3])
	Game.save_settings()
	Game.save()
	return "تم شحن الباقة %s: %s و %d نقطة" % [p[0], money, p[4]]

static func _money(k: int, m: int) -> String:
	if Game.career.role == "player":
		Game.me().money += k
		return "+%d ألف" % k
	Boss.money("gifts", m)
	return "+%d مليون للميزانية" % m

## [الاسم، السعر بالنقاط، النوع]
static func prizes() -> Array:
	var out := [["طاقة ومعنويات كاملة", 100, "energy"]]
	if Game.career.role == "player":
		out.append(["5 نقاط تدريب", 150, "train"])
		out.append(["100 ألف في رصيدك", 200, "money"])
	else:
		out.append(["5 مليون للميزانية", 200, "money"])
	return out

static func spend(prize: Array) -> String:
	var s := _data()
	if int(s.points) < prize[1]:
		return "النقاط مش مكفية"
	s.points = int(s.points) - prize[1]
	match prize[2]:
		"energy":
			Game.career.energy = 100
			Game.career.morale = 100
		"train":
			Game.me().points += 5
		"money":
			_money(100, 5)
	Game.save_settings()
	Game.save()
	return "استبدلت %d نقطة: %s" % [prize[1], prize[0]]

static func open(ui: Node, note := "", chosen := -1) -> void:
	var s := _data()
	ui.screen("شحن الرصيد", "نقاطك %d" % int(s.points), Game.my_club())
	if note:
		ui.text(note, 24, ui.GOLD)
	var g: GridContainer = ui.grid(4, ui.box)
	for i in PACKS.size():
		var p: Array = PACKS[i]
		var v: VBoxContainer = ui.card(g)
		ui.label(v, "الباقة " + p[0], 23, ui.GOLD)
		ui.label(v, "%s\n+%d نقطة" % ["%d ألف" % p[2] if Game.career.role == "player" else "%d مليون" % p[3], p[4]], 19)
		var b: Button = ui.button("%d جنيه" % p[1], func(): open(ui, "", i), v)
		b.disabled = used()
		if i == chosen:
			ui.primary(b)
	if chosen >= 0 and not used():
		var p: Array = PACKS[chosen]
		var code := request(chosen)
		var v: VBoxContainer = ui.card(ui.box)
		ui.label(v, "١) حوّل %d جنيه على %s (محفظة كاش أو ماي فوري)" % [p[1], PHONE], 20)
		ui.label(v, "٢) ابعت كود الطلب وصورة التحويل واتساب على نفس الرقم", 20)
		ui.label(v, "كود الطلب: " + code, 24, ui.ACCENT)
		var row: HBoxContainer = ui.hbox(v)
		ui.primary(ui.button("ابعت على واتساب", func():
			var msg := "عايز أشحن الباقة %s (%d جنيه) في AZ FOOTBALL 2027\nكود الطلب: %s" % [p[0], p[1], code]
			OS.shell_open("https://wa.me/%s?text=%s" % [WHATSAPP, msg.uri_encode()]), row))
		ui.button("انسخ كود الطلب", func():
			DisplayServer.clipboard_set(code)
			open(ui, "اتنسخ كود الطلب", chosen), row)
		ui.button("انسخ رقم التحويل", func():
			DisplayServer.clipboard_set(PHONE)
			open(ui, "اتنسخ الرقم", chosen), row)
		ui.label(v, "لو سنك أقل من 18 سنة لازم ولي أمرك يوافق ويحوّل بنفسه", 16, ui.MUTED)
	var a: VBoxContainer = ui.card(ui.box)
	if used():
		ui.label(a, "استخدمت كود التفعيل على الموبايل ده. الشحن مرة واحدة بس.", 20, ui.MUTED)
	else:
		_code_box(ui, a, chosen)
	var r: VBoxContainer = ui.card(ui.box)
	ui.label(r, "استبدال النقاط", 24, ui.GOLD)
	var row3: HBoxContainer = ui.hbox(r)
	for prize in prizes():
		var b: Button = ui.button("%s\n%d نقطة" % [prize[0], prize[1]], func(): open(ui, spend(prize), chosen), row3)
		b.disabled = int(s.points) < prize[1]
	ui.button("رجوع", ui.hub)

static func _code_box(ui: Node, a: VBoxContainer, chosen: int) -> void:
	ui.label(a, "وصلك كود التفعيل؟ دوس على الباقة اللي دفعتها واكتب الكود هنا", 20)
	var line := LineEdit.new()
	line.placeholder_text = "كود التفعيل"
	line.alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.custom_minimum_size.y = 54
	a.add_child(line)
	var row2: HBoxContainer = ui.hbox(a)
	ui.button("لزق", func(): line.text = DisplayServer.clipboard_get().strip_edges(), row2)
	ui.primary(ui.button("فعّل", func(): open(ui, redeem(line.text, chosen), -1), row2))
