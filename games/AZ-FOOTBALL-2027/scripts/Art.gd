class_name Art
extends Control
## رسومات صفحة «ميزاتي»: دواير الفورمة، أشرطة المقارنة، الميداليات، ملعب النجوم، والتيشيرت

const COL := [Color("#ff5d6c"), Color("#ffc857"), Color("#2ff0a8")] # خسارة، تعادل، فوز
var kind := ""
var d: Variant
var big: Font = load("res://fonts/bold.tres")

static func make(k: String, data: Variant, size_v: Vector2) -> Art:
	var a := Art.new()
	a.kind = k
	a.d = data
	a.custom_minimum_size = size_v
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return a

func _text(at: Vector2, t: String, w: float, s: int, c := Color.WHITE) -> void:
	draw_string(big, Vector2(at.x - w / 2.0, at.y), t, HORIZONTAL_ALIGNMENT_CENTER, w, s, c)

func _draw() -> void:
	match kind:
		"form":
			for i in 5: # الأحدث على الشمال
				var at := Vector2(size.x / 2.0 + (i - 2) * 78.0, size.y / 2.0)
				var n: int = d.size() - 1 - i
				if n < 0:
					draw_arc(at, 28, 0, TAU, 40, Color(1, 1, 1, 0.18), 3.0, true)
					continue
				var r: int = int(d[n]) + 1
				draw_circle(at, 30, COL[r], true, -1.0, true)
				_text(at + Vector2(0, 7), ["خسر", "تعادل", "فاز"][r], 60, 17, Color("#10131f"))
		"bars": # [[اسم المهارة، يمين، شمال]]
			var mid := size.x / 2.0
			var step: float = size.y / maxf(1.0, d.size())
			for i in d.size():
				var y: float = step * i + step / 2.0
				var e: Array = d[i]
				_text(Vector2(mid, y - 6), e[0], 200, 16, Color("#c9d2e0"))
				var room := mid - 50.0
				for k in 2:
					var s := -1.0 if k == 0 else 1.0
					var v := float(e[1 + k])
					var better: bool = v >= float(e[2 - k])
					var col := Color("#2ff0a8") if better else Color("#6f7fa8")
					var w := room * clampf(v / 99.0, 0.0, 1.0)
					draw_rect(Rect2(mid - room if s < 0 else mid, y, room, 9), Color(1, 1, 1, 0.08))
					draw_rect(Rect2(mid - w if s < 0 else mid, y, w, 9), col)
					_text(Vector2(mid + s * (room + 24), y + 11), str(int(v)), 44, 20, col)
				draw_rect(Rect2(mid - 1, y - 2, 2, 13), Color.WHITE)
		"medal": # [الاسم، وصلت لكام، المطلوب]
			var done: bool = d[1] >= d[2]
			var at := Vector2(size.x / 2.0, 46)
			var gold := Color("#ffc857")
			for s in [-1.0, 1.0]: # شريط الميدالية
				draw_colored_polygon(PackedVector2Array([at + Vector2(s * 6, -40), at + Vector2(s * 24, -40), at + Vector2(s * 10, -6), at + Vector2(-s * 6, -6)]),
					(Color("#e0455a") if s < 0 else Color("#3d7bff")) if done else Color("#39415a"))
			draw_circle(at + Vector2(0, 6), 30, Color("#b98218") if done else Color("#262d45"), true, -1.0, true)
			draw_circle(at + Vector2(0, 6), 24, gold if done else Color("#343c58"), true, -1.0, true)
			draw_arc(at + Vector2(0, 6), 34, -PI / 2, -PI / 2 + TAU * clampf(float(d[1]) / float(d[2]), 0.001, 1.0), 48, gold if done else Color("#2ff0a8"), 4.0, true)
			var star := PackedVector2Array()
			for i in 10:
				var rad := 15.0 if i % 2 == 0 else 6.5
				star.append(at + Vector2(0, 6) + Vector2.from_angle(-PI / 2 + i * PI / 5.0) * rad)
			draw_colored_polygon(star, Color.WHITE if done else Color("#6f7899"))
			_text(Vector2(at.x, 104), d[0], size.x, 16, Color.WHITE if done else Color("#aab4d0"))
			_text(Vector2(at.x, 124), "%d / %d" % [mini(d[1], d[2]), d[2]], size.x, 15, gold if done else Color("#6f7fa8"))
		"pitch": # Extras.stars()
			var h := size.y
			for i in 8:
				draw_rect(Rect2(0, h * i / 8.0, size.x, h / 8.0 + 1), Color("#1c7a3c") if i % 2 else Color("#218a45"))
			var line := Color(1, 1, 1, 0.45)
			draw_rect(Rect2(8, 8, size.x - 16, h - 16), line, false, 2.0)
			draw_line(Vector2(8, h / 2.0), Vector2(size.x - 8, h / 2.0), line, 2.0)
			draw_arc(Vector2(size.x / 2.0, h / 2.0), 60, 0, TAU, 48, line, 2.0, true)
			for y in [8.0, h - 80.0]:
				draw_rect(Rect2(size.x / 2.0 - 140, y, 280, 72), line, false, 2.0)
			var rows := {"GK": h - 62.0, "DF": h - 188.0, "MF": h - 342.0, "FW": 70.0}
			var seen := {}
			var total := {}
			for e in d:
				total[e[0].pos] = total.get(e[0].pos, 0) + 1
			for e in d:
				var p: Dictionary = e[0]
				var i: int = seen.get(p.pos, 0)
				seen[p.pos] = i + 1
				var at := Vector2(size.x * (i + 1) / (total[p.pos] + 1.0), rows[p.pos])
				var col := Color("#ffb020") if p.pos == "GK" else Color(str(e[2]))
				_shirt(at, 1.0, col, "")
				draw_circle(at + Vector2(30, -24), 17, Color("#10131f"), true, -1.0, true)
				draw_arc(at + Vector2(30, -24), 17, 0, TAU, 32, Color("#ffc857"), 2.0, true)
				_text(at + Vector2(30, -18), str(int(p.rating)), 34, 17, Color("#ffc857"))
				var name_: String = PreMatch.surname(str(p.name))
				var w := big.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 18
				draw_rect(Rect2(at.x - w / 2.0, at.y + 32, w, 24), Color(0.03, 0.05, 0.1, 0.85))
				_text(at + Vector2(0, 50), name_, w, 16)
		"shirt": # [لون، الاسم، الرقم]
			var at := Vector2(size.x / 2.0, size.y / 2.0)
			_shirt(at, 2.4, d[0], "")
			var ink := Color.WHITE if (d[0] as Color).get_luminance() < 0.65 else Color("#14213d")
			_text(at + Vector2(0, -22), str(d[1]), 130, 19, ink)
			_text(at + Vector2(0, 45), str(d[2]), 130, 64, ink)

func _shirt(at: Vector2, k: float, col: Color, _tag: String) -> void:
	var pts := PackedVector2Array()
	for v in [Vector2(-12, -27), Vector2(0, -21), Vector2(12, -27), Vector2(34, -18), Vector2(28, -2), Vector2(20, -6), Vector2(21, 28), Vector2(-21, 28), Vector2(-20, -6), Vector2(-28, -2), Vector2(-34, -18)]:
		pts.append(at + v * k)
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color(1, 1, 1, 0.8), 2.0, true)
