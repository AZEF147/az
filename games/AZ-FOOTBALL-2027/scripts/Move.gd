class_name Move
extends RefCounted
## انتقال النادي: خروج من مبنى النادي القديم بالشنطة، واستقبال رئيس النادي الجديد

## لاعب انضم أو مشي من فريقك: مشهد واحد لكل صفقة
static var who := ""

static func players(ui: Node, done: Callable) -> bool:
	var list: Array = Game.career.get("walks", [])
	if list.is_empty() or Game.career.get("role", "") != "manager":
		return false
	var w: Dictionary = list.pop_front()
	Game.career.walks = list
	Game.save()
	who = str(w.name)
	var club: Dictionary = Game.my_club()
	var arrive: bool = w["in"]
	var v: VBoxContainer = ui.scene_screen("welcome" if arrive else "leave", Color(club.color), "صفقة جديدة" if arrive else "وداع لاعب")
	ui.label(v, ("%s وصل %s ورئيس النادي بيستقبله." if arrive else "%s بيودع %s وخارج بشنطته.") % [who, club.name], 24, ui.GOLD)
	ui.button("تمام", func():
		who = ""
		done.call(), v).custom_minimum_size.y = 52
	return true

static func leaving(sc) -> bool:
	return sc.kind == "leave"

static func stage(sc) -> void:
	var name: String = str(Game.career.get("presented", "")) if leaving(sc) and who == "" else str(Game.my_club().name)
	var main: Color = sc.accent
	var root: Node3D = sc.root
	var glass := Color("#3f6f8f")
	sc.box(Vector3(30, 0.1, 20), Vector3(0, -0.05, 0), Color("#4c515b")) # الرصيف
	sc.box(Vector3(2.0, 0.02, 8), Vector3(0, 0.01, 1.0), main.darkened(0.2)) # سجادة بلون النادي
	sc.box(Vector3(14, 6.0, 0.4), Vector3(0, 3.0, -3.6), Color("#8f897e"))
	sc.box(Vector3(14.2, 0.9, 0.6), Vector3(0, 4.15, -3.4), main)
	for x in [-5.2, -3.4, 3.4, 5.2]:
		for y in [1.5, 3.0, 5.2]:
			sc.box(Vector3(1.3, 0.9, 0.05), Vector3(x, y, -3.37), glass)
	sc.box(Vector3(2.5, 2.9, 0.02), Vector3(0, 1.45, -3.385), Color("#0f141c")) # جوه المبنى
	var doors := []
	for x in [-0.62, 0.62]: # ضلفتين بيفتحوا ويقفلوا
		doors.append(sc.box(Vector3(1.22, 2.75, 0.04), Vector3(x, 1.4, -3.05), glass.darkened(0.25)))
	sc.set_meta("doors", doors)
	sc.set_meta("start", sc.t)
	for x in [-1.95, 1.95]:
		sc.box(Vector3(1.4, 3.3, 0.1), Vector3(x, 1.65, -2.98), Color("#77726a"))
	sc.box(Vector3(4.2, 0.22, 1.2), Vector3(0, 3.35, -2.9), Color("#77726a"))
	sc.label3(name, Vector3(0, 4.15, -3.05), minf(0.006, 4.2 / maxf(1.0, name.length() * 34.0)))
	var me: Footballer
	var look: Dictionary = {} if who else Game.settings.look
	var athlete: bool = who != "" or Game.career.get("role", "") == "player"
	var top := main.darkened(0.15) if athlete else Color("#23262e")
	var legs := Color("#14161c") if athlete else Color("#181a20")
	if leaving(sc):
		me = sc.person(top, legs, Vector3(0, 0, -3.22), Vector3(0.05, 0, 1), false, look, not athlete)
		sc.walk_to = Vector3.INF # يستنى الباب يفتح
	else:
		me = sc.person(top, legs, Vector3(2.6, 0, 1.6), Vector3(-1, 0, -0.2), false, look, not athlete)
		var boss: Footballer = sc.person(Color("#101a33"), Color("#0c1226"), Vector3(-0.3, 0, -3.22), Vector3(0, 0, 1), false, {}, true) # بيخرج من الباب
		sc.walk_to = Vector3(0.45, 0, 0.5)
		sc.set_meta("boss", boss)
		sc.label3("رئيس النادي", Vector3(-0.75, 2.12, 0.25), 0.0024, Color("#ffe08a"))
	sc.walker = me
	var bag := Node3D.new()
	root.add_child(bag)
	for part in [[Vector3(0.5, 0.3, 0.2), Vector3(0, -0.2, 0), Color("#3a2416")], [Vector3(0.2, 0.05, 0.05), Vector3(0, -0.02, 0), Color("#1c110a")], [Vector3(0.52, 0.04, 0.22), Vector3(0, -0.13, 0), main]]:
		var mesh := BoxMesh.new()
		mesh.size = part[0]
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = Footballer.mat(part[2])
		mi.position = part[1]
		bag.add_child(mi)
	sc.set_meta("bag", bag)
	sc.cam.fov = 40
	sc.cam.position = Vector3(0, 1.9, 8.2)
	sc.cam.look_at(Vector3(0, 1.25, -0.6))

## كل فريم: الشنطة في إيده، ولما يوصل يسلم على الرئيس
static func pose(sc) -> void:
	var me: Footballer = sc.walker
	var bag: Node3D = sc.get_meta("bag")
	bag.global_position = me._hands[0].global_position
	bag.rotation.y = me.rotation.y
	var since: float = sc.t - float(sc.get_meta("start"))
	var open := smoothstep(0.3, 1.1, since)
	if leaving(sc):
		if since > 1.0 and since < 1.2:
			sc.walk_to = Vector3(0.35, 0, 1.4)
		open *= 1.0 - smoothstep(-1.4, -0.4, me.position.z)
	else:
		open *= 1.0 - smoothstep(2.6, 3.4, since)
	var doors: Array = sc.get_meta("doors")
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		doors[i].position.x = s * lerpf(0.62, 1.9, open)
	if sc.has_meta("boss") and since > 0.9:
		var host: Footballer = sc.get_meta("boss")
		var goal := Vector3(-0.45, 0, 0.3)
		var gap := goal - host.position
		host.vel = gap.normalized() * minf(1.6, gap.length() * 3.0) if gap.length() > 0.06 else Vector3.ZERO
		host.position += host.vel * sc.get_process_delta_time()
		if host.vel.length() > 0.2:
			host.facing = host.vel.normalized()
		host.animate(sc.get_process_delta_time())
	if sc.has_meta("boss") and me.position.distance_to(sc.walk_to) < 0.12 and sc.get_meta("boss").vel.length() < 0.1 and since > 2.0:
		var boss: Footballer = sc.get_meta("boss")
		me.facing = (boss.position - me.position).normalized()
		boss.facing = -me.facing
		var shake := sin(sc.t * 9.0) * 0.09
		for p in [me, boss]:
			p.rotation.y = atan2(-p.facing.z, p.facing.x)
			p._arms[1].rotation = Vector3(0, 0, 0.75 + shake)
			p._elbows[1].rotation = Vector3(0, 0, 0.5)

## يعرض الخروج (لو كان له نادي) وبعده الاستقبال
static func play(ui: Node, done: Callable) -> void:
	var old: String = str(Game.career.get("presented", ""))
	var club: Dictionary = Game.my_club()
	Move.who = ""
	var person: String = Game.me().name if Game.career.role == "player" else "الكوتش"
	var welcome := func():
		var v: VBoxContainer = ui.scene_screen("welcome", Color(club.color), "أهلاً بيك")
		ui.label(v, "رئيس %s بيستقبل %s بنفسه." % [club.name, person], 25, ui.GOLD)
		ui.button("ادخل النادي", done, v).custom_minimum_size.y = 52
	var athlete: bool = Game.career.role == "player"
	if old == "" or old == str(club.name):
		(done if athlete else welcome).call()
		return
	var colour := Color("#33405a")
	for l in Game.world.leagues:
		for c in l.clubs:
			if c.name == old:
				colour = Color(c.color)
	var v: VBoxContainer = ui.scene_screen("leave", colour, "وداعاً %s" % old)
	ui.label(v, "%s خرج من مبنى %s بشنطته لآخر مرة." % [person, old], 25, ui.GOLD)
	ui.button("على النادي الجديد", done if athlete else welcome, v).custom_minimum_size.y = 52
