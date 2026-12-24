extends Node
## Autoload ACQuestDirector : contrat en cours, Regard de l'aigle, fenêtre d'enchaînement, récompense.
## Le contrat se lance avec la quête du même palier. Il rapporte de l'XP, jamais une clé.

signal contract_activated(contract: ACQuestContract)
signal eagle_pulse_triggered(origin: Vector3, color: Color, radius: float)
signal target_marked(target: Node3D, is_vulnerable: bool)
signal chain_kill_window_opened(remaining_kills: int, duration: float)
signal execution_cinematic_requested(attacker: Node3D, victim: Node3D, anim_id: StringName, is_final: bool)
signal contract_completed(contract: ACQuestContract, xp_gained: int, unlocked_gate: String)
signal relic_stolen
signal contract_blocked(reason: String)

@export var eagle_pulse_radius: float = 48.0
@export var eagle_pulse_duration: float = 6.0
@export var chain_window_seconds: float = 2.2

var contracts: Array[ACQuestContract] = []
var active_contract: ACQuestContract

var _chain_charges := 0
var _chain_timer := 0.0
var _down: Dictionary = {} # cibles éliminées pour le contrat en cours
var _relic_taken := false


func _ready() -> void:
	contracts = ACQuestPresets.create_all()
	QuestManager.quest_started.connect(_on_quest_started)
	QuestManager.quest_advanced.connect(_on_quest_advanced)
	QuestManager.quest_resolved.connect(func(_q: StringName, _c: StringName) -> void: DifficultyScaler.on_quest_resolved())


func _process(delta: float) -> void:
	if _chain_charges > 0:
		_chain_timer -= delta
		if _chain_timer <= 0.0:
			_chain_charges = 0
	if active_contract and _relic_taken and hunters() == 0:
		_complete_active_contract()


func contract_for(quest_id: StringName) -> ACQuestContract:
	for c in contracts:
		if c.quest_id == quest_id:
			return c
	return null


func can_start_contract(contract: ACQuestContract) -> bool:
	if contract == null or Campaign.contracts_done.has(contract.id):
		return false
	if Campaign.level() < contract.required_level:
		contract_blocked.emit("Niveau %d requis (actuel : %d)." % [contract.required_level, Campaign.level()])
		return false
	return true


func activate_contract(contract: ACQuestContract, player_pos: Vector3) -> bool:
	if not can_start_contract(contract):
		return false
	active_contract = contract
	_down.clear()
	_relic_taken = false
	_chain_charges = 0
	contract_activated.emit(contract)
	trigger_eagle_pulse(player_pos)
	return true


func _on_quest_started(id: StringName) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player:
		activate_contract(contract_for(id), player.global_position)


## Vol : la relique est prise quand une étape de récolte de la quête s'achève.
func _on_quest_advanced(id: StringName, step: int) -> void:
	if active_contract and active_contract.quest_id == id and active_contract.contract_type == ACQuestContract.ContractType.HEIST_RELIC:
		if not _relic_taken and (step >= 2 or QuestManager.quests[id].steps[step - 1]["targets"].size() > 1):
			_relic_taken = true
			relic_stolen.emit()


## Regard de l'aigle : révèle les spectres, les cibles du contrat et les objectifs de quête autour de soi.
func trigger_eagle_pulse(origin: Vector3) -> void:
	var color := active_contract.pulse_color if active_contract else Color(0.55, 0.82, 1.0)
	var radius := eagle_pulse_radius + (16.0 if MercenaryManager.has_trophy(&"arbaletrier") else 0.0)
	eagle_pulse_triggered.emit(origin, color, radius)
	for ghost: Ghost in get_tree().get_nodes_in_group(&"ghosts"):
		if ghost.alive() and ghost.global_position.distance_to(origin) < radius:
			target_marked.emit(ghost, ghost.executable())
	if active_contract and active_contract.contract_type == ACQuestContract.ContractType.RECON_SYNC:
		var place := _place(active_contract)
		if place and place.to_global(active_contract.sync_point).distance_to(origin) < 5.0:
			_complete_active_contract()


func _place(contract: ACQuestContract) -> Node3D:
	for room: InteriorBase in get_tree().get_nodes_in_group(&"interiors"):
		if room.quest and room.quest.id == contract.quest_id:
			return room
	return null


func is_contract_target(node: Node3D) -> bool:
	return active_contract != null and node.is_in_group(active_contract.target_group)


## Spectres qui poursuivent Vaelen en ce moment.
func hunters() -> int:
	return get_tree().get_nodes_in_group(&"ghosts").filter(func(g: Ghost) -> bool: return g.hunting()).size()


## Toute mort de spectre passe ici. executed : tué par une exécution.
func register_kill(victim: Node3D, executed: bool) -> void:
	if not is_contract_target(victim):
		return
	if active_contract.contract_type == ACQuestContract.ContractType.RIFT_SEVERANCE and not executed:
		QuestManager.message.emit("L'ancre tient encore : ce spectre-là doit être exécuté.")
		return
	_down[victim.get_path()] = true
	if remaining() == 0:
		_complete_active_contract()


func remaining() -> int:
	if active_contract == null:
		return 0
	return get_tree().get_nodes_in_group(active_contract.target_group).filter(func(n: Node) -> bool: return not _down.has(n.get_path())).size()


## Une exécution commence. Ouvre la fenêtre d'enchaînement s'il reste un spectre en chasse.
func register_execution(attacker: Node3D, victim: Node3D, anim_id: StringName) -> void:
	var others := get_tree().get_nodes_in_group(&"ghosts").filter(func(g: Ghost) -> bool: return g != victim and g.hunting()).size()
	var is_final := others == 0
	if is_final:
		_chain_charges = 0
	else:
		_chain_charges = active_contract.chain_kill_count if active_contract else 2
		_chain_timer = chain_window_seconds
		chain_kill_window_opened.emit(_chain_charges, _chain_timer)
	execution_cinematic_requested.emit(attacker, victim, anim_id, is_final)


## La fenêtre se compte à partir de la fin de l'exécution, quand le joueur reprend la main.
func rearm_chain() -> void:
	if _chain_charges > 0:
		_chain_timer = chain_window_seconds


func chain_ready() -> bool:
	return _chain_charges > 0 and _chain_timer > 0.0


func consume_chain_charge() -> bool:
	if not chain_ready():
		return false
	_chain_charges -= 1
	return true


func get_difficulty_scaling(act_index: int) -> Dictionary:
	return DifficultyScaler.stats(act_index, Campaign.level(), Campaign.convergence() / 10, Campaign.level())


func _complete_active_contract() -> void:
	var finished := active_contract
	active_contract = null
	_relic_taken = false
	if finished and Campaign.finish_contract(finished):
		contract_completed.emit(finished, finished.xp_reward, finished.unlocks_gate_id)
