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

func _process(_d: float) -> void:
	queue_redraw()

func _txt(t: String, x: float, w: float, y: float, fs: int, c: Color) -> void:
	draw_string(font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_CENTER, w, fs, c)

func _draw() -> void:
	var h := 44.0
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
	_txt("الشوط الأول" if half == 1 else "الشوط الثاني", 0, 82, h + 15, 13, Color.WHITE)
	_txt("● LIVE", 82, 68, h + 15, 12, Color("#ff3d81"))
