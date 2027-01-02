extends Node
## بيانات العالم + حالة المسيرة + الحفظ

const SAVE := "user://career3.save"
const FORMATIONS := {"4-4-2": [4, 4, 2], "4-3-3": [4, 3, 3], "3-5-2": [3, 5, 2], "5-3-2": [5, 3, 2], "4-5-1": [4, 5, 1], "3-4-3": [3, 4, 3]}
## [تقدم للأمام، اتساع]
const ROLE_FX := {"حارس ليبرو": [6.0, 1.0], "ظهير مهاجم": [9.0, 1.25], "ليبرو": [-5.0, 0.6], "صانع ألعاب": [5.0, 0.7],
	"ارتكاز": [-8.0, 0.6], "جناح": [3.0, 1.45], "لاعب صندوق": [7.0, 1.0], "مهاجم وهمي": [-10.0, 0.8], "جناح هجومي": [2.0, 1.8], "مهاجم صريح": [4.0, 0.9]}
const POS_AR := {"GK": "حارس", "DF": "مدافع", "MF": "وسط", "FW": "مهاجم"}
const ATTRS := [["pace", "السرعة"], ["shoot", "التسديد"], ["pass", "التمرير"], ["dribble", "المراوغة"]]
## فرق كل مركز عن التقييم: الجناح أسرع، المهاجم بيشوط أحسن، الوسط بيمرر أحسن
const POS_FIT := {"GK": {"pace": -8, "shoot": -28, "pass": -8, "dribble": -20}, "DF": {"pace": -1, "shoot": -14, "pass": -4, "dribble": -8},
	"MF": {"pace": -2, "shoot": -4, "pass": 4, "dribble": 2}, "FW": {"pace": 4, "shoot": 5, "pass": -6, "dribble": 2}}

## مهارة اللاعب: المسجلة ليه، أو محسوبة من تقييمه ومركزه (ثابتة لنفس الاسم)
static func stat(d: Dictionary, k: String) -> float:
	if d.has(k):
		return float(d[k])
	var fit: int = POS_FIT.get(d.get("pos", "MF"), {}).get(k, 0)
	var own := absi(hash(str(d.get("name", "")) + k)) % 9 - 4
	return clampf(float(d.get("rating", 65)) + fit + own, 30.0, 99.0)
const AGENTS := [
	{"name": "كريم العدل", "fee": 5, "skill": 1, "info": "عمولة قليلة، علاقاته محلية"},
	{"name": "Marco Bellini", "fee": 10, "skill": 2, "info": "مفاوض قوي وعروض أكتر"},
	{"name": "Sofia Duarte", "fee": 15, "skill": 3, "info": "وكيلة نجوم، تفتح أبواب الكبار"}]
const ROLES := ["لاعب أساسي", "مداورة", "موهبة شابة"]
const PLANS := ["خفيف", "عادي", "مكثف"]
const YOUTH_F := ["Adam", "Leo", "Omar", "Noah", "Lucas", "Mateo", "Yusuf", "Hugo", "Enzo", "Karim", "Nico", "Theo"]
const YOUTH_L := ["Junior", "Silva", "Martin", "Hassan", "Costa", "Rossi", "Weber", "Moreno", "Jansen", "Kaya", "Dupont", "Adel"]

var world: Dictionary
var career := {}
var settings := {"btn": 1.0, "quality": 2, "vibrate": true, "voice": true, "level": 0,
	"vol_music": 60, "perf": 0, "vol_voice": 90, "vol_crowd": 70, "vol_sfx": 90, "voice_pick": "", "speed": 1.0, "weather": -1,
	"look": {"skin": 2, "hair": 1, "style": 1, "beard": 0, "height": 2, "glasses": false}}
const SETTINGS := "user://settings.cfg"

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
	f.store_var(settings)

var base_world: Dictionary
var world_of_career := false # العالم الحالي متعدل بصعود وهبوط المسيرة؟

func reset_world() -> void:
	world = base_world.duplicate(true)
	Colors.apply(world)
	world_of_career = false

## يطبق صعود وهبوط المسيرة المحفوظة على نسخة نضيفة من العالم
func apply_pyramid() -> void:
	reset_world()
	var all := {}
	for l in world.leagues:
		for club in l.clubs:
			all[club.name] = club
	var pyr: Dictionary = career.get("pyramid", {})
	for l in world.leagues:
		if pyr.has(l.id):
			l.clubs = pyr[l.id].filter(func(n): return all.has(n)).map(func(n): return all[n])
	world_of_career = true

const SWAPS := {"en": 3, "en2": 3, "en3": 4, "es": 3, "de": 2, "it": 3, "fr": 2, "at": 1, "br": 4}

## آخر الموسم: الأوائل يطلعوا والأواخر ينزلوا. my_order ترتيب دوريي بالأسماء
func promote(my_id: String, my_order: Array) -> void:
	var mine: String = my_club().name
	var rank := {}
	var next := {}
	for l in world.leagues:
		var names: Array = l.clubs.map(func(x): return x.name)
		next[l.id] = names.duplicate()
		if l.id == my_id:
			rank[l.id] = my_order
		else: # باقي الدوريات: القوة ومعاها حظ الموسم
			var score := {}
			for x in l.clubs:
				score[x.name] = float(x.str) + randfn(0.0, 3.0)
			names.sort_custom(func(a, b): return score[a] > score[b])
			rank[l.id] = names
	var pyr: Dictionary = career.get("pyramid", {})
	for l in world.leagues:
		if not l.has("up"):
			continue
		var upper: String = l.up
		var n: int = SWAPS.get(upper, 2)
		var down: Array = rank[upper].slice(-n)
		var up: Array = rank[l.id].slice(0, n)
		next[upper] = next[upper].filter(func(x): return not x in down) + up
		next[l.id] = next[l.id].filter(func(x): return not x in up) + down
		pyr[upper] = next[upper]
		pyr[l.id] = next[l.id]
		if mine in up:
			news("صعدنا! %s طلع للدرجة الأعلى 🎉" % mine)
		elif mine in down:
			news("%s هبط لدرجة أقل" % mine)
	career.pyramid = pyr
	apply_pyramid()
	for li in world.leagues.size():
		for ci in world.leagues[li].clubs.size():
			if world.leagues[li].clubs[ci].name == mine:
				career.league = li
				career.club = ci
				return

# ---------- المدرب: المرتب وملكية النادي ----------
func salary() -> int: # ألف أسبوعياً
	return int(career.get("coach_wage", maxi(8, int(pow(int(my_club().str) - 55, 2) / 3.0))))

func club_price() -> int: # مليون
	return maxi(8, int(pow(maxf(float(my_club().str) - 60.0, 1.0), 2.0) * 0.15))

## اتبدأت المسيرة كرئيس أو مالك: ملوش في التشكيلة والخطة، دي شغلة المدير الفني
func is_board() -> bool:
	return is_owner() and bool(career.get("board_only", false))

func is_ceo() -> bool:
	return is_board() and bool(career.get("ceo", false))

func board_title() -> String:
	return "الرئيس التنفيذي" if is_ceo() else ("مالك النادي" if is_board() else "رئيس النادي")

func is_owner() -> bool:
	return career.role == "manager" and career.get("owner", "") == my_club().name

func buy_block() -> String:
	if is_owner() and not is_ceo():
		return "إنت صاحب النادي"
	if int(career.season) - int(career.get("club_since", career.season)) < 2:
		return "لازم تكمل موسمين مع النادي الأول"
	if int(career.trust) < 70:
		return "ثقة الإدارة لازم توصل 70 (دلوقتي %d)" % career.trust
	if float(career.get("wallet", 0.0)) < club_price():
		return "فلوسك %.1f مليون والسعر %d مليون" % [career.get("wallet", 0.0), club_price()]
	return ""

func buy_club() -> void:
	if buy_block() != "":
		return
	career.wallet -= club_price()
	career.owner = my_club().name
	career.ceo = false
	career.trust = 100
	career.meeting = false
	news("رسمياً: المدير الفني يشتري نادي %s ويبقى المالك" % my_club().name)
	save()

# ---------- الاعتزال ----------
func retire() -> void:
	var m := me()
	career.past = {"name": m.name, "age": m.age, "goals": m.goals, "apps": m.apps, "rating": m.rating}
	career.wallet = float(career.get("wallet", 0.0)) + float(m.money) / 1000.0
	career.squad = career.squad.filter(func(p): return not p.has("me"))
	career.role = "manager"
	for k in ["me", "agent", "plan", "injury", "retire_due"]:
		career.erase(k)
	career.offers = []
	career.loan_from = []
	career.talk = ""
	career.record = [0, 0, 0]
	career.trust = 60
	career.suspended = 0
	career.club_since = career.season
	career.club_at = my_club().name
	var top := int(m.rating)
	var pool := []
	for li in world.leagues.size():
		for ci in world.leagues[li].clubs.size():
			var st := int(world.leagues[li].clubs[ci].str)
			if st <= top - 2 and st >= top - 14:
				pool.append([li, ci, st])
	if pool.size() < 3: # لاعب مستواه متواضع: أندية صغيرة برضه بتديله فرصة
		pool = []
		for li in world.leagues.size():
			for ci in world.leagues[li].clubs.size():
				pool.append([li, ci, int(world.leagues[li].clubs[ci].str)])
		pool.sort_custom(func(a, b): return a[2] < b[2])
		pool = pool.slice(0, 30)
	pool.shuffle()
	career.job_offers = []
	for o in pool.slice(0, 3):
		career.job_offers.append({"league": o[0], "club": o[1], "wage": maxi(8, int(pow(o[2] - 55, 2) / 3.0)),
			"years": randi_range(1, 3), "budget": Boss.budget_for(o[2]), "goal": "أثبت نفسك كمدرب"})
	career.coach_wage = maxi(8, int(pow(int(my_club().str) - 55, 2) / 3.0))
	news("%s يعلن اعتزاله ويبدأ مشوار التدريب" % career.past.name)
	Boss.ensure()
	save()

# ---------- الأكاديمية ----------
func academy() -> Array:
	if career.get("academy_club", "") != my_club().name:
		career.academy_club = my_club().name
		career.academy = []
	while career.academy.size() < 10:
		var p := youth(["GK", "DF", "DF", "MF", "MF", "FW", "FW"][career.academy.size() % 7], int(my_club().str))
		p.age = randi_range(16, 19)
		p.rating = clampi(p.rating - 4, 45, 75)
		p.potential = mini(92, p.rating + randi_range(8, 22))
		career.academy.append(p)
	return career.academy

func grow_academy() -> void:
	var list: Array = career.get("academy", [])
	for p in list:
		p.age += 1
		p.rating = mini(int(p.potential), int(p.rating) + randi_range(1, 4))
	career.academy = list.filter(func(p): return p.age <= 21)

func _ready() -> void:
	base_world = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))
	Mods.merge(base_world)
	reset_world()
	if FileAccess.file_exists(SETTINGS):
		var d = FileAccess.open(SETTINGS, FileAccess.READ).get_var()
		if d is Dictionary:
			settings.merge(d, true)
	if int(settings.perf) < 2: # الأجهزة كانت بتعلّق على العالي: نبدأ بالمتوسط
		settings.perf = 2
		settings.quality = mini(int(settings.quality), 1)
	apply_quality()

var _coaches: Dictionary = {}

## اسم مدرب النادي الحقيقي (لحد 28 ديسمبر 2026)، ولو مش معروف: «مدرب كذا»
func coach_of(club: String) -> String:
	if _coaches.is_empty():
		_coaches = JSON.parse_string(FileAccess.get_file_as_string("res://data/coaches.json"))
	var hired: Dictionary = career.get("hired", {}) if career else {}
	return str(hired.get(club, _coaches.get(club, "مدرب " + club)))

## خفيف / متوسط / عالي: تنعيم الحواف ودقة الرسم
## لو الموبايل طلع تقيل، اللعبة بتخفف الرسم لوحدها درجة درجة (0 = مفيش تخفيف)
func lite_level() -> int:
	return int(settings.get("lite_level", 0))

## الجرافيك الفعلي بعد التخفيف التلقائي
func quality() -> int:
	return mini(int(settings.quality), [2, 1, 0, 0][lite_level()])

func apply_quality() -> void:
	var lv := lite_level()
	var q := quality()
	var root := get_tree().root
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X][q]
	root.scaling_3d_scale = [0.6, 0.75, 1.0][q] if lv < 3 else 0.5
	Engine.max_fps = 30 if lv >= 3 else 60 # ٣٠ ثابتة أنعم من ٤٠ بتتهز
	RenderingServer.directional_shadow_atlas_set_size([512, 1024, 2048][q], true)

func pick(a: Array):
	return a[randi() % a.size()]

func youth(pos: String, strength: int) -> Dictionary:
	return {"name": "%s %s" % [pick(YOUTH_F), pick(YOUTH_L)], "pos": pos,
		"rating": clampi(strength - 9 + randi_range(-3, 3), 50, 80), "age": randi_range(17, 21), "youth": true}

## أفضل 11 أولاً (4-4-2) ثم الدكة. الأماكن الناقصة تُملأ بناشئين
func squad_from(players: Array, strength: int) -> Array:
	var pool: Array = players.duplicate(true)
	pool.sort_custom(func(a, b): return a.rating > b.rating)
	var out := []
	for p in ["GK", "DF", "DF", "DF", "DF", "MF", "MF", "MF", "MF", "FW", "FW"]:
		var found: Dictionary = {}
		for q in pool:
			if q.pos == p:
				found = q
				break
		if found.is_empty():
			found = youth(p, strength)
		else:
			pool.erase(found)
		out.append(found)
	out.append_array(pool.slice(0, 12))
	for p in ["GK", "DF", "DF", "MF", "MF", "FW", "FW"]:
		if out.size() < 18:
			out.append(youth(p, strength))
	for p in out:
		p.rating = int(p.rating)
		p.age = int(p.age)
	return out

func team_rating(squad: Array) -> int:
	var s := 0.0
	for i in 11:
		s += float(squad[i].rating)
	return roundi(s / 11.0)

func league() -> Dictionary:
	return world.leagues[int(career.league)]

func my_club() -> Dictionary:
	return league().clubs[int(career.club)]

func me() -> Dictionary:
	return career.get("me", {})

func price(p: Dictionary) -> int: # بالمليون
	var base := pow(maxf(float(p.rating) - 58.0, 1.0), 2.4) / 25.0
	return maxi(1, roundi(base * clampf((35.0 - float(p.age)) / 9.0, 0.2, 1.4)))

# ---------- المسيرة ----------
func new_career(role: String, li: int, ci: int, pname: String, pos: String) -> void:
	var empty := free_slot() # مسيرة جديدة بتاخد خانة فاضية ومش بتمسح القديمة
	if empty >= 0:
		use_slot(empty)
	career = {"role": role, "league": li, "club": ci, "season": 1, "round": 0, "formation": "4-4-2",
		"tactic": 1, "trophies": 0, "news": [], "trust": 35 if role == "player" else 60, "morale": 70,
		"since_talk": 0, "talk": "welcome", "offers": [], "history": [],
		"events": [], "recent": [], "awards": [], "fans": 10, "items": [], "nation": "مصر", "caps": 0, "ngoals": 0, "callup": false, "season_goals": 0, "press": [], "fresh": false, "scorers": {}, "yellows": 0, "suspended": 0}
	if role == "player":
		career.me = {"name": pname, "pos": pos, "rating": 58, "potential": randi_range(84, 91), "age": 17, "me": true,
			"pace": 62, "shoot": 56, "pass": 56, "dribble": 58, "points": 0, "xp": 0, "goals": 0, "apps": 0,
			"ratings": [], "wage": 6, "years": 3, "money": 0, "clause": 20}
		career.agent = 0
		career.plan = 1
		career.injury = 0
	join_club(li, ci)
	Plus.ensure()
	Boss.ensure()
	news("وقّعت رسمياً مع %s. أهلاً بك!" % my_club().name)
	save()

# ---------- العقود والمفاوضات ----------
## مسودة مفاوضات: kind = first / transfer / renew
func negotiation(kind: String, li: int, ci: int, wage: int, years: int, agent_i: int, rating: int) -> Dictionary:
	var club: Dictionary = world.leagues[li].clubs[ci]
	var skill: int = AGENTS[agent_i].skill
	var room := 1.15 + skill * 0.1 + randf_range(0.0, 0.2)
	var bonus := maxi(5, wage * 4)
	return {"kind": kind, "league": li, "club": ci, "name": club.name, "color": club.color,
		"wage": wage, "years": years, "bonus": bonus, "role": 2 if rating < 70 else 1, "clause": maxi(10, rating - 45),
		"max_wage": int(ceil(wage * room)), "max_bonus": int(bonus * room * 1.1),
		"best_role": 0 if rating >= int(club.str) - 4 else (1 if rating >= int(club.str) - 12 else 2),
		"max_years": 5, "patience": 2 + (1 if skill >= 2 else 0)}

## يرد النادي على طلباتك: accept / counter / walk
func submit(n: Dictionary) -> Dictionary:
	var bad := []
	if n.wage > n.max_wage:
		bad.append("الراتب عالي علينا")
	if n.bonus > n.max_bonus:
		bad.append("منحة التوقيع كبيرة")
	if n.role < n.best_role:
		bad.append("مش هنقدر نوعدك بدور %s" % ROLES[n.role])
	if bad.is_empty():
		return {"result": "accept", "msg": "موافقين. نجهّز العقد للتوقيع."}
	n.patience -= 1
	if n.patience <= 0:
		return {"result": "walk", "msg": "النادي انسحب من المفاوضات."}
	var hint := "أقصى راتب نقدر عليه حوالي %d ألف." % n.max_wage if n.wage > n.max_wage else ""
	return {"result": "counter", "msg": "، ".join(bad) + ". " + hint}

func sign_contract(n: Dictionary) -> void:
	var m := me()
	var moved: bool = n.kind == "transfer" or n.kind == "loan"
	if n.kind == "loan":
		if career.loan_from.is_empty():
			career.loan_from = [int(career.league), int(career.club)]
	else:
		if moved:
			career.loan_from = []
		m.wage = n.wage
		m.years = n.years
		m.clause = n.clause
	m.money += int(n.bonus * (100 - AGENTS[career.agent].fee) / 100.0)
	career.offers = []
	if moved:
		join_club(int(n.league), int(n.club))
	if n.kind != "first" or n.role != 2:
		career.trust = [62, 50, 40 if moved else 35][n.role]
	career.talk = "welcome" if n.kind == "first" else ("signing_press" if moved else "renewed")
	news("توقيع رسمي مع %s لمدة %d سنوات براتب %d ألف أسبوعياً" % [my_club().name, n.years, n.wage])
	if n.kind != "renew":
		career.moves.append("موسم %d: %s إلى %s" % [career.season, "إعارة" if n.kind == "loan" else "انتقال", my_club().name])
	var front := Press.article(2, "رسمياً", "رسمياً: %s ينضم إلى %s" % [m.name, my_club().name] if n.kind != "renew" else "%s يجدد عقده مع %s" % [m.name, my_club().name],
		"وقّع اللاعب عقداً لمدة %d سنوات. وكيله: %s." % [n.years, AGENTS[career.agent].name], my_club())
	if n.kind == "loan":
		front.head = "إعارة: %s ينتقل مؤقتاً إلى %s" % [m.name, my_club().name]
		front.body = "الإعارة حتى نهاية الموسم، ثم يعود اللاعب إلى ناديه."
	front.date = Press.date(career.season, int(career.round))
	career.press.push_front(front)
	career.fresh = true
	save()

func join_club(li: int, ci: int) -> void:
	if career.get("club_at", "") != world.leagues[li].clubs[ci].name:
		career.club_at = world.leagues[li].clubs[ci].name
		career.club_since = int(career.get("season", 1))
	var keep_table: bool = career.has("table") and int(career.league) == li and not season_over()
	career.league = li
	career.club = ci
	var c := my_club()
	career.squad = squad_from(c.players, int(c.str))
	career.budget = Boss.budget_for(int(c.str))
	career.erase("wage_cap")
	if not keep_table:
		reset_table()
	if career.role == "player":
		place_me()

## اللاعب أساسي حسب ثقة المدرب ومستواه
func starter() -> bool:
	var m := me()
	var rival := 99
	for p in career.squad:
		if not p.has("me") and p.pos == m.pos:
			rival = mini(rival, int(p.rating))
	return career.trust >= 70 or (career.trust >= 45 and m.rating >= rival - 4)

func selection() -> String:
	if career.get("suspended", 0) > 0:
		return "out"
	if career.get("injury", 0) > 0:
		return "out"
	if starter() and career.get("energy", 100) < 45:
		return "bench" # المدرب بيريحك
	if starter():
		return "start"
	return "bench" if career.trust >= 22 else "out"

## يضع لاعبي في التشكيلة (ينزل من الدكة مكان آخر لاعب في مركزه)
func place_me() -> void:
	var sq: Array = career.squad
	for i in range(sq.size() - 1, -1, -1):
		if sq[i].has("me"):
			sq.remove_at(i)
			if i < 11:
				for j in range(10, sq.size()):
					if sq[j].pos == me().pos:
						var repl = sq.pop_at(j)
						sq.insert(i, repl)
						break
	var slot: int = {"GK": 0, "DF": 4, "MF": 8, "FW": 10}[me().pos]
	var benched: Dictionary = sq[slot]
	sq[slot] = me()
	sq.insert(11, benched)

func reset_table() -> void:
	career.scorers = {}
	career.assists = {}
	career.motm = {}
	var n: int = league().clubs.size()
	career.table = []
	for i in n:
		career.table.append({"p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "pts": 0})
	career.round = 0
	var ids: Array = range(n)
	ids.shuffle()
	var first := []
	for r in n - 1:
		var games := []
		for i in n / 2:
			var a: int = ids[i]
			var b: int = ids[n - 1 - i]
			games.append([a, b] if (r + i) % 2 == 0 else [b, a])
		first.append(games)
		ids.insert(1, ids.pop_back())
	career.fixtures = first + first.map(func(g): return g.map(func(m): return [m[1], m[0]]))
	career.cup = {"alive": true, "stage": 0}
	var strong := 0
	for club in league().clubs:
		if int(club.str) > int(my_club().str):
			strong += 1
	career.ucl = {"alive": strong < 4 and not league().has("up"), "stage": 0}

func season_over() -> bool:
	return int(career.round) >= career.fixtures.size()

func my_match() -> Array:
	for m in career.fixtures[int(career.round)]:
		if int(m[0]) == int(career.club) or int(m[1]) == int(career.club):
			return [int(m[0]), int(m[1])]
	return []

# كأس محلي: دور كل 6 جولات
func cup_due() -> bool:
	return career.cup.alive and career.cup.stage < 4 and int(career.round) >= (career.cup.stage + 1) * 5

# أسماء البطولات الحقيقية: [الكأس، السوبر]
const CUPS := {"en": ["كأس الاتحاد الإنجليزي", "الدرع الخيرية"], "es": ["كأس ملك إسبانيا", "كأس السوبر الإسباني"],
	"de": ["كأس ألمانيا", "كأس السوبر الألماني"], "it": ["كأس إيطاليا", "كأس السوبر الإيطالي"], "fr": ["كأس فرنسا", "كأس الأبطال الفرنسي"],
	"nl": ["كأس هولندا", "درع يوهان كرويف"], "pt": ["كأس البرتغال", "كأس السوبر البرتغالي"], "iq": ["كأس العراق", "كأس السوبر العراقي"], "ly": ["كأس ليبيا", "كأس السوبر الليبي"], "eg": ["كأس مصر", "كأس السوبر المصري"],
	"sa": ["كأس خادم الحرمين الشريفين", "كأس السوبر السعودي"], "tr": ["كأس تركيا", "كأس السوبر التركي"],
	"be": ["كأس بلجيكا", "كأس السوبر البلجيكي"], "sco": ["كأس اسكتلندا", "درع اسكتلندا"], "gr": ["كأس اليونان", "كأس السوبر اليوناني"],
	"at": ["كأس النمسا", "كأس السوبر النمساوي"], "br": ["كأس البرازيل", "كأس السوبر البرازيلي"], "ar": ["كأس الأرجنتين", "كأس الأبطال الأرجنتيني"],
	"co": ["كأس كولومبيا", "كأس السوبر الكولومبي"], "us": ["كأس أمريكا المفتوحة", "درع أمريكا"], "jp": ["كأس الإمبراطور", "كأس السوبر الياباني"], "cn": ["كأس الصين", "كأس السوبر الصيني"]}

## كأس البلد: الدرجات الأقل بتلعب نفس كأس الدرجة الأولى
func cup_key() -> String:
	var id: String = league().id
	while not CUPS.has(id):
		id = world.leagues.filter(func(l): return l.id == id)[0].up
	return id

func cup_title() -> String:
	return CUPS.get(cup_key(), ["كأس البطولة", "كأس السوبر"])[0]

func cup_name() -> String:
	return cup_title() + " — " + ["دور الـ16", "ربع النهائي", "نصف النهائي", "النهائي"][int(career.cup.stage)]

# ---------- قبل الموسم: السوبر وبطولة تحضيرية قصيرة ----------
func pre_due() -> bool:
	if int(career.round) > 0:
		return false
	if int(career.get("pre", {}).get("season", -1)) != int(career.season):
		_pre_make()
	return not career.pre.games.is_empty()

func _pre_make() -> void:
	var games := []
	var last: int = int(career.season) - 1
	if career.titles.any(func(t): return int(t.season) == last and t.kind in ["league", "cup"] and t.club == my_club().name):
		var ids: Array = range(league().clubs.size())
		ids.erase(int(career.club))
		ids.sort_custom(func(a, b): return int(league().clubs[a].str) > int(league().clubs[b].str))
		games.append({"kind": "super", "opp": [int(career.league), pick(ids.slice(0, 3))]})
	var near := []
	for li in world.leagues.size():
		for ci in world.leagues[li].clubs.size():
			if li != int(career.league) and absi(int(world.leagues[li].clubs[ci].str) - int(my_club().str)) <= 5 and world.leagues[li].clubs[ci].players.size() >= 11:
				near.append([li, ci])
	near.shuffle()
	if near.size() >= 2:
		games.append({"kind": "semi", "opp": near[0]})
		games.append({"kind": "final", "opp": near[1]})
	career.pre = {"season": career.season, "games": games}

func pre_opponent() -> Dictionary:
	var o: Array = career.pre.games[0].opp
	return world.leagues[int(o[0])].clubs[int(o[1])]

func pre_title() -> String:
	var k: String = career.pre.games[0].kind
	if k == "super":
		return CUPS.get(cup_key(), ["كأس البطولة", "كأس السوبر"])[1]
	return "بطولة الصيف الودية — " + ("نصف النهائي" if k == "semi" else "النهائي")

func pre_result(gf: int, ga: int) -> void:
	var won := gf > ga or (gf == ga and randf() < 0.5)
	var name_ := pre_title()
	var g: Dictionary = career.pre.games.pop_front()
	news("%s: %s (%d - %d)" % [name_, "فزنا" if won else "خسرنا", gf, ga])
	if g.kind == "semi" and not won:
		career.pre.games = []
	elif won and g.kind in ["super", "final"]:
		career.trophies += 1
		add_title(g.kind if g.kind == "super" else "pre")
		career.budget += 3
		career.party = "super" if g.kind == "super" else "pre"
	save()

func pre_skip() -> void:
	career.pre.games = career.pre.games.filter(func(g): return g.kind == "super")
	save()

func cup_opponent() -> int:
	if not career.cup.has("opp"):
		var ids: Array = range(league().clubs.size())
		ids.erase(int(career.club))
		career.cup.opp = pick(ids)
	return int(career.cup.opp)

## اسم البطولة الحقيقي حسب دوريك وقارتك
func comp_name(kind: String) -> String:
	match kind:
		"league": return league().name
		"cup": return cup_title()
		"super": return CUPS.get(cup_key(), ["كأس البطولة", "كأس السوبر"])[1]
		"ucl": return ucl_title()
	return Trophy.NAMES.get(kind, "")

func add_title(kind: String) -> void:
	career.titles.append({"kind": kind, "season": career.season, "club": my_club().name, "name": comp_name(kind)})

# ---------- دوري أبطال كل قارة ----------
const CONT := {"iq": "as", "ly": "af", "eg": "af", "sa": "as", "jp": "as", "cn": "as", "br": "sam", "ar": "sam", "co": "sam", "us": "na"}
const CONT_NAMES := {"eu": "دوري أبطال أوروبا", "af": "دوري أبطال أفريقيا", "as": "دوري أبطال آسيا",
	"sam": "كأس ليبرتادوريس", "na": "دوري أبطال أمريكا الشمالية"}
## أندية القارة اللي دورياتها مش في اللعبة [الاسم، اللون، القوة]
const GUESTS := {
	"af": [["الترجي", "#d81e2c", 76], ["الوداد", "#c1121f", 76], ["الرجاء", "#0a7d3b", 75], ["صن داونز", "#f7d117", 78],
		["نهضة بركان", "#f57c00", 74], ["أورلاندو بيراتس", "#111111", 73], ["مازيمبي", "#2b2b2b", 72], ["شباب بلوزداد", "#d32f2f", 72],
		["مولودية الجزائر", "#1b7f3a", 72], ["سيمبا", "#c62828", 71], ["الهلال السوداني", "#1d4ed8", 71], ["النجم الساحلي", "#b71c1c", 71]],
	"na": [["كلوب أمريكا", "#f4d000", 76], ["مونتيري", "#0b2a5b", 76], ["تيجريس", "#f5a100", 76], ["كروز أزول", "#1248a0", 75],
		["تولوكا", "#c8102e", 74], ["ساباريسا", "#6a1b4d", 68]],
	"as": [["أوراوا ريد", "#d50032", 74], ["أولسان", "#0a4ea2", 73], ["جونبك", "#0f8a3d", 73], ["العين", "#6a1b9a", 75],
		["السد", "#111111", 73], ["برسبوليس", "#c62828", 72]],
	"sam": [["بينيارول", "#f2c400", 74], ["ناسيونال", "#1e50a0", 73], ["أوليمبيا", "#222222", 71], ["كولو كولو", "#303030", 72],
		["ليغا دي كيتو", "#e8e8e8", 72], ["بوليفار", "#5bc0eb", 68]]}

func continent() -> String:
	return CONT.get(cup_key(), "eu")

func ucl_title() -> String:
	return CONT_NAMES[continent()]

func ucl_round_name() -> String:
	return ucl_title() + " — " + ["دور الـ16", "ربع النهائي", "نصف النهائي", "النهائي"][mini(int(career.ucl.stage), 3)]

func ucl_due() -> bool:
	return career.ucl.alive and career.ucl.stage < 4 and int(career.round) >= [3, 9, 16, 24][int(career.ucl.stage)]

## اسم النادي الخصم، وقوته بتزيد كل دور
func ucl_opponent() -> Dictionary:
	if not (career.ucl.has("opp") and career.ucl.opp is Dictionary):
		var cont := continent()
		var all := []
		for li in world.leagues.size():
			var id: String = world.leagues[li].id
			if li == int(career.league) or world.leagues[li].has("up") or CONT.get(id, "eu") != cont:
				continue
			for cl in world.leagues[li].clubs:
				all.append({"name": cl.name, "color": cl.color, "str": int(cl.str), "players": cl.players})
		for g in GUESTS.get(cont, []):
			all.append({"name": g[0], "color": g[1], "str": g[2], "players": []})
		# لو دوريي الوحيد في القارة، أنديته بتقابل بعض كمان
		if cont == "af":
			for i in league().clubs.size():
				var cl: Dictionary = league().clubs[i]
				if i != int(career.club) and int(cl.str) >= 72:
					all.append({"name": cl.name, "color": cl.color, "str": int(cl.str), "players": cl.players})
		all.sort_custom(func(a, b): return a.str > b.str)
		var st: int = int(career.ucl.stage)
		var n: int = maxi(3, int(all.size() * [1.0, 0.6, 0.4, 0.2][st]))
		career.ucl.opp = pick(all.slice(0, n))
	return career.ucl.opp

func ucl_result(gf: int, ga: int) -> void:
	var won := gf > ga or (gf == ga and randf() < 0.5)
	career.ucl.erase("opp")
	if not won:
		career.ucl.alive = false
		news("ودعنا %s (%d - %d)" % [ucl_title(), gf, ga])
	else:
		career.ucl.stage += 1
		career.budget += 8
		news("تأهلنا في %s (%d - %d)" % [ucl_title(), gf, ga])
		if career.ucl.stage == 4:
			career.trophies += 1
			add_title("ucl")
			career.party = "ucl"
			news("أبطال %s! 🏆" % ucl_title())
	save()

func cup_result(gf: int, ga: int) -> void:
	var won := gf > ga or (gf == ga and randf() < 0.5)
	career.cup.erase("opp")
	if not won:
		career.cup.alive = false
		news("خرجنا من الكأس (%d - %d)" % [gf, ga])
	else:
		news("تأهلنا في الكأس (%d - %d)%s" % [gf, ga, " بركلات الترجيح" if gf == ga else ""])
		career.cup.stage += 1
		if career.cup.stage == 4:
			career.trophies += 1
			add_title("cup")
			career.party = "cup"
			news("أبطال الكأس! 🏆")
	save()

func club_strength(i: int) -> int:
	if i == int(career.club):
		return team_rating(career.squad)
	return int(league().clubs[i].str)

func poisson(l: float) -> int:
	var lim := exp(-l)
	var k := 0
	var p := randf()
	while p > lim and k < 7:
		k += 1
		p *= randf()
	return k

func sim_score(a: int, b: int) -> Array:
	var d := float(a - b) / 11.0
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

func news(t: String) -> void:
	career.news.push_front("ج%d م%d: %s" % [int(career.get("round", 0)) + 1, career.season, t])
	career.news = career.news.slice(0, 30)
	Screens.mail(t)

## minutes: دقائق لعب لاعبي (0 لو لم يشارك)
func finish_round(my_score: Array, my_goals := 0, minutes := 90) -> String:
	var pair := my_match()
	var home: bool = int(pair[0]) == int(career.club)
	Extras.after(int(my_score[0 if home else 1]), int(my_score[1 if home else 0]), my_goals)
	var out := _finish_round(my_score, my_goals, minutes)
	if career.role == "manager" and not is_owner() and int(career.trust) <= 20 and int(career.round) >= 5:
		career.sacked = true
		news("رسمياً: %s يقيل المدير الفني بعد سوء النتائج" % my_club().name)
	if career.role == "manager":
		career.wallet = float(career.get("wallet", 0.0)) + salary() / 1000.0
		if is_owner():
			career.trust = 100
			career.meeting = false
		Mercato.tick()
		if is_owner():
			President.tick()
	save()
	return out

func _finish_round(my_score: Array, my_goals: int, minutes: int) -> String:
	var mine := my_match()
	var my_assists: int = career.assists.get(me().name, [0, 0])[1] if career.role == "player" else 0
	var results := []
	var my_result := []
	var was_banned: bool = career.suspended > 0
	for m in career.fixtures[int(career.round)]:
		var h := int(m[0])
		var a := int(m[1])
		var s: Array = my_score if h == mine[0] else sim_score(club_strength(h), club_strength(a))
		record(h, a, s[0], s[1])
		results.append([h, a, s[0], s[1]])
		var played: Dictionary = career.match_log if h == mine[0] else {}
		var skip_mine: int = my_goals
		var idx := 0
		var best := ""
		for side in [[h, s[0]], [a, s[1]]]:
			var n: int = side[1]
			var cname: String = league().clubs[side[0]].name
			for g in played.get("goals", []):
				if g[0] == idx and g[1] != "" and n > 0:
					n -= 1
					add_scorer(g[1], cname, 1)
					if g[2] != "":
						add_assist(g[2], cname)
					if career.role == "player" and g[1] == me().name:
						skip_mine -= 1
					best = g[1]
			if side[0] == int(career.club) and skip_mine > 0 and career.role == "player":
				var add := mini(skip_mine, n)
				n -= add
				add_scorer(me().name, cname, add)
				if add > 0:
					best = me().name
			for i in n:
				var who := random_scorer(side[0])
				if who:
					add_scorer(who, cname, 1)
					var helper := random_scorer(side[0])
					if helper != who and helper != "" and randf() < 0.7:
						add_assist(helper, cname)
					best = who
			idx += 1
		if played.get("motm", "") != "":
			best = played.motm
		elif h == mine[0] and my_goals >= 2:
			best = me().name
		if best != "":
			career.motm[best] = career.motm.get(best, 0) + 1
			if h == mine[0]:
				career.last_motm = best
		if h == mine[0]:
			my_result = [h, a, s[0], s[1]]
	var home: bool = mine[0] == int(career.club)
	var gf: int = my_score[0] if home else my_score[1]
	var ga: int = my_score[1] if home else my_score[0]
	var res := 1 if gf > ga else (0 if gf == ga else -1)
	var summary := ""
	var stats: Array = career.match_log.get("stats", [])
	career.match_log = {}
	if not career.has("results"):
		career.results = {}
	career.results[int(career.round)] = "%d-%d" % [gf, ga]
	if career.role == "player" and minutes > 0:
		me().assists = me().get("assists", 0) + career.assists.get(me().name, [0, 0])[1] - my_assists
		if career.get("last_motm", "") == me().name:
			me().motm = me().get("motm", 0) + 1
	career.record[1 - res] += 1
	career.morale = clampi(career.morale + res * 3, 10, 100)
	if career.role == "player":
		summary = _player_after(res, my_goals, minutes)
		if was_banned:
			career.suspended = maxi(0, career.suspended - 1)
	else:
		var earned := 0
		if home:
			earned += Boss.match_income()
			Boss.money("tickets", Boss.match_income())
		if res > 0:
			earned += 1
			Boss.money("prize", 1)
		if int(career.round) % 6 == 4:
			career.meeting = true
		if int(career.round) % 10 == 7 and not Boss.expiring().is_empty():
			news("تذكير: %d عقود بتنتهي آخر الموسم" % Boss.expiring().size())
		career.trust = clampi(career.trust + res * 3, 0, 100)
	career.round += 1
	career.since_talk += 1
	_events(res)
	_life(my_goals)
	career.round -= 1
	var fresh: Array = Press.round_news(results, my_result, my_goals, minutes, stats)
	career.round += 1
	for art in fresh:
		art.date = Press.date(career.season, int(career.round) - 1)
	career.press = fresh + career.press.slice(0, 30)
	Screens.add_wire()
	career.fresh = true
	Monthly.check()
	if career.role == "player" and career.talk == "":
		if my_goals >= 2 or (my_goals == 1 and randf() < 0.3):
			career.talk = "after_goal"
		elif res < 0 and minutes > 60 and randf() < 0.2:
			career.talk = "after_loss"
	save()
	return summary

## تطور بطيء: نقطة واحدة فقط كل عدة مباريات، وتصعب كلما ارتفع التقييم
func xp_need() -> int:
	return 210 + maxi(0, int(me().rating) - 60) * 22

func _player_after(res: int, goals: int, minutes: int) -> String:
	var m := me()
	m.money += int(m.wage * (100 - AGENTS[career.agent].fee) / 100.0)
	career.season_goals += goals
	# المباراة بتستهلك طاقة، والأسبوع بيرجع جزء منها
	var tired: float = 1.0 + maxf(0.0, 60.0 - career.energy) / 30.0
	career.energy = clampi(career.energy - roundi(minutes * 0.34) + 24, 5, 100)
	career.fans = clampi(career.fans + goals * 2 + (1 if res > 0 and minutes > 0 else 0), 0, 100)
	if career.injury > 0:
		career.injury -= 1
		return "ما زلت مصاباً. متبقي %d مباريات." % career.injury
	if randf() < tired * (0.5 if "iron" in career.traits else 1.0) * [0.008, 0.02, 0.05][career.plan] * (1.0 if minutes > 0 else 0.4) * (0.5 if "physio" in career.items else 1.0):
		career.injury = randi_range(1, 5)
		news("إصابة! غياب %d مباريات" % career.injury)
	if minutes <= 0:
		career.morale = clampi(career.morale - 4, 10, 100)
		career.trust = clampi(career.trust + 1, 0, 100)
		m.xp += [8, 14, 22][career.plan]
		return "لم تشارك. تدرّبت مع الفريق."
	var r := clampf(6.3 + res * 0.5 + goals * 1.1 + randf_range(-0.7, 0.7), 4.0, 10.0)
	m.apps += 1
	m.goals += goals
	m.ratings.append(snappedf(r, 0.1))
	m.ratings = m.ratings.slice(-6)
	career.trust = clampi(career.trust + roundi((r - 6.4) * 3.0 * clampf(minutes / 60.0, 0.4, 1.0)), 0, 100)
	m.xp += int((r - 4.0) * 13.0 * clampf(minutes / 90.0, 0.3, 1.0) * [0.7, 1.0, 1.35][career.plan] * (1.2 if "trainer" in career.items else 1.0)) * (2 if m.age < 21 else 1)
	if "chef" in career.items:
		career.morale = mini(100, career.morale + 1)
	Plus.after_match(goals, minutes, r)
	return "تقييمك في المباراة: %.1f" % r

# ---------- الهدافون والإيقاف ----------
func random_scorer(ci: int) -> String:
	var list: Array = career.squad.slice(0, 11) if ci == int(career.club) else league().clubs[ci].players
	var pool := []
	var moved := {}
	if ci != int(career.club):
		for q in career.squad:
			moved[q.name] = true
	for q in career.get("gone", []):
		moved[q] = true
	for p in list:
		if p.has("me") or moved.has(p.name):
			continue
		for i in int({"FW": 6, "MF": 3, "DF": 1, "GK": 0}[p.pos]) * (2 if p.rating >= 84 else 1):
			pool.append(p.name)
	return pick(pool) if pool.size() > 0 else ""

func add_scorer(who: String, club: String, n: int) -> void:
	if not career.scorers.has(who):
		career.scorers[who] = [club, 0]
	career.scorers[who][1] += n

func add_assist(who: String, club: String) -> void:
	if not career.assists.has(who):
		career.assists[who] = [club, 0]
	career.assists[who][1] += 1

func top_assists(count: int) -> Array:
	var names: Array = career.assists.keys()
	names.sort_custom(func(a, b): return career.assists[a][1] > career.assists[b][1])
	return names.slice(0, count).map(func(n): return [n, career.assists[n][0], career.assists[n][1]])

## أفضل لاعبين: أهداف وصناعة ورجل المباراة
func best_players(count: int) -> Array:
	var pts := {}
	var club := {}
	for n in career.scorers:
		pts[n] = career.scorers[n][1] * 3
		club[n] = career.scorers[n][0]
	for n in career.assists:
		pts[n] = pts.get(n, 0) + career.assists[n][1] * 2
		club[n] = career.assists[n][0]
	for n in career.motm:
		pts[n] = pts.get(n, 0) + career.motm[n] * 4
	var names: Array = pts.keys()
	names.sort_custom(func(a, b): return pts[a] > pts[b])
	return names.slice(0, count).map(func(n): return [n, club.get(n, ""), pts[n]])

## [[الاسم، النادي، الأهداف]]
func top_scorers(count: int) -> Array:
	var names: Array = career.scorers.keys()
	names.sort_custom(func(a, b): return career.scorers[a][1] > career.scorers[b][1])
	return names.slice(0, count).map(func(n): return [n, career.scorers[n][0], career.scorers[n][1]])

## بطاقات لاعبي: كل 4 إنذارات إيقاف مباراة
func book(cards: int) -> void:
	if cards >= 2:
		career.suspended += 1
		news("طرد! إيقاف مباراة")
	elif cards == 1:
		career.stats.cards += 1
		career.yellows += 1
		if career.yellows % 4 == 0:
			career.suspended += 1
			news("الإنذار الرابع: إيقاف مباراة")
	save()

# ---------- الأحداث ----------
func _life(my_goals: int) -> void:
	if randf() < 0.75:
		var id := Events.random_id(career.recent)
		career.events.append(id)
		career.recent.push_front(id)
		career.recent = career.recent.slice(0, 16)
	if career.role != "player":
		return
	var m := me()
	var r := int(career.round)
	if r % 4 == 0 and form() >= 7.3 and m.apps >= 4:
		award("لاعب الشهر", 25, 6)
	if my_goals >= 3:
		award("هاتريك!", 15, 8)
	if r % 7 == 3 and m.rating >= 64 and career.injury == 0:
		career.callup = true
		news("استدعاء لمنتخب %s!" % career.nation)

func award(title: String, money: int, fans: int) -> void:
	career.awards.append("%s — موسم %d" % [title, career.season])
	me().money += money
	career.fans = mini(100, career.fans + fans)
	news("جائزة: " + title)

func apply(fx: Dictionary) -> String:
	var out := []
	for k in fx:
		var v: int = fx[k]
		match k:
			"trust", "morale", "fans":
				career[k] = clampi(career[k] + v, 0, 100)
			"trust_set":
				career.trust = v
				k = "trust"
				v = 0
			"money":
				if career.role == "player":
					me().money = maxi(0, me().money + v)
			"xp":
				if career.role == "player":
					me().xp = maxi(0, me().xp + v)
			"budget":
				Boss.money("board", maxi(v, -int(career.budget)))
			"energy":
				career.energy = clampi(career.energy + v, 5, 100)
			"injury":
				career.injury += v
			"risk":
				if randf() < 0.35:
					career.injury = randi_range(3, 6)
					out.append("اتصبت! غياب %d مباريات" % career.injury)
				continue
		if v != 0:
			out.append("%s %s%d" % [Events.ICONS[k], "+" if v > 0 else "-", absi(v)])
	save()
	return "  •  ".join(out)

func buy(id: String) -> bool:
	var it: Array = Events.ITEMS[id]
	if id in career.items or me().money < it[1]:
		return false
	me().money -= it[1]
	career.items.append(id)
	if id == "car":
		apply({"morale": 15, "fans": 5})
	elif id == "academy":
		apply({"fans": 30})
	save()
	return true

func international(gf: int, ga: int, goals: int) -> void:
	career.callup = false
	career.caps += 1
	career.ngoals += goals
	apply({"fans": 3 + goals * 3, "morale": 4 if gf > ga else -2, "xp": 30 + goals * 20})
	news("مباراة دولية مع %s: %d - %d" % [career.nation, gf, ga])
	save()

func form() -> float:
	var r: Array = me().get("ratings", [])
	if r.is_empty():
		return 6.0
	var s := 0.0
	for x in r:
		s += x
	return s / r.size()

func _events(_res: int) -> void:
	var half: int = career.fixtures.size() / 2
	if career.role == "manager" and int(career.round) == half:
		Jobs.make()
	if career.role == "player":
		if int(career.round) == half:
			make_offers()
		if career.since_talk >= 3:
			if career.trust < 40:
				career.talk = "bench"
			elif form() >= 7.0:
				career.talk = "praise"
			elif form() < 6.0:
				career.talk = "poor"
			else:
				career.talk = pick(["training", "position", "press"])
	elif career.since_talk >= 3:
		career.talk = pick(["board", "press_m", "star"])

# ---------- الانتقالات ----------
func make_offers() -> void:
	career.offers = []
	var m := me()
	var level: float = m.rating + (form() - 6.3) * 5.0
	var all := []
	for li in world.leagues.size():
		for ci in world.leagues[li].clubs.size():
			var s := int(world.leagues[li].clubs[ci].str)
			if s >= level + 2 and s <= level + 13 and not (li == int(career.league) and ci == int(career.club)):
				all.append([li, ci, s])
	all.shuffle()
	var skill: int = AGENTS[career.agent].skill
	var n := 0 if m.apps < 5 else (3 if form() >= 7.0 else (2 if form() >= 6.4 else 1)) + (1 if skill == 3 else 0)
	for o in all.slice(0, n):
		var wage := maxi(7, int(pow(m.rating - 52, 2) / 4.0 * randf_range(0.8, 1.2) + skill * 2))
		career.offers.append({"kind": "transfer", "league": o[0], "club": o[1], "wage": wage, "years": randi_range(2, 5)})
	if n > 0:
		news("وصلك %d عرض انتقال!" % career.offers.size())
		if career.talk == "":
			career.talk = "rumor"
	if m.years <= 1:
		career.offers.append({"kind": "renew", "league": career.league, "club": career.club, "wage": int(m.wage * 1.3) + 2, "years": 3})
		news("%s يعرض عليك تجديد العقد" % my_club().name)

# ---------- المقابلات ----------
## كل رد: [النص، الثقة، المعنويات، الخبرة، رد المدرب]
func dialogue(id: String) -> Dictionary:
	if id == "welcome" and career.get("role", "") == "manager": # المدرب بيقابل رئيس النادي مش مدرب
		id = "welcome_m"
	var D := {
		"welcome_m": ["رئيس النادي", "أهلاً يا كابتن. %s محتاج مدير فني بشخصية. هتبني إزاي؟" % my_club().name, [
			["مشروع على ولاد الأكاديمية والصبر", 4, 2, 0, "ده اللي الإدارة بتحلم بيه، ومعاك وقتك."],
			["هات صفقات وأنا أجيب البطولة", -2, 6, 0, "الفلوس هتيجي.. والحساب كمان."],
			["الانضباط الأول، وبعدين نتكلم كورة", 6, -2, 0, "أوضة اللبس سمعت، والنجوم اتقلقوا."]]],
		"welcome": ["المدرب", "أهلاً بيك في الفريق. عايز منك إيه أول موسم؟", [
			["أتعلم من الكبار وأشتغل في صمت", 6, 0, 0, "عقلية ممتازة."],
			["أنا جاي عشان ألعب أساسي", -3, 8, 0, "الأساسي بيتاخد في التمرين مش بالكلام."],
			["هعمل أي دور تطلبه مني", 4, 2, 0, "تمام، هنشوف."]]],
		"bench": ["المدرب", "شايفك زعلان من الدكة. عندك حاجة تقولها؟", [
			["هضاعف التمرين وأستنى فرصتي", 7, 2, 30, "ده اللي كنت عايز أسمعه."],
			["أنا أستحق ألعب أكتر", -6, 6, 0, "اثبتلي في الملعب."],
			["لو مش هلعب يبقى أمشي", -12, -4, 0, "الباب يفوت جمل."]]],
		"praise": ["المدرب", "مستواك في آخر المباريات ممتاز. ثابت عليه؟", [
			["الفضل للفريق كله", 6, 3, 0, "كبرت يا ابني."],
			["ولسه ما شفتش حاجة", 0, 10, 0, "الثقة حلوة، الغرور لأ."],
			["محتاج تمرين إضافي على نقط ضعفي", 4, 0, 40, "هنخصصلك حصة."]]],
		"poor": ["المدرب", "آخر مباريات مش أنت. في إيه؟", [
			["هراجع الفيديو وأصلّح أخطائي", 5, 0, 35, "ابدأ من النهارده."],
			["محتاج راحة شوية", -2, 8, 0, "ماشي، بس ما تطولش."],
			["الفريق مش بيوصللي الكورة", -8, 0, 0, "ما ترميش على زمايلك."]]],
		"training": ["المدرب", "في حصة إضافية بعد التمرين. معانا؟", [
			["أكيد، أنا أول واحد", 4, -3, 45, "برافو."],
			["النهارده بس هرتاح", -2, 6, 0, "على راحتك."]]],
		"position": ["المدرب", "ممكن أحتاجك في مركز مختلف. إيه رأيك؟", [
			["تحت أمرك في أي مكان", 8, -2, 15, "لاعب فريق بجد."],
			["أنا أحسن في مركزي", -4, 3, 0, "هفكر."]]],
		"press": ["صحفي", "جماهير %s بتسأل: طموحك إيه هنا؟" % my_club().name, [
			["أكسب بطولات بالقميص ده", 3, 5, 0, "الجماهير هتحبك."],
			["نفسي ألعب في نادي أكبر يوم ما", -7, 4, 0, "المدرب قرا التصريح ومش مبسوط."],
			["مركز على المباراة الجاية بس", 2, 0, 0, "رد دبلوماسي."]]],
		"board": ["رئيس النادي", "الإدارة عايزة تعرف: هدفك الموسم ده إيه؟", [
			["البطولة، مفيش أقل", -4, 8, 0, "هنحاسبك على الكلام ده."],
			["مركز متقدم وبناء فريق", 6, 0, 0, "منطقي."],
			["محتاج دعم في الانتقالات", 0, 0, 0, "ماشي، زودنا الميزانية شوية."]]],
		"press_m": ["صحفي", "في كلام إن غرفة اللبس مش مستقرة. تعليقك؟", [
			["اللاعبين رجالة وأنا واثق فيهم", 2, 8, 0, "اللاعبين اتبسطوا."],
			["اللي مش عاجبه يتفضل", 3, -8, 0, "الإدارة شايفاك حازم."],
			["لا تعليق", -2, 0, 0, "الصحافة كتبت اللي هي عايزاه."]]],
		"after_goal": ["صحفي", "هدف جديد ليك النهارده! إحساسك إيه؟", [
			["الفضل لزمايلي اللي وصّلوني", 4, 4, 10, "تصريح محترم عجب المدرب."],
			["أنا هداف الفريق الجاي", -3, 9, 0, "العناوين اتكتبت باسمك."],
			["لسه عندي أكتر بكتير", 2, 5, 0, "الجماهير مستنية."]]],
		"after_loss": ["صحفي", "خسارة مؤلمة. مين المسؤول؟", [
			["كلنا، وهنرجع أقوى", 5, 2, 0, "رد قائد."],
			["الحكم ظلمنا", -2, 1, 0, "الاتحاد بيراجع التصريح."],
			["التكتيك ما كانش مناسب", -10, -3, 0, "المدرب زعل جداً."]]],
		"rumor": ["صحفي", "في أندية عايزاك. هتمشي من %s؟" % my_club().name, [
			["مركز مع فريقي", 5, 0, 0, "المدرب مبسوط."],
			["وكيلي هو اللي بيتكلم", 0, 2, 0, "الباب لسه مفتوح."],
			["كل لاعب نفسه يكبر", -6, 5, 0, "الجماهير اتضايقت."]]],
		"signing_press": ["صحفي", "أهلاً بيك في %s! رسالتك للجماهير؟" % my_club().name, [
			["جاي أكسب بطولات", 2, 8, 0, "استقبال حماسي."],
			["محتاج وقت أتأقلم", 3, 0, 0, "رد هادي ومتزن."],
			["حلم طفولتي", 1, 10, 0, "الجماهير حبتك من أول يوم."]]],
		"renewed": ["المدرب", "مبسوط إنك جددت. الموسم ده محتاج منك قيادة.", [
			["جاهز للمسؤولية", 5, 5, 20, "ده ابني."],
			["هركز على مستوايا الأول", 1, 0, 25, "منطقي."]]],
		"star": ["نجم الفريق", "كابتن، أنا مرهق ومحتاج أرتاح المباراة الجاية.", [
			["صحتك أهم، ارتاح", -1, 7, 0, "شكراً."],
			["الفريق محتاجك", 3, -5, 0, "حاضر..."]]],
	}
	var d: Array = D.get(id, D.press)
	return {"who": d[0], "q": d[1], "answers": d[2]}

func answer(a: Array) -> void:
	career.trust = clampi(career.trust + a[1], 0, 100)
	career.morale = clampi(career.morale + a[2], 10, 100)
	if career.role == "player":
		me().xp += a[3]
	elif a[0].begins_with("محتاج دعم"):
		career.budget += 8
	career.talk = ""
	career.since_talk = 0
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
	var lid: String = league().id
	var order: Array = standings().map(func(i): return league().clubs[i].name)
	var rank: int = standings().find(int(career.club)) + 1
	if career.role == "manager":
		career.wallet = float(career.get("wallet", 0.0)) + (10.0 if rank == 1 else (4.0 if rank <= 4 else 1.0))
	grow_academy()
	if rank == 1:
		career.trophies += 1
		add_title("league")
		news("أبطال الدوري! 🏆")
	career.injury = 0
	career.gala = Awards.compute(rank)
	Awards.grant()
	if career.role == "player":
		career.season_goals = 0
		if not career.loan_from.is_empty():
			join_club(career.loan_from[0], career.loan_from[1])
			career.loan_from = []
			news("انتهت الإعارة وعدت إلى %s" % my_club().name)
	else:
		career.squad = career.squad.filter(func(p): return not p.get("loan", false))
		for p in career.loaned:
			p.rating = mini(94, int(p.rating) + randi_range(1, 3))
			career.squad.append(p)
		career.loaned = []
	career.results = {}
	career.ledger = {}
	Boss.season_contracts()
	career.history.append("موسم %d: %s — المركز %d" % [career.season, my_club().name, rank])
	career.season += 1
	career.budget += maxi(5, 40 - rank * 3) + (60 if rank == 1 else 0)
	for p in career.squad:
		if p.has("me"):
			continue
		p.age += 1
		if p.age < 24:
			p.rating = mini(94, int(p.rating) + randi_range(0, 2))
		elif p.age > 31:
			p.rating = maxi(50, int(p.rating) - randi_range(0, 2))
	promote(lid, order)
	reset_table()
	if career.role == "player":
		var m := me()
		m.age += 1
		if m.age >= 38:
			career.retire_due = true
		m.years -= 1
		if m.age > 32:
			m.pace -= 2
			recalc()
		make_offers()
		if m.years <= 0:
			m.years = 1
			news("عقدك انتهى. النادي مدّه سنة لحين توقيع عقد جديد.")
		place_me()
	else:
		Jobs.make()
	save()

func recalc() -> void:
	var m := me()
	m.rating = roundi((m.pace + m.shoot + m["pass"] + m.dribble) / 4.0)

func upgrade(attr: String) -> void:
	var m := me()
	if m.points > 0 and m[attr] < 99 and m.rating < m.potential:
		m.points -= 1
		m[attr] += 1
		recalc()
		save()

# ---------- خانات المسيرات (5) والحفظ التلقائي ----------
const SLOTS := 5

func slot() -> int:
	return clampi(int(settings.get("slot", 0)), 0, SLOTS - 1)

## الخانة الأولى هي ملف الحفظ القديم عشان المسيرة اللي عندك تفضل
static func slot_path(i: int) -> String:
	return SAVE if i == 0 else "user://career3_%d.save" % (i + 1)

func slot_data(i: int) -> Dictionary:
	if not FileAccess.file_exists(slot_path(i)):
		return {}
	var d = FileAccess.open(slot_path(i), FileAccess.READ).get_var()
	return d if d is Dictionary and d.has("role") else {}

func used_slots() -> int:
	return range(SLOTS).filter(func(i): return not slot_data(i).is_empty()).size()

func free_slot() -> int:
	for i in SLOTS:
		if slot_data(i).is_empty():
			return i
	return -1

func use_slot(i: int) -> void:
	settings.slot = i
	save_settings()

func delete_slot(i: int) -> void:
	if FileAccess.file_exists(slot_path(i)):
		DirAccess.remove_absolute(slot_path(i))
	if i == slot():
		career = {}

## اسم النادي ولونه لأي مسيرة محفوظة، من غير ما نفتحها
func slot_club(d: Dictionary) -> Dictionary:
	if d.has("meta"):
		return d.meta
	var lg: Dictionary = base_world.leagues[int(d.get("league", 0))]
	var i := int(d.get("club", 0))
	var names: Array = d.get("pyramid", {}).get(lg.id, lg.clubs.map(func(x): return x.name))
	var name: String = names[i] if i < names.size() else ""
	for l in base_world.leagues:
		for x in l.clubs:
			if x.name == name:
				return {"club": name, "color": x.get("color", "#1b2a4a")}
	return {"club": name, "color": "#1b2a4a"}

func save() -> void:
	if not career.has("role"):
		return
	if world_of_career or career.get("pyramid", {}).is_empty():
		var c := my_club()
		career.meta = {"club": c.name, "color": c.color}
	career.saved_at = int(Time.get_unix_time_from_system())
	# نكتب في ملف مؤقت الأول عشان لو الموبايل قفل فجأة الحفظ القديم ما يبوظش
	var path := slot_path(slot())
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	# نسخة اللاعب داخل التشكيلة تشير لنفس القاموس
	f.store_var(career)
	f.close()
	DirAccess.rename_absolute(path + ".tmp", path)

## لو الخانة المختارة فاضية نفتح آخر مسيرة اتلعبت
func pick_slot() -> void:
	if not slot_data(slot()).is_empty():
		return
	var best := -1
	var when := -1
	for i in SLOTS:
		var d := slot_data(i)
		if not d.is_empty() and int(d.get("saved_at", 0)) > when:
			when = int(d.get("saved_at", 0))
			best = i
	if best >= 0:
		use_slot(best)

func load_career() -> bool:
	var d := slot_data(slot())
	if d.is_empty():
		return false
	career = d
	apply_pyramid()
	Plus.ensure()
	Boss.ensure()
	if career.role == "player":
		for i in career.squad.size():
			if career.squad[i].has("me"):
				career.squad[i] = career.me
	return true
