class_name Sponsors
## رعاة الأندية (أسماء متألفة). رئيس النادي بس هو اللي بيتعاقد معاهم، وبيظهروا على لوحات الملعب وخلفية المؤتمر

const SLOTS := [["main", "الراعي الرئيسي", 1.0], ["stadium", "راعي الملعب", 0.6], ["media", "راعي المؤتمرات", 0.4]]
const NAMES := {
	"main": ["NOVIRA", "طيران القمر", "DELTARO Bank", "Zentra Tech", "ZAHARA Air", "بنك الهرم الدولي"],
	"stadium": ["FALAKO Energy", "عصاير الواحة", "Vertano", "KAYAN Motors", "أسمنت الفيروز", "Lumora"],
	"media": ["اتصالات المدار", "QIMMA Sport", "Orvexa", "شاي السلطان", "Nexivo", "مياه الينبوع"]}

static func _owned(club: String) -> bool:
	return not Game.career.is_empty() and Game.career.has("role") and Game.is_owner() and Game.my_club().name == club

## اللي متعاقد الموسم ده
static func deal(slot: String) -> Dictionary:
	var d: Dictionary = Game.career.get("sponsors", {}).get(slot, {})
	if d.get("club", "") != Game.my_club().name or int(d.get("season", -1)) != int(Game.career.season):
		return {}
	return d

## أسماء الرعاة اللي بتظهر في ملعب ومؤتمرات النادي
static func for_club(club: String) -> Array:
	var out := []
	for s in SLOTS:
		if _owned(club):
			var d := deal(s[0])
			if d:
				out.append(d.name)
		else: # باقي الأندية: رعاة ثابتين لكل نادي
			var l: Array = NAMES[s[0]]
			out.append(l[absi(hash(club + s[0])) % l.size()])
	return out

static func offers(slot: String) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s|%s|%d" % [Game.my_club().name, slot, int(Game.career.season)])
	var names: Array = NAMES[slot].duplicate()
	var out := []
	var factor := 1.0
	for s in SLOTS:
		if s[0] == slot:
			factor = s[2]
	for i in 3:
		var n: String = names.pop_at(rng.randi() % names.size())
		out.append([n, maxi(1, roundi((float(Game.my_club().str) - 55.0) * 0.5 * factor * rng.randf_range(0.8, 1.25)))])
	return out

static func sign_deal(slot: String, name_: String, value: int) -> void:
	if not Game.is_owner() or not deal(slot).is_empty():
		return
	if not Game.career.has("sponsors"):
		Game.career.sponsors = {}
	Game.career.sponsors[slot] = {"club": Game.my_club().name, "season": int(Game.career.season), "name": name_, "value": value}
	Game.career.budget += value
	Game.news("رسمياً: %s راعي جديد لنادي %s مقابل %d مليون" % [name_, Game.my_club().name, value])
	Game.save()

static func page(ui) -> void:
	if not Game.is_owner():
		ui.my_page()
		return
	ui.screen("رعاة النادي", "%s • ميزانية النادي %d مليون" % [Game.my_club().name, Game.career.budget], Game.my_club())
	for s in SLOTS:
		var v: VBoxContainer = ui.card(ui.box)
		var d := deal(s[0])
		ui.label(v, s[1], 22, ui.GOLD)
		if d:
			var head: HBoxContainer = ui.hbox(v)
			head.add_child(Logo.make(d.name, 72))
			ui.label(head, d.name, 34, ui.ACCENT)
			ui.label(v, "عقد لآخر الموسم • دخّل %d مليون للميزانية" % d.value, 18, ui.MUTED)
		else:
			var row: HBoxContainer = ui.hbox(v)
			for o in offers(s[0]):
				var b: Button = ui.button("%s\n%d مليون" % o, func():
					sign_deal(s[0], o[0], o[1])
					page(ui), row)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.custom_minimum_size.y = 84
				var mark := Logo.make(o[0], 54)
				mark.position = Vector2(12, 15)
				mark.size = Vector2(54, 54)
				b.add_child(mark)
	ui.button("رجوع", ui.my_page)
