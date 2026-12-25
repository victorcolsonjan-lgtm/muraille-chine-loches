class_name CameraProfile
extends RefCounted
## Lit data/camera_mobile.json (CameraMobileProfile) une fois. Tous les seuils de caméra et de tactile viennent de là.

const PATH := "res://data/camera_mobile.json"
static var _data := {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func of(part: String) -> Dictionary:
	return data()[part]


## Ressort à amortissement critique, solution exacte : même résultat à 30, 60 ou 120 images par seconde.
## Rend [valeur, vitesse]. time : durée après laquelle il ne reste presque plus d'écart (2 %).
static func spring(now: float, speed: float, goal: float, time: float, delta: float) -> Array:
	var w := 5.8 / maxf(time, 0.001)
	var gap := now - goal
	var pull := (speed + w * gap) * delta
	var fade := exp(-w * delta)
	return [goal + (gap + pull) * fade, (speed - w * pull) * fade]
