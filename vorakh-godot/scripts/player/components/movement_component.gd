class_name MovementComponent
extends Node
## Allure de Vaelen : accélération, inertie, freinage, demi-tour, sprint, pentes et poids de l'armure.
## Ne déplace rien : il calcule la vitesse au sol que le joueur applique avec ses propres collisions.

signal pivoted
signal gait_changed(gait: Gait)

enum Gait { IDLE, SLOW, WALK, RUN, SPRINT }

const SPRINT := 9.2
const SPRINT_AFTER := 0.9 # secondes de course franche avant le sprint
## m/s². Une armure plus lourde divise les trois premiers ; le freinage d'urgence, lui, reste sûr.
const ACCEL := 24.0
const BRAKE := 30.0
const GRIP := 40.0 # changer de direction sans changer d'allure
const AIR := 9.0
const PIVOT_SPEED := 4.8
const PIVOT_TIME := 0.24

## Poids de l'armure : 1 = la plate noire de Vaelen.
var armour := 1.0
var gait := Gait.IDLE
var pivot_left := 0.0
## Accélération lissée, dans le monde : elle penche le corps.
var felt := Vector3.ZERO
var _rush := 0.0


func sprinting() -> bool:
	return gait == Gait.SPRINT


## Vitesse permise par la pente : on peine en montée, on se retient à peine en descente.
static func slope_factor(wish: Vector3, normal: Vector3) -> float:
	if wish.length() < 0.1 or normal.y > 0.995:
		return 1.0
	var climb := -wish.normalized().dot(normal.slide(Vector3.UP)) / maxf(normal.y, 0.2) # tangente de la pente
	return clampf(1.0 - 0.42 * climb if climb > 0.0 else 1.0 - 0.10 * climb, 0.68, 1.06)


## Vitesse de course, puis de sprint si l'élan dure et reste droit.
func rush(run: bool, wish: Vector3, now: Vector3, run_speed: float, free: bool, delta: float) -> float:
	var straight := now.length() > 4.0 and now.normalized().dot(wish.normalized()) > 0.8
	_rush = _rush + delta if run and free and wish.length() > 0.9 and straight else 0.0
	return lerpf(run_speed, maxf(SPRINT, run_speed), smoothstep(SPRINT_AFTER, SPRINT_AFTER + 0.5, _rush))


## Une étape. pace : vitesse voulue. Rend la nouvelle vitesse au sol.
func step(now: Vector3, pace: Vector3, floor_normal: Vector3, grounded: bool, delta: float) -> Vector3:
	pivot_left -= delta
	if grounded:
		pace *= slope_factor(pace, floor_normal)
	var v := now.length()
	var out := now
	if not grounded:
		out = now.move_toward(pace, AIR * delta) if pace.length() > 0.1 else now.move_toward(Vector3.ZERO, 2.0 * delta)
	elif pivot_left > 0.0:
		out = now.move_toward(Vector3.ZERO, 46.0 * delta)
	elif v > PIVOT_SPEED and pace.length() > 1.0 and now.normalized().dot(pace.normalized()) < -0.45:
		pivot_left = PIVOT_TIME
		pivoted.emit()
	elif v < 0.4 or pace.length() < 0.1:
		out = now.move_toward(pace, (BRAKE if pace.length() < v else ACCEL * 1.25) * delta / (armour if pace.length() >= v else 1.0))
	else:
		# le long de l'élan : on gagne ou perd de la vitesse ; en travers : on courbe la course
		var way := now / v
		var along := pace.dot(way)
		var across := pace - way * along
		v = move_toward(v, along, (ACCEL / armour if along > v else BRAKE) * delta)
		out = way * v + across.limit_length(GRIP / armour * delta)
	felt = felt.lerp((out - now) / maxf(delta, 0.001), 1.0 - exp(-delta * 9.0))
	_name_gait(out.length())
	return out


func _name_gait(v: float) -> void:
	var g := Gait.IDLE if v < 0.25 else Gait.SLOW if v < 2.4 else Gait.WALK if v < 5.4 else Gait.RUN if v < 8.4 else Gait.SPRINT
	if g != gait:
		gait = g
		gait_changed.emit(g)


func halt() -> void:
	_rush = 0.0
	pivot_left = 0.0
	felt = Vector3.ZERO
	gait = Gait.IDLE
