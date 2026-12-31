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
	_scroll(delta)
	var flashing := _flash_t > 0.0
	_flash_t = maxf(0.0, _flash_t - delta)
	_redraw_t -= delta
	if flashing or _redraw_t <= 0.0: # الشريط مش محتاج يترسم كل فريم
		_redraw_t = 0.2
		queue_redraw()

## الهدف والكارت: سلايد أبيض فوق شريط النتيجة نفسه، العنوان وبعده اسم اللاعب
func _draw_flash() -> void:
	if _flash_t <= 0.0:
		return
	var el := _flash_len - _flash_t
	var inn := clampf(el * 4.0, 0.0, 1.0)
	var out := clampf(_flash_t * 3.0, 0.0, 1.0)
	var w := 376.0 * minf(inn, out)
	draw_rect(Rect2(0, 0, w, 44), Color("#ffffff"))
	draw_rect(Rect2(0, 41, w, 3), _flash_color)
	if w < 370.0:
		return
	var title: String = {"goal": "جوووووووول!", "yellow": "كارت أصفر", "red": "كارت أحمر", "var": "تقنية الفار", "info": ""}.get(_flash_icon, "")
	var ink := Color("#0a0a14")
	var card := _flash_icon == "yellow" or _flash_icon == "red"
	if card:
		draw_rect(Rect2(16, 9, 18, 26), Color("#ffd400") if _flash_icon == "yellow" else Color("#e8212e"))
	if title and el < 1.7:
		var fs := 24 + int(sin(el * 14.0) * 2.0) if _flash_icon == "goal" else 23
		_txt(title, 0, 376, 31, fs, ink)
	else:
		if _flash_icon == "goal":
			draw_circle(Vector2(24, 22), 11, ink, true, -1.0, true)
			draw_circle(Vector2(24, 22), 4.5, Color.WHITE, true, -1.0, true)
		_txt(_flash, 44, 324, 30, 21, ink)

## مربع ثابت جنب النتيجة، والكلام جواه هو اللي بيتحرك
const PRAYER := "الرجاء الدعاء لإخواتنا في فلسطين   ✦   والدعاء لإخواتنا في حادث دائري الوراق   ✦   صلِّ على النبي صلى الله عليه وسلم   ✦   أستغفر الله العظيم"
var _ticker: Label

func _draw_prayer(h: float) -> void:
	var x := 388.0
	draw_rect(Rect2(x + 4, 5, 318, h), Color(0, 0, 0, 0.3))
	draw_rect(Rect2(x, 0, 318, h), Color("#f4f5fb"))
	# ألوان علم فلسطين
	draw_rect(Rect2(x, 0, 9, h / 3.0), Color("#111111"))
	draw_rect(Rect2(x, h / 3.0, 9, h / 3.0), Color("#ffffff"))
	draw_rect(Rect2(x, h * 2.0 / 3.0, 9, h / 3.0), Color("#149954"))
	draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 20, h / 2.0), Vector2(x, h)]), Color("#d8242f"))

func _make_ticker() -> void:
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.position = Vector2(412, 0)
	clip.size = Vector2(290, 44)
	add_child(clip)
	_ticker = Label.new()
	_ticker.text = PRAYER
	_ticker.text_direction = Control.TEXT_DIRECTION_RTL
	_ticker.add_theme_font_override("font", font)
	_ticker.add_theme_font_size_override("font_size", 19)
	_ticker.add_theme_color_override("font_color", Color("#0a0a14"))
	_ticker.position = Vector2(290 - font.get_string_size(PRAYER, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x, 8)
	clip.add_child(_ticker)

func _scroll(delta: float) -> void:
	if _ticker == null:
		_make_ticker()
	_ticker.position.x += 52.0 * delta # العربي بيتقرا من اليمين، فالشريط ماشي لليمين
	if _ticker.position.x > 290.0:
		_ticker.position.x = -_ticker.size.x

func _txt(t: String, x: float, w: float, y: float, fs: int, c: Color) -> void:
	draw_string(font, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_CENTER, w, fs, c)

func _draw() -> void:
	var h := 44.0
	_draw_prayer(h)
	draw_rect(Rect2(4, 5, 372, h), Color(0, 0, 0, 0.3))
	# الوقت
	draw_rect(Rect2(0, 0, 82, h), Color("#c8ff2e"))
	var secs := int(clock * 60.0)
	_txt("%02d:%02d" % [secs / 60, secs % 60], 0, 82, 31, 21, Color("#0a0a14"))
	if _flash_t > 0.0 and not note:
		_draw_rest(h)
		_draw_flash()
		return
	if note:
		draw_rect(Rect2(82, 0, 294, h), Color("#14122b"))
		_txt(note, 82, 294, 31, 20, Color.WHITE)
		return
	draw_rect(Rect2(82, 0, 294, h), Color("#f4f5fb"))
	_draw_teams(h)
	_draw_rest(h)

func _draw_teams(h: float) -> void:
	for i in 2:
		var x := 82.0 if i == 0 else 270.0
		draw_rect(Rect2(x if i == 0 else x + 98, 0, 8, h), colors[i])
		_txt(home if i == 0 else away, x + (8 if i == 0 else 0), 98, 31, 21, Color("#0a0a14"))
	draw_rect(Rect2(180, 0, 90, h), Color("#14122b"))
	_txt(str(score[0]), 180, 38, 32, 25, Color.WHITE)
	_txt("-", 218, 14, 31, 20, Color("#8f93b8"))
	_txt(str(score[1]), 232, 38, 32, 25, Color.WHITE)
func _draw_rest(h: float) -> void:
	# شريط صغير
	draw_rect(Rect2(0, h, 150, 20), Color(0.04, 0.04, 0.1, 0.85))
	_txt("الشوط 1" if half == 1 else "الشوط 2", 0, 82, h + 15, 13, Color.WHITE)
	_txt("● LIVE", 82, 68, h + 15, 12, Color("#ff3d81"))
	for i in 2: # كارت أحمر جنب اسم الفريق
		for k in reds[i]:
			draw_rect(Rect2((166.0 if i == 0 else 276.0) + (-10.0 if i == 0 else 10.0) * k, 6, 8, 12), Color("#e8212e"))
