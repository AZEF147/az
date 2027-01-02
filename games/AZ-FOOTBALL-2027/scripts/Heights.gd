class_name Heights
## أطوال اللاعيبة بالسنتي. المشاهير من معلومات عامة (تقريبية)، والباقي على حسب المركز وثابت لكل اسم

const KNOWN := {"haaland": 194, "mbappé": 178, "mbappe": 178, "messi": 170, "cristiano ronaldo": 187, "bellingham": 186,
	"vinícius": 176, "salah": 175, "marmoush": 183, "harry kane": 188, "bukayo saka": 178, "kevin de bruyne": 181,
	"lewandowski": 185, "lamine yamal": 180, "pedri": 174, "rodri": 191, "declan rice": 188, "saliba": 192,
	"virgil van dijk": 193, "alisson": 193, "ederson": 188, "courtois": 199, "donnarumma": 196, "david raya": 183,
	"oblak": 188, "ter stegen": 187, "trent": 180, "robertson": 178, "achraf": 181, "rúben dias": 187,
	"gvardiol": 186, "marquinhos": 183, "rüdiger": 190, "araújo": 188, "cubarsí": 184, "koundé": 180,
	"valverde": 182, "vitinha": 172, "joão neves": 174, "musiala": 184, "wirtz": 177, "olise": 184, "dembélé": 178,
	"kvaratskhelia": 183, "doué": 181, "raphinha": 176, "lautaro": 174, "julián alvarez": 170, "julián álvarez": 170,
	"osimhen": 186, "isak": 192, "gyökeres": 187, "ekitike": 189, "sesko": 195, "cole palmer": 189, "phil foden": 171,
	"bernardo silva": 173, "bruno fernandes": 179, "son heung": 184, "ødegaard": 178, "martinelli": 178,
	"gabriel magalhães": 190, "ben white": 186, "rodrygo": 174, "griezmann": 176, "neymar": 175, "modri": 172,
	"kimmich": 177, "hakimi": 181, "leão": 188, "barella": 172, "çalhanoğlu": 178, "güler": 175, "hancko": 188,
	"caicedo": 178, "enzo fernández": 178, "mac allister": 176, "szoboszlai": 186, "gakpo": 193, "luis díaz": 178,
	"mahrez": 179, "mané": 174, "benzema": 185, "zizo": 175, "emam ashour": 179, "el shenawy": 191}

static func of(p: Dictionary) -> int:
	if p.has("height"):
		return int(p.height)
	var n := str(p.get("name", "")).to_lower()
	for k in KNOWN:
		if n.contains(k):
			return KNOWN[k]
	var base: int = {"GK": 190, "DF": 185, "MF": 178, "FW": 181}.get(p.get("pos", "MF"), 180)
	return base + absi(n.hash()) % 11 - 5
