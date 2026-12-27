class_name NetSync
extends Node
## صاحب الأوضة بيشغّل الماتش ويبعت صورته، والضيف بيعرضها ويبعت أزراره

const RATE := 1.0 / 20.0

var m: Node3D
var link: NetLink
var host := true
var remote := RemotePad.new()
var _t := 0.0
var _taps: Array = []
var _power := -1.0
var _goal := {} # الضيف: آخر مكان مطلوب لكل لاعب
var _ball := Vector3.ZERO
var _ball_v := Vector3.ZERO
var _age := 0.0
var ended := false

func setup(match_node: Node3D, net: NetLink, is_host: bool) -> void:
	m = match_node
	link = net
	host = is_host
	link.got.connect(_on_msg)
	link.closed.connect(_lost)

func event(kind: String, args: Array) -> void:
	if host:
		link.send({"t": "e", "k": kind, "a": args})

func _r(v: float) -> float:
	return snappedf(v, 0.01)

func _pack(p: Footballer) -> Array:
	return [p.get_meta("pid", -1), _r(p.position.x), _r(p.position.z), _r(p.facing.x), _r(p.facing.z), _r(p.vel.x), _r(p.vel.z), p.net_state()]

func _snapshot() -> Dictionary:
	var act: Footballer = m.active2
	var own: Footballer = m.owner_p
	var sc: Footballer = m.scorer if m.celeb_t > 0.0 and is_instance_valid(m.scorer) else null
	var ref: Array = _pack(m.referee)
	ref.append(m.card_t > 0.0)
	return {"t": "s", "b": [_r(m.ball.position.x), _r(m.ball.position.y), _r(m.ball.position.z)],
		"p": m.players.map(_pack), "r": ref, "sc": m.score, "ck": _r(m.clock), "h": m.half, "msg": m.lbl_msg.text,
		"a": act.get_meta("pid") if is_instance_valid(act) else -1, "o": own.get_meta("pid") if is_instance_valid(own) else -1,
		"c": sc.get_meta("pid") if sc else -1, "int": _r(m.intro_t), "red": m.red_n}

func _physics_process(delta: float) -> void:
	if m == null or ended:
		return
	if not host: # نلقط ضغطات الضيف كل فريم
		for k in ["pass", "through", "lob", "r2"]:
			if m.pad.take(k):
				_taps.append(k)
		var pw: float = m.pad.take_shot()
		if pw >= 0.0:
			_power = pw
		_show(delta)
	_t -= delta
	if _t > 0.0:
		return
	_t = RATE
	if host:
		link.send(_snapshot())
	else:
		var v: Vector3 = m.stick(m.pad.direction())
		var held: Array = ["sprint", "r2"].filter(func(k): return m.pad.held(k))
		link.send({"t": "i", "v": [_r(v.x), _r(v.z)], "h": held, "t2": 0, "tap": _taps, "p": _power})
		_taps = []
		_power = -1.0

func _on_msg(d: Dictionary) -> void:
	match d.get("t", ""):
		"i":
			if host:
				remote.feed({"v": d.get("v", [0, 0]), "h": d.get("h", []), "t": d.get("tap", []), "p": d.get("p", -1.0)})
		"s":
			if not host:
				_apply(d)
		"e":
			if not host:
				_event(str(d.k), d.a)
		"end":
			if not host:
				_finish(d)
		"left":
			_lost()

func _event(kind: String, a: Array) -> void:
	match kind:
		"say":
			m.say(str(a[0]), bool(a[1]))
		"sfx":
			m._sfx(str(a[0]))
		"flash":
			if str(a[2]) == "goal":
				m.coaches.goal(0 if Color(str(a[1])).to_html(false) == Color(m.cfg.teams[0].color).to_html(false) else 1)
			m.bug.flash(str(a[0]), Color(str(a[1])), str(a[2]), float(a[3]))

func _apply(d: Dictionary) -> void:
	_age = 0.0
	var b := Vector3(d.b[0], d.b[1], d.b[2])
	_ball_v = (b - _ball) / RATE if b.distance_to(_ball) < 4.0 else Vector3.ZERO
	_ball = b
	var seen := {}
	for e in d.p:
		seen[int(e[0])] = e
	for p in m.players.duplicate():
		var id: int = p.get_meta("pid")
		if not seen.has(id): # اتطرد
			m.players.erase(p)
			p.queue_free()
			continue
		_goal[id] = seen[id]
		p.net_apply(int(seen[id][7]))
	var r: Array = d.r
	_goal[-1] = r
	m.referee.net_apply(int(r[7]))
	m.card_t = 1.0 if bool(r[8]) else 0.0
	m.score = [int(d.sc[0]), int(d.sc[1])]
	m.clock = float(d.ck)
	m.half = int(d.h)
	m.lbl_msg.text = str(d.msg) if not is_instance_valid(m.prematch) else ""
	m.red_n = [int(d.red[0]), int(d.red[1])]
	m.bug.reds = m.red_n
	m.intro_t = float(d.int)
	m.active = null
	m.owner_p = null
	m.scorer = null
	for p in m.players:
		var id: int = p.get_meta("pid")
		if id == int(d.a):
			m.active = p
		if id == int(d.o):
			m.owner_p = p
		if id == int(d.c):
			m.scorer = p

func _move(p: Footballer, e: Array, delta: float) -> void:
	var vel := Vector3(e[5], 0, e[6])
	var want := Vector3(e[1], 0, e[2]) + vel * minf(_age, 0.15)
	p.position = want if p.position.distance_to(want) > 6.0 else p.position.lerp(want, minf(1.0, delta * 14.0))
	p.vel = vel
	var f := Vector3(e[3], 0, e[4])
	if f.length() > 0.1:
		p.facing = f.normalized()
	p.animate(delta)

## عرض الماتش عند الضيف
func _show(delta: float) -> void:
	_age += delta
	for p in m.players:
		var id: int = p.get_meta("pid")
		if _goal.has(id):
			_move(p, _goal[id], delta)
	if _goal.has(-1):
		_move(m.referee, _goal[-1], delta)
	m.card_mesh.visible = m.card_t > 0.0
	m.card_mesh.position = m.referee.position + Vector3(0, 2.25, 0)
	var want := _ball + _ball_v * minf(_age, 0.1)
	m.ball.position = want if m.ball.position.distance_to(want) > 6.0 else m.ball.position.lerp(want, minf(1.0, delta * 18.0))
	m.shadow.position = Vector3(m.ball.position.x, 0.02, m.ball.position.z)
	m.net_view(delta)

# ---------- النهاية ----------
func report() -> void:
	link.send({"t": "end", "score": m.score, "poss": m.poss, "shot": m.shot_n, "target": m.target_n, "save": m.save_n,
		"pass": m.pass_n, "off": m.off_n, "corners": m.corners, "fouls": m.fouls, "yellow": m.yellow_n, "red": m.red_n,
		"goals": m.goal_log, "ev": m.events, "pts": m.rating_pts, "app": m.appeared, "heat": m.heat.map(func(g): return Array(g))})

func _ints(a: Array) -> Array:
	return [int(a[0]), int(a[1])]

func _finish(d: Dictionary) -> void:
	ended = true
	m.done = true
	m.score = _ints(d.score)
	m.poss = [float(d.poss[0]), float(d.poss[1])]
	m.shot_n = _ints(d.shot)
	m.target_n = _ints(d.target)
	m.save_n = _ints(d.save)
	m.pass_n = _ints(d["pass"])
	m.off_n = _ints(d.off)
	m.corners = _ints(d.corners)
	m.fouls = _ints(d.fouls)
	m.yellow_n = _ints(d.yellow)
	m.red_n = _ints(d.red)
	m.goal_log = d.goals.map(func(g): return [int(g[0]), str(g[1]), str(g[2]), int(g[3])])
	m.events = d.get("ev", []).map(func(e): return [int(e[0]), int(e[1]), str(e[2]), str(e[3])])
	m.rating_pts = d.pts
	m.appeared = {}
	for n in d.app:
		m.appeared[n] = int(d.app[n])
	m.heat = d.heat.map(func(g): return PackedFloat32Array(g))
	m.lbl_msg.text = "انتهت المباراة  %d - %d" % [m.score[0], m.score[1]]
	await get_tree().create_timer(2.0).timeout
	await m.coaches.ceremony()
	m._show_report(m.score.duplicate(), false)

func _lost() -> void:
	if ended or m.done:
		return
	ended = true
	m.done = true
	m.halted = true
	m.pad.visible = false
	m.lbl_msg.text = "الاتصال باللاعب التاني اتقطع"
	await get_tree().create_timer(3.0).timeout
	m.finished.emit(m.score, 0)
