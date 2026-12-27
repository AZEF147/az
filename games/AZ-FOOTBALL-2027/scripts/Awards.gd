class_name Awards
extends RefCounted
## حفلة جوايز آخر الموسم: بتتحسب من تقييمات اللاعيبة الحقيقية ومن أدائك

const EUROPE := ["en", "es", "de", "it", "fr", "nl", "pt", "be", "sco", "gr", "at", "tr", "en2", "es2", "de2", "it2", "fr2"]
static var _african := {}

## كل اللاعيبة بدرجة موسم عشوائية فوق التقييم
static func _field() -> Array:
	if _african.is_empty():
		for n in JSON.parse_string(FileAccess.get_file_as_string("res://data/african.json")):
			_african[n] = true
	var out := []
	var mine: Dictionary = Game.my_club()
	for l in Game.world.leagues:
		for club in l.clubs:
			if club == mine:
				continue
			for p in club.players:
				if int(p.rating) >= 74 or (int(p.age) <= 21 and int(p.rating) >= 66):
					out.append({"name": p.name, "club": club.name, "pos": p.pos, "age": int(p.age), "europe": l.id in EUROPE,
						"score": float(p.rating) + randfn(0.0, 2.2) + (1.0 if p.pos == "FW" else 0.0)})
	for p in Game.career.squad:
		var s := float(p.rating) + randfn(0.0, 2.2)
		if p.has("me"): # أهدافك وبطولاتك بتفرق
			s = float(p.rating) + int(Game.career.season_goals) * 0.22
		out.append({"name": p.name, "club": mine.name, "pos": p.pos, "age": int(p.age), "europe": Game.league().id in EUROPE, "score": s, "me": p.has("me")})
	out.sort_custom(func(a, b): return a.score > b.score)
	return out

static func _award(title: String, kind: String, list: Array, money: int, fans: int) -> Dictionary:
	return {"title": title, "kind": kind, "money": money, "fans": fans, "top": list.slice(0, 3).map(func(p): return {"name": p.name, "club": p.club, "me": p.get("me", false)})}

## rank ترتيب فريقك في الدوري
static func compute(rank: int) -> Array:
	var all := _field()
	var out := []
	var africans := all.filter(func(p): return _african.has(p.name) or (p.get("me", false) and Game.career.get("nation", "") in ["مصر", "المغرب", "الجزائر", "تونس"]))
	out.append(_award("الكرة الذهبية الأوروبية", "ball", all.filter(func(p): return p.europe), 400, 25))
	out.append(_award("الكرة الذهبية الأفريقية", "afball", africans, 250, 20))
	out.append(_award("الفيفا: أفضل لاعب في العالم", "fifa", all, 350, 20))
	out.append(_award("اليويفا: أفضل لاعب في أوروبا", "uefa", all.filter(func(p): return p.europe).slice(0, 12).duplicate().filter(func(p): return true), 300, 15))
	out.append(_award("أفضل لاعب شاب", "young", all.filter(func(p): return p.age <= 21), 80, 10))
	# الحذاء الذهبي بالأهداف
	var scorers := []
	for p in all.filter(func(x): return x.pos == "FW" and x.europe and not x.get("me", false)).slice(0, 8):
		scorers.append({"name": p.name, "club": p.club, "goals": randi_range(21, 36)})
	if Game.career.role == "player" and int(Game.career.season_goals) > 0:
		scorers.append({"name": Game.me().name, "club": Game.my_club().name, "goals": int(Game.career.season_goals), "me": true})
	scorers.sort_custom(func(a, b): return a.goals > b.goals)
	var boot := _award("الحذاء الذهبي", "boot", scorers, 150, 12)
	for i in boot.top.size():
		boot.top[i].name += " (%d هدف)" % scorers[i].goals
	out.append(boot)
	if Game.career.role == "manager":
		var coaches := [{"name": "مدرب " + Game.my_club().name, "club": Game.my_club().name, "me": rank == 1}]
		var big := []
		for l in Game.world.leagues:
			for club in l.clubs:
				if int(club.str) >= 82 and club.name != Game.my_club().name:
					big.append({"name": "مدرب " + club.name, "club": club.name})
		big.shuffle()
		coaches = coaches + big if rank == 1 else big
		out.append(_award("الفيفا: أفضل مدرب", "coach", coaches, 0, 25))
	return out

## يوزع جوايزك
static func grant() -> void:
	for a in Game.career.get("gala", []):
		if a.top.is_empty() or not a.top[0].get("me", false):
			continue
		if Game.career.role == "player":
			Game.award(a.title, a.money, a.fans)
		else:
			Game.career.awards.append("%s — موسم %d" % [a.title, Game.career.season])
			Game.career.fans = mini(100, Game.career.fans + a.fans)
			Game.career.wallet = float(Game.career.get("wallet", 0.0)) + 5.0
		Game.add_title({"ball": "ball", "boot": "boot", "young": "young"}.get(a.kind, "ball"))

static func gala(ui, step := 0, then := Callable()) -> void:
	var list: Array = Game.career.get("gala", [])
	if step >= list.size():
		if then.is_valid():
			then.call()
		else:
			ui.hub()
		return
	var a: Dictionary = list[step]
	ui.screen("حفلة الجوايز", "موسم %d  •  %d من %d" % [Game.career.season - 1, step + 1, list.size()], Game.my_club())
	var v: VBoxContainer = ui.card(ui.box)
	ui.label(v, a.title, 34, ui.GOLD)
	var trophy := Trophy.make({"ball": "ball", "afball": "ball", "fifa": "ball", "uefa": "ball", "coach": "league"}.get(a.kind, a.kind), 190)
	trophy.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(trophy)
	if a.top.is_empty():
		ui.label(v, "مفيش مرشحين السنة دي", 22)
	else:
		var w: Dictionary = a.top[0]
		ui.label(v, "★  " + w.name + "  ★", 32, ui.ACCENT if w.get("me", false) else Color.WHITE)
		ui.label(v, w.club, 19, ui.MUTED)
		for i in range(1, a.top.size()):
			ui.label(v, "%d.  %s  —  %s" % [i + 1, a.top[i].name, a.top[i].club], 19, ui.ACCENT if a.top[i].get("me", false) else ui.MUTED)
		if w.get("me", false):
			ui.label(v, "مبروك! الجايزة بتاعتك", 26, ui.GOLD)
	ui.primary(ui.button("الجايزة اللي بعدها" if step < list.size() - 1 else "إنهاء الحفلة", func(): gala(ui, step + 1, then)))
