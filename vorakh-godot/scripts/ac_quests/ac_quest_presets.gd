class_name ACQuestPresets
extends RefCounted
## Dix contrats, un par quête obligatoire. Le contrat est facultatif : la quête seule ouvre le palier suivant.


static func create_all() -> Array[ACQuestContract]:
	const T := ACQuestContract.ContractType
	# id, nom, quête, type, porte de l'histoire
	var specs := [
		["c01_snow_choir", "CONTRAT I • SILENCE DE GIVRE", &"q01_cathedral_choir", T.RECON_SYNC, "gate_act1_mines"],
		["c02_snow_beacon", "CONTRAT II • L'ŒIL DU GUETTEUR", &"q02_beacon_oil", T.ASSASSINATION, "gate_snow_pass"],
		["c03_fortress_oath", "CONTRAT III • SERMENT BRISÉ", &"q03_sentinel_oath", T.PURGE_WARDEN, "gate_act2_crypt"],
		["c04_mines_echo", "CONTRAT IV • RAIL SANGLANT", &"q04_mine_echoes", T.HEIST_RELIC, "gate_mines_depth"],
		["c05_crypt_roots", "CONTRAT V • RACINES AVEUGLES", &"q05_crypt_roots", T.RIFT_SEVERANCE, "gate_act3_ruins"],
		["c06_ruins_surveyor", "CONTRAT VI • CHUTE D'ASTROLABE", &"q06_ruins_surveyor", T.ASSASSINATION, "gate_ruins_spire"],
		["c07_lava_heart", "CONTRAT VII • CŒUR DE SCORIE", &"q07_cooled_heart", T.PURGE_WARDEN, "gate_act4_sky"],
		["c08_sky_anchors", "CONTRAT VIII • ANCRES D'AERYN", &"q08_sky_anchors", T.HEIST_RELIC, "gate_citadel_gate"],
		["c09_bridge_toll", "CONTRAT IX • PÉAGE DES NUAGES", &"q09_bridge_toll", T.ASSASSINATION, "gate_bridge_sanctum"],
		["c10_surreal_lantern", "CONTRAT X • LANTERNE INVERSÉE", &"q10_inverted_lantern", T.RIFT_SEVERANCE, "ending_convergence"],
	]
	var out: Array[ACQuestContract] = []
	for s: Array in specs:
		var quest := QuestManager.quests[s[2]]
		var c := ACQuestContract.new()
		c.id = s[0]
		c.code_name = s[1]
		c.quest_id = s[2]
		c.act_index = quest.act
		c.required_level = quest.required_level
		c.contract_type = s[3]
		c.unlocks_gate_id = s[4]
		c.target_group = StringName(c.id) # un groupe par contrat : on ne compte que ses propres cibles
		c.xp_reward = 40 * c.act_index
		c.chain_kill_count = 2 if c.act_index < 4 else 3
		if c.id == "c01_snow_choir":
			c.sync_point = Vector3(0, 8, -3)
		out.append(c)
	return out
