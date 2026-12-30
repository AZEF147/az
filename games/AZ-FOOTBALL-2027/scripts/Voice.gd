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
	"martin": "مارتن", "lamine": "لامين", "kylian": "كيليان", "erling": "إيرلينج", "harry": "هاري",
	"jude": "جود", "florian": "فلوريان", "wirtz": "فيرتز", "musiala": "موسيالا", "jamal": "جمال", "michael": "مايكل",
	"olise": "أوليسيه", "ousmane": "عثمان", "dembélé": "ديمبيلي", "dembele": "ديمبيلي", "raphinha": "رافينيا",
	"federico": "فيديريكو", "valverde": "فالفيردي", "vitinha": "فيتينيا", "declan": "ديكلان", "bukayo": "بوكايو",
	"cole": "كول", "palmer": "بالمر", "isak": "إيزاك", "alexander": "ألكسندر", "osimhen": "أوسيمين", "victor": "فيكتور",
	"achraf": "أشرف", "hakimi": "حكيمي", "brahim": "براهيم", "diaz": "دياز", "díaz": "دياز", "riyad": "رياض",
	"mahrez": "محرز", "sadio": "ساديو", "mané": "ماني", "mane": "ماني", "semenyo": "سيمينيو", "mbeumo": "مبيومو",
	"bryan": "برايان", "antoine": "أنطوان", "thibaut": "تيبو", "courtois": "كورتوا", "alisson": "أليسون",
	"donnarumma": "دوناروما", "gianluigi": "جانلويجي", "ederson": "إيدرسون", "pau": "باو", "cubarsí": "كوبارسي",
	"cubarsi": "كوبارسي", "güler": "جولر", "guler": "جولر", "arda": "أردا", "hugo": "أوجو", "ekitike": "إيكيتيكي",
	"viktor": "فيكتور", "gyökeres": "جيوكيريس", "gyokeres": "جيوكيريس", "khvicha": "خفيتشا", "kvaratskhelia": "كفاراتسخيليا",
	"désiré": "ديزيريه", "doué": "دوي", "joão": "جواو", "neves": "نيفيش", "zizo": "زيزو", "emam": "إمام",
	"ashour": "عاشور", "sherbiny": "الشربيني", "shenawy": "الشناوي", "afsha": "أفشة", "david": "دافيد", "kevin": "كيفين", "bruno": "برونو", "junior": "جونيور", "júnior": "جونيور"}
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

## أصوات العربي المتاحة على الموبايل
static func voices() -> Array:
	if OS.get_name() in ["Android", "iOS", "Windows", "macOS"]:
		return Array(DisplayServer.tts_get_voices_for_language("ar"))
	return []

## بنفضّل صوت راجل لو اسمه بيقول كده (أصوات جوجل العربي)
static func male_guess(list: Array) -> String:
	for v in list:
		var id := str(v).to_lower()
		if "male" in id and not "female" in id:
			return v
	for tag in ["-ard-", "-are-", "-ard", "-arc"]:
		for v in list:
			if tag in str(v):
				return v
	return list[0]

static func available() -> bool:
	if not checked:
		checked = true
		var list := voices()
		if not list.is_empty():
			var saved: String = Game.settings.get("voice_pick", "")
			voice_id = saved if saved in list else male_guess(list)
	return voice_id != ""

## يبدّل للصوت اللي بعده ويحفظه
static func next_voice() -> void:
	var list := voices()
	if list.is_empty() or not available():
		return
	voice_id = list[(list.find(voice_id) + 1) % list.size()]
	Game.settings.voice_pick = voice_id

static func busy() -> bool:
	return available() and DisplayServer.tts_is_speaking()

## العاجل (هدف، كارت) بيقطع الكلام، والعادي بيستنى دوره. صوت تخين وحماسي في الأهداف
static func speak(t: String, urgent := false) -> void:
	var volume := int(Game.settings.get("vol_voice", 90))
	if not Game.settings.get("voice", true) or volume <= 0 or not available():
		return
	if DisplayServer.tts_is_speaking():
		if not urgent:
			return
		DisplayServer.tts_stop()
	var goal := t.begins_with("جو")
	DisplayServer.tts_speak(t, voice_id, volume, 0.92 if goal else 0.82, 0.9 if goal else (1.18 if urgent else 1.08))

static func stop() -> void:
	if voice_id != "":
		DisplayServer.tts_stop()
