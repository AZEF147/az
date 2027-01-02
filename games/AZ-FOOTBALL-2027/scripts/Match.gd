extends Node3D
## محرك المباراة: 11 ضد 11

signal finished(score: Array, my_goals: int)

const HL := 52.5
const HW := 34.0
const GOAL_HW := 3.66
const GOAL_H := 2.44

var cfg := {} # teams:[{name,color,squad,formation,tactic}], human, lock, minutes
var players: Array[Footballer] = []
var ball: MeshInstance3D
var shadow: MeshInstance3D
var bvel := Vector3.ZERO
var owner_p: Footballer = null
var last_touch: Footballer = null
var active: Footballer = null
var receiver: Footballer = null
var shots := 0
var passes := 0
var completed := 0
var shield := 0.0
var fouls := [0, 0]
var poss := [0.0, 0.0]
var history: Array = []
var replay: Array = []
var replay_i := 0.0
var after_replay := -1
var name_tag: Label3D
var radar: Control
var sounds := {}
var intro_t := 0.0
var celeb_t := 0.0
var scorer: Footballer
var talk_at := 0
var comm: Label
var comm_t := 0.0
var weather := 0 # 0 نهار، 1 ليل، 2 مطر، 3 غروب
var late_said := false
var curl := 0.0
var bug: Control
var drill_left := 0
var drill_t := -1.0
var skill_cd := 0.0
var curl_dir := Vector3.ZERO
var spin := 0.0 # لف الكرة حوالين محورها الرأسي (rad/s مؤثرة) — تأثير ماجنوس
var score := [0, 0]
var sp := {} # الكرة الثابتة الجارية
var shot_live := false
var shot_t := 0.0
var keeper_tried := false
var keeper_read := [false, false] # الحارس قرر يرتمي في التسديدة دي
var nets: Array[ShaderMaterial] = []
var net_t := 10.0
var net_armed := true
var net_prev := Vector3.ZERO
var corner_t := 0.0 # الكاميرا على المنطقة بعد الركنية
var corner_side := 0
var corner_from := Vector3.ZERO
var corner_mark: MeshInstance3D
var cross_t := 0.0
var cross_side := 0
var saves := 0
var on_target := 0
var corners := [0, 0]
var referee: Footballer
var card_mesh: MeshInstance3D
var card_t := 0.0
var ref_panel: RefPanel # مهنة الحكم
var sub_minute := -1.0 # دقيقة خروج لاعبي
var injured_games := 0
var my_goals := 0
var line_up: Touchline
var sim_speed := 1
var goal_log: Array = [] # [الجانب، الهداف، صانع الهدف]
var assist_by: Array = ["", ""]
var rating_pts := {}
var used_subs: Array = []
var events: Array = [] # [الدقيقة، الجانب، النوع، الاسم] للكروت والتبديلات
# إحصائيات تقرير المباراة (لكل فريق)
const HEAT_W := 24
const HEAT_H := 15
var shot_n := [0, 0]
var target_n := [0, 0]
var save_n := [0, 0]
var pass_n := [0, 0]
var off_n := [0, 0]
var appeared := {} # الاسم -> الجانب
var yellow_n := [0, 0]
var red_n := [0, 0]
var my_cards := 0
var prematch: PreMatch
var net: NetSync
var versus := false # لاعبين ضد بعض
var active2: Footballer = null
var marker2: MeshInstance3D
var skill_cd2 := 0.0
var heat: Array = []
var heat_t := 0.0
var offside_line: MeshInstance3D
var offside_t := 0.0
var clock := 0.0
var pause_t := 1.5
var kickoff_side := 0
var half := 1
var done := false
var cam: Camera3D
var crowd_mat: ShaderMaterial
var coaches: Coaches
var hud: CanvasLayer
var lbl_msg: Label
var lbl_name: Label
var marker: MeshInstance3D
var arrow: MeshInstance3D
var trail: Array[MeshInstance3D] = []
var trail_at: Array[Vector3] = []
var play_t := 0.0 # وقت اللعب، علشان الجري من غير كرة ما يبقاش كله مع بعض
var pad: Control

func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Engine.max_fps = 30
	Voice.stop()

func _ready() -> void:
	Engine.max_fps = 30 if Game.lite_level() >= 3 else 60
	if not cfg.get("auto", false) and not cfg.has("net") and not cfg.get("drill", false):
		Engine.time_scale = float(Game.settings.get("speed", 1.0))
	var pick := int(Game.settings.get("weather", -1))
	weather = cfg.get("weather", pick if pick >= 0 else [1, 1, 1, 0, 2, 3][randi() % 6]) # الأغلب ليلي بالكشافات
	_build_world()
	_build_weather(get_child(0).environment)
	if cfg.has("seed"):
		seed(cfg.seed) # نفس أشكال اللاعيبة عند الاتنين
	_build_teams()
	randomize()
	for i in players.size():
		players[i].set_meta("pid", i)
	_build_referee()
	if not cfg.get("drill", false):
		coaches = Coaches.new()
		add_child(coaches)
		coaches.setup(self)
	_build_hud()
	_build_audio()
	if cfg.get("ref", false):
		pad.off_keys = ["pass", "through", "lob", "shoot", "r2", "switch"]
		line_up.visible = false
		ref_panel = RefPanel.new()
		hud.add_child(ref_panel)
		ref_panel.setup(self)
	if cfg.has("net"):
		versus = true
		net = NetSync.new()
		add_child(net)
		net.setup(self, cfg.link, cfg.net == "host")
	if cfg.has("start_clock"):
		clock = cfg.start_clock
		half = 2
		for p in players:
			p.home.x = -p.home.x
		score = cfg.start_score.duplicate()
	if cfg.get("drill", false):
		for p in players.duplicate():
			if not (p == locked() or (p.side == 1 and p.keeper)):
				players.erase(p)
				p.queue_free()
		drill_left = 5
		pad.off_keys = ["pass", "through", "lob", "switch"]
		clock = 0.0
		_drill_reset()
	else:
		kickoff(0)
	_bake_still()
	_build_blobs()
	_sfx("whistle")
	if not cfg.has("start_clock") and not cfg.get("drill", false):
		intro_t = 4.5
		if cfg.get("lineups", false):
			intro_t = 8.0
			intro_t += WALK
			prematch = PreMatch.make(cfg, [0, 1].map(func(s): return team(s).map(func(p): return p.data)))
			hud.add_child(prematch)
		else:
			intro_t = WALK
		_walkout_setup()
		lbl_msg.text = "%s  ×  %s\n%s • %s" % [cfg.teams[0].name, cfg.teams[1].name, Grounds.of(cfg.teams[0].name), ["أجواء مشمسة", "مباراة ليلية", "تحت المطر", "وقت الغروب"][weather]]
	if cfg.get("derby", false):
		say(line(["مباراة قمة! المدرجات مولعة", "أجواء ولا أروع، والمدرجات على آخرها!", "سيداتي سادتي، الليلة ليلة كورة!"]))

# ---------- دخلة الفريقين ----------
const WALK := 7.5 # مدة الدخلة: طابور من النفق، تحية، وبعدين كل واحد لمكانه
var _spots := [] # [اللاعب، مكانه وقت ضربة البداية، اتجاهه، مكانه في الطابور]

func _walkout_setup() -> void:
	_spots.clear()
	for side in 2:
		var list: Array = team(side)
		for i in list.size():
			var p: Footballer = list[i]
			var line := Vector3((-1.0 if side == 0 else 1.0) * (1.6 + i * 1.45), 0, 6.0)
			_spots.append([p, p.position, p.facing, line])
			p.position = line + Vector3(0, 0, -16.0 - i * 0.55)
			p.facing = Vector3(0, 0, 1)

func _walkout(delta: float) -> void:
	if _spots.is_empty():
		return
	var el := WALK - intro_t # سالب طول ما لوحة التشكيلة ظاهرة
	for s in _spots:
		var p: Footballer = s[0]
		var goal: Vector3 = p.position
		var speed := 0.0
		if el >= 0.0 and el < 5.0:
			goal = s[3]
			speed = 4.6
		elif el >= 5.0:
			goal = s[1]
			speed = maxf(5.5, p.position.distance_to(goal) / maxf(0.2, intro_t))
		var was := p.position
		p.position = p.position.move_toward(goal, speed * delta)
		p.vel = (p.position - was) / maxf(delta, 0.001)
		if p.vel.length() > 0.4:
			p.facing = p.vel.normalized()
		elif el >= 0.0 and el < 5.0:
			p.facing = Vector3(0, 0, 1)
			if el > 3.6:
				p.hold_one = 0.1 if p == team(p.side)[-1] else 0.0 # الكابتن يرفع إيده للجمهور

func _walkout_end() -> void:
	for s in _spots:
		var p: Footballer = s[0]
		p.position = s[1]
		p.facing = s[2]
		p.vel = Vector3.ZERO
		p.hold_one = 0.0
	_spots.clear()

## لقطة الدخلة: كاميرا واطية بتعدي على الطابور وبعدين بتطلع لمكانها
func _walkout_cam() -> void:
	var el := clampf(WALK - intro_t, 0.0, WALK)
	var a := clampf(el / 5.0, 0.0, 1.0)
	var out := smoothstep(5.0, WALK, el)
	var low := Vector3(lerpf(-13.0, 11.0, a), 2.3, 17.0)
	cam.position = low.lerp(Vector3(8.0, 16.0, 34.0), out)
	cam.look_at(Vector3(lerpf(-9.0, 7.0, a), 1.1, 5.0).lerp(Vector3(0, 1.0, 0), out))

func _drill_reset() -> void:
	drill_t = -1.0
	receiver = null
	curl = 0.0
	bvel = Vector3.ZERO
	var me_p := locked()
	for p in players:
		p.vel = Vector3.ZERO
		if p.keeper:
			p.position = Vector3(HL - 1.5, 0, 0)
			p.facing = Vector3.LEFT
			p.cooldown = 0.0
	me_p.position = Vector3(HL - randf_range(18.0, 26.0), 0, randf_range(-12.0, 12.0))
	me_p.facing = Vector3.RIGHT
	owner_p = me_p
	ball.position = me_p.position + Vector3(0.55, 0.16, 0)
	bug.note = "تمرين التسديد %d/5  •  أهداف %d" % [6 - drill_left, score[0]]
	pause_t = 0.6

func _drill_step(delta: float) -> void:
	if drill_t < 0.0:
		return
	drill_t -= delta
	var scored: bool = absf(ball.position.z) < GOAL_HW and ball.position.x > HL and ball.position.y < GOAL_H
	var over: bool = scored or ball.position.x > HL or absf(ball.position.z) > HW or (owner_p != null and owner_p.keeper) or drill_t <= 0.0
	if not over:
		return
	if scored:
		score[0] += 1
		Stadium.score(self, score[0], score[1])
		my_goals += 1
		_sfx("goal")
		lbl_msg.text = "جووول!"
	else:
		lbl_msg.text = "ضاعت"
	drill_left -= 1
	if drill_left <= 0:
		done = true
		bug.note = "انتهى التمرين  •  أهداف %d من 5" % score[0]
		await get_tree().create_timer(2.0).timeout
		finished.emit(score, my_goals)
		return
	_drill_reset()
	lbl_msg.text = ""

## جملة من كذا واحدة عشان المعلق ما يكررش نفسه
func line(options: Array) -> String:
	var fresh := options.filter(func(x): return x != _last_line)
	_last_line = (fresh if not fresh.is_empty() else options).pick_random()
	return _last_line

var _last_line := ""
var _quiet := 12.0

## كلام المعلق في الهدوء: النتيجة والاستحواذ ومين معاه الكورة
func _filler(delta: float) -> void:
	if net and not net.host or done or intro_t > 0.0 or replay.size() > 0 or pause_t > 0.0 or sim_speed > 1 or cfg.get("drill", false) or cfg.has("ref"):
		return
	_quiet -= delta
	if _quiet > 0.0 or Voice.busy():
		return
	_quiet = randf_range(14.0, 22.0)
	var a: String = cfg.teams[0].name
	var b: String = cfg.teams[1].name
	var lead: String = a if score[0] > score[1] else b
	var behind: String = b if score[0] > score[1] else a
	var pool: Array = []
	if score[0] == score[1]:
		pool = ["التعادل سيد الموقف بين %s و%s، وكل فريق بيدور على الثغرة" % [a, b], "%d - %d والماتش لسه مفتوح على كل الاحتمالات" % [score[0], score[1]],
			"صراع تكتيكي حقيقي، اللي هيغلط الأول هيدفع التمن"]
	else:
		pool = ["%s متقدم، و%s مطالب يتحرك" % [lead, behind], "%s بيدير الماتش بعقل، والنتيجة %d - %d" % [lead, maxi(score[0], score[1]), mini(score[0], score[1])],
			"%s محتاج هدف يرجعه للماتش" % behind]
	var total: float = maxf(poss[0] + poss[1], 0.1)
	if clock > 10.0:
		var top := 0 if poss[0] >= poss[1] else 1
		pool.append("الاستحواذ لصالح %s بنسبة %d في المية" % [cfg.teams[top].name, roundi(poss[top] / total * 100)])
	if owner_p:
		var n: String = owner_p.data.name
		pool.append_array(["الكرة مع %s، عينه على زمايله" % n, "%s بيهدي اللعب ويرتب الصفوف" % n, "شوفوا تحركات %s، لاعب بيعرف يفتح المساحات" % n])
	pool.append_array(["المدرجات مش ساكتة لحظة، أجواء تليق بمباراة كبيرة", "خط الوسط هو مفتاح الماتش النهارده", "إيقاع سريع، واللعيبة بتدي كل اللي عندها"])
	say(line(pool))

func say(t: String, urgent := false) -> void:
	if net:
		net.event("say", [t, urgent])
	if line_up:
		line_up.push(t, urgent)
	if not t.begins_with("اختار") and sim_speed == 1 and ff_to <= 0.0:
		Voice.speak(spoken(t), urgent)

## نفس الجملة بس بأسماء اللعيبة بالعربي
func spoken(t: String) -> String:
	for p in players:
		var n: String = p.data.name
		if t.contains(n):
			t = t.replace(n, call_name(p))
	return t

func call_name(p: Footballer) -> String:
	return Voice.arabic(p.data.name if p.data.has("me") else PreMatch.surname(p.data.name))

## تعليق على اللي معاه الكرة (صوت بس)
func _chatter(p: Footballer) -> void:
	var now := Time.get_ticks_msec()
	var me_p: bool = p.data.has("me")
	if sim_speed > 1 or done or now - talk_at < (1600 if me_p else 3800) or Voice.busy():
		return
	talk_at = now
	var n := call_name(p)
	var near_goal := p.position.x * dir(p.side) > HL - 24.0
	var lines: Array
	if near_goal:
		lines = ["%s على حدود المنطقة!", "فرصة خطيرة مع %s!", "%s قدام المرمى!"]
	elif me_p:
		lines = ["الكرة مع %s، والجماهير بتنادي عليه", "%s، النجم الصاعد!", "%s بيستلم بثقة"]
	elif p.keeper:
		lines = ["الحارس %s", "%s ماسك الكرة وبيهدي اللعب"]
	else:
		lines = ["%s", "الكرة مع %s", "%s بيبني الهجمة", "%s يستلم"]
	Voice.speak(lines[randi() % lines.size()] % n)

func _praise(who: String, pts: float) -> void:
	rating_pts[who] = rating_pts.get(who, 0.0) + pts

func man_of_match() -> String:
	var best := ""
	for n in rating_pts:
		if best == "" or rating_pts[n] > rating_pts[best]:
			best = n
	return best

func _build_weather(env: Environment) -> void:
	Fx.sky(env, weather)
	# النهار أهدى ودافي، من غير لون فاقع
	env.tonemap_exposure = [0.7, 0.9, 0.95, 0.8][clampi(weather, 0, 3)]
	if weather == 0:
		env.ambient_light_color = Color("#b4c4dc")
		env.ambient_light_energy = 0.6
		env.adjustment_saturation = 0.98
		sun.light_color = Color("#fff0d6")
		sun.light_energy = 0.95
	match weather:
		1:
			env.background_color = Color("#04060f")
			env.ambient_light_energy = 0.42
			sun.light_color = Color("#dfe8ff")
			sun.light_energy = 0.75
			var rim := DirectionalLight3D.new() # نور من ورا بيرسم حدود اللعيبة بالليل
			rim.rotation_degrees = Vector3(-24, 180, 0)
			rim.light_energy = 0.4
			rim.light_color = Color("#cfe0ff")
			add_child(rim)
		2:
			env.background_color = Color("#2a3442")
			env.ambient_light_energy = 0.55
			sun.light_energy = 0.35
			var rain := CPUParticles3D.new()
			rain.amount = 2200 if Game.lite_level() == 0 else 900
			rain.lifetime = 0.8
			rain.preprocess = 1.0
			rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			rain.emission_box_extents = Vector3(48, 2.5, 34)
			rain.direction = Vector3(0.17, -1, 0.06) # ميل مع الهوا
			rain.spread = 3.5
			rain.initial_velocity_min = 17.0
			rain.initial_velocity_max = 25.0
			rain.gravity = Vector3.ZERO
			rain.scale_amount_min = 0.5
			rain.scale_amount_max = 1.25
			rain.particle_flag_align_y = true
			var streak := Gradient.new() # خيط مية: شفاف من فوق وأوضح من تحت
			streak.set_color(0, Color(1, 1, 1, 0))
			streak.set_color(1, Color(1, 1, 1, 1))
			var tex := GradientTexture2D.new()
			tex.gradient = streak
			tex.width = 4
			tex.height = 32
			tex.fill_to = Vector2(0, 1)
			var drop := QuadMesh.new()
			drop.size = Vector2(0.022, 0.7)
			var m := StandardMaterial3D.new()
			m.albedo_color = Color(0.82, 0.88, 1.0, 0.6)
			m.albedo_texture = tex
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			drop.material = m
			rain.mesh = drop
			rain.position = Vector3(0, 13, 0)
			rain.visibility_aabb = AABB(Vector3(-60, -20, -45), Vector3(120, 30, 90))
			add_child(rain)
		3:
			env.background_color = Color("#c4693f")
			sun.light_color = Color("#ffb27a")
			sun.rotation_degrees = Vector3(-30, 55, 0)
	# أبراج الإضاءة
	for x in [-58.0, 58.0]:
		for z in [-48.0, -30.0]:
			_box(Vector3(0.6, 20, 0.6), Vector3(x, 10, z), Color("#3a4252"))
			var lamp := _box(Vector3(5, 2.4, 0.4), Vector3(x, 20.5, z), Color("#f8fbff"))
			_still.pop_back() # بيتحرك أو له خامة لوحده
			var lm := StandardMaterial3D.new()
			lm.albedo_color = Color("#f8fbff")
			lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			lamp.material_override = lm

func _confetti(pos: Vector3, c: Color) -> void:
	for col in [c, Color("#ffd54a"), Color.WHITE]:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.amount = 90
		p.lifetime = 3.0
		p.explosiveness = 0.85
		p.direction = Vector3.UP
		p.spread = 55.0
		p.initial_velocity_min = 6.0
		p.initial_velocity_max = 13.0
		p.gravity = Vector3(0, -6, 0)
		p.angle_max = 360.0
		var q := BoxMesh.new()
		q.size = Vector3(0.14, 0.02, 0.09)
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		q.material = m
		p.mesh = q
		p.position = pos
		add_child(p)
		p.emitting = true
		get_tree().create_timer(5.0).timeout.connect(p.queue_free)

func _celebrate(delta: float) -> void:
	celeb_t -= delta
	_net_ball(delta)
	if celeb_t > 3.3:
		_record()
	for p in players:
		var want := Vector3.ZERO
		if is_instance_valid(scorer) and p.side == scorer.side and not p.keeper and p != scorer:
			want = _to(p, scorer.position + Vector3(cos(p.home.z), 0, sin(p.home.z)) * 1.6, true)
		p.vel = p.vel.move_toward(want, 25.0 * delta)
		p.position += p.vel * delta
		if p.vel.length() > 0.5:
			p.facing = p.vel.normalized()
		elif is_instance_valid(scorer) and p.side == scorer.side:
			p.cheer = 0.2
		if is_instance_valid(scorer) and p.side != scorer.side and p.vel.length() < 0.5:
			p.act("despair", 0.2)
		p.watch = ball.position if ball else Vector3.INF
		p.animate(delta)
	var celeb := str(Game.settings.get("celeb", ""))
	if celeb != "" and is_instance_valid(scorer) and scorer.side == human_side():
		scorer.act(celeb, 0.2)
	if celeb_t > 3.2: # لقطة على المرمى: الشبكة وهي بتتهز
		var s := signf(ball.position.x)
		cam.fov = 30.0
		cam.position = cam.position.lerp(Vector3(s * (HL - 7.0), 3.6, ball.position.z * 0.3 + 12.0), minf(1.0, delta * 9.0))
		cam.look_at(Vector3(s * (HL + 0.4), 1.1, ball.position.z * 0.6))
	elif is_instance_valid(scorer):
		cam.fov = 24.0
		var at := scorer.position
		cam.position = cam.position.lerp(at + Vector3(0, 5.5, 17), minf(1.0, delta * 3.0))
		cam.look_at(at + Vector3(0, 1, 0))
		if coaches and celeb_t < 1.9: # بعد فرحة اللاعب نروح للمدرب على الخط
			coaches.goal_cut(scorer.side)
	if celeb_t <= 0.0:
		replay = history.duplicate()
		replay_i = -20.0

# ---------- العالم ----------
func _box(size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Footballer.mat(c)
	mi.position = pos
	add_child(mi)
	_still.append([mi, c])
	return mi

var _still: Array = [] # صناديق الملعب الثابتة
var blobs: MultiMesh
var sun: DirectionalLight3D

## كل الصناديق الثابتة في رسمة واحدة بدل مية رسمة
func _bake_still() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in _still:
		var mi: MeshInstance3D = e[0]
		var arr: Array = mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var basis := mi.transform.basis
		for i in arr[Mesh.ARRAY_INDEX]:
			st.set_color(e[1])
			st.set_normal((basis * n[i]).normalized())
			st.add_vertex(mi.transform * v[i])
		remove_child(mi)
		mi.free()
	_still.clear()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.75
	var out := MeshInstance3D.new()
	out.mesh = st.commit()
	out.material_override = paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(out)

## ضل خفيف تحت كل لاعب (أرخص بكتير من الضل الحقيقي على الموبايل)
func _build_blobs() -> void:
	# ظل تلامس ناعم تحت كل لاعب: بديل خفيف للـ Ambient Occlusion على الموبايل
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.32), Color(0, 0, 0, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 48
	tex.height = 48
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var disc := PlaneMesh.new()
	disc.size = Vector2(1.25, 1.25)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_texture = tex
	disc.material = dark
	blobs = MultiMesh.new()
	blobs.transform_format = MultiMesh.TRANSFORM_3D
	blobs.mesh = disc
	blobs.instance_count = players.size()
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = blobs
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0b1526")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#aab6c8")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0
	env.tonemap_exposure = 0.88
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.07
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 28, 0)
	sun.light_energy = 0.85
	sun.light_color = Color("#fff3df")
	sun.shadow_enabled = Game.quality() > 1 # في المتوسط والخفيف: ضل دايرة تحت كل لاعب
	sun.shadow_opacity = 0.75
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if Game.quality() > 1 else DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 80.0 if Game.quality() > 1 else 55.0
	add_child(sun)
	var fill := DirectionalLight3D.new() # نور تعبئة من الناحية التانية
	fill.rotation_degrees = Vector3(-28, -140, 0)
	fill.light_energy = 0.22
	fill.light_color = Color("#bcd2ff")
	add_child(fill)
	_box(Vector3(132, 0.2, 92), Vector3(0, -0.15, 0), Color("#1d3f22"))
	Stadium.grass(self, weather == 2)
	Grounds.paint(self, cfg.teams[0].name, Color(cfg.teams[0].color))
	var w := Color("#eef2ee")
	var line := func(x: float, z: float, sx: float, sz: float): _box(Vector3(sx, 0.01, sz), Vector3(x, 0.006, z), w)
	for s in [-1.0, 1.0]:
		line.call(0.0, HW * s, HL * 2, 0.15)
		line.call(HL * s, 0.0, 0.15, HW * 2)
		for box in [[16.5, 20.16], [5.5, 9.16]]:
			line.call((HL - box[0]) * s, 0.0, 0.15, box[1] * 2)
			for t in [-1.0, 1.0]:
				line.call((HL - box[0] / 2.0) * s, box[1] * t, box[0], 0.15)
		line.call((HL - 11.0) * s, 0.0, 0.3, 0.3)
		nets.append(Stadium.goal(self, HL * s, s, GOAL_HW, GOAL_H))
		for t in [-1.0, 1.0]:
			_corner_flag(Vector3(HL * s, 0, HW * t), s, t, w)
	line.call(0.0, 0.0, 0.15, HW * 2)
	for k in 64:
		var a := TAU * k / 64.0
		_box(Vector3(0.15, 0.01, 0.95), Vector3(cos(a) * 9.15, 0.007, sin(a) * 9.15), w).rotation.y = -a
	_build_stands()
	var bm := SphereMesh.new()
	bm.radius = 0.16
	bm.height = 0.32
	ball = MeshInstance3D.new()
	ball.mesh = bm
	var tex := NoiseTexture2D.new()
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = 0.04
	tex.noise = n
	tex.width = 128
	tex.height = 128
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.3])
	ramp.colors = PackedColorArray([Color("#222222"), Color("#222222"), Color.WHITE])
	tex.color_ramp = ramp
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	ball.material_override = m
	add_child(ball)
	shadow = _ring(0.02, 0.22, Color(0, 0, 0, 0.45))
	corner_mark = _ring(1.2, 1.6, Color(1.0, 0.45, 0.2, 0.85))
	corner_mark.visible = false
	marker = _ring(0.5, 0.66, Color("#ffe14d"))
	_build_fx()
	cam = Camera3D.new()
	cam.fov = 27.0
	add_child(cam)
	cam.position = Vector3(0, 19, 37)
	cam.look_at(Vector3(0, 0, 0))

## سهم فوق اللاعب اللي بتتحكم فيه، وذيل نور ورا التسديدة القوية
func _build_fx() -> void:
	arrow = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.26
	cone.bottom_radius = 0.0
	cone.height = 0.34
	cone.radial_segments = 4
	arrow.mesh = cone
	var am := StandardMaterial3D.new()
	am.albedo_color = Color("#ffe14d")
	am.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arrow.material_override = am
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow.visible = false
	add_child(arrow)
	var dot := SphereMesh.new()
	dot.radius = 0.15
	dot.height = 0.3
	dot.radial_segments = 8
	dot.rings = 4
	for i in 9:
		var t := MeshInstance3D.new()
		t.mesh = dot
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.92, 0.6, 0.42 * (1.0 - i / 9.0))
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		t.material_override = m
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.scale = Vector3.ONE * (1.0 - i * 0.085)
		t.visible = false
		add_child(t)
		trail.append(t)

func _fx_step() -> void:
	arrow.visible = active != null and marker.visible
	if arrow.visible:
		var above := 3.0 if owner_p == active else 2.55 # الاسم بيبقى تحت السهم
		arrow.position = active.position + Vector3(0, above + sin(Time.get_ticks_msec() / 160.0) * 0.08, 0)
		arrow.rotate_y(0.05)
	var fast := owner_p == null and sp.is_empty() and bvel.length() > 17.0
	trail_at.push_front(ball.position)
	if trail_at.size() > trail.size() + 1:
		trail_at.pop_back()
	for i in trail.size():
		trail[i].visible = fast and i + 1 < trail_at.size() and trail_at[i + 1].distance_to(ball.position) < 9.0
		if trail[i].visible:
			trail[i].position = trail_at[i + 1]

## قوس الركنية
func _corner_flag(at: Vector3, sx: float, sz: float, white: Color) -> void:
	for k in 9:
		var a := PI / 2.0 * k / 8.0
		_box(Vector3(0.13, 0.01, 0.2), at + Vector3(-sx * cos(a), 0.007, -sz * sin(a)), white).rotation.y = atan2(sz * cos(a), -sx * sin(a)) + PI / 2.0

## الشبكة: أول ما الكرة توصل لها تتهز في نفس المكان
func _net_fx(delta: float) -> void:
	if blobs:
		for i in players.size():
			blobs.set_instance_transform(i, Transform3D(Basis(), Vector3(players[i].position.x, 0.015, players[i].position.z)))
	var b := ball.position
	var move := b - net_prev
	net_prev = b
	net_t += delta
	for m in nets:
		m.set_shader_parameter("t", net_t)
	var depth := absf(b.x) - HL
	if depth <= 0.05:
		net_armed = true
		return
	if not net_armed or depth > 3.0 or absf(b.z) > GOAL_HW + 0.3 or b.y > GOAL_H + 0.2:
		return
	if depth < _net_depth(b.y) - 0.15 and absf(b.z) < GOAL_HW - 0.3:
		return
	net_armed = false
	net_t = 0.0
	var speed := clampf(move.length() / maxf(delta, 0.001), 4.0, 34.0)
	var push := move.normalized() if move.length() > 0.01 else Vector3(signf(b.x), 0, 0)
	var i := 0 if b.x < 0.0 else 1
	nets[i].set_shader_parameter("hit", b)
	nets[i].set_shader_parameter("push", push)
	nets[i].set_shader_parameter("power", 0.34 + speed * 0.022)
	nets[1 - i].set_shader_parameter("power", 0.0)

func _net_depth(y: float) -> float:
	return lerpf(2.2, 1.7, clampf(y / GOAL_H, 0.0, 1.0)) - 0.16

## الكرة جوه المرمى: الشبكة بتمسكها وتقع على الأرض
func _net_ball(delta: float) -> void:
	var s := signf(ball.position.x)
	if absf(ball.position.x) <= HL:
		return
	bvel.y -= 9.8 * delta
	ball.position += bvel * delta
	var limit := HL + _net_depth(ball.position.y)
	if absf(ball.position.x) > limit:
		ball.position.x = s * limit
		bvel.x = -bvel.x * 0.08
		bvel.z *= 0.3
		bvel.y *= 0.3
	if absf(ball.position.z) > GOAL_HW - 0.18:
		ball.position.z = signf(ball.position.z) * (GOAL_HW - 0.18)
		bvel.z = -bvel.z * 0.08
		bvel.x *= 0.5
	if ball.position.y < 0.16:
		ball.position.y = 0.16
		bvel.y = -bvel.y * 0.3 if bvel.y < -2.0 else 0.0
		bvel.x *= 1.0 - 3.0 * delta
		bvel.z *= 1.0 - 3.0 * delta
	shadow.position = Vector3(ball.position.x, 0.02, ball.position.z)

func _ring(r0: float, r1: float, c: Color) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = r0
	t.outer_radius = r1
	var mi := MeshInstance3D.new()
	mi.mesh = t
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.scale.y = 0.08
	add_child(mi)
	return mi

## مستوى تطوير ملعبك لو الماتش على أرضك وإنت المدرب أو المالك، وإلا -1 (ملعب كامل)
func _stadium_level() -> int:
	var c: Dictionary = Game.career
	if c.get("role", "") != "manager" or cfg.teams[0].name != Game.my_club().name:
		return -1
	return int(c.get("fac", {}).get("stadium", 0))

func _build_stands() -> void:
	var ads := Sponsors.for_club(cfg.teams[0].name) # رعاة صاحب الأرض
	crowd_mat = Stadium.crowd(self, [Color(cfg.teams[0].color), Color(cfg.teams[1].color)], HW, HL, _box, ads, cfg.teams[0].name, true, _stadium_level())
	# شريط إعلانات متصل أحمر وأسود وأزرق وأبيض زي البث، وتحته حرف أبيض
	var tones := [Color("#d81e2c"), Color("#101115"), Color("#1746b8"), Color("#f4f4f4")]
	for i in 20:
		var x := -52.25 + i * 5.5
		var tone: Color = tones[i % 4]
		var board := _box(Vector3(5.46, 1.15, 0.2), Vector3(x, 0.92, -HW - 3.5), tone)
		_still.pop_back()
		var paint := StandardMaterial3D.new()
		paint.albedo_color = tone
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		board.material_override = paint
		var l := Label3D.new()
		l.text = ads[(i / 2) % ads.size()] if i % 2 == 0 and ads else "Az future studio"
		l.font = load("res://fonts/bold.tres")
		l.font_size = 96
		l.outline_size = 0
		l.pixel_size = minf(0.0078, 5.0 / maxf(1.0, l.text.length() * 52.0))
		l.modulate = Color("#14244f") if tone.get_luminance() > 0.7 else Color.WHITE
		l.position = Vector3(x, 0.92, -HW - 3.38)
		add_child(l)
	_box(Vector3(110, 0.34, 0.24), Vector3(0, 0.17, -HW - 3.45), Color("#e9edf2"))
	_sideline()
	_build_effects()

## اللي واقفين على الخطوط: مدربين بالأسود، حكم راية، أطفال الكرة، ومنطقة فنية منقطة
var flash_mat: ShaderMaterial
var turf_mat: ShaderMaterial
var marks: MultiMeshInstance3D
var _trail := {} # آخر مكان خطوة لكل لاعب

## مؤثرات الملعب، وبتتشال على الموبايل التقيل
func _build_effects() -> void:
	var q := Game.quality()
	var wet := weather == 2
	Fx.crowd_flags(self, HW, HL, [Color(cfg.teams[0].color), Color(cfg.teams[1].color), Color("#f4f4f4")])
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]:
			var at := Vector3(HL * s, 0, HW * t)
			_box(Vector3(0.06, 1.55, 0.06), at + Vector3(0, 0.77, 0), Color("#eef2ee"))
			Fx.flag(self, at + Vector3(0, 1.34, 0), Vector2(0.55, 0.38), Color("#ffd60a"), PI if s > 0 else 0.0)
	if Game.lite_level() > 0:
		return
	turf_mat = Stadium.turf(self, wet)
	flash_mat = Fx.flashes(self, HW, HL, 520 if q > 0 else 220)
	if weather != 0:
		Fx.beams(self, HW, HL, 0.36 if weather == 1 else 0.22)
	if wet:
		Fx.reflections(self, HW, HL)
		Fx.splashes(self, HW, HL)

func _sideline() -> void:
	var w := Color("#eef2ee")
	for s in [-1.0, 1.0]:
		for i in 9:
			_box(Vector3(0.7, 0.01, 0.13), Vector3(s * 14.0 + (i - 4) * 1.4, 0.007, HW + 1.6), w)
		_box(Vector3(9.0, 0.45, 0.5), Vector3(s * 14.0, 0.22, HW + 4.6), Color("#e9edf2"))
		_box(Vector3(9.0, 0.12, 0.54), Vector3(s * 14.0, 0.48, HW + 4.6), Color("#1746b8"))
	var people := [[Vector3(-19, 0, HW + 2.2), Color("#14161d"), Color("#101218"), true, -1.0],
		[Vector3(17, 0, HW + 2.6), Color("#14161d"), Color("#101218"), true, -1.0],
		[Vector3(-11, 0, -HW - 0.9), Color("#ffd60a"), Color("#101218"), false, 1.0]]
	for x in [-42.0, -24.0, 27.0, 44.0]:
		people.append([Vector3(x, 0, -HW - 2.4), Color("#ff7a18"), Color("#ff7a18"), false, 1.0])
	for d in people:
		var p := Footballer.new()
		p.data = {"name": ""}
		p.hero = true
		p.lite = true
		p.build(d[1], d[2], d[3])
		p.position = d[0]
		p.facing = Vector3(0, 0, d[4])
		p.rotation.y = -PI / 2.0 * d[4]
		p.scale *= Vector3(1.18, 1.12, 1.18)
		add_child(p)
		p.animate(0.05)

# ---------- الفرق ----------
func _layout(formation: String) -> Array:
	var f: Array = Game.FORMATIONS[formation]
	var out := [Vector3(-50, 0, 0)]
	var xs := [-34.0, -18.0, 0.0]
	for line in 3:
		var n: int = f[line]
		for i in n:
			var z := lerpf(-24.0, 24.0, float(i) / maxf(n - 1, 1.0))
			if n == 2:
				z = -9.0 if i == 0 else 9.0
			out.append(Vector3(xs[line], 0, z))
	return out

const KITS := {"Barcelona": ["#a50044", "#1746a2", 1], "Juventus": ["#f4f4f4", "#141414", 1], "Internazionale": ["#0b4ea2", "#111111", 1],
	"AC Milan": ["#c8102e", "#141414", 1], "Atlético de Madrid": ["#cb3524", "#f4f4f4", 1], "Athletic Club": ["#ee2523", "#f4f4f4", 1],
	"Betis": ["#0a8f4e", "#f4f4f4", 1], "Newcastle": ["#1a1a1a", "#f4f4f4", 1], "Sporting Clube de Portugal": ["#00804b", "#f4f4f4", 2],
	"الأرجنتين": ["#75c7f0", "#f4f4f4", 1], "Crystal Palace": ["#1b458f", "#c4122e", 1], "Southampton": ["#d71920", "#f4f4f4", 1],
	"Sunderland": ["#eb172b", "#f4f4f4", 1], "Real Sociedad": ["#0067b1", "#f4f4f4", 1], "Monaco": ["#e63031", "#f4f4f4", 4], "الزمالك": ["#f4f4f4", "#c8102e", 3]}

func kit_for(n: String) -> Array:
	for k in ["الأرجنتين", "الزمالك", "Monaco"]: # أطقم ليها نقشة خاصة
		if k in n:
			return KITS[k]
	var real := Colors.find(n)
	if not real.is_empty():
		return real
	for k in KITS:
		if k in n:
			return KITS[k]
	return []

func _build_teams() -> void:
	# لو طقمين الملعب متقاربين، الضيف يغير
	var shown := []
	for side in 2:
		var k := kit_for(cfg.teams[side].name)
		shown.append(Color(k[0]) if k else Color(cfg.teams[side].color))
	var clash: bool = Vector3(shown[0].r, shown[0].g, shown[0].b).distance_to(Vector3(shown[1].r, shown[1].g, shown[1].b)) < 0.45
	var alt := Color("#f4f4f4") if shown[0].get_luminance() < 0.6 else Color("#1d4ed8")
	if clash:
		var away: Dictionary = cfg.teams[1].duplicate()
		away.color = "#" + alt.to_html(false)
		cfg.teams[1] = away
	var c0 := Color(cfg.teams[0].color)
	var c1 := Color(cfg.teams[1].color)
	if Vector3(c0.r, c0.g, c0.b).distance_to(Vector3(c1.r, c1.g, c1.b)) < 0.4:
		c1 = Color("#f4f4f4") if c0.get_luminance() < 0.6 else Color("#1d4ed8")
	for side in 2:
		var t: Dictionary = cfg.teams[side]
		var spots := _layout(t.get("formation", "4-4-2"))
		for i in 11:
			var p := Footballer.new()
			p.side = side
			p.keeper = i == 0
			p.data = t.squad[i]
			if p.data.has("me"):
				p.energy = float(cfg.get("me_energy", 100))
			var kit: Color = [c0, c1][side]
			if p.keeper:
				kit = [Color("#c7f000"), Color("#ff5fa2")][side]
			var k := kit_for(t.name)
			var second := Color(k[1]) if k else Color.WHITE
			var pat: int = k[2] if k and not p.keeper else 0
			if k and not p.keeper:
				kit = Color(k[0])
			if side == 1 and clash and not p.keeper:
				kit = alt
				pat = 0
			var changed: bool = p.keeper or (side == 1 and clash)
			p.hero = true
			p.lite = true
			p.build(kit, Colors.shorts_for("" if changed else str(t.name), kit), false, second, pat)
			p.scale *= Vector3(1.12, 1.15, 1.12) # أطول وأرشق، وباينين من بعيد
			# طوله الحقيقي (181 سم = المقاس الأساسي)، وعرضه ثابت لكل لاعب
			var tall := float(Heights.of(p.data)) / 181.0
			var wide := 0.96 + float(absi(str(p.data.name).hash()) % 90) * 0.001
			p.scale = Vector3(1.12 * wide, 1.14 * tall, 1.12 * wide)
			p.home = spots[i] * Vector3(1.0 if side == 0 else -1.0, 1, 1)
			var ink := Color.BLACK if kit.get_luminance() > 0.5 else Color.WHITE
			p.shirt_name(p.data.name, ink)
			p.brand(str(t.name), str(t.color), kit)
			if i == 7:
				p.armband()
			p.number(int(p.data.get("number", Stadium.NUMBERS[i])) if p.data.has("me") else int(Stadium.NUMBERS[i]), ink)
			add_child(p)
			players.append(p)

func _build_audio() -> void:
	for n in ["crowd", "goal", "kick", "whistle"]:
		var a := AudioStreamPlayer.new()
		a.stream = load("res://audio/%s.wav" % n)
		add_child(a)
		sounds[n] = a
		var level := float(Game.settings.get("vol_crowd" if n == "crowd" else "vol_sfx", 90)) / 100.0
		a.volume_db = linear_to_db(maxf(level, 0.0001))
	sounds.crowd.volume_db += -6.0
	sounds.crowd.finished.connect(sounds.crowd.play)
	sounds.crowd.play()

func _flash(t: String, c: Color, icon: String, secs := 5.0) -> void:
	bug.flash(t, c, icon, secs)
	if net:
		net.event("flash", [t, "#" + c.to_html(false), icon, secs])

func _sfx(n: String) -> void:
	if net:
		net.event("sfx", [n])
	if ff_to <= 0.0 and sounds.has(n):
		sounds[n].play()

func dir(side: int) -> float:
	var d := 1.0 if side == 0 else -1.0
	return d if half == 1 else -d

func team(side: int) -> Array:
	return players.filter(func(p): return p.side == side)

func human_side() -> int:
	return cfg.human

func locked() -> Footballer:
	if cfg.get("lock", false):
		for p in players:
			if p.side == human_side() and p.data.has("me"):
				return p
	return null

func attr(p: Footballer, k: String) -> float:
	return Game.stat(p.data, k)

func kickoff(side: int) -> void:
	sp = {}
	shot_live = false
	cross_t = 0.0
	curl = 0.0
	receiver = null
	kickoff_side = side
	for p in players:
		p.position = p.home
		if p.home.x * dir(p.side) > -1.0:
			p.position.x = -1.5 * dir(p.side)
		p.vel = Vector3.ZERO
		p.facing = Vector3(dir(p.side), 0, 0)
	var taker: Footballer = team(side)[-1]
	taker.position = Vector3(-0.4 * dir(side), 0, 0)
	owner_p = taker
	ball.position = Vector3(0, 0.16, 0)
	bvel = Vector3.ZERO
	pause_t = 1.2
	_kick_mate = null
	if not cfg.get("drill", false):
		# سنترة حقيقية: زميل جنب الكرة، والخصم برا الدايرة لحد ما تتلعب
		var mate: Footballer = team(side)[-2]
		mate.position = Vector3(-1.4 * dir(side), 0, 4.0)
		mate.facing = (taker.position - mate.position).normalized()
		for p in players:
			if p.side != side and p.position.length() < 9.4:
				p.position = Vector3(-9.6 * dir(p.side), 0, p.position.z * 1.6 + signf(p.position.z + 0.1) * 2.0)
		_kick_mate = mate
		_kick_t = 0.0

var _kick_mate: Footballer = null
var _kick_t := 0.0

## لحد ما الكرة تتلعب من النص: محدش بيتحرك، واللي عليه السنترة يمرر
func _kick_wait(delta: float) -> void:
	_kick_t += delta
	var taker := owner_p
	var mine: bool = not cfg.get("auto", false) and taker != null and taker.side == human_side()
	var go: bool = pad.take("pass") if mine else false
	if go or _kick_t > (3.5 if mine else 0.7):
		if taker:
			do_pass(taker, _kick_mate.position - taker.position, _kick_mate)
		_kick_mate = null
		_sfx("whistle")

# ---------- الحلقة ----------
var _fps_t := -6.0 # أول ثواني التحميل مش بتتحسب
var _fps_n := 0
var _radar_tick := 0

## متوسط السرعة كل ٤ ثواني: لو أقل من المطلوب ننزل درجة ونحفظها للماتشات الجاية
func _process(delta: float) -> void:
	var ui: Node = get_parent()
	if not done and "layer" in ui and ui.layer != null and is_instance_valid(ui.layer):
		ui.layer.queue_free()
		ui.layer = null
	if done or (cfg.get("auto", false) and not cfg.get("manager", false)) or DisplayServer.get_name() == "headless" or Game.lite_level() >= 3:
		return
	_fps_t += delta / maxf(0.01, Engine.time_scale)
	if _fps_t < 0.0:
		return
	_fps_n += 1
	if _fps_t < 4.0:
		return
	var fps := _fps_n / _fps_t
	_fps_t = -2.0
	_fps_n = 0
	if fps >= 45.0:
		return
	Game.settings.lite_level = Game.lite_level() + (2 if fps < 25.0 and Game.lite_level() == 0 else 1)
	Game.save_settings()
	Game.apply_quality()
	_lighten()

## الحاجات اللي تتغير والماتش شغال
func _lighten() -> void:
	if Game.lite_level() > 0:
		sun.shadow_enabled = false
		if turf_mat: # النجيلة البارزة أول حاجة تتشال على الموبايل التقيل
			for ch in get_children():
				if ch is MultiMeshInstance3D and ch.material_override == turf_mat:
					ch.queue_free()
			turf_mat = null
		if blobs == null:
			_build_blobs()

var ff_to := 0.0 # «قدّم لحد الدقيقة»: الكمبيوتر بيلعب بسرعة لحد ما نوصلها
var _ff_auto := false
var _ff_box: Button

func can_forward() -> bool:
	return not done and not halted and not cfg.has("net") and not cfg.get("drill", false) and not cfg.get("ref", false)

func forward_to(minute: float) -> void:
	if not can_forward() or minute <= clock:
		return
	ff_to = minute
	_ff_auto = cfg.get("auto", false)
	cfg.auto = true
	Voice.stop()
	_ff_box = Button.new()
	_ff_box.focus_mode = Control.FOCUS_NONE
	_ff_box.add_theme_font_size_override("font_size", 22)
	_ff_box.pressed.connect(_end_forward)
	hud.add_child(_ff_box)
	_ff_box.size = Vector2(380, 56)
	_ff_box.position = Vector2((get_viewport().get_visible_rect().size.x - 380) / 2.0, 118)

func _end_forward() -> void:
	ff_to = 0.0
	if sub_minute < 0.0: # لو لاعبك اتبدّل أثناء التقديم يفضل يتفرج
		cfg.auto = _ff_auto
	if is_instance_valid(_ff_box):
		_ff_box.queue_free()
	_ff_box = null

func _physics_process(delta: float) -> void:
	for i in (10 if ff_to > 0.0 else sim_speed):
		if ff_to > 0.0 and (celeb_t > 0.0 or replay.size() > 0 or intro_t > 0.0):
			skip_scene()
		_step(delta)
		if ff_to > 0.0 and (clock >= ff_to or halted or done):
			_end_forward()
			break
	if ff_to > 0.0 and is_instance_valid(_ff_box):
		_ff_box.text = "⏩ الدقيقة %d  •  %d - %d   (دوس للإيقاف)" % [int(clock), score[0], score[1]]
	if arrow:
		_fx_step()

func _step(delta: float) -> void:
	play_t += delta
	_aim_line()
	if halted or cfg.get("net", "") == "guest":
		return
	var cinematic := intro_t > 0.0 or celeb_t > 0.0 or replay.size() > 0 or done
	pad.visible = not cinematic and (sub_minute < 0.0) and (not cfg.get("auto", false) or cfg.get("ref", false))
	if ref_panel:
		ref_panel.visible = not cinematic
	radar.visible = not cinematic
	crowd_mat.set_shader_parameter("excite", 1.0 if celeb_t > 0.0 else (0.35 if shot_live else 0.0))
	if flash_mat:
		flash_mat.set_shader_parameter("rate", 0.55 if celeb_t > 0.0 else (0.28 if shot_live else 0.1))
	bug.score = score
	bug.clock = clock
	bug.half = half
	_net_fx(delta)
	_camera(delta)
	if done:
		return
	if offside_t > 0.0:
		offside_t -= delta
		offside_line.visible = offside_t > 0.0
	if intro_t > 0.0:
		intro_t -= delta
		_walkout(delta)
		for p in players:
			p.watch = ball.position if ball else Vector3.INF
			p.animate(delta)
		_walkout_cam()
		if intro_t < WALK - 2.0:
			lbl_msg.text = ""
		if is_instance_valid(prematch):
			lbl_msg.text = ""
			if intro_t <= WALK:
				prematch.queue_free()
		if intro_t <= 0.0:
			_walkout_end()
			lbl_msg.text = ""
			_sfx("whistle")
			say(line(["ضربة البداية! %s في مواجهة %s، اربطوا الأحزمة!", "انطلقنا! ليلة كبيرة بين %s و %s", "صافرة الحكم، وبدأت الحكاية بين %s و %s!"]) % [cfg.teams[0].name, cfg.teams[1].name], true)
		return
	if celeb_t > 0.0:
		_celebrate(delta)
		return
	_filler(delta)
	if not late_said and clock >= 80.0:
		late_said = true
		say(line(["الدقائق الأخيرة... كل حاجة ممكنة!", "الأعصاب مشدودة! الوقت بيجري!", "لسه في الماتش كلام، ماحدش يقوم من مكانه!"]))
	if replay.size() > 0:
		_replay_step(delta)
		return
	if pause_t > 0.0:
		pause_t -= delta
		if pause_t <= 0.0:
			lbl_msg.text = ""
		for p in players:
			p.watch = ball.position if ball else Vector3.INF
			p.animate(delta)
		return
	if _kick_mate:
		_kick_wait(delta)
		for p in players:
			p.vel = Vector3.ZERO
			p.watch = ball.position if ball else Vector3.INF
			p.animate(delta)
		if _kick_mate and owner_p and owner_p.side == human_side() and _kick_t < delta * 1.5:
			_flash("دوس تمرير للسنترة", Color("#2979ff"), "info", 2.6)
		return
	_referee_step(delta)
	if not sp.is_empty():
		_set_piece_step(delta)
		return
	cross_t -= delta
	shot_t += delta
	if cfg.get("drill", false):
		clock += delta / 60.0
	else:
		clock += delta * 90.0 / (float(cfg.get("minutes", 4)) * 60.0)
		if not net and not cfg.get("drill", false) and not cfg.get("ref", false):
			_auto_subs()
	if half == 1 and clock >= 45.0:
		_half_time()
		return
	if clock >= 90.0:
		_full_time()
		return
	switch_t = maxf(0.0, switch_t - delta)
	_choose_active()
	if ref_panel:
		ref_panel.tick(delta)
		if halted:
			return
	var chasers := [_nearest(0), _nearest(1)]
	for p in players:
		p.cooldown = maxf(0.0, p.cooldown - delta)
		if not sp.is_empty():
			break
		var want := Vector3.ZERO
		if p == active and not cfg.get("auto", false):
			want = _human(p, pad)
		elif versus and p == active2:
			want = _human(p, net.remote)
		else:
			want = _ai(p, chasers[p.side], delta)
		if p.busy():
			want = p.vel * 0.9 if p.sliding() else Vector3.ZERO
		# الطاقة تقل مع الجري
		var effort := p.vel.length() / 7.0
		p.energy = maxf(5.0, p.energy - delta * (0.03 + 0.2 * effort * effort))
		p.vel = p.vel.move_toward(want, (40.0 if p == active or p == active2 else 28.0) * delta)
		p.position += p.vel * delta
		p.position.x = clampf(p.position.x, -HL - 1, HL + 1)
		p.position.z = clampf(p.position.z, -HW - 1, HW + 1)
		var to_ball := ball.position - p.position
		to_ball.y = 0.0
		# اللي مش معاه الكرة ومش بيجري جامد بيفضل باصص عليها (يرجع بضهره ويتحرك بالجنب)
		if p != active and p != active2 and p != owner_p and not p.busy() and p.vel.length() < 3.8 and to_ball.length() > 0.8:
			p.facing = to_ball.normalized()
		elif p.vel.length() > 0.5:
			p.facing = p.vel.normalized()
		p.watch = ball.position if ball else Vector3.INF
		p.animate(delta)
	_keeper_read()
	_separate()
	_tracks()
	_aim_guide()
	_ball_step(delta)
	_check_sub()
	if owner_p:
		poss[owner_p.side] += delta
	_sample_heat(delta)
	_record()
	_radar_tick += 1
	if _radar_tick % 4 == 0:
		radar.queue_redraw()
	pad.keeping = active != null and active.keeper and owner_p != active
	pad.defending = owner_p != null and active != null and owner_p.side != active.side
	name_tag.visible = owner_p != null
	if owner_p:
		name_tag.text = owner_p.data.name
		name_tag.position = owner_p.position + Vector3(0, 2.5, 0)
	lbl_name.text = "%s (%d)" % [active.data.name, int(active.data.rating)] if active else ""
	marker.visible = active != null
	if active:
		marker.position = active.position + Vector3(0, 0.04, 0)

## رسم شاشة الضيف (من غير أي حسابات للماتش)
func net_view(delta: float) -> void:
	var cinematic := intro_t > 0.0 or celeb_t > 0.0 or done
	pad.visible = not cinematic
	radar.visible = not cinematic
	bug.score = score
	bug.clock = clock
	bug.half = half
	if is_instance_valid(prematch) and intro_t <= WALK:
		prematch.queue_free()
	if is_instance_valid(scorer):
		cam.fov = 24.0
		var at := scorer.position
		cam.position = cam.position.lerp(at + Vector3(0, 5.5, 17), minf(1.0, delta * 3.0))
		cam.look_at(at + Vector3(0, 1, 0))
	else:
		_camera(delta)
	_net_fx(delta)
	radar.queue_redraw()
	pad.keeping = active != null and active.keeper and owner_p != active
	pad.defending = owner_p != null and active != null and owner_p.side != active.side
	name_tag.visible = owner_p != null
	if owner_p:
		name_tag.text = owner_p.data.name
		name_tag.position = owner_p.position + Vector3(0, 2.5, 0)
	lbl_name.text = "%s (%d)" % [active.data.name, int(active.data.rating)] if active else ""
	marker.visible = active != null
	if active:
		marker.position = active.position + Vector3(0, 0.04, 0)

func speed_of(p: Footballer, sprint: bool) -> float:
	var s := 4.6 + attr(p, "pace") * 0.028
	sprint = sprint and p.energy > 15.0
	if not versus and foe(p):
		s *= [0.89, 1.0, 1.04][level()]
	return s * (1.3 if sprint else 1.0) * (0.9 if owner_p == p else 1.0) * (0.72 + 0.28 * minf(1.0, p.energy / 70.0)) * p.boost

## 0 سهل، 1 عادي، 2 صعب. بيأثر بس على ماتش بتلعبه ضد الكمبيوتر
func level() -> int:
	return 1 if versus or cfg.get("auto", false) else int(Game.settings.get("level", 0))

func foe(p: Footballer) -> bool:
	return p.side != human_side()

## pd: أزرار الموبايل ده، أو أزرار الضيف (واتجاهه جاي جاهز على أرض الملعب)
func _human(p: Footballer, pd) -> Vector3:
	var d: Vector2 = pd.direction()
	var far: bool = pd is RemotePad
	var v := Vector3(d.x, 0, d.y) if far else stick(d)
	if cfg.get("drill", false):
		for k in ["pass", "through", "lob"]:
			pd.take(k)
	if pd.take("pass"):
		if owner_p == p:
			do_pass(p, v)
		elif owner_p and owner_p.side == p.side and cfg.get("lock", false):
			do_pass(owner_p, p.position - owner_p.position, p) # اطلب الكرة
		elif owner_p and p.position.distance_to(owner_p.position) < 2.6:
			_try_steal(p, 0.55) # تدخل
	if pd.take("through") and owner_p == p:
		do_pass(p, v if v.length() > 0.1 else Vector3(dir(p.side), 0, 0), null, 9.0)
	if pd.take("lob") and owner_p == p:
		_cross(p, v)
	if far:
		skill_cd2 -= get_physics_process_delta_time()
	else:
		skill_cd -= get_physics_process_delta_time()
	if pd.take("r2") and owner_p == p and (skill_cd2 if far else skill_cd) <= 0.0:
		# مهارة: مراوغة خاطفة تحمي الكرة
		do_skill(p, v)
		if far:
			skill_cd2 = 1.4
		else:
			skill_cd = 1.4
	if not far and pd.take("switch") and owner_p != p and locked() == null:
		# التبديل: أقرب زميل للكرة غير اللي معاك
		var near: Footballer = null
		for m in players:
			if m.side == p.side and m != p and not m.keeper and (near == null or m.position.distance_to(ball.position) < near.position.distance_to(ball.position)):
				near = m
		if near:
			active = near
			switch_t = 2.0
	var power: float = pd.take_shot()
	if power >= 0.0 and p.keeper and owner_p != p: # حارسك: زرار «ارتماء» ناحية الكرة
		if p.cooldown <= 0.0:
			var guess := _predict(p)
			_launch_dive(p, guess.at if shot_live and not guess.is_empty() else ball.position)
		power = -1.0
	if power >= 0.0 and owner_p and owner_p.side != p.side and p.cooldown <= 0.0 and p.position.distance_to(owner_p.position) < 3.6:
		_slide(p)
	if power >= 0.0 and owner_p == p:
		var back := v.x * dir(p.side) < -0.6
		var kind: String = pd.shot_kind if "shot_kind" in pd else "normal"
		if back:
			kind = "chip"
		if kind == "curve":
			shoot(p, power * 0.85, v.z, true, false, kind, pd.curve_side)
		else:
			shoot(p, power, v.z, false, kind == "chip", kind)
	# في السهل: العصاية للآخر = جري من غير زرار
	return v * speed_of(p, pd.held("sprint") or (level() == 0 and d.length() > 0.96))

func _nearest(side: int) -> Footballer:
	var best: Footballer = null
	var bd := INF
	for p in players:
		if p.side != side or p.keeper:
			continue
		var d: float = p.position.distance_to(ball.position + bvel * 0.35)
		if d < bd:
			bd = d
			best = p
	return best

func _pick(side: int, now: Footballer) -> Footballer:
	if owner_p and owner_p.side == side:
		return owner_p
	var n := _nearest(side)
	if not is_instance_valid(now) or now.side != side or n.position.distance_to(ball.position) + 2.5 < now.position.distance_to(ball.position):
		return n
	return now

func _choose_active() -> void:
	if versus:
		active = _pick(human_side(), active)
		active2 = _pick(1 - human_side(), active2)
		return
	var l := locked()
	if l:
		active = l
	elif owner_p and owner_p.side == human_side():
		active = owner_p
	elif switch_t > 0.0 and active != null and active.side == human_side():
		pass # لاعب اخترته بزرار التبديل
	else:
		var n := _nearest(human_side())
		if active == null or active.side != human_side() or n.position.distance_to(ball.position) + 2.5 < active.position.distance_to(ball.position):
			active = n

func _to(p: Footballer, target: Vector3, sprint := false) -> Vector3:
	var d := target - p.position
	d.y = 0
	if d.length() < 0.3:
		return Vector3.ZERO
	return d.normalized() * speed_of(p, sprint) * minf(1.0, d.length() / 3.0)

func _ai(p: Footballer, chaser: Footballer, delta: float) -> Vector3:
	var att := dir(p.side)
	var goal := Vector3(HL * att, 0, 0)
	if owner_p == p:
		var pressure := 99.0
		var avoid := Vector3.ZERO
		for o in players:
			if o.side != p.side:
				var d: float = p.position.distance_to(o.position)
				pressure = minf(pressure, d)
				if d < 5.0:
					avoid += (p.position - o.position).normalized() * (5.0 - d) / 5.0
		var gd := p.position.distance_to(goal)
		# تشتيت تحت الضغط: أحياناً تطلع تماس أو ركنية
		if not p.keeper and gd > 62.0 and pressure < 2.6 and randf() < delta * 0.7:
			var out := signf(p.position.z + randf_range(-4.0, 4.0))
			_release(p, Vector3(att * randf_range(2.0, 14.0), 6.0, out * randf_range(12.0, 20.0)))
			say(line(["%s يشتت الكرة", "%s يبعد الخطر بكل قوة", "%s مابيهزرش، الكرة برا المنطقة"]) % p.data.name)
			return Vector3.ZERO
		if p.keeper or (pressure < 2.2 and randf() < delta * 1.6) or (gd > 30.0 and randf() < delta * 0.35):
			do_pass(p, Vector3(att, 0, randf_range(-1, 1)))
			return Vector3.ZERO
		if gd < 28.0 and randf() < delta * (3.0 if gd < 18.0 else 0.6):
			shoot(p, randf_range(0.35, 0.8), randf_range(-1, 1))
			return Vector3.ZERO
		return ((goal - p.position).normalized() + avoid).normalized() * speed_of(p, pressure < 6.0)
	if p.keeper:
		var gx := -HL * att
		var z := clampf(ball.position.z * 0.45, -3.0, 3.0)
		var near := absf(ball.position.x - gx) < 14.0 and absf(ball.position.z) < 14.0
		if near and owner_p == null and bvel.length() < 9.0:
			return _to(p, ball.position, true)
		if shot_live and shot_t < 0.24: # زمن رد الفعل
			return Vector3.ZERO
		if bvel.x * att < -6.0 and near: # ارتماء نحو التسديدة
			var tt := (p.position.x - ball.position.x) / bvel.x
			if tt > 0.0:
				# خطوة ناحيتها والباقي بالارتماء
				return _to(p, Vector3(p.position.x, 0, lerpf(p.position.z, clampf(ball.position.z + bvel.z * tt, -4, 4), 0.5)))
		return _to(p, Vector3(gx + att * 1.6, 0, z))
	var ours := owner_p != null and owner_p.side == p.side
	if p == chaser and not ours and owner_p != null and not owner_p.keeper and p.cooldown <= 0.0 and p.position.distance_to(owner_p.position) < 2.6 and randf() < delta * (([0.035, 0.1, 0.16][level()]) if foe(p) else 0.1):
		_slide(p)
		return Vector3.ZERO
	if p == receiver and owner_p == null:
		return _to(p, ball.position + bvel * 0.2, true)
	if owner_p == null and p == chaser:
		return _to(p, ball.position + bvel * 0.25, true)
	if p == chaser and not ours:
		return _to(p, ball.position + bvel * 0.25, true)
	var tactic := float(cfg.teams[p.side].get("tactic", 1)) - 1.0
	var t := p.home * Vector3(1, 1, 1)
	t.x = p.home.x * 0.75 + ball.position.x * 0.6 + att * ((20.0 if ours else -3.0) + tactic * 7.0)
	t.z = p.home.z * (1.15 if ours else 0.8) + ball.position.z * 0.3
	t.x = clampf(t.x, -HL + 8, HL - 8)
	var role: Array = Game.ROLE_FX.get(p.data.get("role", ""), [0.0, 1.0])
	t.x = clampf(t.x + att * role[0], -HL + 5, HL - 5)
	t.z *= role[1]
	if ours and owner_p != p:
		# اختراق من غير كرة: المهاجمين والوسط بيطلعوا ورا الدفاع من غير تسلل
		if p.home.x * att > -20.0 and fposmod(play_t / 4.5 + float(p.get_meta("pid", 0)) * 0.37, 1.0) < 0.42:
			var line_x := _offside_x(p.side)
			var run := minf(owner_p.position.x * att + 17.0, line_x - 0.8)
			if run > p.position.x * att - 2.0:
				t.x = clampf(run * att, -HL + 6, HL - 6)
				t.z = p.home.z * 0.9 + owner_p.position.z * 0.15
				return _to(p, t, true)
		# عرض زاوية تمرير قريبة لصاحب الكرة
		elif p.position.distance_to(owner_p.position) < 24.0 and int(p.get_meta("pid", 0)) % 3 == 0:
			var side_z := signf(p.position.z - owner_p.position.z + 0.01)
			t = owner_p.position + Vector3(att * 4.0, 0, side_z * 9.0)
			t.z = clampf(t.z, -HW + 2, HW - 2)
			return _to(p, t, false)
	elif owner_p != null and not ours:
		# رقابة: أقرب خصم في منطقتي أقف بينه وبين مرمانا
		var mark: Footballer = null
		var near := 11.0
		for o in players:
			if o.side != p.side and o != owner_p and not o.keeper:
				var d := o.position.distance_to(t)
				if d < near:
					near = d
					mark = o
		if mark:
			t = mark.position + (Vector3(-HL * att, 0, 0) - mark.position).normalized() * 1.7
			return _to(p, t, p.position.distance_to(t) > 6.0)
	return _to(p, t, absf(t.x - p.position.x) > 12.0)

## خط التسلل لفريق: تاني آخر مدافع (أو الكرة، أو نص الملعب)
func _offside_x(side: int) -> float:
	var att := dir(side)
	var xs: Array = []
	for o in players:
		if o.side != side:
			xs.append(o.position.x * att)
	xs.sort()
	var second: float = xs[xs.size() - 2] if xs.size() > 1 else 0.0
	return maxf(maxf(second, ball.position.x * att), 0.0)

## خطوات اللعيبة وهي بتجري
func _tracks() -> void:
	if marks == null:
		marks = Fx.marks(self)
	for p in players:
		var last: Array = _trail.get(p, [p.position, 1.0])
		var moved: float = p.position.distance_to(last[0])
		if moved > 3.0: # اتنقل (ضربة بداية أو تغيير)
			_trail[p] = [p.position, last[1]]
		elif moved > 1.15:
			var way: Vector3 = (p.position - last[0]).normalized()
			if p.vel.length() > 3.2:
				var foot: Vector3 = p.position + Vector3(-way.z, 0, way.x) * 0.14 * last[1]
				Fx.mark(marks, foot, way, 0.34, 0.15, Color(0.09, 0.19, 0.035, clampf(p.vel.length() / 16.0, 0.22, 0.45)))
			_trail[p] = [p.position, -last[1]]

## أثر الرجلين في الزحلقة والوقوع: نجيلة متقلعة وطين
func _scar(from: Vector3, way: Vector3, long: float) -> void:
	if marks == null or way.length() < 0.1:
		return
	way = way.normalized()
	var side := Vector3(-way.z, 0, way.x)
	for k in [-1.0, 1.0]:
		var at: Vector3 = from + way * long * 0.5 + side * 0.14 * k
		Fx.mark(marks, at, way, long * (1.0 if k > 0 else 0.75), 0.13, Color(0.45, 0.31, 0.13, 0.72))
	Fx.mark(marks, from + way * long * 0.35, way, long * 0.9, 0.55, Color(0.08, 0.17, 0.03, 0.45))

## القوة البدنية: من تقييم اللاعب وطبعه
func _power(p: Footballer) -> float:
	return float(p.data.get("rating", 70)) + float(absi(str(p.data.get("name", "")).hash()) % 25 - 12)

func _separate() -> void:
	for i in players.size():
		for j in range(i + 1, players.size()):
			var d := players[i].position - players[j].position
			var l := d.length()
			if l < 0.8 and l > 0.001:
				var push := d / l * (0.8 - l)
				var a := _power(players[i])
				var b := _power(players[j])
				var give := clampf(0.5 + (b - a) / 60.0, 0.2, 0.8) # الأقوى بيتزحزح أقل
				players[i].position += push * give
				players[j].position -= push * (1.0 - give)

# ---------- الكرة ----------
func _release(p: Footballer, v: Vector3) -> void:
	_sfx("kick")
	curl = 0.0
	shot_live = false
	cross_t = 0.0
	owner_p = null
	last_touch = p
	p.cooldown = 0.45
	p.kick()
	bvel = v

func pass_target(p: Footballer, aim: Vector3, blind := 0.22) -> Footballer:
	var a := aim.normalized() if aim.length() > 0.1 else p.facing
	var best: Footballer = null
	var bs := -INF
	for m in players:
		if m.side != p.side or m == p:
			continue
		var d: Vector3 = m.position - p.position
		var dist := d.length()
		var s := a.dot(d / maxf(dist, 0.1)) * 16.0 - absf(dist - 14.0) * 0.5
		for o in players:
			if o.side != p.side and Geometry3D.get_closest_point_to_segment(o.position, p.position, m.position).distance_to(o.position) < 1.5:
				s -= 9.0
		# الممرر أحياناً مايخدش باله من التسلل
		if _offside(p, m) and (blind <= 0.0 or randf() > blind):
			s -= 30.0
		if s > bs:
			bs = s
			best = m
	return best

var aim_line: MeshInstance3D
var aim_ring: MeshInstance3D
var aim_name: Label3D
var switch_t := 0.0

## خط على الأرض يبيّن التمريرة رايحة فين ولمين
func _aim_guide() -> void:
	if aim_line == null:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.95, 0.25, 0.75)
		aim_line = MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1, 0.02, 0.16)
		aim_line.mesh = bm
		aim_line.material_override = mat
		add_child(aim_line)
		aim_ring = _ring(0.62, 0.82, Color("#ffffff"))
		aim_name = Label3D.new()
		aim_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		aim_name.font = load("res://fonts/bold.tres")
		aim_name.font_size = 48
		aim_name.pixel_size = 0.012
		aim_name.outline_size = 12
		aim_name.modulate = Color("#ffef6a")
		add_child(aim_name)
	var on: bool = sp.is_empty() and not done and active != null and owner_p == active and not cfg.get("auto", false) and not cfg.get("drill", false) and pad.aiming_pass() # الخط بيظهر وإنت ماسك التمرير بس
	var to: Footballer = null
	if on:
		to = pass_target(active, stick(pad.direction()), 0.0)
	aim_line.visible = to != null
	aim_ring.visible = to != null
	aim_name.visible = to != null
	if to == null:
		return
	var from := Vector3(active.position.x, 0.05, active.position.z)
	var end := Vector3(to.position.x, 0.05, to.position.z)
	var d := end - from
	aim_line.position = from + d * 0.5
	aim_line.rotation.y = atan2(-d.z, d.x)
	aim_line.scale.x = maxf(d.length() - 1.4, 0.1)
	aim_ring.position = end
	aim_name.text = PreMatch.surname(to.data.name)
	aim_name.position = to.position + Vector3(0, 2.7, 0)

func do_pass(p: Footballer, aim: Vector3, forced: Footballer = null, lead := 0.0) -> void:
	var best := forced if forced != null else pass_target(p, aim)
	if _offside(p, best):
		_call_offside(p, best)
		return
	var target: Vector3 = best.position + best.vel * 0.45 + Vector3(lead * dir(p.side), 0, 0)
	var dv := target - ball.position
	dv.y = 0
	var err := (100.0 - attr(p, "pass")) * 0.0012
	for o in players: # تمريرة تحت الضغط أقل دقة
		if o.side != p.side and o.position.distance_to(p.position) < 2.4:
			err *= 1.8
			break
	if not foe(p) and level() == 0:
		err *= 0.45
	var v := dv.normalized().rotated(Vector3.UP, randf_range(-err, err)) * clampf(dv.length() * 0.7 + 7.0, 9.0, 24.0)
	v.y = 6.0 if dv.length() > 30.0 else 0.0
	_release(p, v)
	receiver = best
	passes += 1

## R2 + اتجاه العصا: كل اتجاه مهارة مختلفة
func do_skill(p: Footballer, v: Vector3) -> void:
	var works := randf() < 0.35 + attr(p, "dribble") * 0.007
	var dot := v.normalized().dot(p.facing) if v.length() > 0.2 else 2.0
	var move := v.normalized() if v.length() > 0.2 else p.facing
	var title := ""
	if dot > 1.5: # بدون اتجاه
		title = "إلاستيكو!"
		for o in players:
			if o.side != p.side and works and o.position.distance_to(p.position) < 3.5:
				o.cooldown = 1.1
				o.vel = Vector3.ZERO
	elif dot > 0.6: # للأمام: رفعة فوق المدافع
		title = "رفعة قوس قزح!"
		_release(p, p.facing * 7.5 + Vector3(0, 5.0, 0))
		receiver = p
		p.cooldown = 0.7
		p.vel = p.facing * speed_of(p, true)
	elif dot < -0.4: # للخلف: روليت
		title = "لفة زيدان!"
		p.skill()
		p.facing = move
		p.position += move * 1.0
	else:
		title = "مقص ومرور!"
		p.position += move * 1.4
		p.facing = move
		p.vel = move * speed_of(p, true)
	if works:
		shield = 0.9
	say(title)

func _cross(p: Footballer, aim: Vector3) -> void:
	var goal := Vector3(HL * dir(p.side), 0, 0)
	var best: Footballer = null
	for m in team(p.side):
		if m != p and not m.keeper and (not _offside(p, m) or randf() < 0.2) and (best == null or m.position.distance_to(goal) < best.position.distance_to(goal)):
			best = m
	if best == null:
		do_pass(p, aim)
		return
	var dv := best.position + best.vel * 0.6 - ball.position
	dv.y = 0
	var flight := clampf(dv.length() / 18.0, 0.7, 1.7)
	var v := dv / flight * 1.18
	v.y = 9.8 * flight / 2.0
	if best and _offside(p, best):
		_call_offside(p, best)
		return
	_release(p, v)
	receiver = best
	passes += 1

## aim_z: يمين/شمال. القوة: واطية/عالية. lift: العصاية لورا ترفعها
func shoot(p: Footballer, power: float, aim_z: float, finesse := false, lift := false, kind := "normal", side := 0.0) -> void:
	shots += 1
	shot_n[p.side] += 1
	if cfg.get("drill", false):
		drill_t = 3.0
	say(line(["تسديدة مقوسة من %s! شوفوا الرسم!", "%s يلفها بوش رجله!"] if finesse else ["%s يسدد!", "%s يطلق القذيفة!", "%s يجرب حظه من بعيد!", "يا ساتر! تصويبة من %s!"]) % p.data.name)
	if kind == "chip":
		say(line(["%s يلعبها ساقطة فوق الحارس!", "لمسة فنان من %s، عايز يعديها من فوق الحارس!"]) % p.data.name)
	elif kind == "low":
		say(line(["%s يسددها أرضية زاحفة!", "كرة أرضية قوية من %s ناحية الزاوية!"]) % p.data.name)
	elif ball.position.y > 0.9:
		say("%s على الطاير!" % p.data.name, true)
	elif power > 0.92:
		say("صاروخ من %s!" % p.data.name)
	receiver = null
	var goal := Vector3(HL * dir(p.side), 0, clampf(aim_z * 1.2, -1, 1) * 2.9)
	var err := (108.0 - attr(p, "shoot")) * 0.13 * (0.45 + power) * (0.55 if finesse else 1.0)
	if not foe(p) and level() == 0:
		err *= 0.6
	goal.z += randf_range(-err, err)
	var v := _shot_velocity(goal, power, lift, kind, attr(p, "shoot"), randf_range(-0.6, 1.0) * err * 0.12)
	p.kick()
	_release(p, v)
	shot_live = true
	shot_t = 0.0
	keeper_tried = false
	keeper_read = [false, false]
	if absf(goal.z) < GOAL_HW:
		on_target += 1
		target_n[p.side] += 1
	if finesse:
		var bend := _bend(v, goal.z, side)
		bvel -= bend * 3.2
		curl_dir = bend
		curl = 1.1
		spin = _spin_for(bvel, bend)

## قوة ماجنوس من لف رأسي: w × v (على المستوى الأفقي)
func _magnus(v: Vector3, w: float) -> Vector3:
	return Vector3(0, w, 0).cross(Vector3(v.x, 0, v.z))

## اللف المطلوب عشان الكرة تقوّس ناحية bend بعجلة حوالي 9 م/ث²
func _spin_for(v: Vector3, bend: Vector3) -> float:
	var flat := Vector3(v.x, 0, v.z)
	if flat.length() < 1.0:
		return 0.0
	return 9.0 / flat.length() * signf(Vector3.UP.cross(flat).dot(bend))

## سرعة الكرة لحظة التسديد (بيستخدمها خط التوضيح كمان)
func _shot_velocity(goal: Vector3, power: float, lift: bool, kind: String, skill_: float, wobble: float) -> Vector3:
	var dv := goal - ball.position
	dv.y = 0
	var pace := 19.0 + power * 14.0 + maxf(0.0, skill_ - 82.0) * 0.18 # الهداف تسديدته أقوى
	var height := lerpf(0.2, 2.05, clampf((power - 0.25) / 0.6, 0.0, 1.0)) + maxf(0.0, power - 0.92) * 11.0
	if lift:
		height = 2.2
		pace *= 0.72
	elif kind == "low":
		height = 0.18
		pace *= 1.06
	height += wobble
	var fly := maxf(0.15, dv.length() / pace)
	var v := dv.normalized() * pace
	v.y = (maxf(0.16, height) - ball.position.y + 4.9 * fly * fly) / fly
	return v

## اتجاه القوس: side من سحب اللاعب (يمين/شمال المسدد)، ولو صفر ناحية الزاوية
func _bend(v: Vector3, goal_z: float, side: float) -> Vector3:
	var right := Vector3(v.x, 0, v.z).normalized().cross(Vector3.UP)
	if side != 0.0:
		return -right * side
	var c := 1.0 if goal_z >= ball.position.z else -1.0
	return -right if right.z * c < 0 else right

# ---------- خط توضيح التسديدة ----------
var _aim: MeshInstance3D

func _aim_line() -> void:
	var p: Footballer = active
	var show: bool = pad.visible and pad.shot_start >= 0 and p != null and owner_p == p
	if _aim == null:
		if not show:
			return
		_aim = MeshInstance3D.new()
		_aim.mesh = ImmediateMesh.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.no_depth_test = true
		_aim.material_override = mat
		add_child(_aim)
	var im: ImmediateMesh = _aim.mesh
	im.clear_surfaces()
	_aim.visible = show
	if not show:
		return
	var power: float = pad.charge()
	var kind: String = pad.shot_kind
	if kind == "curve":
		power *= 0.85
	var push: Vector2 = pad.direction()
	var goal := Vector3(HL * dir(p.side), 0, clampf(stick(push).z * speed_of(p, false) * 1.2, -1, 1) * 2.9)
	var v := _shot_velocity(goal, power, kind == "chip", kind, attr(p, "shoot"), 0.0)
	var bend := Vector3.ZERO
	if kind == "curve":
		bend = _bend(v, goal.z, pad.curve_side)
		v -= bend * 3.2
	var swirl := _spin_for(v, bend)
	var at := ball.position
	var left := 1.0
	var col := Color(1.0, 0.88, 0.2).lerp(Color(1.0, 0.25, 0.2), power)
	var step := 1.0 / 30.0
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var drawn := 0
	for i in 60:
		var was := at
		if kind == "curve" and left > 0.0:
			left -= step
			v += _magnus(v, swirl) * step
			swirl *= exp(-0.35 * step)
		v.y -= 9.8 * step
		at += v * step
		at.y = maxf(0.12, at.y)
		var w := Vector3(-v.z, 0, v.x).normalized() * 0.17
		if i % 3 != 2: # خط متقطع
			for q in [was - w, was + w, at + w, was - w, at + w, at - w]:
				im.surface_set_color(Color(col, 0.9))
				im.surface_add_vertex(q)
				drawn += 1
		if absf(at.x) >= HL:
			break
	if drawn == 0:
		im.surface_add_vertex(at)
		im.surface_add_vertex(at)
		im.surface_add_vertex(at)
	im.surface_end()

func _try_steal(p: Footballer, chance: float) -> void:
	if owner_p == null or owner_p.side == p.side:
		return
	var c := chance + (attr(p, "rating") - attr(owner_p, "dribble")) * 0.006
	p.cooldown = 0.6
	if foe(p):
		c *= [0.5, 1.0, 1.25][level()]
		if level() == 0:
			p.cooldown = 1.1
	elif level() == 0:
		c *= 1.35
	if randf() < (0.13 if p.data.has("me") else 0.11) and not owner_p.keeper:
		_foul(p, owner_p)
		return
	if randf() < c:
		owner_p.cooldown = 0.8
		owner_p = p
		last_touch = p

func _ball_step(delta: float) -> void:
	if not sp.is_empty():
		return
	shield = maxf(0.0, shield - delta)
	if owner_p:
		var run := clampf((owner_p.vel.length() - 2.0) / 5.0, 0.0, 1.0)
		var t := owner_p.position + owner_p.facing * (0.52 + 0.45 * run * absf(sin(owner_p.stride())))
		ball.position = ball.position.lerp(Vector3(t.x, 0.16, t.z), minf(1.0, delta * 18.0))
		bvel = owner_p.vel
		ball.rotate_z(-owner_p.vel.x * delta * 4.0)
		for o in players:
			if owner_p and sp.is_empty() and o.side != owner_p.side and o.cooldown <= 0.0 and shield <= 0.0 and not (owner_p.keeper) and o.position.distance_to(ball.position) < 1.0:
				_try_steal(o, 0.2)
	else:
		bvel.y -= 9.8 * delta
		if curl > 0.0: # ماجنوس: القوة عمودية على سرعة الكرة ومحور لفها
			curl -= delta
			bvel += _magnus(bvel, spin) * delta
			spin *= exp(-0.35 * delta)
			ball.rotate_y(spin * delta * 40.0)
		ball.position += bvel * delta
		ball.rotate_z(-bvel.x * delta * 3.0)
		ball.rotate_x(bvel.z * delta * 3.0)
		if ball.position.y < 0.16:
			ball.position.y = 0.16
			bvel.y = -bvel.y * 0.45 if bvel.y < -2.0 else 0.0
			bvel.x *= 1.0 - 0.7 * delta
			bvel.z *= 1.0 - 0.7 * delta
		if absf(ball.position.x) <= HL and absf(ball.position.z) <= HW: # بعد الخط مفيش لمس
			_touches()
	shadow.position = Vector3(ball.position.x, 0.02, ball.position.z)
	_check_out()

func _touches() -> void:
	for p in players:
		if p.cooldown > 0.0 or (p.busy() and not (p.keeper and p.diving())):
			continue
		var flat := Vector2(p.position.x - ball.position.x, p.position.z - ball.position.z).length()
		var speed := bvel.length()
		var theirs := last_touch != null and last_touch.side != p.side
		if p.keeper and shot_live and theirs and speed > 9.0:
			if keeper_tried or flat > 1.9 or ball.position.y > 2.6:
				continue
			_keeper_save(p, flat, speed)
			return
		# ضربة رأس من العرضيات
		if not p.keeper and cross_t > 0.0 and ball.position.y > 1.1 and ball.position.y < 2.7 and flat < 1.15:
			_header(p)
			return
		var reach := 1.3 if p.keeper else (0.95 if not theirs else 0.6)
		if flat < reach * (1.3 if p == receiver else 1.0) and ball.position.y < (2.4 if p.keeper else (2.3 if p.jumping() else 1.8)):
			if not p.keeper and speed > 20.0:
				bvel = bvel.bounce((ball.position - p.position).normalized()) * 0.4
				last_touch = p
				shot_live = false
				p.cooldown = 0.3
				return
			_gain(p)
			return

func _gain(p: Footballer) -> void:
	if owner_p == null and last_touch != null and last_touch.side != p.side and not done:
		_praise(p.data.name, 0.15)
	if p == receiver:
		completed += 1
		pass_n[p.side] += 1
		_praise(p.data.name, 0.08)
		if last_touch and last_touch.side == p.side and last_touch != p:
			assist_by[p.side] = last_touch.data.name
	assist_by[1 - p.side] = ""
	owner_p = p
	if not p.keeper:
		p.trap()
	shield = 1.3 if level() == 0 and not foe(p) else 0.8
	receiver = null
	last_touch = p
	shot_live = false
	cross_t = 0.0
	p.cooldown = 0.15
	_chatter(p)

## مكان الكرة المتوقع لما توصل لخط الحارس
func _predict(p: Footballer) -> Dictionary:
	if absf(bvel.x) < 3.0:
		return {}
	var tt := (p.position.x - ball.position.x) / bvel.x
	if tt <= 0.0:
		return {}
	var at := ball.position + bvel * tt
	at.y = maxf(0.16, at.y - 4.9 * tt * tt)
	return {"t": tt, "at": at}

func _launch_dive(p: Footballer, at: Vector3) -> void:
	var reach := at.z - p.position.z
	var middle := absf(reach) < 0.75
	var shift := 0.0 if middle else signf(reach) * clampf(absf(reach) - 1.0, 0.0, 1.7)
	p.facing = Vector3(dir(p.side), 0, 0)
	p.vel = Vector3.ZERO
	p.dive(signf(reach + 0.001) * signf(p.facing.x), at.y, shift, middle)

func _keeper_read() -> void:
	if not shot_live or shot_t < 0.12:
		return
	for p in players:
		if not p.keeper or keeper_read[p.side] or p.busy() or p.cooldown > 0.0 or bvel.x * dir(p.side) > -7.0:
			continue
		if (p == active and not cfg.get("auto", false)) or (versus and p == active2):
			continue # حارسك إنت بتوجهه
		var guess := _predict(p)
		if guess.is_empty() or guess.t > 0.48 or absf(guess.at.z) > GOAL_HW + 1.0 or guess.at.y > GOAL_H + 0.7:
			continue
		keeper_read[p.side] = true
		_launch_dive(p, guess.at)

## محاولة تصدي واحدة لكل تسديدة: السرعة والزاوية والارتفاع بيحددوا
func _keeper_save(p: Footballer, flat: float, speed: float) -> void:
	keeper_tried = true
	var chance := 0.9 + (attr(p, "rating") - 76.0) * 0.007 - (speed - 22.0) * 0.018 - (flat / 1.9) * 0.34 - maxf(0.0, ball.position.y - 1.5) * 0.28
	if foe(p):
		chance += [-0.16, 0.0, 0.05][level()]
	elif level() == 0:
		chance += 0.05
	var side_z := signf(ball.position.z - p.position.z + 0.001)
	if not p.diving():
		p.dive(side_z * signf(p.facing.x + 0.001), ball.position.y, 0.0, flat < 0.7)
	if randf() > clampf(chance, 0.07, 0.9):
		p.cooldown = 1.3
		return
	saves += 1
	save_n[p.side] += 1
	_praise(p.data.name, 1.1)
	say(line(["تصدي رائع من %s!", "الله عليك يا %s! أنقذ فريقه!", "لا لا لا! %s يقول ممنوع المرور!", "إيه التصدي ده يا %s! حيطة!"]) % p.data.name, true)
	last_touch = p
	shot_live = false
	if speed > 20.0 and randf() < 0.65: # يبعدها: ركنية أو ارتداد
		var goal_s := signf(p.position.x)
		if randf() < 0.55:
			bvel = Vector3(goal_s * 7.0, 3.5, side_z * 13.0)
		else:
			bvel = Vector3(-goal_s * 8.0, 3.0, side_z * 7.0)
		p.cooldown = 0.9
	else:
		_gain(p)

func _header(p: Footballer) -> void:
	p.jump()
	for o in players:
		if o != p and not o.keeper and not o.busy() and o.position.distance_to(p.position) < 2.2:
			o.jump()
	cross_t = 0.0
	receiver = null
	var goal := Vector3(HL * dir(p.side), 0, randf_range(-4.4, 4.4))
	if p.position.distance_to(goal) < 14.0:
		var v := (goal - ball.position)
		v.y = 0
		v = v.normalized() * randf_range(14.0, 19.0)
		v.y = randf_range(-2.0, 1.5)
		say(line(["رأسية من %s!", "%s يطير ويحط دماغه!"]) % p.data.name)
		_release(p, v)
		shots += 1
		shot_n[p.side] += 1
		shot_live = true
		shot_t = 0.0
		keeper_tried = false
	else:
		var v := Vector3(dir(p.side) * 11.0, 5.0, randf_range(-8.0, 8.0))
		_release(p, v)

func _check_out() -> void:
	if cfg.get("drill", false):
		_drill_step(get_physics_process_delta_time())
		return
	var b := ball.position
	if absf(b.x) > HL and ((absf(absf(b.z) - GOAL_HW) < 0.17 and b.y < GOAL_H + 0.1) or (absf(b.y - GOAL_H) < 0.15 and absf(b.z) < GOAL_HW)):
		ball.position.x = (HL - 0.1) * signf(b.x)
		bvel = Vector3(-bvel.x * 0.45, absf(bvel.y) * 0.4 + 1.0, bvel.z * 0.5 + randf_range(-4, 4))
		shot_live = false
		say(line(["القائم! يا خسارة!", "القائم يرفض الهدف!"] if b.y < GOAL_H - 0.1 else ["العارضة! يا نهار أبيض!", "العارضة بترجعها! على بعد سنتيمتر!"]), true)
		return
	if absf(b.x) > HL:
		var s := signf(b.x)
		var att_side := 0 if dir(0) == s else 1
		if absf(b.z) < GOAL_HW and b.y < GOAL_H:
			var reviewable: bool = net == null and not cfg.get("ref", false) and not cfg.get("auto", false)
			if reviewable and randf() < 0.07:
				_flash("الهدف اتلغى للتسلل", Color("#e8362d"), "var", 4.5)
				say("الحكم رجع للفار... والهدف اتلغى للتسلل!", true)
				_sfx("whistle")
				shot_live = false
				_set_piece("free", 1 - att_side, Vector3((HL - 14.0) * s, 0, randf_range(-9.0, 9.0)))
				return
			if reviewable and randf() < 0.18:
				say("الفار راجع اللقطة، والهدف سليم!", true)
			score[att_side] += 1
			Stadium.score(self, score[0], score[1])
			if Game.settings.vibrate:
				Input.vibrate_handheld(350)
			var who := last_touch
			if who and who.data.has("me") and who.side == att_side:
				my_goals += 1
			lbl_msg.text = "" # مفيش كلام في نص الشاشة: الشريط الجانبي كفاية
			_sfx("goal")
			_sfx("whistle")
			after_replay = 1 - att_side
			var by: String = who.data.name if who and who.side == att_side else ""
			var helper: String = assist_by[att_side] if assist_by[att_side] != by else ""
			goal_log.append([att_side, by, helper, clampi(ceili(clock), 1, 90)])
			if by:
				_praise(by, 3.0)
			if helper:
				_praise(helper, 2.0)
				say("صناعة رائعة من %s" % helper)
			scorer = who if who and who.side == att_side else team(att_side)[-1]
			owner_p = null
			shot_live = false
			celeb_t = 4.4
			if coaches:
				coaches.goal(att_side)
			_flash("%s  %d'" % [by if by else "هدف عكسي", clampi(ceili(clock), 1, 90)], Color(cfg.teams[att_side].color), "goal", 6.0)
			_confetti(Vector3(HL * s, 1.0, 0), Color(cfg.teams[att_side].color))
			say(["جوووووووول! %s! يا سلام على اللمسة دي، في الدقيقة %d!", "جووووول! الله الله يا %s! هدف ولا أروع في الدقيقة %d!",
				"جووووول! %s يفجّرها! المدرجات بتتهز في الدقيقة %d!", "جوووووول! مش معقول يا %s! تاريخ بيتكتب في الدقيقة %d!"].pick_random() % [scorer.data.name, int(clock) + 1], true)
		elif last_touch and last_touch.side == att_side:
			say(line(["الكرة خارج المرمى!", "فوق المرمى! فرصة ضاعت", "يا راجل! كانت في المتناول"]))
			_set_piece("goal_kick", 1 - att_side, Vector3((HL - 5.5) * s, 0, 4.0 * signf(b.z + 0.001)))
		else:
			corners[att_side] += 1
			_set_piece("corner", att_side, Vector3((HL - 0.3) * s, 0, (HW - 0.3) * signf(b.z + 0.001)))
	elif absf(b.z) > HW:
		_set_piece("throw", 1 - (last_touch.side if last_touch else 0), Vector3(clampf(b.x, -HL + 0.5, HL - 0.5), 0, (HW + 0.25) * signf(b.z)))

func _call_offside(p: Footballer, to: Footballer) -> void:
	off_n[p.side] += 1
	_sfx("whistle")
	var spot := to.position
	var xs: Array = team(1 - p.side).map(func(o): return o.position.x * dir(p.side))
	xs.sort()
	offside_line.position = Vector3(xs[xs.size() - 2] * dir(p.side), 0.03, 0)
	offside_t = 3.0
	if ref_panel:
		ref_panel.incident("offside" if randf() < 0.75 else "level", to, p)
		return
	say(line(["الراية مرفوعة! تسلل على %s", "لا يا %s! استعجلت ووقعت في التسلل", "مصيدة التسلل اشتغلت على %s"]) % to.data.name, true)
	_set_piece("free", 1 - p.side, spot)
	lbl_msg.text = "تسلل"

func _offside(passer: Footballer, to: Footballer) -> bool:
	var d := dir(passer.side)
	var x := to.position.x * d
	if x <= 0.0 or x <= ball.position.x * d + 0.5:
		return false
	var xs: Array = team(1 - passer.side).map(func(o): return o.position.x * d)
	xs.sort()
	return x > xs[xs.size() - 2] + 1.2

func _slide(p: Footballer) -> void:
	var to := owner_p.position - p.position
	to.y = 0
	p.facing = to.normalized()
	p.slide()
	_scar(p.position, p.facing, 2.3)
	p.vel = p.facing * 9.0
	p.position += p.facing * minf(1.6, to.length() - 0.6)
	if randf() < 0.26:
		_foul(p, owner_p)
	elif randf() < 0.62:
		owner_p.cooldown = 0.9
		var v := p.facing * 9.0 + Vector3(0, 1.0, 0)
		_release(p, v)
		say(line(["تدخل نظيف من %s", "%s يقطع الكرة في التوقيت المظبوط", "قراءة ممتازة من %s، وخد الكرة من غير خطأ", "%s زي الجدار، مفيش عبور"]) % p.data.name)
	p.cooldown = 1.0

func _foul(bad: Footballer, victim: Footballer) -> void:
	if ref_panel: # القرار قرارك
		var roll_ := randf()
		ref_panel.incident("foul" if roll_ < 0.65 else ("yellow" if roll_ < 0.92 else "red"), bad, victim)
		return
	fouls[bad.side] += 1
	_sfx("whistle")
	victim.fall()
	_scar(victim.position - victim.facing * 0.5, victim.facing, 1.5)
	bad.vel = Vector3.ZERO
	say(line(["خطأ من %s على %s", "الحكم يصفر! %s عرقل %s", "تدخل قوي من %s، و%s على الأرض"]) % [bad.data.name, victim.data.name])
	var text := "خطأ"
	var roll := randf()
	var side := victim.side
	var spot := victim.position
	var booked := roll < 0.3
	if booked:
		var red := not bad.keeper and (roll < 0.015 or bad.data_cards == 1)
		var second := red and bad.data_cards == 1
		if bad.keeper and bad.data_cards >= 1:
			booked = false
		else:
			bad.data_cards = 2 if red else 1
			if bad.data.has("me"):
				my_cards = bad.data_cards
			_show_card(Color("#e8212e") if red else Color("#ffd400"))
			text = ("إنذار تاني وطرد!  " if second else ("طرد!  " if red else "إنذار  ")) + bad.data.name
			if red:
				red_n[bad.side] += 1
				bug.reds = red_n
			else:
				yellow_n[bad.side] += 1
			events.append([clampi(ceili(clock), 1, 90), bad.side, "red" if red else "yellow", bad.data.name])
			if red:
				say("خرج %s مطرود! فريقه هيكمل ناقص" % bad.data.name, true)
			_flash("%s  %d'" % [bad.data.name, clampi(ceili(clock), 1, 90)], Color(cfg.teams[bad.side].color), "red" if red else "yellow")
			say("الحكم يشهر الكارت %s في وش %s" % ["الأحمر" if red else "الأصفر", bad.data.name], true)
			# الحكم بيجري على مكان الخطأ
			if is_instance_valid(referee):
				referee.position = Vector3(spot.x, 0, spot.z) + Vector3(1.4, 0, 1.2)
				referee.facing = (bad.position - referee.position).normalized()
			if red:
				if bad.data.has("me"):
					cfg.auto = true
					sub_minute = clock
				players.erase(bad)
				bad.queue_free()
				if active == bad:
					active = null
				if receiver == bad:
					receiver = null
	if not booked and roll < 0.55:
		say("الحكم بيحذّر %s شفوياً" % bad.data.name)
	if victim.data.has("me") and injured_games == 0 and randf() < (0.16 if victim.energy < 35.0 else 0.05):
		injured_games = randi_range(1, 4)
		sub_minute = clock
		text = "إصابة! الجهاز الطبي نزل الملعب"
		say("%s مش قادر يكمل" % victim.data.name)
		cfg.auto = true
	elif not net and not cfg.get("drill", false) and randf() < (0.12 if victim.energy < 40.0 else 0.05):
		_injure(victim)
	var d := dir(side)
	if spot.x * d > HL - 16.5 and absf(spot.z) < 20.16:
		_set_piece("penalty", side, Vector3((HL - 11.0) * d, 0, 0))
	else:
		_set_piece("free", side, Vector3(clampf(spot.x, -HL + 2, HL - 2), 0, clampf(spot.z, -HW + 1, HW - 1)))
	lbl_msg.text = text if sp.type == "free" else text + "\nضربة جزاء!"

## تنفيذ قرار الحكم: 0 استمرار، 1 خطأ، 2 إنذار، 3 طرد، 4 تسلل
func ref_apply(choice: int, bad: Footballer, victim: Footballer) -> void:
	offside_line.visible = false
	offside_t = 0.0
	if choice == 0 or not is_instance_valid(bad) or not is_instance_valid(victim):
		return
	if choice == 4:
		_set_piece("free", 1 - victim.side, victim.position)
		lbl_msg.text = "تسلل"
		return
	fouls[bad.side] += 1
	var spot := victim.position
	var side := victim.side
	if choice >= 2:
		var red := choice == 3 or bad.data_cards == 1
		if red and bad.keeper:
			red = false
		bad.data_cards = 2 if red else 1
		ref_panel.count_card(red)
		_show_card(Color("#e8212e") if red else Color("#ffd400"))
		events.append([clampi(ceili(clock), 1, 90), bad.side, "red" if red else "yellow", bad.data.name])
		_flash("%s  %d'" % [bad.data.name, clampi(ceili(clock), 1, 90)], Color(cfg.teams[bad.side].color), "red" if red else "yellow")
		if red:
			say("خرج %s مطرود! فريقه هيكمل ناقص" % bad.data.name, true)
			red_n[bad.side] += 1
			bug.reds = red_n
			players.erase(bad)
			if active == bad:
				active = null
			if receiver == bad:
				receiver = null
			if owner_p == bad:
				owner_p = null
			bad.queue_free()
	var d := dir(side)
	if spot.x * d > HL - 16.5 and absf(spot.z) < 20.16:
		_set_piece("penalty", side, Vector3((HL - 11.0) * d, 0, 0))
		lbl_msg.text = "ضربة جزاء!"
	else:
		_set_piece("free", side, Vector3(clampf(spot.x, -HL + 2, HL - 2), 0, clampf(spot.z, -HW + 1, HW - 1)))
		lbl_msg.text = "خطأ"

# ---------- الكرات الثابتة ----------
func _set_piece(type: String, side: int, pos: Vector3) -> void:
	var d := dir(side)
	var goal := Vector3(HL * d, 0, 0)
	var mine := team(side).filter(func(p): return not p.keeper)
	var theirs := team(1 - side).filter(func(p): return not p.keeper)
	var taker: Footballer = null
	if type == "goal_kick":
		taker = team(side).filter(func(p): return p.keeper)[0]
	elif type == "penalty" or (type == "free" and pos.distance_to(goal) < 32.0) or type == "corner":
		var k := "shoot" if type != "corner" else "pass"
		for p in mine:
			if taker == null or attr(p, k) > attr(taker, k):
				taker = p
		for p in mine:
			if p.data.has("me") and type != "corner" and attr(p, k) >= attr(taker, k) - 6.0:
				taker = p
	else:
		for p in mine:
			if taker == null or p.position.distance_to(pos) < taker.position.distance_to(pos):
				taker = p
	mine.erase(taker)
	var spots := {}
	var nearest_first := func(list: Array):
		list.sort_custom(func(a, b): return a.position.distance_to(pos) < b.position.distance_to(pos))
	var direct := type == "free" and pos.distance_to(goal) < 32.0
	var wall := []
	match type:
		"throw":
			nearest_first.call(mine)
			nearest_first.call(theirs)
			var inz := -signf(pos.z)
			var off := [Vector3(d * 7, 0, inz * 5), Vector3(-d * 6, 0, inz * 7), Vector3(d * 1, 0, inz * 13)]
			for i in mini(3, mine.size()):
				spots[mine[i]] = pos + off[i]
			for i in mini(3, theirs.size()):
				spots[theirs[i]] = pos + off[i] + Vector3(d * 1.2, 0, inz * 1.2)
		"corner", "free":
			if type == "corner" or direct:
				mine.sort_custom(func(a, b): return a.home.x * d > b.home.x * d)
				theirs.sort_custom(func(a, b): return a.position.distance_to(goal) < b.position.distance_to(goal))
				var box := [Vector3(HL - 7, 0, -3), Vector3(HL - 9, 0, 2), Vector3(HL - 5.5, 0, 4), Vector3(HL - 11, 0, -6), Vector3(HL - 13, 0, 7)]
				if direct:
					var to := (goal - pos).normalized()
					var across := Vector3(-to.z, 0, to.x)
					for i in mini(4, theirs.size()):
						wall.append(theirs[i])
						spots[theirs[i]] = pos + to * 9.15 + across * (i - 1.5) * 0.75
				var j := 0
				for i in mini(box.size(), mine.size()):
					var b: Vector3 = Vector3(box[i].x * d, 0, box[i].z)
					spots[mine[i]] = b
					var mark_i := i + wall.size()
					if mark_i < theirs.size():
						spots[theirs[mark_i]] = b + (goal - b).normalized() * 1.1
						j = mark_i + 1
				if mine.size() > 5:
					spots[mine[5]] = Vector3((HL - 22) * d, 0, -5)
				if j < theirs.size():
					spots[theirs[j]] = Vector3((HL - 3) * d, 0, signf(pos.z + 0.01) * 3.3)
			else:
				for p in theirs:
					if p.position.distance_to(pos) < 9.15:
						spots[p] = pos + (goal - pos).normalized() * 9.5 + Vector3(0, 0, randf_range(-3, 3))
		"penalty":
			var all := mine + theirs
			for i in all.size():
				spots[all[i]] = Vector3((HL - 18.5 - (i % 2) * 2.5) * d, 0, -16.0 + 32.0 * i / maxf(all.size() - 1.0, 1.0))
		"goal_kick":
			for i in theirs.size():
				if theirs[i].position.x * -dir(side) > HL - 18.0:
					spots[theirs[i]] = Vector3(-(HL - 19.0) * d, 0, theirs[i].position.z)
	for p in team(1 - side):
		if p.keeper and type != "goal_kick":
			spots[p] = Vector3((HL - 0.5) * d, 0, 0.0 if type != "corner" else signf(pos.z) * 1.0)
	var back := pos - (goal - pos).normalized() * (2.2 if type == "penalty" else (1.4 if type == "free" else 0.55))
	spots[taker] = pos if type == "throw" else back
	var human: bool = versus or (not cfg.get("auto", false) and side == human_side() and (not cfg.get("lock", false) or taker == locked()))
	if versus and side != human_side():
		active2 = taker
	elif human:
		active = taker
	owner_p = taker
	last_touch = taker
	receiver = null
	shot_live = false
	cross_t = 0.0
	curl = 0.0
	bvel = Vector3.ZERO
	ball.position = pos + Vector3(0, 0.16, 0)
	if type in ["corner", "penalty"]:
		say(("ركنية، %s هينفذها" if type == "corner" else "ضربة جزاء! %s على الكرة") % taker.data.name, type == "penalty")
	elif direct:
		say(line(["ضربة حرة خطيرة، %s واقف على الكرة", "فرصة من ثابتة، و%s بيحسب خطواته", "الحيطة بتترص، و%s مركز على الزاوية"]) % taker.data.name)
	for p in players:
		p.vel = Vector3.ZERO
	sp = {"type": type, "side": side, "pos": pos, "taker": taker, "spots": spots, "wall": wall, "t": 0.0,
		"wait": 1.7 if type == "throw" else 2.8, "human": human, "direct": direct}
	if type == "corner": # الكاميرا بتقطع على الركنية، فالكل بيبقى في مكانه
		for p in spots:
			p.position = spots[p]
			var look: Vector3 = (goal if p == taker else pos) - p.position
			look.y = 0
			if look.length() > 0.1:
				p.facing = look.normalized()
			p.rotation.y = atan2(-p.facing.z, p.facing.x)
	lbl_msg.text = {"throw": "رمية تماس", "corner": "ضربة ركنية", "free": "ضربة حرة", "penalty": "ضربة جزاء!", "goal_kick": "ضربة مرمى"}[type]
	pause_t = 0.0

func _set_piece_step(delta: float) -> void:
	sp.t += delta
	var taker: Footballer = sp.taker
	var pos: Vector3 = sp.pos
	var goal := Vector3(HL * dir(sp.side), 0, 0)
	if sp.t > 1.1 and lbl_msg.text != "" and card_t <= 0.0:
		lbl_msg.text = ""
	for p in players:
		var want := Vector3.ZERO
		if sp.spots.has(p) and not p.busy():
			var spot: Vector3 = sp.spots[p]
			if sp.type == "corner" and p != taker and not p.keeper: # زحمة ومزاحمة في المنطقة
				var k := float(p.get_index())
				spot += Vector3(sin(sp.t * 2.3 + k), 0, cos(sp.t * 1.7 + k * 2.0)) * 0.7
			var to: Vector3 = spot - p.position
			to.y = 0
			if to.length() > 0.25:
				want = to.normalized() * minf(15.0, to.length() * 4.0)
		p.vel = p.vel.move_toward(want, 45.0 * delta)
		p.position += p.vel * delta
		if p.vel.length() > 0.8:
			p.facing = p.vel.normalized()
		else:
			var look := (goal if p == taker and sp.type != "throw" else pos) - p.position
			look.y = 0
			if sp.type == "throw" and p == taker:
				look = Vector3(0, 0, -signf(pos.z))
			if look.length() > 0.1:
				p.facing = look.normalized()
		p.watch = ball.position if ball else Vector3.INF
		p.animate(delta)
	if sp.type == "throw":
		taker.hold_up = 0.2
		ball.position = taker.position + Vector3(0, 2.1, 0)
	radar.queue_redraw()
	if sp.type == "corner":
		radar.visible = false
	marker.visible = sp.human
	marker.position = taker.position + Vector3(0, 0.04, 0)
	name_tag.visible = true
	name_tag.text = taker.data.name
	name_tag.position = taker.position + Vector3(0, 2.9, 0)
	pad.defending = false
	if sp.t < 1.0:
		for k in ["pass", "through", "lob", "r2"]:
			pad.take(k)
		pad.take_shot()
		return
	if sp.human:
		if sp.t < 1.4:
			say("اختار: تمرير أو عرضية أو تسديد")
		var pd = net.remote if versus and sp.side != human_side() else pad
		var power: float = pd.take_shot()
		var aim: Vector2 = pd.direction()
		var how := ""
		if power >= 0.0:
			how = "shoot"
		for k in ["pass", "through", "lob"]:
			if pd.take(k):
				how = k
		if how == "" and sp.t > 8.0:
			how = "auto"
		if sp.type == "corner": # العلامة: الكرة هتنزل فين
			var target := _corner_target(Vector3(aim.x, 0, aim.y))
			corner_mark.visible = how == ""
			corner_mark.position = Vector3(target.x, 0.05, target.z)
		if how != "":
			if sp.type == "corner":
				_execute(how, Vector3(aim.x, 0, aim.y), maxf(power, 0.5))
				return
			_execute(how, Vector3(aim.x, 0, aim.y) if pd is RemotePad else stick(aim), maxf(power, 0.5))
	elif sp.t >= sp.wait and (sp.t >= 5.0 or _in_place()):
		_execute("auto", Vector3.ZERO, randf_range(0.45, 0.75))

## العصاية بالنسبة للكاميرا اللي ورا الركنية: يمين/شمال وقريب/بعيد
func _corner_target(aim: Vector3) -> Vector3:
	var d := dir(sp.side)
	var base := Vector3((HL - 8.0) * d, 1.9, 0)
	var ahead: Vector3 = base - sp.pos
	ahead.y = 0
	ahead = ahead.normalized()
	var right := ahead.cross(Vector3.UP)
	var at := base + (right * aim.x - ahead * aim.z) * 7.0
	at.x = clampf(at.x * d, HL - 15.0, HL - 3.0) * d
	at.z = clampf(at.z, -10.0, 10.0)
	return at

func _in_place() -> bool:
	for p in sp.spots:
		if is_instance_valid(p) and Vector2(p.position.x - sp.spots[p].x, p.position.z - sp.spots[p].z).length() > 1.5:
			return false
	return true

## يرمي الكرة على قوس لنقطة محددة في زمن محدد
func _loft(from: Vector3, to: Vector3, t: float) -> Vector3:
	var v := (to - from) / t
	v.y = (to.y - from.y + 4.9 * t * t) / t
	return v

func _execute(how: String, aim: Vector3, power: float) -> void:
	var type: String = sp.type
	var side: int = sp.side
	var pos: Vector3 = sp.pos
	var taker: Footballer = sp.taker
	var wall: Array = sp.wall
	var direct: bool = sp.direct
	var d := dir(side)
	var goal := Vector3(HL * d, 0, 0)
	var picked := _corner_target(aim) if type == "corner" else Vector3.ZERO
	corner_mark.visible = false
	sp = {}
	lbl_msg.text = ""
	_sfx("whistle")
	taker.cooldown = 0.9
	var mates := team(side).filter(func(p): return p != taker and not p.keeper)
	if how == "auto":
		if type == "penalty" or (direct and absf(pos.z) < 16.0):
			how = "shoot"
		elif type == "corner" or type == "goal_kick" or direct:
			how = "lob"
		else:
			how = "pass"
	if type == "penalty":
		shoot(taker, clampf(power, 0.35, 0.7), aim.z if absf(aim.z) > 0.15 else (1.0 if randf() < 0.5 else -1.0) * randf_range(0.5, 0.95))
		bvel.y = minf(bvel.y, 3.5)
		for p in team(1 - side):
			if p.keeper:
				var guess := 1.0 if randf() < 0.5 else -1.0
				_launch_dive(p, Vector3(p.position.x, randf_range(0.3, 1.8), p.position.z + guess * 2.6))
				keeper_read = [true, true]
		return
	if type == "free" and how == "shoot":
		for p in wall:
			if is_instance_valid(p):
				p.jump()
		shoot(taker, clampf(power, 0.45, 0.8), aim.z if absf(aim.z) > 0.15 else randf_range(-1, 1), true)
		bvel.y = clampf(pos.distance_to(goal) * 0.27, 5.2, 7.5)
		return
	if how == "lob" or (how == "shoot" and type != "throw"):
		var target := Vector3((HL - randf_range(6.0, 10.0)) * d, 1.9, randf_range(-5.0, 5.0))
		if type == "goal_kick" or (type == "free" and not direct):
			target = Vector3(clampf(pos.x + d * 34.0, -HL + 8, HL - 8), 0.5, randf_range(-18, 18))
		if type == "corner":
			if aim.length() > 0.2:
				target = picked
			var kick := _loft(ball.position, target, 1.3)
			kick.x -= d * 2.9 # تطلع لبرّه وتلف على المرمى
			_release(taker, kick)
			curl_dir = Vector3(d, 0, 0) * 0.56
			curl = 1.3
			corner_t = 2.3
			corner_side = side
			corner_from = pos
		else:
			_release(taker, _loft(ball.position, target, 1.25))
		var best: Footballer = null
		for p in mates:
			if best == null or p.position.distance_to(target) < best.position.distance_to(target):
				best = p
		receiver = best
		if type == "corner" or (type == "free" and direct):
			cross_t = 2.2
			cross_side = side
		return
	var best: Footballer = null
	var score_b := -INF
	for p in mates:
		var to: Vector3 = p.position - pos
		var dist: float = to.length()
		var val: float = -absf(dist - 10.0) + (to.normalized().dot(aim.normalized()) * 12.0 if aim.length() > 0.2 else to.x * d * 0.1)
		if val > score_b:
			score_b = val
			best = p
	receiver = best
	passes += 1
	if type == "throw":
		var t := clampf(ball.position.distance_to(best.position) / 14.0, 0.45, 1.4)
		_release(taker, _loft(ball.position, best.position + Vector3(0, 0.6, 0), t))
	else:
		var v := best.position - ball.position
		v.y = 0
		_release(taker, v.normalized() * clampf(v.length() * 1.15 + 5.0, 9.0, 24.0))
	receiver = best

# ---------- الحكم ----------
func _build_referee() -> void:
	referee = Footballer.new()
	referee.data = {"name": "الحكم"}
	if cfg.get("ref", false):
		referee.data["look"] = Game.settings.look
	referee.hero = true
	referee.lite = true
	referee.build(Color("#ffd60a"), Color("#141418"))
	referee.scale *= Vector3(1.18, 1.12, 1.18)
	var tag := Label3D.new()
	tag.text = "الحكم"
	tag.font = load("res://fonts/bold.tres")
	tag.font_size = 40
	tag.outline_size = 12
	tag.pixel_size = 0.008
	tag.modulate = Color("#ffb45e")
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.position = Vector3(0, 2.35, 0)
	if cfg.get("ref", false):
		tag.text = "إنت"
	referee.add_child(tag)
	referee.position = Vector3(6, 0, 9)
	add_child(referee)
	card_mesh = _box(Vector3(0.05, 0.34, 0.24), Vector3.ZERO, Color.YELLOW)
	_still.pop_back() # بيتحرك أو له خامة لوحده
	card_mesh.visible = false
	for s in [-1.0, 1.0]:
		for t in [-1.0, 1.0]: # رايات الركنية
			_box(Vector3(0.05, 1.5, 0.05), Vector3(HL * s, 0.75, HW * t), Color("#f4f4f4"))
			_box(Vector3(0.42, 0.26, 0.02), Vector3((HL - 0.22) * s, 1.36, HW * t), Color("#ffb000"))

func _show_card(c: Color) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	card_mesh.material_override = m
	card_t = 2.2

func _referee_step(delta: float) -> void:
	if not is_instance_valid(referee):
		return
	var want := Vector3(ball.position.x - signf(ball.position.x + 0.1) * 6.0, 0, clampf(ball.position.z + 8.0, -HW + 3, HW - 3))
	var to := want - referee.position
	if ref_panel: # إنت الحكم: بتتحرك بالعصاية
		var push: Vector2 = pad.direction()
		referee.vel = referee.vel.move_toward(Vector3(push.x, 0, push.y) * (8.0 if pad.held("sprint") else 5.5), 30.0 * delta)
		referee.position.x = clampf(referee.position.x, -HL, HL)
		referee.position.z = clampf(referee.position.z, -HW, HW)
	else:
		referee.vel = referee.vel.move_toward(to.limit_length(1.0) * 5.0 if to.length() > 2.0 else Vector3.ZERO, 12.0 * delta)
	if card_t > 0.0:
		card_t -= delta
		referee.vel = Vector3.ZERO
		referee.hold_one = 0.1
	referee.position += referee.vel * delta
	var look := referee.vel if referee.vel.length() > 0.5 else ball.position - referee.position
	look.y = 0
	referee.facing = look.normalized()
	referee.animate(delta)
	card_mesh.visible = card_t > 0.0
	card_mesh.position = referee.position + Vector3(0, 2.25, 0)

# ---------- التبديل ----------
func _check_sub() -> void:
	var me_p := locked()
	if me_p == null or cfg.get("auto", false) or cfg.get("drill", false) or clock < 62.0 or me_p.energy > 24.0:
		return
	sub_minute = clock
	cfg.auto = true
	lbl_msg.text = "المدرب بيبدّلك علشان ترتاح"
	pause_t = 2.0
	say("تبديل: %s يغادر وسط تصفيق الجماهير" % me_p.data.name)

func _record() -> void:
	var f := [ball.position]
	for p in players:
		f.append([p, p.position, p.facing, p.vel, p.net_state()])
	history.append(f)
	if history.size() > 240:
		history.pop_front()

func _replay_step(delta: float) -> void:
	# إعادة الهدف بكاميرا قريبة وحركة بطيئة
	replay_i += delta * 36.0
	if replay_i < 0.0:
		for p in players:
			p.vel = Vector3.ZERO
			p.watch = ball.position if ball else Vector3.INF
			p.animate(delta)
		return
	lbl_msg.text = ""
	var i := int(replay_i) + maxi(0, replay.size() - 180)
	if i >= replay.size():
		replay = []
		history = []
		lbl_msg.text = ""
		cam.fov = 27.0
		kickoff(after_replay)
		return
	var f: Array = replay[i]
	ball.position = f[0]
	shadow.position = Vector3(f[0].x, 0.02, f[0].z)
	marker.visible = false
	name_tag.visible = false
	for k in range(1, f.size()):
		var e: Array = f[k]
		if is_instance_valid(e[0]):
			e[0].position = e[1]
			e[0].facing = e[2]
			e[0].vel = e[3]
			e[0].net_apply(e[4])
			e[0].animate(delta)
	cam.fov = 24.0
	var s := signf(f[0].x)
	cam.position = cam.position.lerp(Vector3(f[0].x - s * 14.0, 6.0, f[0].z + 20.0), minf(1.0, delta * 4.0))
	cam.look_at(f[0] + Vector3(0, 1, 0))

var halted := false # المباراة واقفة في غرفة اللبس

func _half_time() -> void:
	half = 2
	clock = 45.0
	for p in players:
		p.home.x = -p.home.x
	kickoff(1)
	lbl_msg.text = "نهاية الشوط الأول"
	say(line(["نهاية الشوط الأول، النتيجة %d - %d", "صافرة نص الماتش، %d - %d، والمدربين عندهم كلام كتير في أوضة اللبس", "خلص الشوط الأول %d - %d، ولسه التاني مخبي مفاجآت"]) % [score[0], score[1]], true)
	pause_t = 2.5
	if cfg.get("manager", false) and not cfg.get("drill", false):
		halted = true
		pad.visible = false
		line_up.open_dressing()

## كل نص ثانية بنسجل أماكن اللاعيبة، وكل فريق متوجه ناحية اليمين
func _sample_heat(delta: float) -> void:
	heat_t -= delta
	if heat_t > 0.0:
		return
	heat_t = 0.5
	if heat.is_empty():
		for side in 2:
			var grid := PackedFloat32Array()
			grid.resize(HEAT_W * HEAT_H)
			heat.append(grid)
	for p in players:
		if not appeared.has(p.data.name):
			appeared[p.data.name] = p.side
		if p.keeper:
			continue
		var d := dir(p.side)
		var x := clampi(int((p.position.x * d + HL) / (HL * 2.0) * HEAT_W), 0, HEAT_W - 1)
		var y := clampi(int((p.position.z * d + HW) / (HW * 2.0) * HEAT_H), 0, HEAT_H - 1)
		heat[p.side][y * HEAT_W + x] += 4.0 if p == owner_p else 1.0

## تقييم كل لاعب من 10
func ratings() -> Array:
	var out := []
	for n in appeared:
		var side: int = appeared[n]
		var res := signi(score[side] - score[1 - side])
		out.append({"name": n, "side": side, "rating": clampf(6.2 + res * 0.3 + rating_pts.get(n, 0.0) * 0.35, 4.5, 10.0)})
	out.sort_custom(func(a, b): return a.rating > b.rating)
	return out

## شاشة التقرير، وبعدها نرجع للمسيرة
func _show_report(final_score: Array, simulated: bool) -> void:
	if sounds.has("crowd"):
		sounds.crowd.stop()
	if net and net.host and not net.ended:
		net.report()
		net.ended = true
	var goals := my_goals
	if not cfg.get("report", false):
		finished.emit(final_score, goals)
		return
	halted = true
	pad.visible = false
	var r := Report.new()
	r.m = self
	r.final_score = final_score
	r.simulated = simulated
	name_tag.visible = false
	marker.visible = false
	lbl_msg.text = ""
	hud.add_child(r)
	r.done.connect(func(): finished.emit(final_score, goals))

func _full_time() -> void:
	done = true
	sim_speed = 1
	_sfx("whistle")
	say(line(["نهاية المباراة %d - %d. ليلة للذكرى!", "صافرة النهاية! %d - %d، شكراً على المتعة", "خلاص! انتهى الكلام بنتيجة %d - %d"]) % [score[0], score[1]], true)
	var total := maxf(poss[0] + poss[1], 0.1)
	lbl_msg.text = "انتهت المباراة  %d - %d\nالاستحواذ %d%% - %d%%\nالأخطاء %d - %d" % [score[0], score[1], roundi(poss[0] / total * 100), roundi(poss[1] / total * 100), fouls[0], fouls[1]]
	await get_tree().create_timer(2.0).timeout
	if net and net.host:
		net.report()
		net.ended = true
	if coaches and cfg.get("report", false):
		await coaches.ceremony()
	_show_report(score.duplicate(), false)

## اتجاه العصا حسب الكاميرا
func stick(aim: Vector2) -> Vector3:
	if fp_on: # منظور أول: لفوق = قدامك، ويمين = يمين الكاميرا
		var f := Vector3(cos(fp_yaw), 0, sin(fp_yaw))
		return f * -aim.y + Vector3(-f.z, 0, f.x) * aim.x
	if Touchline._cam() == 3:
		var att := dir(human_side())
		return Vector3(-aim.y * att, 0, aim.x * att)
	return Vector3(aim.x, 0, aim.y)

## منظور أول: الكاميرا بعين اللاعب اللي معاك
var fp_on := false
var fp_yaw := 0.0
var _fp_pitch := 0.14
var _fp_who: Footballer
var _fp_bob := 0.0

func _fp_camera(p: Footballer, delta: float) -> void:
	var goal_way := Vector3(HL * dir(p.side), 0, 0) - p.position
	var to_ball := ball.position - p.position
	to_ball.y = 0
	# معاك الكرة: بص على المرمى. من غيرها: عينك على الكرة (ومن قريب ما تلفش فجأة)
	var look := goal_way
	if owner_p != p:
		var k := smoothstep(2.0, 6.0, to_ball.length())
		look = goal_way.normalized().slerp(to_ball.normalized(), k) if to_ball.length() > 0.1 else goal_way
	var yaw := atan2(look.z, look.x)
	var fresh := not fp_on
	if fresh:
		fp_yaw = yaw
	else:
		var turn := wrapf(yaw - fp_yaw, -PI, PI)
		fp_yaw = wrapf(fp_yaw + clampf(turn * minf(1.0, delta * 3.6), -delta * 2.8, delta * 2.8), -PI, PI)
	var f := Vector3(cos(fp_yaw), 0, sin(fp_yaw))
	var speed := p.vel.length()
	_fp_bob += delta * speed * 2.1
	var eye := p.position + Vector3(0, 1.84 * p.scale.y + sin(_fp_bob) * 0.028 * minf(1.0, speed / 6.0), 0) + f * 0.18 # قدام الوش، فما تشوفش راسك ولا شعرك
	var pitch := clampf(atan2(eye.y - ball.position.y, maxf(to_ball.length(), 0.6)) * 0.55, 0.1, 0.6 if owner_p == p else 0.5) # معاك الكرة: تشوفها عند رجلك
	_fp_pitch = pitch if fresh else lerpf(_fp_pitch, pitch, minf(1.0, delta * 4.0))
	cam.fov = 74.0
	cam.position = eye if fresh or cam.position.distance_to(eye) < 0.8 else cam.position.lerp(eye, minf(1.0, delta * 9.0))
	cam.look_at(cam.position + f * cos(_fp_pitch) + Vector3(0, -sin(_fp_pitch), 0))
	if _fp_who != p:
		_fp_show()
		_fp_who = p
		p._head.visible = false # ما تشوفش راسك من جوه
	fp_on = true

func _fp_show() -> void:
	if _fp_who and is_instance_valid(_fp_who) and _fp_who._head:
		_fp_who._head.visible = true
	_fp_who = null

## رقعة النجيلة تمشي مع اللي الكاميرا بتبص عليه
func _move_turf() -> void:
	if radar: # في منظور أول الرادار ما يغطيش الكرة اللي عند رجلك
		radar.modulate.a = 0.35 if fp_on else 1.0
	if lbl_name: # والاسم اللي تحت كمان يختفي عشان الكرة تبان
		lbl_name.modulate.a = 0.0 if fp_on else 1.0
	if turf_mat == null:
		return
	var f := -cam.global_transform.basis.z
	var reach := clampf(cam.position.y / maxf(-f.y, 0.05), 3.0, 60.0) if f.y < 0.0 else 12.0
	var at := cam.position + f * minf(reach, 12.0 if fp_on else reach)
	turf_mat.set_shader_parameter("center", at)

func _camera(delta: float) -> void:
	_move_turf()
	var was_fp := fp_on
	fp_on = false
	if coaches and coaches.cine:
		_fp_show()
		return
	if ref_panel: # الكاميرا ورا الحكم
		_fp_show()
		cam.fov = 46.0
		var behind := referee.position + Vector3(0, 4.6, 9.5)
		cam.position = cam.position.lerp(behind, minf(1.0, delta * 4.0))
		cam.look_at(cam.position + Vector3(0, -3.6, -10.5))
		return
	if not sp.is_empty() and sp.type == "corner": # ورا اللي بيلعب الركنية
		_fp_show()
		var into := Vector3((HL - 8.0) * dir(sp.side), 0.5, 0)
		var out: Vector3 = sp.pos - into
		out.y = 0
		cam.fov = 44.0
		cam.position = cam.position.lerp(sp.pos + out.normalized() * 10.0 + Vector3(0, 5.6, 0), minf(1.0, delta * 4.0))
		cam.look_at(into.lerp(sp.pos, 0.62))
		return
	if corner_t > 0.0:
		_fp_show()
		corner_t -= delta
		var goal_x := HL * dir(corner_side)
		var box := Vector3(goal_x - 8.0 * dir(corner_side), 1.0, 0)
		if corner_t < 1.9:
			cam.fov = 31.0
			cam.position = cam.position.lerp(box + Vector3(-dir(corner_side) * 5.0, 9.0, 25.0), minf(1.0, delta * 4.0))
			cam.look_at(box)
		else:
			cam.look_at(box.lerp(ball.position, 0.35))
		return
	var mode := Touchline._cam()
	if mode == 5 and not ref_panel and active and is_instance_valid(active) and not cfg.get("auto", false) and corner_t <= 0.0:
		fp_on = was_fp
		_fp_camera(active, delta)
		return
	_fp_show()
	if mode == 5:
		mode = 2
	if cam.fov != 27.0:
		cam.fov = 27.0
	var focus := ball.position
	var zk := 0.55
	if not sp.is_empty():
		var goal := Vector3(HL * dir(sp.side), 0, 0)
		match sp.type:
			"corner":
				focus = ball.position.lerp(goal, 0.75)
				focus.x = goal.x * 0.86
			"free", "penalty":
				if focus.distance_to(goal) < 32.0:
					focus = focus.lerp(goal, 0.45)
			"throw":
				zk = 0.85
	var tx := clampf(focus.x, -45 if not sp.is_empty() else -40, 45 if not sp.is_empty() else 40)
	var tz := focus.z * zk
	var offset := Vector3(0, 16.0, 33.0) # كاميرا البث: أقرب شوية من اللاعيبة زي PES
	var aim := Vector3(0, 0, -7.0) # الكاميرا بتبص لفوق شوية فالمدرجات والإعلانات تبان
	match mode:
		1: # بعيدة
			offset = Vector3(0, 26, 46)
		2: # قريبة
			offset = Vector3(0, 8, 18)
			aim = Vector3(0, 0, -1.5)
			tx = focus.x
			tz = focus.z * 0.92
		3: # طولية خلف الهجمة
			var att := dir(human_side())
			offset = Vector3(-att * 34.0, 15, 0)
			aim = Vector3.ZERO
			tx = clampf(focus.x, -40, 40)
			tz = focus.z * 0.6
		4: # تكتيكية من فوق
			offset = Vector3(0, 58, 22)
			aim = Vector3.ZERO
			tx = focus.x * 0.6
			tz = focus.z * 0.3
	var want := Vector3(tx, 0, tz) + offset
	cam.position = cam.position.lerp(want, minf(1.0, delta * 3.5))
	cam.look_at(cam.position - offset + aim)

# ---------- الواجهة ----------
func _label(size: int, anchor: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", load("res://fonts/bold.tres"))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(anchor, Control.PRESET_MODE_MINSIZE, 14)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(l)
	return l

func _build_hud() -> void:
	hud = CanvasLayer.new()
	add_child(hud)
	pad = load("res://scripts/TouchPad.gd").new()
	hud.add_child(pad)
	bug = load("res://scripts/ScoreBug.gd").new()
	bug.setup(cfg.teams[0], cfg.teams[1])
	hud.add_child(bug)
	lbl_msg = _label(54, Control.PRESET_CENTER)
	lbl_msg.visible = bool(cfg.get("drill", false)) # مفيش كلام في نص الملعب، الشريط والمعلق كفاية
	lbl_msg.grow_vertical = Control.GROW_DIRECTION_BOTH
	lbl_name = _label(22, Control.PRESET_CENTER_BOTTOM)
	lbl_name.grow_vertical = Control.GROW_DIRECTION_BEGIN
	name_tag = Label3D.new()
	name_tag.font = load("res://fonts/bold.tres")
	name_tag.font_size = 48
	name_tag.outline_size = 14
	name_tag.pixel_size = 0.009
	name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_tag.no_depth_test = true
	add_child(name_tag)
	radar = Control.new()
	radar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radar.draw.connect(_draw_radar)
	hud.add_child(radar)
	line_up = Touchline.new(self)
	hud.add_child(line_up)
	comm = _label(24, Control.PRESET_CENTER_TOP)
	comm.position.y += 4
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color(0.02, 0.02, 0.05, 0.75)
	cs.border_color = Color("#c8ff2e")
	cs.border_width_bottom = 3
	cs.set_corner_radius_all(8)
	cs.content_margin_left = 18
	cs.content_margin_right = 18
	comm.add_theme_stylebox_override("normal", cs)
	comm.visible = false
	offside_line = _box(Vector3(0.12, 0.02, HW * 2), Vector3.ZERO, Color("#ffe14a"))
	_still.pop_back() # بيتحرك أو له خامة لوحده
	offside_line.visible = false

func _draw_radar() -> void:
	var view := radar.get_viewport_rect().size
	var sz := Vector2(178, 108) # أصغر عشان الكاميرا القريبة
	var o := Vector2((view.x - sz.x) / 2.0, view.y - sz.y - (84.0 if cfg.get("manager", false) else 44.0))
	radar.draw_rect(Rect2(o, sz), Color(0, 0, 0, 0.4))
	radar.draw_rect(Rect2(o, sz), Color(1, 1, 1, 0.5), false, 1.0)
	radar.draw_line(o + Vector2(sz.x / 2, 0), o + Vector2(sz.x / 2, sz.y), Color(1, 1, 1, 0.5), 1.0)
	var at := func(v: Vector3) -> Vector2: return o + Vector2((v.x + HL) / (HL * 2) * sz.x, (v.z + HW) / (HW * 2) * sz.y)
	for p in players:
		radar.draw_circle(at.call(p.position), 4.5 if p == active else 3.5, Color("#ffe14d") if p == active else Color(cfg.teams[p.side].color))
	radar.draw_circle(at.call(ball.position), 3.0, Color.BLACK)
	if active:
		var bar := Rect2(o + Vector2(0, -14), Vector2(sz.x, 8))
		radar.draw_rect(bar, Color(0, 0, 0, 0.55))
		var e := active.energy / 100.0
		radar.draw_rect(Rect2(bar.position, Vector2(sz.x * e, 8)), Color("#19e6a0") if e > 0.55 else (Color("#ffb020") if e > 0.3 else Color("#ff4d5e")))

func skip_scene() -> void:
	if done:
		return
	if intro_t > 0.0:
		intro_t = 0.001
	elif celeb_t > 0.0 or replay.size() > 0:
		celeb_t = 0.0
		replay = []
		history = []
		lbl_msg.text = ""
		cam.fov = 27.0
		kickoff(after_replay)

## البدلاء المتاحين
func bench(side: int) -> Array:
	var on: Array = team(side).map(func(p): return p.data.name)
	return cfg.teams[side].squad.filter(func(d): return d.name not in on and d.name not in used_subs)

func substitute(side: int, index: int, incoming: Dictionary, why := "") -> void:
	var p: Footballer = team(side)[index]
	used_subs.append(p.data.name)
	var at := clampi(ceili(clock), 1, 90)
	events.append([at, side, "in", incoming.name])
	events.append([at, side, "out", p.data.name])
	appeared[incoming.name] = side
	var reason := why if why else ("تبديل بسبب الإرهاق" if p.energy < 40.0 else "تغيير تكتيكي")
	say("خرج %s %s، ونزل %s" % [p.data.name, reason if why else "في " + reason, incoming.name], true)
	p.data = incoming
	p.keeper = incoming.pos == "GK" and index == 0
	p.energy = 100.0

const INJURIES := ["شد في العضلة الخلفية", "التواء في الكاحل", "كدمة في الركبة", "تمزق في العضلة الضامة", "خبطة في الراس", "إصابة في الكتف", "شد في السمانة"]
var injuries := 0
var auto_subs := 0

## لاعب اتصاب: المعلق يقول السبب، والفريق اللي مش بتدربه بيبدّل لوحده
func _injure(p: Footballer) -> void:
	if p.data.has("me") or p.keeper or injuries >= 3:
		return
	injuries += 1
	var what: String = INJURIES.pick_random()
	var on := team(p.side)
	var spare := bench(p.side)
	if spare.is_empty():
		say("%s مصاب بـ%s وبيكمل على نفسه" % [p.data.name, what], true)
		p.energy = minf(p.energy, 30.0)
		return
	var same := spare.filter(func(d): return d.pos == p.data.pos)
	substitute(p.side, on.find(p), (same if same else spare)[0], "بسبب إصابة: " + what)

## الخصم بيعمل تغييرين تكتيكيين في الشوط التاني
func _auto_subs() -> void:
	if auto_subs >= 2 or done or clock < 62.0 + auto_subs * 14.0:
		return
	auto_subs += 1
	var side := 1 - int(cfg.human)
	var on := team(side)
	var tired: Footballer = null
	for p in on:
		if not p.keeper and not p.data.has("me") and (tired == null or p.energy < tired.energy):
			tired = p
	var spare := bench(side).filter(func(d): return d.pos != "GK")
	if tired == null or spare.is_empty():
		return
	var same := spare.filter(func(d): return d.pos == tired.data.pos)
	substitute(side, on.find(tired), (same if same else spare)[0])

func _skip() -> void:
	if done:
		return
	_end_forward()
	done = true
	replay = []
	if cfg.get("drill", false):
		finished.emit(score, my_goals)
		return
	var left := clampf(1.0 - clock / 90.0, 0.0, 1.0)
	var s := Game.sim_score(Game.team_rating(cfg.teams[0].squad), Game.team_rating(cfg.teams[1].squad))
	_show_report([score[0] + roundi(s[0] * left), score[1] + roundi(s[1] * left)], left > 0.05)
