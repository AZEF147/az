extends Control
## لوحة النتيجة بأسلوب البث التلفزيوني في ركن الشاشة

const CODES := {"Barcelona": "BAR", "Real Madrid": "RMA", "Atlético": "ATM", "Manchester City": "MCI", "Manchester United": "MUN",
	"Liverpool": "LIV", "Arsenal": "ARS", "Chelsea": "CHE", "Tottenham": "TOT", "Bayern": "BAY", "Dortmund": "BVB",
	"Paris Saint": "PSG", "Internazionale": "INT", "AC Milan": "MIL", "Juventus": "JUV", "Napoli": "NAP", "Roma": "ROM",
	"Sociedad": "RSO", "Betis": "BET", "Espanyol": "ESP", "Deportivo La": "DEP", "Sporting Clube de P": "SCP",
	"الأهلي السعودي": "الأهلي", "بيراميدز": "بيراميدز"}

var home := ""
var away := ""
var colors := [Color.RED, Color.BLUE]
var score := [0, 0]
var clock := 0.0
var half := 1
var note := "" # بدل النتيجة في التمرين
var font: Font = load("res://fonts/bold.tres")
var reds := [0, 0]
var _flash := ""
var _flash_color := Color.WHITE
var _flash_icon := "" # goal | yellow | red
var _flash_t := 0.0
var _flash_len := 5.0

## شريط مؤقت تحت النتيجة: هدف أو كارت
func flash(text: String, color: Color, icon: String, secs := 5.0) -> void:
	_flash = text
	_flash_color = color
	_flash_icon = icon
	_flash_t = secs
	_flash_len = secs

static func code(n: String) -> String:
	for k in CODES:
		if k in n:
			return CODES[k]
	var skip := ["FC", "CF", "AC", "SC", "AS", "SS", "SSC", "US", "RC", "RCD", "CA", "CD", "UD", "SV", "1.", "Club", "Real", "Stade", "نادي", "أكاديمية"]
	for w in n.split(" ", false):
		if w not in skip and w.length() > 2:
			if w.unicode_at(0) > 0x600:
				return w.substr(0, 6)
			return w.substr(0, 3).to_upper()
	return n.substr(0, 3).to_upper()

func setup(a: Dictionary, b: Dictionary) -> void:
	home = code(a.name)
	away = code(b.name)
	if away == home: # نفس الاختصار (مثلاً ديبورتيفو): ناخد الكلمة المميزة
		var words: PackedStringArray = b.name.split(" ", false)
		away = words[words.size() - 1].substr(0, 3).to_upper()
	colors = [Color(a.color), Color(b.color)]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2(22, 16)

var _redraw_t := 0.0

func _process(delta: float) -> void:
	var flashing := _flash_t > 0.0
	_flash_t = maxf(0.0, _flash_t - delta)
	_redraw_t -= delta
	if flashing or _redraw_t <= 0.0: # الشريط مش محتاج يترسم كل فريم
		_redraw_t = 0.2
		queue_redraw()

func _draw_flash() -> void:
	if _flash_t <= 0.0:
		return
	var inn := clampf((_flash_len - _flash_t) * 5.0, 0.0, 1.0)
	var a := minf(inn, clampf(_flash_t * 2.0, 0.0, 1.0))
	var x := -30.0 * (1.0 - inn)
	var y := 134.0
	draw_rect(Rect2(x, y, 376, 38), Color(0.04, 0.05, 0.11, 0.92 * a))
	draw_rect(Rect2(x, y, 7, 38), Color(_flash_color, a))
	var c := Vector2(x + 30, y + 19)
	if _flash_icon == "goal":
		draw_circle(c, 11, Color(1, 1, 1, a), true, -1.0, true)
		draw_circle(c, 4.5, Color(0.08, 0.08, 0.12, a), true, -1.0, true)
		for i in 5:
			draw_circle(c + Vector2.UP.rotated(i * TAU / 5) * 9.0, 2.2, Color(0.08, 0.08, 0.12, a))
	else:
		draw_rect(Rect2(c - Vector2(8, 12), Vector2(16, 24)), Color(Color("#ffd400") if _flash_icon == "yellow" else Color("#e8212e"), a))
	draw_string(font, Vector2(x + 52, y + 27), _flash, HORIZONTAL_ALIGNMENT_CENTER, 316, 20, Color(1, 1, 1, a))

## مربع ثابت جنب النتيجة بنفس الأسلوب
func _draw_prayer(h: float) -> void:
	var x := 388.0
	draw_rect(Rect2(x + 4, 5, 318, h), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(x, 0, 318, h), Color("#f4f5fb"))
	# ألوان علم فلسطين
	draw_rect(Rect2(x, 0, 9, h / 3.0), Color("#111111"))
	draw_rect(Rect2(x, h / 3.0, 9, h / 3.0), Color("#ffffff"))
	draw_rect(Rect2(x, h * 2.0 / 3.0, 9, h / 3.0), Color("#149954"))
	draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 20, h / 2.0), Vector2(x, h)]), Color("#d8242f"))
	var t := "الرجاء الدعاء لإخواتنا في فلسطين"
	var fs := 18
	while fs > 12 and font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 284.0:
		fs -= 1
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2(x + 24 + (290.0 - w) / 2.0, 29), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#0a0a14"))

func _txt(t: String, x: float, w: float, y: float, fs: int, c: Color) -> void:
	draw_string(font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_CENTER, w, fs, c)

func _draw() -> void:
	var h := 44.0
	_draw_flash()
	_draw_prayer(h)
	draw_rect(Rect2(4, 5, 372, h), Color(0, 0, 0, 0.3))
	# الوقت
	draw_rect(Rect2(0, 0, 82, h), Color("#c8ff2e"))
	var secs := int(clock * 60.0)
	_txt("%02d:%02d" % [secs / 60, secs % 60], 0, 82, 31, 21, Color("#0a0a14"))
	if note:
		draw_rect(Rect2(82, 0, 294, h), Color("#14122b"))
		_txt(note, 82, 294, 31, 20, Color.WHITE)
		return
	draw_rect(Rect2(82, 0, 294, h), Color("#f4f5fb"))
	for i in 2:
		var x := 82.0 if i == 0 else 270.0
		draw_rect(Rect2(x if i == 0 else x + 98, 0, 8, h), colors[i])
		_txt(home if i == 0 else away, x + (8 if i == 0 else 0), 98, 31, 21, Color("#0a0a14"))
	draw_rect(Rect2(180, 0, 90, h), Color("#14122b"))
	_txt(str(score[0]), 180, 38, 32, 25, Color.WHITE)
	_txt("-", 218, 14, 31, 20, Color("#8f93b8"))
	_txt(str(score[1]), 232, 38, 32, 25, Color.WHITE)
	# شريط صغير
	draw_rect(Rect2(0, h, 150, 20), Color(0.04, 0.04, 0.1, 0.85))
	_txt("الشوط 1" if half == 1 else "الشوط 2", 0, 82, h + 15, 13, Color.WHITE)
	_txt("● LIVE", 82, 68, h + 15, 12, Color("#ff3d81"))
	for i in 2: # كارت أحمر جنب اسم الفريق
		for k in reds[i]:
			draw_rect(Rect2((166.0 if i == 0 else 276.0) + (-10.0 if i == 0 else 10.0) * k, 6, 8, 12), Color("#e8212e"))
