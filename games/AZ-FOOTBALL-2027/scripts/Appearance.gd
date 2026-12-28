class_name Appearance
## اختيار شكلك قبل أي مسيرة: البشرة والشعر والتسريحة والدقن والطول والنضارة

const SKIN := ["#f1c6a2", "#e2ac82", "#cc9166", "#a9714a", "#80502f", "#5a3822"]
const SKIN_AR := ["فاتح جداً", "فاتح", "قمحي", "أسمر فاتح", "أسمر", "أسمر غامق"]
const HAIR := ["#14100e", "#3b2416", "#8a6428", "#c9a45c", "#8f8f94"]
const HAIR_AR := ["أسود", "بني", "كستنائي", "أشقر", "رمادي"]
const STYLE_AR := ["قصير", "كلاسيك", "تقيل", "كيرلي", "زيرو"]
const BEARD := [0.0, 0.35, 0.85]
const BEARD_AR := ["من غير", "خفيفة", "تقيلة"]
const HEIGHT := [0.93, 0.965, 1.0, 1.035, 1.07]
const HEIGHT_AR := ["165 سم", "170 سم", "175 سم", "183 سم", "190 سم"]
const ROWS := [["skin", "لون البشرة", SKIN_AR], ["style", "تسريحة الشعر", STYLE_AR], ["hair", "لون الشعر", HAIR_AR],
	["beard", "الدقن", BEARD_AR], ["height", "الطول", HEIGHT_AR]]

static func mine() -> Dictionary:
	return Game.settings.look

## مجسم واقف بشكلك (للقايمة ولشاشة الاختيار)
static func view(shirt: Color, suit: bool) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_2X
	box.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#aab4e8")
	env.ambient_light_energy = 0.65
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 25, 0)
	root.add_child(sun)
	var p := Footballer.new()
	p.data = {"name": "", "look": mine()}
	p.build(shirt, Color("#15171f") if suit else Color("#f2f2f2"), suit)
	p.rotation.y = -PI / 2
	if suit:
		p.tie(Color("#c81e2e"))
	root.add_child(p)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 1.15, 4.1)
	root.add_child(cam)
	cam.ready.connect(func(): cam.look_at(Vector3(0, 0.98, 0)))
	var clock := Timer.new()
	clock.wait_time = 0.033
	clock.autostart = true
	var t := [0.0]
	clock.timeout.connect(func():
		t[0] += 0.033
		p.idle(t[0], false)
		p.rotation.y = -PI / 2 + sin(t[0] * 0.6) * 0.45)
	box.add_child(clock)
	return box

static func page(ui, suit: bool, next: Callable, back: Callable) -> void:
	ui.screen("اختار شكلك", "تقدر تغيّره في أي وقت من القايمة الرئيسية")
	var row: HBoxContainer = ui.hbox(ui.box)
	var holder: VBoxContainer = ui.card(row)
	var fig := {"node": view(Color("#1b2233") if suit else Color("#d81f45"), suit)}
	fig.node.custom_minimum_size = Vector2(340, 440)
	holder.add_child(fig.node)
	var v: VBoxContainer = ui.card(row)
	v.get_parent().size_flags_stretch_ratio = 2.0
	var look: Dictionary = mine()
	var redraw := func():
		var old: Control = fig.node
		var fresh := view(Color("#1b2233") if suit else Color("#d81f45"), suit)
		fresh.custom_minimum_size = old.custom_minimum_size
		holder.add_child(fresh)
		old.queue_free()
		fig.node = fresh
	for r in ROWS:
		var key: String = r[0]
		var names: Array = r[2]
		var line: HBoxContainer = ui.hbox(v)
		var title: Label = ui.label(line, r[1], 20, ui.MUTED, false)
		title.custom_minimum_size.x = 170
		var value := {}
		var step := func(d: int):
			look[key] = posmod(int(look[key]) + d, names.size())
			value.label.text = names[look[key]]
			redraw.call()
		ui.button("›", func(): step.call(-1), line).custom_minimum_size.y = 50
		value.label = ui.label(line, names[clampi(int(look[key]), 0, names.size() - 1)], 22, Color.WHITE, false)
		value.label.custom_minimum_size.x = 170
		ui.button("‹", func(): step.call(1), line).custom_minimum_size.y = 50
	var g: Button = ui.button("", func(): pass, v)
	var glasses := func(): g.text = "النضارة: %s" % ("لابس" if look.glasses else "من غير")
	glasses.call()
	g.pressed.connect(func():
		look.glasses = not look.glasses
		glasses.call()
		redraw.call())
	ui.primary(ui.button("تمام، ابدأ", func():
		Game.save_settings()
		next.call(), v))
	ui.button("رجوع", back, v)
