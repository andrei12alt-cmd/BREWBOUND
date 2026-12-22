extends RefCounted
class_name BrewPower

const FORMS := {
	"Feather":"Wings", "Fang":"Beast", "Fin":"Fin/Tail",
	"Horn":"Horn", "Shell":"Shell", "Eye":"Eye"
}
const ELEMENTS := {
	"Feather":{"element":"Air","color":Color(0.68,0.88,1.0),"strength":0.65},
	"Slime":{"element":"Slime","color":Color(0.35,0.9,0.48),"strength":0.8},
	"Mushroom":{"element":"Poison","color":Color(0.68,0.35,0.82),"strength":1.0},
	"Rock":{"element":"Earth","color":Color(0.58,0.48,0.36),"strength":1.1},
	"Ice Crystal":{"element":"Ice","color":Color(0.3,0.82,1.0),"strength":1.25},
	"Lightning Shard":{"element":"Electric","color":Color(1.0,0.88,0.2),"strength":1.4},
	"Volcano Core":{"element":"Fire","color":Color(1.0,0.27,0.08),"strength":1.65}
}

static func brew(first: String, second: String) -> Dictionary:
	if not FORMS.has(first) or not ELEMENTS.has(second):
		return {}
	var element: Dictionary = ELEMENTS[second]
	var strength: float = float(element.strength)
	if first == "Feather" and second == "Feather":
		strength = 0.25
	return {
		"form":FORMS[first], "element":element.element, "color":element.color,
		"strength":strength, "power_name":str(element.element)+" "+str(FORMS[first]),
		"first":first, "second":second
	}
