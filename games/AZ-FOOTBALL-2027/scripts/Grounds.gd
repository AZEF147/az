class_name Grounds
## أسماء ملاعب الأندية الحقيقية (اسم فقط)

const NAMES := {
	"Arsenal": "Emirates Stadium", "Aston Villa": "Villa Park", "Chelsea": "Stamford Bridge", "Liverpool": "Anfield", "Manchester City": "Etihad Stadium",
	"Manchester United": "Old Trafford", "Tottenham": "Tottenham Hotspur Stadium", "Newcastle": "St James' Park", "West Ham": "London Stadium",
	"Brighton": "Amex Stadium", "Brentford": "Gtech Community Stadium", "Crystal Palace": "Selhurst Park", "Fulham": "Craven Cottage",
	"Nottingham Forest": "City Ground", "Leeds": "Elland Road", "Sunderland": "Stadium of Light", "Bournemouth": "Vitality Stadium", "Coventry": "Coventry Building Society Arena",
	"Real Madrid": "Santiago Bernabéu", "Barcelona": "Camp Nou", "Atlético de Madrid": "Metropolitano", "Sevilla": "Ramón Sánchez-Pizjuán", "Valencia": "Mestalla",
	"Real Betis": "Benito Villamarín", "Real Sociedad": "Anoeta", "Athletic Club": "San Mamés", "Villarreal": "Estadio de la Cerámica", "Getafe": "Coliseum",
	"Bayern": "Allianz Arena", "Dortmund": "Signal Iduna Park", "Leverkusen": "BayArena", "Leipzig": "Red Bull Arena", "Eintracht Frankfurt": "Deutsche Bank Park",
	"Stuttgart": "MHPArena", "Mönchengladbach": "Borussia-Park", "Schalke": "Veltins-Arena", "Werder": "Weserstadion",
	"Juventus": "Allianz Stadium", "Internazionale": "San Siro", "AC Milan": "San Siro", "Napoli": "Stadio Diego Armando Maradona", "AS Roma": "Stadio Olimpico",
	"Lazio": "Stadio Olimpico", "Atalanta": "Gewiss Stadium", "Fiorentina": "Stadio Artemio Franchi",
	"Paris Saint-Germain": "Parc des Princes", "Marseille": "Stade Vélodrome", "Lyon": "Groupama Stadium", "Monaco": "Stade Louis-II", "Lens": "Stade Bollaert-Delelis",
	"Ajax": "Johan Cruijff ArenA", "PSV": "Philips Stadion", "Feyenoord": "De Kuip", "Benfica": "Estádio da Luz", "Porto": "Estádio do Dragão", "Sporting Clube de Portugal": "Estádio José Alvalade",
	"الأهلى": "استاد القاهرة الدولي", "الأهلي": "استاد القاهرة الدولي", "الزمالك": "استاد القاهرة الدولي", "بيراميدز": "استاد الدفاع الجوي", "المصري": "استاد السويس الجديد",
}

static func of(club: String) -> String:
	var best := ""
	for k in NAMES:
		if k in club and k.length() > best.length():
			best = k
	return NAMES.get(best, "استاد " + club)

## اسم النادي والملعب مكتوبين على الأرض ورا خطوط الملعب
static func paint(host: Node3D, club: String, colour: Color) -> void:
	for side in [-1.0, 1.0]:
		var l := Label3D.new()
		l.text = club if side < 0 else of(club)
		l.font = load("res://fonts/bold.tres")
		l.font_size = 128
		l.outline_size = 24
		l.pixel_size = minf(0.022, 34.0 / maxf(1.0, l.text.length() * 72.0))
		l.modulate = Color.WHITE
		l.outline_modulate = colour.darkened(0.35)
		l.double_sided = false
		l.position = Vector3(side * 57.5, 0.06, 0)
		l.rotation = Vector3(-PI / 2.0, -side * PI / 2.0, 0)
		host.add_child(l)
