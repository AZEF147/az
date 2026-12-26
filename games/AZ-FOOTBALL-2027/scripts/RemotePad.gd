class_name RemotePad
extends RefCounted
## أزرار اللاعب التاني زي ما وصلت من النت (نفس واجهة TouchPad)

var vec := Vector2.ZERO
var holding: Array = []
var tapped := {}
var power := -1.0

func feed(m: Dictionary) -> void:
	var v: Array = m.get("v", [0, 0])
	vec = Vector2(float(v[0]), float(v[1])).limit_length(1.0)
	holding = m.get("h", [])
	for k in m.get("t", []):
		tapped[str(k)] = true
	if float(m.get("p", -1.0)) >= 0.0:
		power = clampf(float(m.p), 0.15, 1.0)

func direction() -> Vector2:
	return vec

func held(k: String) -> bool:
	return k in holding

func take(k: String) -> bool:
	return tapped.erase(k)

func take_shot() -> float:
	var p := power
	power = -1.0
	return p
