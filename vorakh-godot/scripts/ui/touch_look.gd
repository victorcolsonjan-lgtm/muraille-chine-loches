class_name TouchLook
extends RefCounted
## Le pouce droit : zone morte, glisse lente précise, coup de pouce rapide amplifié, amortissement. Tout est en px (voir le
## profil) et en secondes : le résultat ne dépend ni de l'écran ni du nombre d'images par seconde.

var touch: MobileInputComponent
## Secondes depuis le dernier mouvement utile du pouce.
var still := 9.0
var held := false
var _still_at := Vector2.ZERO
var _rest := 0.0
var _free := false # sorti de la zone morte
var _at := Vector2.ZERO
var _moved := Vector2.ZERO # px reçus depuis la dernière image
var _speed := 0.0 # px/s, lissée sur 40 ms
var _owed := Vector2.ZERO # radians encore à tourner


func press(at: Vector2) -> void:
	held = true
	_at = at
	_still_at = at
	_free = false
	_rest = 0.0
	_speed = 0.0


func drag(at: Vector2) -> void:
	if not held:
		press(at)
		return
	var cfg := CameraProfile.of("tactile")
	if not _free:
		var out := at - _still_at
		if out.length() <= float(cfg["zone_morte_px"]):
			_at = at
			return
		_free = true
		_moved += out - out.normalized() * float(cfg["zone_morte_px"]) # pas de saut en sortant
	else:
		_moved += at - _at
	_at = at


func release() -> void:
	held = false


func drop() -> void:
	held = false
	_moved = Vector2.ZERO
	_owed = Vector2.ZERO
	_speed = 0.0


## Gain d'un geste : 1 jusqu'au seuil, puis la vitesse compte à la puissance 1,4.
static func gain(speed: float) -> float:
	var a: Dictionary = CameraProfile.of("tactile")["acceleration"]
	return minf(float(a["gain_max"]), pow(maxf(speed / float(a["seuil_px_s"]), 1.0), float(a["exposant"]) - 1.0))


## Radians à tourner pendant cette image (x : droite, y : bas).
func step(delta: float) -> Vector2:
	if delta <= 0.0:
		return Vector2.ZERO
	_speed = lerpf(_moved.length() / delta, _speed, exp(-delta / 0.04))
	still = 0.0 if _moved != Vector2.ZERO else still + delta
	if held and _free: # pouce posé sans bouger : la zone morte se referme, le tremblement ne passe plus
		if _at.distance_to(_still_at) > 2.5:
			_still_at = _at
			_rest = 0.0
		else:
			_rest += delta
			if _rest > float(CameraProfile.of("tactile")["repos_s"]):
				_free = false
				_still_at = _at
	var v := touch.values
	var turn := _moved * gain(_speed)
	_moved = Vector2.ZERO
	_owed += Vector2(deg_to_rad(turn.x * float(v["regard_x"])) * (-1.0 if v["inverser_x"] > 0.5 else 1.0), deg_to_rad(turn.y * float(v["regard_y"])) * (-1.0 if v["inverser_y"] > 0.5 else 1.0))
	var part := _owed * (1.0 - exp(-delta * float(v["lissage"])))
	_owed -= part
	return part
