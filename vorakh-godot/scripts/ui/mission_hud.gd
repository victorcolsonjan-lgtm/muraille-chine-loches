class_name MissionHud
extends Control
## Mission en cours : une consigne, la distance à tenir, les paroles saisies, et un repère discret sur la personne suivie.
## Les paroles s'affichent au bas de l'écran, à demi effacées si l'on est trop loin.

const CALM := Color(0.75, 0.9, 1.0)
const GOLD := Color(1.0, 0.85, 0.55)
const RED := Color(1.0, 0.4, 0.3)

var player: Player
var _who := ""
var _text := ""
var _clear := true
var _left := 0.0
var _seen := false
var _look_in := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	MissionManager.line_spoken.connect(func(who: String, text: String, heard: bool) -> void:
		_who = who
		_text = text if heard else _muffled(text)
		_clear = heard
		_left = clampf(1.8 + text.length() * 0.05, 3.0, 9.0))


## Hors de portée, il ne reste que des bribes.
static func _muffled(text: String) -> String:
	var out := PackedStringArray()
	for w in text.split(" "):
		out.append(w if hash(w) % 3 == 0 else "…")
	var said := " ".join(out)
	while said.contains("… …"):
		said = said.replace("… …", "…")
	return said if said != "…" else "… (trop loin)"


func _process(delta: float) -> void:
	_left -= delta
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = 0.2
		_seen = MissionManager.active != null and MissionManager.active.in_sight()
	queue_redraw()


func _put(at: Vector2, what: String, size_: int, color: Color, wide := -1.0) -> void:
	var font := get_theme_default_font()
	var mode := HORIZONTAL_ALIGNMENT_CENTER if wide > 0.0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_multiline_string_outline(font, at, what, mode, wide, size_, 3, 6, Color(0, 0, 0, 0.85 * color.a))
	draw_multiline_string(font, at, what, mode, wide, size_, 3, color)


func _draw() -> void:
	if player == null:
		return
	if _left > 0.0:
		var a := clampf(_left * 2.0, 0.0, 1.0)
		var wide := minf(860.0, size.x - 80)
		var at := Vector2((size.x - wide) / 2.0, size.y - 176)
		if _who != "":
			_put(at - Vector2(0, 28), _who, 17, Color(GOLD, a * (1.0 if _clear else 0.6)), wide)
		_put(at, _text, 21, Color(1, 1, 1, a * (1.0 if _clear else 0.55)), wide)
	var m := MissionManager.active
	if m == null or not m.running():
		return
	var y := 112.0
	if m.state in [Mission.State.TAIL, Mission.State.LISTEN, Mission.State.CHASE]:
		_band(m, y + 16)
	if m.total > 0 and m.state == Mission.State.LISTEN:
		for i in m.total:
			var c := Vector2(size.x / 2 + (i - (m.total - 1) / 2.0) * 18, y + 50)
			draw_circle(c, 5.5, Color(0, 0, 0, 0.6))
			draw_circle(c, 3.8, CALM if i < m.heard else Color(1, 1, 1, 0.2))
	_marker(m)


## Trop près, bonne distance, trop loin.
func _band(m: Mission, y: float) -> void:
	var r := MissionManager.rules
	var w := 260.0
	var x := size.x / 2 - w / 2
	var far: float = r["perdue_m"]
	var a := w * float(r["trop_pres_m"]) / far
	var b := w * float(r["ideal_max_m"]) / far
	draw_rect(Rect2(x - 2, y - 2, w + 4, 8), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(x, y, a, 4), Color(RED, 0.75))
	draw_rect(Rect2(x + a, y, b - a, 4), Color(CALM, 0.7))
	draw_rect(Rect2(x + b, y, w - b, 4), Color(GOLD, 0.6))
	var at := x + w * clampf(m.distance() / far, 0.0, 1.0)
	draw_colored_polygon(PackedVector2Array([Vector2(at - 6, y - 9), Vector2(at + 6, y - 9), Vector2(at, y + 1)]), Color.WHITE)
	if m.losing > 0.5:
		_put(Vector2(size.x / 2 - 240, y + 26), "Il t'échappe  %d s" % ceili(float(r["perdue_s"]) - m.losing), 15, RED, 480)
	elif MissionManager.blended(player):
		_put(Vector2(size.x / 2 - 240, y + 26), "Fondu dans la foule", 15, CALM, 480)


func _marker(m: Mission) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_instance_valid(m.walker) or m.state == Mission.State.DECIDE:
		return
	var head := m.walker.hud_position() + Vector3(0, 0.35, 0)
	if cam.is_position_behind(head):
		return
	var p := cam.unproject_position(head)
	var color := RED if m.walker.suspicion >= float(FortManager.doubt["curieux"]) and not m.walker.friend else (GOLD if m.walker.friend else CALM)
	color.a = 0.9 if _seen else 0.38 # derrière un mur, il s'estompe
	draw_polyline(PackedVector2Array([p + Vector2(0, -8), p + Vector2(6, 0), p + Vector2(0, 8), p + Vector2(-6, 0), p + Vector2(0, -8)]), color, 2.0, true)
