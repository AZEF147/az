class_name RefPanel
extends Control
## مهنة الحكم جوه الماتش: الحالات، لوحة القرار، الفيديو، وعدّاد القرارات

const CALLS := ["استمرار اللعب", "ركلة حرة", "ركلة حرة + إنذار", "ركلة حرة + طرد", "تسلل"]
const COLORS := ["#2ff0a8", "#52a8ff", "#ffd400", "#e8212e", "#ff8a3d"]
const CLUES := {
	"none": ["المدافع لمس الكورة الأول ومفيش احتكاك يذكر", "المهاجم رمى نفسه من غير ما حد يلمسه", "كتف في كتف والاتنين بيجروا على الكورة"],
	"foul": ["مسك الفانلة ووقّع اللاعب", "رجله خبطت رجل المنافس قبل ما توصل للكورة", "زقة في الضهر واللاعب بيستلم"],
	"yellow": ["تدخل متهور من ورا على الكاحل", "وقّف هجمة واعدة بشدّة متعمدة", "زحلقة عنيفة برجل مرفوعة شوية"],
	"red": ["دخل بسنان الجزمة في الركبة", "ضربة بالكوع في الوش من غير كورة", "ضرب المنافس برجله والكورة بعيدة"],
	"offside": ["المهاجم كان ورا آخر مدافع لحظة التمرير"],
	"level": ["المهاجم كان على خط واحد مع المدافع لحظة التمرير"]}
const VAGUE := ["فيه احتكاك، بس مش باين قد إيه", "اللاعب وقع ومش واضح السبب", "زحمة لاعيبة قدامك"]

var m: Node3D
var theme_src: Theme
var right := 0
var wrong := 0
var yellows := 0
var reds := 0
var var_left := 3
var anger := 20.0
var wait := 8.0 # لحد الحالة الجاية
var left := 0.0 # وقت القرار
var now := {} # الحالة المفتوحة
var box: VBoxContainer
var panel: PanelContainer
var stats: Label
var bar: ProgressBar
var clock_bar: ProgressBar
var clue: Label
var buttons: Array[Button] = []
var var_btn: Button
var toast: Label

func setup(match_node: Node3D) -> void:
	m = match_node
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := PanelContainer.new() # العدّاد فوق على اليمين
	s.add_theme_stylebox_override("panel", _sb(Color(0.03, 0.05, 0.1, 0.82), Color("#2ff0a8")))
	add_child(s)
	s.anchor_left = 1.0
	s.anchor_right = 1.0
	s.offset_left = -230
	s.offset_right = -12
	s.offset_top = 10
	var sv := VBoxContainer.new()
	s.add_child(sv)
	stats = _label(sv, "", 17, Color.WHITE)
	_label(sv, "غضب الجمهور", 14, Color("#aab4c8"))
	bar = _bar(sv, Color("#ff6f6f"))
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _sb(Color(0.03, 0.05, 0.11, 0.95), Color("#ffc857")))
	add_child(panel)
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -360
	panel.offset_right = -12
	panel.offset_top = 10
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	_label(box, "قرار الحكم", 26, Color("#ffc857"))
	clock_bar = _bar(box, Color("#ffc857"))
	clue = _label(box, "", 19, Color.WHITE)
	clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clue.custom_minimum_size = Vector2(330, 62)
	for i in CALLS.size():
		var b := _button(box, CALLS[i], Color(COLORS[i]))
		b.pressed.connect(func(): decide(i))
		buttons.append(b)
	var_btn = _button(box, "", Color("#9b5cff"))
	var_btn.pressed.connect(_video)
	panel.visible = false
	toast = _label(self, "", 30, Color.WHITE)
	toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.offset_top = 150
	toast.add_theme_constant_override("outline_size", 10)
	toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_refresh()

func _sb(bg: Color, edge: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(14)
	sb.border_color = edge
	sb.border_width_bottom = 3
	sb.set_content_margin_all(10)
	return sb

func _label(parent: Node, t: String, size_px: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", load("res://fonts/bold.tres"))
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l

func _bar(parent: Node, c: Color) -> ProgressBar:
	var p := ProgressBar.new()
	p.show_percentage = false
	p.custom_minimum_size.y = 8
	p.add_theme_stylebox_override("background", _sb(Color(1, 1, 1, 0.12), Color.TRANSPARENT))
	var f := StyleBoxFlat.new()
	f.bg_color = c
	f.set_corner_radius_all(4)
	p.add_theme_stylebox_override("fill", f)
	parent.add_child(p)
	return p

func _button(parent: Node, t: String, c: Color) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size.y = 52
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", load("res://fonts/bold.tres"))
	b.add_theme_font_size_override("font_size", 20)
	var idle := _sb(Color(0.1, 0.13, 0.22), c)
	idle.border_width_bottom = 0
	idle.border_width_right = 8
	b.add_theme_stylebox_override("normal", idle)
	b.add_theme_stylebox_override("hover", idle)
	b.add_theme_stylebox_override("pressed", _sb(c.darkened(0.35), c))
	parent.add_child(b)
	return b

func _refresh() -> void:
	stats.text = "قرارات صح  %d\nقرارات غلط  %d\nإنذارات  %d  •  طرد  %d" % [right, wrong, yellows, reds]
	bar.value = anger
	var_btn.text = "مراجعة الفيديو  (%d)" % var_left

## بيتنادى من الماتش كل إطار: حالات جديدة طول ما اللعب ماشي
func tick(delta: float) -> void:
	wait -= delta
	if wait > 0.0 or m.owner_p == null or m.owner_p.keeper:
		return
	var victim: Footballer = m.owner_p
	var bad: Footballer = null
	for p in m.team(1 - victim.side):
		if not p.keeper and (bad == null or p.position.distance_to(victim.position) < bad.position.distance_to(victim.position)):
			bad = p
	if bad and bad.position.distance_to(victim.position) < 3.0:
		var roll := randf()
		incident("none" if roll < 0.35 else ("foul" if roll < 0.68 else ("yellow" if roll < 0.9 else "red")), bad, victim)

func incident(kind: String, bad: Footballer, victim: Footballer) -> void:
	if not now.is_empty() or wait > 0.0 and kind != "offside":
		return
	var spot := victim.position
	var offside := kind == "offside" or kind == "level"
	if not offside:
		bad.position = victim.position + (bad.position - victim.position).limit_length(0.9)
		if kind == "none":
			victim.fall()
		else:
			bad.slide()
			victim.fall()
	var far: bool = m.referee.position.distance_to(spot) > 15.0
	now = {"kind": kind, "bad": bad, "victim": victim, "far": far,
		"truth": {"none": 0, "level": 0, "foul": 1, "yellow": 2, "red": 3, "offside": 4}[kind],
		"box": spot.x * m.dir(victim.side) > m.HL - 16.5 and absf(spot.z) < 20.16}
	for i in 5:
		var t: String = CALLS[i]
		if now.box and i in [1, 2, 3]:
			t = ["", "ركلة جزاء", "جزاء + إنذار", "جزاء + طرد"][i]
		buttons[i].text = t
		buttons[i].modulate = Color.WHITE
	var list: Array = CLUES[kind]
	clue.text = "إنت بعيد: " + VAGUE[randi() % VAGUE.size()] if far else list[randi() % list.size()]
	m._sfx("whistle")
	m.cam.position = spot + Vector3(0, 4.2, 10.0)
	m.cam.look_at(spot + Vector3(2.0, 0.8, 0))
	m.halted = true
	left = 12.0
	panel.visible = true
	stats.get_parent().get_parent().visible = false
	var_btn.disabled = var_left <= 0

func _video() -> void:
	if var_left <= 0 or now.is_empty():
		return
	var_left -= 1
	var_btn.disabled = true
	left = 12.0
	var list: Array = CLUES[now.kind]
	clue.text = "الفيديو: " + list[0 if now.kind in ["offside", "level"] else randi() % list.size()]
	_refresh()

func decide(call: int) -> void:
	if now.is_empty():
		return
	var truth: int = now.truth
	var ok := call == truth
	var home: bool = now.victim.side == 0
	if ok:
		right += 1
		anger = maxf(0.0, anger - 8.0)
		toast.text = "قرار صح"
		toast.add_theme_color_override("font_color", Color("#2ff0a8"))
	else:
		wrong += 1
		anger = minf(100.0, anger + (22.0 if home == (truth > call) else 12.0))
		toast.text = "قرار غلط! الصح: %s" % ("ركلة جزاء" if now.box and truth in [1, 2, 3] else CALLS[truth])
		toast.add_theme_color_override("font_color", Color("#ff6f6f"))
		m.say("الجمهور مش عاجبه القرار!" if anger > 45.0 else "القرار ده عليه علامة استفهام", true)
	var c := get_tree().create_timer(2.6)
	c.timeout.connect(func(): toast.text = "")
	var data: Dictionary = now
	now = {}
	panel.visible = false
	stats.get_parent().get_parent().visible = true
	wait = randf_range(6.0, 9.0)
	m.halted = false
	m.ref_apply(call, data.bad, data.victim)
	_refresh()

func count_card(red: bool) -> void:
	if red:
		reds += 1
	else:
		yellows += 1

func _process(delta: float) -> void:
	if now.is_empty():
		return
	left -= delta
	clock_bar.value = left / 12.0 * 100.0
	if left <= 0.0:
		decide(0)

func result() -> Dictionary:
	return {"right": right, "wrong": wrong, "yellows": yellows, "reds": reds, "anger": anger}
