class_name Monthly
extends RefCounted
## جوايز كل شهر: أفضل لاعب، أفضل حارس، أفضل مدرب، أفضل رئيس نادي (في دوريك)

const TITLES := [["player", "ball", "أفضل لاعب في الشهر"], ["keeper", "glove", "أفضل حارس مرمى في الشهر"],
	["coach", "league", "أفضل مدرب في الشهر"], ["president", "super", "أفضل رئيس نادي في الشهر"]]

static func month_of(round_i: int) -> String:
	return Press.date(int(Game.career.season), round_i).get_slice(" ", 1)

## تتنادى بعد كل جولة: لو الجولة الجاية في شهر جديد، الشهر خلص
static func check() -> void:
	var c: Dictionary = Game.career
	var r := int(c.round)
	if r <= 0 or (month_of(r - 1) == month_of(r) and not Game.season_over()):
		return
	var clubs: Array = Game.league().clubs
	if int(c.get("month_season", 0)) != int(c.season):
		c.month_season = int(c.season)
		c.month_pts = {}
		c.month_goals = 0
	var best_i := 0
	var best := -INF
	for i in clubs.size():
		var gain: float = float(c.table[i].pts - int(c.month_pts.get(str(i), 0))) + clubs[i].str * 0.01 + randf() * 0.5
		if gain > best:
			best = gain
			best_i = i
		c.month_pts[str(i)] = int(c.table[i].pts)
	var mine := int(c.club)
	var my_goals: int = int(c.season_goals) - int(c.get("month_goals", 0))
	c.month_goals = int(c.season_goals)
	var winners := {}
	for t in TITLES:
		winners[t[0]] = {"name": "", "club": clubs[best_i].name, "me": false}
	for kind in ["player", "keeper"]:
		var top := -INF
		for i in clubs.size():
			var squad: Array = c.squad if i == mine else clubs[i].players
			for p in squad:
				if (p.pos == "GK") != (kind == "keeper"):
					continue
				var s := float(p.rating) + randfn(0.0, 3.0) + (4.0 if i == best_i else 0.0)
				if p.has("me"):
					s += my_goals * 3.0 + (2.0 if kind == "keeper" else 0.0)
				if s > top:
					top = s
					winners[kind] = {"name": p.name, "club": clubs[i].name, "me": p.has("me")}
	var own: bool = best_i == mine
	winners.coach.name = "مدرب " + str(clubs[best_i].name)
	winners.coach.me = own and c.role == "manager"
	winners.president.name = "رئيس " + str(clubs[best_i].name)
	winners.president.me = own and Game.is_owner()
	c.monthly = {"month": month_of(r - 1), "winners": winners}
	Game.news("جوايز شهر %s: أفضل لاعب %s" % [c.monthly.month, winners.player.name])
	for t in TITLES:
		if winners[t[0]].me:
			c.awards.append("%s (%s) — موسم %d" % [t[2], c.monthly.month, c.season])
			c.fans = mini(100, int(c.fans) + 6)

static func page(ui) -> void:
	var m: Dictionary = Game.career.monthly
	Game.career.erase("monthly")
	Game.save()
	ui.screen("جوايز شهر " + m.month, Game.league().name)
	var g: GridContainer = ui.grid(4)
	for t in TITLES:
		var w: Dictionary = m.winners[t[0]]
		var v: VBoxContainer = ui.card(g)
		var tr := Trophy.make(t[1], 150)
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(tr)
		ui.label(v, t[2], 18, ui.GOLD)
		ui.label(v, w.name, 22, ui.ACCENT if w.me else Color.WHITE)
		ui.label(v, w.club, 15, ui.MUTED)
		if w.me:
			ui.label(v, "مبروك! جايزتك", 20, ui.GOLD)
	ui.primary(ui.button("كمّل", ui.hub))
