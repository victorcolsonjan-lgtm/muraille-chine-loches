class_name MercenaryOverheadHud
extends EnemyOverheadHud
## Au-dessus d'un mercenaire : « Lv. X • Nom », emblème de l'archétype à gauche des jauges, état en dessous.


func _ready() -> void:
	super()
	_mat.set_shader_parameter("arch", int((_ghost as MercenaryAI).data.archetype) + 1)
	_mat.set_shader_parameter("icon_at", Vector2(-0.48, -0.46))
	_mat.set_shader_parameter("skull_at", Vector2(-0.12, -0.46))
	_level.font_size = 54


func caption() -> String:
	var d := (_ghost as MercenaryAI).data
	return "Lv. %d • %s %s" % [d.level, d.short_name, ["I", "II", "III", "IV", "V"][d.tier - 1]]


func icon() -> Icon:
	var merc := _ghost as MercenaryAI
	if merc.cloaked:
		return Icon.HIDDEN
	if merc.state() in [MercenaryAI.State.HUNT, MercenaryAI.State.INVESTIGATE] and not _ghost.executable():
		return Icon.ALERT
	return super()


func _offset(_skull: bool) -> Vector2:
	return Vector2(0, -26)
