extends Node
## بيانات العالم + حالة المسيرة + الحفظ

const SAVE := "user://career.save"
const FORMATIONS := {"4-4-2": [4, 4, 2], "4-3-3": [4, 3, 3], "3-5-2": [3, 5, 2], "5-3-2": [5, 3, 2]}
const POS_AR := {"GK": "حارس", "DF": "مدافع", "MF": "وسط", "FW": "مهاجم"}

var world: Dictionary
var career := {}

func _ready() -> void:
	world = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))

func pick(a: Array):
	return a[randi() % a.size()]

func make_player(country: String, pos: String, strength: int) -> Dictionary:
	var arab := country in ["مصر", "السعودية", "المغرب", "الجزائر", "تونس", "العراق", "الأردن", "الإمارات", "قطر"]
	var n: Dictionary = world.names["ar" if arab else "int"]
	var r := clampi(strength + randi_range(-5, 5), 45, 94)
	return {"name": "%s %s" % [pick(n.first), pick(n.last)], "pos": pos, "rating": r, "age": randi_range(18, 33)}

## أول 11 هم الأساسيون: حارس ثم دفاع ووسط وهجوم 4-4-2
func make_squad(country: String, strength: int) -> Array:
	var out := []
	for p in ["GK", "DF", "DF", "DF", "DF", "MF", "MF", "MF", "MF", "FW", "FW", "GK", "DF", "DF", "MF", "MF", "FW", "FW"]:
		out.append(make_player(country, p, strength - (4 if out.size() >= 11 else 0)))
	return out

func team_rating(squad: Array) -> int:
	var s := 0.0
	for i in 11:
		s += float(squad[i].rating)
	return roundi(s / 11.0)

func price(p: Dictionary) -> int: # بالمليون
	var base := pow(maxf(float(p.rating) - 55.0, 1.0), 2.0) / 10.0
	return maxi(1, roundi(base * clampf((36.0 - float(p.age)) / 10.0, 0.3, 1.5)))

func new_career(role: String, league_i: int, club_i: int, pname: String, pos: String) -> void:
	var lg: Dictionary = world.leagues[league_i]
	var club: Dictionary = lg.clubs[club_i]
	career = {"role": role, "league": league_i, "club": club_i, "season": 1, "round": 0,
		"squad": make_squad(lg.country, int(club.str)), "formation": "4-4-2", "tactic": 1,
		"budget": maxi(10, (int(club.str) - 62) * 6), "trophies": 0, "log": []}
	if role == "player":
		var me := {"name": pname, "pos": pos, "rating": 64, "age": 18, "me": true,
			"pace": 66, "shoot": 63, "pass": 63, "dribble": 64, "points": 0, "xp": 0, "goals": 0, "apps": 0}
		var slot: int = {"DF": 4, "MF": 8, "FW": 10}[pos]
		career.squad[slot] = me
	reset_table()
	save()

func reset_table() -> void:
	var clubs: Array = world.leagues[int(career.league)].clubs
	career.table = []
	for i in clubs.size():
		career.table.append({"p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "pts": 0})
	career.round = 0
	# جدول ذهاب وإياب بطريقة الدائرة
	var ids: Array = range(clubs.size())
	var first := []
	for r in clubs.size() - 1:
		var games := []
		for i in ids.size() / 2:
			var a: int = ids[i]
			var b: int = ids[ids.size() - 1 - i]
			games.append([a, b] if (r + i) % 2 == 0 else [b, a])
		first.append(games)
		ids.insert(1, ids.pop_back())
	var second := first.map(func(g): return g.map(func(m): return [m[1], m[0]]))
	career.fixtures = first + second

func season_over() -> bool:
	return int(career.round) >= career.fixtures.size()

func my_match() -> Array:
	for m in career.fixtures[int(career.round)]:
		if int(m[0]) == int(career.club) or int(m[1]) == int(career.club):
			return [int(m[0]), int(m[1])]
	return []

func club_strength(i: int) -> int:
	if i == int(career.club):
		return team_rating(career.squad)
	return int(world.leagues[int(career.league)].clubs[i].str)

func poisson(l: float) -> int:
	var lim := exp(-l)
	var k := 0
	var p := randf()
	while p > lim and k < 8:
		k += 1
		p *= randf()
	return k

func sim_score(a: int, b: int) -> Array:
	var d := float(a - b) / 14.0
	return [poisson(clampf(1.45 + d, 0.25, 4.0)), poisson(clampf(1.15 - d, 0.2, 4.0))]

func record(h: int, a: int, hg: int, ag: int) -> void:
	for side in [[h, hg, ag], [a, ag, hg]]:
		var t: Dictionary = career.table[side[0]]
		t.p += 1
		t.gf += side[1]
		t.ga += side[2]
		if side[1] > side[2]:
			t.w += 1
			t.pts += 3
		elif side[1] == side[2]:
			t.d += 1
			t.pts += 1
		else:
			t.l += 1

## يسجل نتيجة مباراتي ويحاكي باقي الجولة
func finish_round(my_score: Array, my_goals := 0) -> void:
	var mine := my_match()
	for m in career.fixtures[int(career.round)]:
		var h := int(m[0])
		var a := int(m[1])
		var s: Array = my_score if h == mine[0] else sim_score(club_strength(h), club_strength(a))
		record(h, a, s[0], s[1])
	var home: bool = mine[0] == int(career.club)
	var gf: int = my_score[0] if home else my_score[1]
	var ga: int = my_score[1] if home else my_score[0]
	career.budget += 3 if gf > ga else (1 if gf == ga else 0)
	for p in career.squad:
		if p.has("me"):
			p.apps += 1
			p.goals += my_goals
			p.xp += 40 + my_goals * 35 + (30 if gf > ga else 0)
			while p.xp >= 100:
				p.xp -= 100
				p.points += 2
	career.round += 1
	save()

func standings() -> Array:
	var ids: Array = range(career.table.size())
	ids.sort_custom(func(x, y):
		var a: Dictionary = career.table[x]
		var b: Dictionary = career.table[y]
		if a.pts != b.pts:
			return a.pts > b.pts
		return a.gf - a.ga > b.gf - b.ga)
	return ids

func next_season() -> void:
	if standings()[0] == int(career.club):
		career.trophies += 1
		career.budget += 30
	career.season += 1
	career.budget += 10
	for p in career.squad:
		p.age += 1
		if not p.has("me"):
			p.rating = clampi(int(p.rating) + (randi_range(0, 3) if p.age < 27 else randi_range(-3, 0)), 45, 94)
	reset_table()
	save()

func upgrade(p: Dictionary, attr: String) -> void:
	if p.points > 0 and p[attr] < 99:
		p.points -= 1
		p[attr] += 1
		p.rating = roundi((p.pace + p.shoot + p["pass"] + p.dribble) / 4.0)
		save()

func save() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	f.store_var(career)

func load_career() -> bool:
	if not FileAccess.file_exists(SAVE):
		return false
	var d = FileAccess.open(SAVE, FileAccess.READ).get_var()
	if d is Dictionary and d.has("role"):
		career = d
		return true
	return false
