class_name ACQuestContract
extends Resource
## Contrat de chasse attaché à une quête : cible, façon de faire, exécution, récompense.

enum ContractType {
	ASSASSINATION, ## éliminer une cible marquée, par surprise ou brise-garde
	RECON_SYNC, ## observer depuis un point haut
	HEIST_RELIC, ## prendre la relique, puis semer toute alerte
	PURGE_WARDEN, ## abattre un gardien et son cercle
	RIFT_SEVERANCE, ## couper l'ancre d'une entité : l'exécution est obligatoire
}

@export var id: String = ""
@export var code_name: String = ""
@export var quest_id: StringName
@export var act_index: int = 1
@export var required_level: int = 1
@export var contract_type: ContractType = ContractType.ASSASSINATION

@export var target_group: StringName = &"contract_target"
## Point haut de synchronisation, dans le repère du lieu de la quête.
@export var sync_point: Vector3
@export var allow_stealth_instant_kill: bool = true
@export var counter_window_bonus: float = 0.0
@export var chain_kill_count: int = 2

@export var xp_reward: int = 40
@export var unlocks_gate_id: String = ""
@export var finisher_anim_id: StringName = &"lourd"
@export var pulse_color: Color = Color(0.72, 0.16, 0.22, 1.0)


func order_text() -> String:
	match contract_type:
		ContractType.RECON_SYNC: return "Monte au point haut et lance le Regard de l'aigle"
		ContractType.HEIST_RELIC: return "Prends ce que demande la quête, puis fais retomber l'alerte"
		ContractType.PURGE_WARDEN: return "Abats le gardien et son cercle"
		ContractType.RIFT_SEVERANCE: return "Coupe l'ancre du spectre marqué : exécute-le"
	return "Élimine la cible marquée"
