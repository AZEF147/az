class_name Colors
extends RefCounted
## ألوان الأندية الحقيقية: [الأساسي، التاني، النقشة]  (0 سادة، 1 مقلم طولي، 2 عرضي)

const CLUBS := {
	"Arsenal": ["#ef0107", "#ffffff", 0], "Aston Villa": ["#670e36", "#95bfe5", 0], "Chelsea": ["#034694", "#ffffff", 0], "Liverpool": ["#c8102e", "#ffffff", 0],
	"Manchester City": ["#6cabdd", "#ffffff", 0], "Manchester United": ["#da291c", "#000000", 0], "Tottenham": ["#f4f4f4", "#132257", 0], "Newcastle": ["#241f20", "#ffffff", 1],
	"Everton": ["#003399", "#ffffff", 0], "West Ham": ["#7a263a", "#1bb1e7", 0], "Brighton": ["#0057b8", "#ffffff", 1], "Brentford": ["#e30613", "#ffffff", 1],
	"Crystal Palace": ["#1b458f", "#c4122e", 1], "Fulham": ["#f4f4f4", "#000000", 0], "Wolverhampton": ["#fdb913", "#231f20", 0], "Bournemouth": ["#da291c", "#000000", 1],
	"Nottingham Forest": ["#dd0000", "#ffffff", 0], "Leeds": ["#f4f4f4", "#1d428a", 0], "Sunderland": ["#eb172b", "#ffffff", 1], "Leicester": ["#003090", "#fdbe11", 0],
	"Southampton": ["#d71920", "#ffffff", 1], "Sheffield United": ["#ee2737", "#ffffff", 1], "Sheffield Wednesday": ["#4681cf", "#ffffff", 1], "Norwich": ["#fff200", "#00a650", 0],
	"Real Madrid": ["#f4f4f4", "#febe10", 0], "Barcelona": ["#004d98", "#a50044", 1], "Atlético de Madrid": ["#cb3524", "#ffffff", 1], "Atlético Madrid": ["#cb3524", "#ffffff", 1],
	"Sevilla": ["#f4f4f4", "#d91a21", 0], "Valencia": ["#f4f4f4", "#000000", 0], "Real Betis": ["#00954c", "#ffffff", 1], "Real Sociedad": ["#0067b1", "#ffffff", 1],
	"Athletic Club": ["#ee2523", "#ffffff", 1], "Villarreal": ["#ffe667", "#005187", 0],
	"Bayern": ["#dc052d", "#ffffff", 0], "Dortmund": ["#fde100", "#000000", 0], "Leverkusen": ["#e32221", "#000000", 0], "Leipzig": ["#f4f4f4", "#dd0741", 0],
	"Eintracht Frankfurt": ["#e1000f", "#000000", 0], "Schalke": ["#004d9d", "#ffffff", 0], "Werder": ["#1d9053", "#ffffff", 0],
	"Juventus": ["#111111", "#ffffff", 1], "FC Internazionale": ["#0068a8", "#000000", 1], "AC Milan": ["#fb090b", "#000000", 1], "Napoli": ["#12a0d7", "#ffffff", 0],
	"AS Roma": ["#8e1f2f", "#f0bc42", 0], "Lazio": ["#87d8f7", "#ffffff", 0], "Atalanta": ["#1e71b8", "#000000", 1], "Fiorentina": ["#482e92", "#ffffff", 0],
	"Paris Saint-Germain": ["#004170", "#da291c", 0], "Marseille": ["#f4f4f4", "#2faee0", 0], "Lyon": ["#f4f4f4", "#da291c", 0], "Monaco": ["#e51b22", "#ffffff", 0],
	"Ajax": ["#f4f4f4", "#d2122e", 0], "PSV": ["#ed1c24", "#ffffff", 1], "Feyenoord": ["#e00b1c", "#ffffff", 0],
	"Benfica": ["#e83030", "#ffffff", 0], "Porto": ["#00428c", "#ffffff", 1], "Sporting Clube de Portugal": ["#008057", "#ffffff", 2], "Sporting CP": ["#008057", "#ffffff", 2],
	"Al Ahly": ["#e4002b", "#ffffff", 0], "Zamalek": ["#f4f4f4", "#e4002b", 0], "Pyramids": ["#10294b", "#66c6e0", 0], "Ismaily": ["#ffd200", "#0057b8", 0],
	"Hilal": ["#1b4dc0", "#ffffff", 0], "Nassr": ["#ffd200", "#1b2f8a", 0], "Ittihad": ["#ffcc00", "#111111", 1],
	"Galatasaray": ["#a90432", "#fbb800", 0], "Fenerbah": ["#002d72", "#ffed00", 1], "Beşiktaş": ["#111111", "#ffffff", 1], "Trabzonspor": ["#800a3c", "#56c1ee", 1],
	"Celtic": ["#018749", "#ffffff", 2], "Rangers FC": ["#1b458f", "#ffffff", 0], "Olympiakos": ["#d2122e", "#ffffff", 1], "Panathinaikos": ["#006633", "#ffffff", 0],
	"Anderlecht": ["#4c2483", "#ffffff", 0], "Club Brugge": ["#0055a4", "#000000", 1], "Salzburg": ["#d50032", "#ffffff", 0],
	"Flamengo": ["#c3281e", "#111111", 2], "Palmeiras": ["#006437", "#ffffff", 0], "Corinthians": ["#f4f4f4", "#111111", 0], "São Paulo": ["#f4f4f4", "#e30613", 0],
	"Santos": ["#f4f4f4", "#111111", 0], "Grêmio": ["#0d80bf", "#111111", 1], "Boca Juniors": ["#00337f", "#fcbf00", 0], "River Plate": ["#f4f4f4", "#e30613", 0],
	"Inter Miami": ["#f5b5c8", "#231f20", 0], "LA Galaxy": ["#f4f4f4", "#00245d", 0], "Leganés": ["#0055a4", "#ffffff", 1]}

## ألوان كل دوري (تصميمنا، بألوان مستوحاة من هوية كل بلد ومسابقة)
const LEAGUES := {"iq": "#0a6b3a", "ly": "#8a1020", "en": "#3d195b", "es": "#c8102e", "de": "#d20515", "it": "#024494", "fr": "#122b4a", "nl": "#e3681a", "pt": "#006847", "eg": "#8b0f1e",
	"sa": "#00703c", "tr": "#b3001b", "be": "#1d1d1b", "sco": "#1b2a6b", "gr": "#0d5eaf", "at": "#a3000f", "br": "#0a7d33", "ar": "#3d7fc4",
	"co": "#c99a00", "us": "#0b1f48", "jp": "#b5002f", "cn": "#a80000"}

static func league(id: String) -> Color:
	return Color(LEAGUES.get(id.rstrip("234"), "#2a2358"))

static func find(club: String) -> Array:
	var best := ""
	for key in CLUBS:
		if key in club and key.length() > best.length():
			best = key
	return CLUBS.get(best, [])

static func apply(world: Dictionary) -> void:
	for l in world.leagues:
		for c in l.clubs:
			var found := find(str(c.name))
			if not found.is_empty():
				c.color = found[0]
				c.second = found[1]

## لون الشورت الأساسي لو معروف، غير كده أبيض أو غامق حسب الفانلة
const SHORTS := {"Liverpool": "#c8102e", "Manchester City": "#f4f4f4", "Chelsea": "#034694", "Barcelona": "#004d98", "Juventus": "#f4f4f4",
	"FC Internazionale": "#111111", "Atlético": "#1b2f8a", "Athletic Club": "#111111", "Real Sociedad": "#f4f4f4", "Napoli": "#f4f4f4",
	"Bayern": "#dc052d", "Dortmund": "#111111", "Paris Saint-Germain": "#004170", "Tottenham": "#132257", "Newcastle": "#111111",
	"Everton": "#f4f4f4", "Brighton": "#0057b8", "Southampton": "#111111", "Porto": "#00428c", "PSV": "#111111", "Zamalek": "#f4f4f4",
	"Al Ahly": "#f4f4f4", "Real Madrid": "#f4f4f4", "Boca Juniors": "#00337f", "River Plate": "#111111", "Flamengo": "#f4f4f4",
	"Corinthians": "#111111", "Galatasaray": "#a90432", "Celtic": "#f4f4f4", "Ajax": "#f4f4f4", "Fenerbah": "#002d72"}

static func shorts_for(club: String, shirt: Color) -> Color:
	for key in SHORTS:
		if key in club:
			return Color(SHORTS[key])
	return Color("#17181c") if shirt.get_luminance() > 0.5 else Color("#f2f2f2")
