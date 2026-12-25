class_name Sfx
extends RefCounted
## Petits sons fabriqués par le code : souffle de lame, choc, plainte, réussite.

static var _cache := {}


## sweep : fréquence début -> fin. noise : part de souffle.
static func play(at: Node3D, id: StringName) -> void:
	if DisplayServer.get_name() == "headless" or not at.is_inside_tree():
		return
	const KINDS := {
		&"lame": [900.0, 220.0, 0.24, 0.95, -12.0], &"touche": [210.0, 60.0, 0.22, 0.55, -5.0], &"blesse": [150.0, 55.0, 0.34, 0.35, -5.0],
		&"garde": [1250.0, 900.0, 0.16, 0.3, -9.0], &"parade": [2100.0, 1650.0, 0.42, 0.12, -7.0], &"brise": [520.0, 70.0, 0.5, 0.5, -4.0],
		&"degaine": [420.0, 1350.0, 0.34, 0.45, -13.0], &"rengaine": [900.0, 260.0, 0.3, 0.4, -15.0],
		# hache : souffle grave, puis un choc par matière
		&"hache": [230.0, 62.0, 0.42, 0.9, -8.0], &"choc_chair": [120.0, 44.0, 0.2, 0.75, -4.0], &"choc_cuir": [240.0, 80.0, 0.13, 0.7, -6.0],
		&"choc_maille": [1700.0, 700.0, 0.2, 0.6, -8.0], &"choc_plaque": [760.0, 330.0, 0.5, 0.22, -5.0], &"choc_pierre": [380.0, 120.0, 0.24, 0.62, -5.0], &"choc_spectre": [190.0, 520.0, 0.32, 0.6, -9.0],
		&"arme": [500.0, 760.0, 0.14, 0.2, -16.0], &"alerte": [340.0, 330.0, 0.3, 0.15, -9.0], &"aigle": [620.0, 1240.0, 0.9, 0.15, -12.0],
		&"plainte": [420.0, 180.0, 0.9, 0.25, -14.0], &"dissout": [300.0, 1500.0, 1.0, 0.7, -14.0], &"esquive": [260.0, 500.0, 0.2, 0.95, -14.0],
		&"pas": [120.0, 50.0, 0.11, 0.6, -17.0], &"pas_bas": [90.0, 45.0, 0.09, 0.7, -27.0], &"armure": [1900.0, 1100.0, 0.09, 0.55, -27.0], &"roulade": [170.0, 70.0, 0.42, 0.8, -10.0],
		&"parfaite": [700.0, 1900.0, 0.55, 0.12, -11.0], &"charge": [90.0, 260.0, 0.9, 0.3, -13.0], &"verrou": [980.0, 1300.0, 0.08, 0.05, -20.0],
	}
	if not _cache.has(id):
		var k: Array = KINDS[id]
		const RATE := 22050
		var n := int(RATE * float(k[2]))
		var data := PackedByteArray()
		data.resize(n * 2)
		var phase := 0.0
		var soft := 0.0
		for i in n:
			var t := float(i) / n
			phase += TAU * lerpf(k[0], k[1], t) / RATE
			soft = lerpf(soft, randf_range(-1, 1), lerpf(0.5, 0.12, t))
			data.encode_s16(i * 2, int(clampf((sin(phase) * (1.0 - float(k[3])) + soft * float(k[3]) * 1.4) * sin(PI * pow(t, 0.4)), -1, 1) * 26000))
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = RATE
		wav.data = data
		_cache[id] = [wav, k[4]]
	var p := AudioStreamPlayer3D.new()
	p.stream = _cache[id][0]
	p.volume_db = _cache[id][1]
	p.max_distance = 30.0
	at.get_tree().current_scene.add_child(p)
	p.global_position = at.global_position
	p.finished.connect(p.queue_free)
	p.play()
