class_name StarCard
extends Control
## كارت اللاعب: التقييم الكبير، المركز، الصورة، الاسم، والمهارات اللي بتأثر في الماتش فعلاً

var d := {}
var club := {}
var big: Font = load("res://fonts/bold.tres")
const W := 260.0
const H := 370.0

static func make(p: Dictionary, team: Dictionary, me := false) -> StarCard:
	var c := StarCard.new()
	c.d = p
	c.club = team
	c.custom_minimum_size = Vector2(W, H)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var face: Control
	if me: # نفس المجسم اللي اخترته
		face = Appearance.view(Color(team.color), false)
	else:
		face = Avatar.make(p.name, team.color, 150)
	c.add_child(face)
	face.position = Vector2(110, 24) if me else Vector2(92, 52)
	face.size = Vector2(146, 200) if me else Vector2(148, 148)
	if me: # لقطة من الوسط لفوق
		for cam in face.find_children("*", "Camera3D", true, false):
			cam.position = Vector3(0, 1.52, 2.35)
			cam.ready.connect(func(): cam.look_at(Vector3(0, 1.47, 0)))
	return c

## ذهبي للنجوم، بنفسجي للأساطير، فضي للأساسي، وبرونزي للناشئ
func tones() -> Array:
	var r := int(d.rating)
	if r >= 87:
		return [Color("#3b1466"), Color("#8a3ffc"), Color("#ffd86b")]
	if r >= 79:
		return [Color("#7a5510"), Color("#e9bc47"), Color("#2a1c02")]
	if r >= 71:
		return [Color("#56627a"), Color("#c9d2e0"), Color("#141c2c")]
	return [Color("#5c3418"), Color("#c2834e"), Color("#22100a")]

func _draw() -> void:
	var t := tones()
	var dark: Color = t[0]
	var light: Color = t[1]
	var ink: Color = t[2]
	var shape := PackedVector2Array([Vector2(20, 0), Vector2(W - 20, 0), Vector2(W, 26), Vector2(W, H - 56), Vector2(W / 2, H), Vector2(0, H - 56), Vector2(0, 26)])
	var shade := PackedVector2Array()
	for v in shape:
		shade.append(v + Vector2(5, 7))
	draw_colored_polygon(shade, Color(0, 0, 0, 0.35))
	var cols := PackedColorArray()
	for v in shape:
		cols.append(light.lerp(dark, clampf((v.x * 0.5 + v.y) / (H + W * 0.5) * 1.15, 0.0, 1.0)))
	draw_polygon(shape, cols)
	for i in 4: # خطوط لمعة مايلة
		var x := 40.0 + i * 52.0
		draw_line(Vector2(x + 70, 8), Vector2(x - 30, 210), Color(1, 1, 1, 0.07), 14.0)
	var rim := shape.duplicate()
	rim.append(shape[0])
	draw_polyline(rim, Color(1, 0.93, 0.66, 0.9), 3.0, true)
	draw_string(big, Vector2(14, 66), str(int(d.rating)), HORIZONTAL_ALIGNMENT_CENTER, 76, 52, ink)
	draw_string(big, Vector2(14, 92), Game.POS_AR.get(d.pos, d.pos), HORIZONTAL_ALIGNMENT_CENTER, 76, 16, ink)
	draw_rect(Rect2(30, 102, 44, 2), ink)
	draw_circle(Vector2(52, 128), 17, Color(str(club.color)), true, -1.0, true)
	draw_arc(Vector2(52, 128), 17, 0, TAU, 32, ink, 2.0, true)
	draw_string(big, Vector2(14, 168), "%d سنة" % int(d.get("age", 20)), HORIZONTAL_ALIGNMENT_CENTER, 76, 16, ink)
	draw_rect(Rect2(12, 226, W - 24, 34), Color(0.03, 0.04, 0.1, 0.82))
	var name_: String = str(d.name)
	var fs := 22
	while fs > 13 and big.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > W - 40:
		fs -= 1
	draw_string(big, Vector2(12, 250), name_, HORIZONTAL_ALIGNMENT_CENTER, W - 24, fs, Color.WHITE)
	var i := 0
	for a in Game.ATTRS:
		var at := Vector2(24.0 + (i % 2) * 112.0, 288.0 + (i / 2) * 27.0)
		var v := int(Game.stat(d, a[0]))
		draw_string(big, at, str(v), HORIZONTAL_ALIGNMENT_LEFT, 34, 21, ink)
		draw_string(big, at + Vector2(36, -1), a[1], HORIZONTAL_ALIGNMENT_LEFT, 74, 15, ink)
		i += 1
	draw_line(Vector2(W / 2 - 4, 270), Vector2(W / 2 - 4, 326), Color(ink, 0.5), 1.5)
