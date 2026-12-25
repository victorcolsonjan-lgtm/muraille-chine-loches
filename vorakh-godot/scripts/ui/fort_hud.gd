class_name FortHud
extends Control
## Discrétion et forts : arcs de détection autour du centre, œil (visible, dans l'ombre, caché), butin,
## et fiche du fort où l'on se trouve : état, objectifs.

const TONES := [Color(0.85, 0.88, 0.92), Color(1.0, 0.92, 0.55), Color(1.0, 0.66, 0.2), Color(1.0, 0.16, 0.12), Color(1.0, 0.36, 0.14)]

var player: Player
## Pendant une mission, la fiche du fort s'efface.
var sheet_hidden := false
var _fort: Fort
var _wait := 0.0


static func tone(s: int) -> Color:
	return TONES[s]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and player:
		_wait = 0.25
		_fort = FortManager.fort_at(player.global_position, 2.0)
	queue_redraw()


## Où en est sa discrétion : [mot, couleur, ouverture de l'œil].
func eye() -> Array:
	if ACQuestDirector.hunters() > 0:
		return ["Repéré", TONES[3], 1.0]
	if FortManager.concealed:
		return ["Caché", Color(0.55, 0.85, 1.0), 0.0]
	if FortManager.light < 0.4:
		return ["Dans l'ombre", Color(0.66, 0.78, 0.92), 0.4]
	return ["Accroupi" if player.crouched else "Visible", Color(0.92, 0.92, 0.88), 0.6 if player.crouched else 0.85]


func _draw() -> void:
	if player == null:
		return
	_arcs()
	var font := get_theme_default_font()
	if _fort or player.crouched or FortManager.concealed or ACQuestDirector.hunters() > 0:
		_stealth(font)
	if not sheet_hidden and _fort and _fort.state != Fort.State.INCONNU and size.x > 900:
		if player.camera.sense > 0.0 or (player.hud.touch and player.hud.touch.more > 0.0):
			_sheet(font)
		else:
			_pips(font)


## En temps normal : le nom du lieu et un point par objectif. Le détail vient avec le Sens, ou « Plus ».
func _pips(font: Font) -> void:
	var hot := _fort.state in [Fort.State.ALERTE, Fort.State.CONFINEMENT]
	var color := TONES[3] if hot else (Color(0.62, 0.9, 1.0) if _fort.state == Fort.State.LIBERE else Color(1.0, 0.82, 0.5))
	var goals := _fort.goals() if _fort.state != Fort.State.LIBERE else []
	var x := size.x - 40.0
	for i in range(goals.size() - 1, -1, -1):
		var c := Vector2(x, 120)
		var r := 5.5 if goals[i]["requis"] else 3.5
		draw_circle(c, r + 2.0, Color(0, 0, 0, 0.55))
		if goals[i]["fait"]:
			draw_circle(c, r, color)
		else:
			draw_arc(c, r, 0, TAU, 16, color, 1.6, true)
		x -= 18.0
	var name_ := _fort.title()
	_text(font, Vector2(size.x - 34 - font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 104), name_, 15, Color(color, 0.85))


func _arcs() -> void:
	var c := size / 2.0
	for g: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		if g.mood != Ghost.Mood.PATROL or g.suspicion < 2.0 or not g.is_physics_processing() or not g.is_visible_in_tree():
			continue
		var to := g.global_position - player.global_position
		var a := -wrapf(atan2(-to.x, -to.z) - player.rotation.y, -PI, PI) - PI / 2
		var wide := 0.30
		var color := tone(g.mind())
		draw_arc(c, 150, a - wide, a + wide, 24, Color(0, 0, 0, 0.45), 11.0, true)
		draw_arc(c, 150, a - wide * g.suspicion / 100.0, a + wide * g.suspicion / 100.0, 24, color, 7.0, true)


func _text(font: Font, at: Vector2, what: String, size_: int, color: Color) -> void:
	draw_string_outline(font, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 5, Color(0, 0, 0, 0.8 * color.a))
	draw_string(font, at, what, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, color)


func _stealth(font: Font) -> void:
	var e := eye()
	var at := Vector2(54, size.y - 44)
	var color: Color = e[1]
	var open: float = 3.0 + 9.0 * float(e[2])
	var lid := PackedVector2Array()
	for i in 13:
		var u := i / 12.0
		lid.append(at + Vector2(lerpf(-20, 20, u), -sin(u * PI) * open))
	for i in 13:
		var u := 1.0 - i / 12.0
		lid.append(at + Vector2(lerpf(-20, 20, u), sin(u * PI) * open))
	draw_colored_polygon(lid, Color(0.03, 0.03, 0.05, 0.6))
	lid.append(lid[0])
	draw_polyline(lid, color, 2.2, true)
	if float(e[2]) > 0.1:
		draw_circle(at, open * 0.55, color)
	else:
		draw_line(at + Vector2(-15, 11), at + Vector2(15, -11), color, 2.2, true)
	var keys := player.hud.touch == null
	if _fort or player.hp < player.max_hp() * 0.6:
		_text(font, at + Vector2(38, 6), "%s%d   %s%d" % ["X  Fioles " if keys else "Fioles ", FortManager.vials, "G  Cailloux " if keys else "Cailloux ", FortManager.lures], 15, Color(0.86, 0.82, 0.74, 0.85))
	if FortManager.malus > 0.0:
		_text(font, at + Vector2(32, -18), "Garnison en éveil  %d s" % ceili(FortManager.malus), 14, TONES[2])


func _sheet(font: Font) -> void:
	var goals := _fort.goals()
	var w := 318.0
	var at := Vector2(size.x - w - 26, 100)
	var hot := _fort.state in [Fort.State.ALERTE, Fort.State.CONFINEMENT]
	var color := TONES[3] if hot else (Color(0.62, 0.9, 1.0) if _fort.state == Fort.State.LIBERE else Color(1.0, 0.82, 0.5))
	var lines := goals.size() if _fort.state != Fort.State.LIBERE else 0
	draw_rect(Rect2(at - Vector2(14, 6), Vector2(w + 14, 56 + lines * 22)), Color(0.03, 0.025, 0.05, 0.5))
	draw_rect(Rect2(at - Vector2(14, 6), Vector2(3, 56 + lines * 22)), color)
	_text(font, at + Vector2(0, 16), _fort.title(), 17, Color(0.96, 0.94, 0.9))
	var word: String = Fort.LABELS[_fort.state]
	if _fort.state == Fort.State.CONFINEMENT:
		word += "  %d s" % ceili(float(FortManager.rules("alarme")["duree_s"]) - _fort._clock)
	_text(font, at + Vector2(0, 38), word, 15, color)
	if lines == 0:
		return
	var y := 62.0
	for g in goals:
		var ink := Color(0.6, 0.85, 0.62) if g["fait"] else (Color(0.95, 0.92, 0.86) if g["requis"] else Color(0.74, 0.72, 0.68))
		var box := Rect2(at + Vector2(1, y - 11), Vector2(10, 10))
		draw_rect(box, ink, g["fait"], -1.0 if g["fait"] else 1.4)
		_text(font, at + Vector2(20, y), g["texte"], 15, ink)
		y += 22
