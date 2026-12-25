class_name Carousel
extends Control
## سلايدر كروت بالصور: اسحب يمين وشمال، واضغط الكارت اللي في النص

var items: Array = [] # {title, sub, art, color, cb}
var cards: Array[Control] = []
var pos := 0.0
var target := 0.0
var card_size := Vector2(430, 300)
var down := false
var start_x := 0.0
var start_pos := 0.0
var travel := 0.0
var key := ""
static var memory := {} # آخر كارت في كل قايمة

static func make(list: Array, size_v := Vector2(430, 300), name_key := "") -> Carousel:
	var c := Carousel.new()
	c.items = list
	c.card_size = size_v
	c.key = name_key
	c.custom_minimum_size.y = size_v.y + 34
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.clip_contents = true
	c.target = float(clampi(memory.get(name_key, 0), 0, list.size() - 1))
	c.pos = c.target
	return c

func _ready() -> void:
	for it in items:
		var card := Panel.new()
		card.size = card_size
		card.pivot_offset = card_size / 2
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.clip_contents = true
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(it.color).darkened(0.55)
		sb.set_corner_radius_all(26)
		card.add_theme_stylebox_override("panel", sb)
		card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		var img := TextureRect.new()
		img.texture = load("res://art/%s.jpg" % it.art)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		img.size = card_size
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(img)
		var shade := ColorRect.new()
		shade.color = Color(Color(it.color).darkened(0.72), 0.9)
		shade.position = Vector2(0, card_size.y - 86)
		shade.size = Vector2(card_size.x, 86)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(shade)
		var line := ColorRect.new()
		line.color = Color(it.color)
		line.position = shade.position
		line.size = Vector2(card_size.x, 5)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(line)
		var title := _text(it.title, 27, Color.WHITE, card_size.y - 78)
		title.add_theme_font_override("font", load("res://fonts/bold.tres"))
		card.add_child(title)
		card.add_child(_text(it.get("sub", ""), 16, Color(1, 1, 1, 0.75), card_size.y - 34))
		add_child(card)
		cards.append(card)

func _text(s: String, size_px: int, c: Color, y: float) -> Label:
	var l := Label.new()
	l.text = s
	l.position = Vector2(10, y)
	l.size = Vector2(card_size.x - 20, 36)
	l.clip_text = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", c)
	return l

func _step_x() -> float:
	return card_size.x * 0.86

func _process(delta: float) -> void:
	if not down:
		pos = lerpf(pos, target, minf(1.0, delta * 12.0))
	for i in cards.size():
		var d := float(i) - pos # العربي: اللي بعده على الشمال
		var k := clampf(1.0 - absf(d) * 0.18, 0.6, 1.0)
		cards[i].scale = Vector2(k, k)
		cards[i].position = Vector2(size.x / 2 - card_size.x / 2 - d * _step_x(), 4)
		cards[i].z_index = 10 - int(absf(d) * 2.0)
		cards[i].modulate = Color.WHITE.darkened(clampf(absf(d) * 0.4, 0.0, 0.6))
	queue_redraw()

func _draw() -> void:
	var n := items.size()
	var x := size.x / 2 + (n - 1) * 11.0
	for i in n:
		var on := roundi(pos) == i
		draw_circle(Vector2(x - i * 22.0, card_size.y + 20), 7.0 if on else 4.5, Color("#2ff0a8") if on else Color(1, 1, 1, 0.3))

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			down = true
			travel = 0.0
			start_x = e.position.x
			start_pos = pos
		elif down:
			down = false
			if travel < 14.0:
				_tap(e.position.x)
			else:
				var moved: float = pos - start_pos
				var goal := roundi(pos)
				if absf(moved) > 0.12 and absf(moved) < 0.5:
					goal = roundi(start_pos) + int(signf(moved))
				target = float(clampi(goal, 0, items.size() - 1))
				_remember()
		accept_event()
	elif e is InputEventMouseMotion and down:
		travel = maxf(travel, absf(e.position.x - start_x))
		pos = clampf(start_pos + (e.position.x - start_x) / _step_x(), -0.3, items.size() - 0.7)
		accept_event()

func _tap(x: float) -> void:
	var mid := size.x / 2
	var i := roundi(target)
	if absf(x - mid) <= card_size.x / 2:
		_remember()
		items[i].cb.call_deferred()
	else:
		target = float(clampi(i + (1 if x < mid else -1), 0, items.size() - 1))
		_remember()

func _remember() -> void:
	if key:
		memory[key] = roundi(target)
