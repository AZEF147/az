class_name Mods
extends RefCounted
## المود الخاص: دوريك بأنديتك وألوانك ولاعيبتك، وبيتشارك بكود "AZMOD1:"

const FILE := "user://mods.json"
const TAG := "AZMOD1:"
const MAX_MODS := 8
const COLOURS := {"احمر": "#d11f2d", "ازرق": "#1f57c3", "اخضر": "#178a46", "اصفر": "#f2c81f", "اسود": "#17181c", "ابيض": "#f2f2f2",
	"برتقالي": "#ef7a16", "بنفسجي": "#6b2fa0", "سماوي": "#3fb4e6", "نبيتي": "#7a1330", "كحلي": "#142a5c", "ذهبي": "#c9a227"}
const FIRST := ["أحمد", "محمد", "علي", "محمود", "مصطفى", "كريم", "يوسف", "عمر", "خالد", "طارق", "سيف", "حسن", "زياد", "مروان", "إبراهيم"]
const LAST := ["السيد", "حسن", "الشريف", "منصور", "فاروق", "النجار", "سالم", "عبدالله", "الجمال", "رمضان", "فتحي", "عادل", "شوقي", "البدري"]

static func all() -> Array:
	if not FileAccess.file_exists(FILE):
		return []
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return d if d is Array else []

## بيتنده مرة مع تحميل العالم: المودات في الآخر دايماً فأرقام الدوريات القديمة مبتتغيرش
static func merge(world: Dictionary) -> void:
	world.leagues = world.leagues.filter(func(l): return not str(l.id).begins_with("mod"))
	var mods := all()
	for i in mods.size():
		var l := league_of(mods[i], i)
		if not l.is_empty():
			world.leagues.append(l)

static func colour(word: String) -> String:
	var w := word.strip_edges().replace("أ", "ا").replace("إ", "ا")
	if w.begins_with("#") and Color.html_is_valid(w):
		return w
	return COLOURS.get(w, "")

## مود (اسم + سطور أندية) ← دوري كامل. أي حاجة غلط أو كبيرة بتتقص
static func league_of(mod, index: int) -> Dictionary:
	if not mod is Dictionary or not mod.get("clubs") is Array:
		return {}
	var clubs := []
	var names := {}
	for row in (mod.clubs as Array).slice(0, 20):
		var parts := str(row).split("|")
		var name := parts[0].strip_edges().left(28)
		if name == "" or names.has(name):
			continue
		names[name] = true
		var c := colour(parts[1]) if parts.size() > 1 else ""
		if c == "":
			c = COLOURS.values()[clubs.size() % COLOURS.size()]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(name)
		var given: Array = Array(parts[2].replace("،", ",").split(",", false)) if parts.size() > 2 else []
		var pos := ["GK", "DF", "DF", "DF", "DF", "MF", "MF", "MF", "FW", "FW", "FW", "GK", "DF", "DF", "MF", "MF", "FW", "GK"]
		var players := []
		for i in pos.size():
			var who: String = str(given[i]).strip_edges().left(28) if i < given.size() else ""
			if who == "":
				who = "%s %s" % [FIRST[rng.randi() % FIRST.size()], LAST[rng.randi() % LAST.size()]]
			players.append({"name": who, "pos": pos[i], "rating": rng.randi_range(62, 76), "age": rng.randi_range(18, 32)})
		clubs.append({"name": name, "color": c, "str": rng.randi_range(62, 74), "players": players})
	if clubs.size() < 4:
		return {}
	var title := str(mod.get("name", "")).strip_edges().left(30)
	return {"id": "mod%d" % index, "name": title if title else "مود %d" % (index + 1), "country": "Mod", "clubs": clubs}

static func add(mod: Dictionary) -> String:
	var mods := all()
	if mods.size() >= MAX_MODS:
		return "وصلت لآخر عدد مودات (%d)" % MAX_MODS
	if league_of(mod, 0).is_empty():
		return "المود محتاج 4 أندية على الأقل، كل نادي في سطر وبأسماء مختلفة"
	mods.append({"name": str(mod.get("name", "")).left(30), "clubs": (mod.clubs as Array).slice(0, 20).map(func(x): return str(x).left(700))})
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f == null:
		return "معرفتش أحفظ المود"
	f.store_string(JSON.stringify(mods))
	f.close()
	merge(Game.base_world)
	Game.reset_world()
	return ""

static func code(mod: Dictionary) -> String:
	return TAG + Marshalls.raw_to_base64(JSON.stringify(mod).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP))

static func decode(text: String) -> Dictionary:
	var s := text.strip_edges()
	if not s.begins_with(TAG) or s.length() > 40000:
		return {}
	var raw := Marshalls.base64_to_raw(s.substr(TAG.length()))
	if raw.is_empty():
		return {}
	var bytes := raw.decompress_dynamic(200000, FileAccess.COMPRESSION_GZIP)
	var d = JSON.parse_string(bytes.get_string_from_utf8())
	return d if d is Dictionary else {}

static func page(ui: Node, note := "") -> void:
	ui.screen("المود الخاص بيك", "اعمل دوريك بأنديتك، أو الصق كود من صاحبك")
	if note:
		ui.text(note, 22, ui.GOLD)
	for m in all():
		var row: HBoxContainer = ui.hbox()
		ui.label(row, "%s  •  %d نادي" % [m.name, (m.clubs as Array).size()], 22).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button("انسخ كود المشاركة", func():
			DisplayServer.clipboard_set(code(m))
			page(ui, "الكود اتنسخ، ابعته لصاحبك"), row)
	var name := LineEdit.new()
	name.placeholder_text = "اسم الدوري"
	name.custom_minimum_size.y = 54
	ui.box.add_child(name)
	ui.text("كل نادي في سطر:  اسم النادي | اللون | لاعب، لاعب، ...  (اللون واللاعيبة اختياري)", 18, ui.MUTED)
	var clubs := TextEdit.new()
	clubs.placeholder_text = "النجوم | احمر | أحمد علي، محمد سيد\nالصقور | ازرق\nالنسور | اخضر\nالفهود | اصفر"
	clubs.custom_minimum_size.y = 220
	ui.box.add_child(clubs)
	ui.primary(ui.button("احفظ المود", func():
		var err := add({"name": name.text, "clubs": Array(clubs.text.split("\n", false))})
		page(ui, err if err else "المود اتحفظ، هتلاقيه في قايمة الدوريات")))
	var paste := LineEdit.new()
	paste.placeholder_text = "الصق كود المود هنا (AZMOD1:...)"
	paste.custom_minimum_size.y = 54
	ui.box.add_child(paste)
	ui.button("ضيف المود من الكود", func():
		var d := decode(paste.text)
		var err := "الكود مش صح" if d.is_empty() else add(d)
		page(ui, err if err else "المود اتضاف"))
	ui.button("رجوع", ui.main_menu)
