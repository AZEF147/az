class_name Voice
extends RefCounted
## التعليق الصوتي بالعربي بصوت الموبايل (Android TTS)

static var voice_id := ""
static var checked := false
static var cache := {}

# أشهر الأسماء بنطقها المعروف، والباقي بيتكتب بالحروف
const KNOWN := {"mohamed": "محمد", "mohammed": "محمد", "muhammad": "محمد", "ahmed": "أحمد", "mahmoud": "محمود",
	"mostafa": "مصطفى", "mustafa": "مصطفى", "ali": "علي", "omar": "عمر", "amr": "عمرو", "karim": "كريم", "hassan": "حسن",
	"hussein": "حسين", "ibrahim": "إبراهيم", "youssef": "يوسف", "yassin": "ياسين", "salah": "صلاح", "trezeguet": "تريزيجيه",
	"marmoush": "مرموش", "elneny": "النني", "messi": "ميسي", "ronaldo": "رونالدو", "cristiano": "كريستيانو",
	"mbappé": "مبابي", "mbappe": "مبابي", "haaland": "هالاند", "neymar": "نيمار", "vinícius": "فينيسيوس",
	"bellingham": "بيلينجهام", "kane": "كين", "saka": "ساكا", "bruyne": "دي بروين", "lewandowski": "ليفاندوفسكي",
	"yamal": "يامال", "pedri": "بيدري", "rodri": "رودري", "rice": "رايس", "saliba": "ساليبا", "gabriel": "جابرييل",
	"martin": "مارتن", "david": "دافيد", "kevin": "كيفين", "bruno": "برونو", "junior": "جونيور", "júnior": "جونيور"}
const PAIRS := {"sch": "ش", "tch": "تش", "sh": "ش", "ch": "تش", "kh": "خ", "gh": "غ", "th": "ث", "ph": "ف", "ou": "و",
	"oo": "و", "ee": "ي", "ai": "اي", "ay": "اي", "ei": "اي", "ck": "ك", "qu": "كو", "ll": "ل", "nn": "ن", "ss": "س",
	"rr": "ر", "tt": "ت", "mm": "م", "ff": "ف", "dd": "د", "pp": "ب", "bb": "ب", "zz": "تز", "cc": "ك"}
const SINGLE := {"a": "ا", "b": "ب", "c": "ك", "d": "د", "e": "ي", "f": "ف", "g": "ج", "h": "ه", "i": "ي", "j": "ج",
	"k": "ك", "l": "ل", "m": "م", "n": "ن", "o": "و", "p": "ب", "q": "ق", "r": "ر", "s": "س", "t": "ت", "u": "و",
	"v": "ف", "w": "و", "x": "كس", "y": "ي", "z": "ز"}
const ACCENTS := {"á": "a", "à": "a", "ä": "a", "â": "a", "ã": "a", "å": "a", "é": "e", "è": "e", "ê": "e", "ë": "e",
	"í": "i", "ì": "i", "î": "i", "ï": "i", "ı": "i", "ó": "o", "ò": "o", "ô": "o", "ö": "o", "õ": "o", "ø": "o",
	"ú": "u", "ù": "u", "û": "u", "ü": "u", "ç": "s", "ć": "تش", "č": "تش", "š": "ش", "ş": "ش", "ž": "ج", "ñ": "ني",
	"ń": "ن", "ł": "و", "đ": "دج", "ğ": "غ", "ý": "y", "ß": "s", "æ": "a", "ř": "r", "ě": "e", "ą": "a", "ę": "e"}

## اسم لاتيني -> نطق عربي تقريبي
static func arabic(n: String) -> String:
	if cache.has(n):
		return cache[n]
	var out: PackedStringArray = []
	for w in n.to_lower().replace("-", " ").replace(".", " ").split(" ", false):
		out.append(KNOWN[w] if KNOWN.has(w) else _word(w))
	cache[n] = " ".join(out)
	return cache[n]

static func _word(w: String) -> String:
	if w.unicode_at(0) >= 0x600 and w.unicode_at(0) <= 0x6ff:
		return w
	var s := ""
	for i in w.length():
		s += ACCENTS.get(w[i], w[i])
	var r := ""
	var i := 0
	while i < s.length():
		var three := s.substr(i, 3)
		var two := s.substr(i, 2)
		if three.length() == 3 and PAIRS.has(three):
			r += PAIRS[three]
			i += 3
			continue
		if two.length() == 2 and PAIRS.has(two):
			r += PAIRS[two]
			i += 2
			continue
		var c := s[i]
		if i == 0 and c in ["a", "e", "i", "o", "u"]:
			r += {"a": "أ", "e": "إي", "i": "إي", "o": "أو", "u": "أو"}[c]
		elif c == "e" and (i == s.length() - 1 or s[i + 1] in ["r", "l", "n"]):
			pass # حرف e الساكن
		else:
			r += SINGLE.get(c, c)
		i += 1
	return r

static func available() -> bool:
	if not checked:
		checked = true
		if OS.get_name() in ["Android", "iOS", "Windows", "macOS"]:
			var list := DisplayServer.tts_get_voices_for_language("ar")
			if not list.is_empty():
				voice_id = list[0]
	return voice_id != ""

static func busy() -> bool:
	return available() and DisplayServer.tts_is_speaking()

## العاجل (هدف، كارت) بيقطع الكلام، والعادي بيستنى دوره
static func speak(t: String, urgent := false) -> void:
	if not Game.settings.get("voice", true) or not available():
		return
	if DisplayServer.tts_is_speaking():
		if not urgent:
			return
		DisplayServer.tts_stop()
	DisplayServer.tts_speak(t, voice_id, 90, 1.08 if urgent else 1.0, 1.15 if urgent else 1.05)

static func stop() -> void:
	if voice_id != "":
		DisplayServer.tts_stop()
