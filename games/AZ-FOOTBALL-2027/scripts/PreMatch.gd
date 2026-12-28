class_name PreMatch
extends Control
## لوحة بداية المباراة: شعار كل فريق وتشكيلته مرسومة على ملعب

static func surname(n: String) -> String:
	var w: PackedStringArray = n.split(" ", false)
	if w.size() < 2:
		return n
	var last := w[w.size() - 1]
	return (w[w.size() - 2] + " " + last) if w[w.size() - 2].to_lower() in ["de", "van", "el", "al", "da", "le", "di"] else last

static func make(cfg: Dictionary, squads: Array) -> PreMatch:
	var p := PreMatch.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var veil := ColorRect.new()
	veil.color = Color(0.02, 0.03, 0.08, 0.82)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(veil)
	var board := Board.new()
	board.cfg = cfg
	board.squads = squads
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(board)
	var view: Vector2 = Engine.get_main_loop().root.get_visible_rect().size
	for side in 2:
		var team: Dictionary = cfg.teams[side]
		var c := Crest.make(team.name, team.color, 76)
		c.position = Vector2(28 if side == 0 else view.x - 104, 14)
		p.add_child(c)
	for side in 2:
		var who := Label.new()
		who.text = "المدير الفني: %s" % Game.coach_of(str(cfg.teams[side].name))
		if side == int(cfg.get("human", 0)) and cfg.get("manager", false):
			who.text = "المدير الفني: أنت"
		who.add_theme_font_size_override("font_size", 16)
		who.add_theme_color_override("font_color", Color("#c8ff2e"))
		who.size = Vector2(360, 24)
		who.position = Vector2(28 if side == 0 else view.x - 388, view.y - 30)
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		p.add_child(who)
	board.modulate.a = 0.0
	board.ready.connect(func(): board.create_tween().tween_property(board, "modulate:a", 1.0, 0.35))
	return p

class Board extends Control:
	var cfg := {}
	var squads := []
	var t := 0.0
	var bold: Font = load("res://fonts/bold.tres")
	var font: Font = load("res://fonts/ui.tres")

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _text(f: Font, s: String, center: Vector2, w: float, fs: int, c: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
		var x := center.x - w / 2.0 if align == HORIZONTAL_ALIGNMENT_CENTER else (center.x if align == HORIZONTAL_ALIGNMENT_LEFT else center.x - w)
		var size_ := fs
		while size_ > 9 and f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x > w:
			size_ -= 1
		draw_string(f, Vector2(x, center.y + size_ * 0.36), s, align, w, size_, c)

	func _draw() -> void:
		var half := size.x / 2.0
		for side in 2:
			var team: Dictionary = cfg.teams[side]
			var col := Color(team.color)
			var x0 := 16.0 if side == 0 else half + 8.0
			var w := half - 24.0
			var total := 0.0
			for d in squads[side]:
				total += float(d.rating)
			var avg := roundi(total / maxi(1, squads[side].size()))
			# الترويسة
			draw_rect(Rect2(x0, 10, w, 84), Color(0.06, 0.08, 0.18, 0.95))
			draw_rect(Rect2(x0, 90, w, 4), col)
			var tx := x0 + 100.0 if side == 0 else x0 + w - 100.0
			var al := HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			_text(bold, team.name, Vector2(tx, 38), w - 190.0, 27, Color.WHITE, al)
			_text(font, "الخطة %s" % team.get("formation", "4-4-2"), Vector2(tx, 70), w - 190.0, 17, Color("#c8ff2e"), al)
			var rx := x0 + w - 48.0 if side == 0 else x0 + 48.0
			draw_circle(Vector2(rx, 52), 30, Color("#c8ff2e"), true, -1.0, true)
			_text(bold, str(avg), Vector2(rx, 52), 56, 26, Color("#0a0a14"))
			# الملعب
			var r := Rect2(x0, 102, w, size.y - 102 - 90)
			draw_rect(r, Color("#14532d"))
			for i in 8:
				if i % 2 == 0:
					draw_rect(Rect2(r.position.x, r.position.y + r.size.y * i / 8.0, r.size.x, r.size.y / 8.0), Color("#17602f"))
			var line := Color(1, 1, 1, 0.35)
			draw_rect(r.grow(-8), line, false, 2.0)
			draw_arc(Vector2(r.get_center().x, r.position.y + 8), r.size.x * 0.12, 0.0, PI, 32, line, 2.0, true)
			var by := r.end.y - 8.0
			draw_rect(Rect2(r.get_center().x - r.size.x * 0.22, by - r.size.y * 0.16, r.size.x * 0.44, r.size.y * 0.16), line, false, 2.0)
			var subs: Array = team.get("squad", []).slice(11, 18).map(func(p): return PreMatch.surname(p.name))
			if not subs.is_empty():
				_text(font, "البدلاء: " + "  •  ".join(subs), Vector2(x0 + w / 2.0, r.end.y + 16), w - 8, 15, Color("#cfd6ea"))
			# اللاعيبة: الحارس تحت والهجوم فوق
			var f: Array = Game.FORMATIONS.get(team.get("formation", "4-4-2"), [4, 4, 2])
			var spots := [Vector2(0.5, 0.9)]
			var ys := [0.68, 0.43, 0.17]
			for k in 3:
				var n: int = f[k]
				for i in n:
					var u := 0.5 if n == 1 else lerpf(0.11, 0.89, float(i) / (n - 1))
					if n == 2:
						u = 0.33 if i == 0 else 0.67
					spots.append(Vector2(u, ys[k] + (0.025 if n > 2 and (i == 0 or i == n - 1) else 0.0) * -1.0))
			for i in mini(spots.size(), squads[side].size()):
				var d: Dictionary = squads[side][i]
				var pop := clampf(t * 4.0 - i * 0.22, 0.0, 1.0)
				if pop <= 0.08: # صغير جداً = مضلع فاسد
					continue
				var at := r.position + Vector2(spots[i].x, spots[i].y) * r.size + Vector2(0, (1.0 - pop) * 24.0)
				var shirt := Color("#c7f000") if i == 0 else col
				var ink := Color("#10122a") if shirt.get_luminance() > 0.55 else Color.WHITE
				var sh := PackedVector2Array()
				for q in [Vector2(-13, -24), Vector2(-5, -27), Vector2(5, -27), Vector2(13, -24), Vector2(27, -14), Vector2(20, -3), Vector2(15, -7), Vector2(15, 18), Vector2(-15, 18), Vector2(-15, -7), Vector2(-20, -3), Vector2(-27, -14)]:
					sh.append(at + q * pop)
				draw_colored_polygon(sh, shirt)
				sh.append(sh[0])
				draw_polyline(sh, Color(1, 1, 1, 0.75), 1.5, true)
				_text(bold, str(Stadium.NUMBERS[i]), at + Vector2(0, -4), 30, 18, ink)
				var nw := minf(128.0, r.size.x / 4.4)
				draw_rect(Rect2(at.x - nw / 2.0, at.y + 22, nw, 22), Color(0.02, 0.03, 0.08, 0.88))
				_text(font, PreMatch.surname(d.name), at + Vector2(0, 33), nw - 6, 15, Color("#ffd54a") if d.has("me") else Color.WHITE)
				draw_rect(Rect2(at.x + 17, at.y - 34, 30, 18), Color("#c8ff2e") if int(d.rating) >= 80 else (Color("#ffd54a") if int(d.rating) >= 70 else Color("#cfd6ea")))
				_text(bold, str(int(d.rating)), at + Vector2(32, -25), 28, 13, Color("#0a0a14"))
