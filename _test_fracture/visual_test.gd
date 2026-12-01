extends Node
#Test de la passe visuelle simplifiée : statut BROKEN selon la capacité de l'augment Fracture

var pass_count : int = 0
var fail_count : int = 0

const MANAGER_SCRIPT = preload("res://scripts/manager/FractureChainManager.gd")

#carte fake avec le minimum utilise par le gestionnaire : id, statut, augment, visuel
class FakeCard extends Node2D:
	enum card_status { INTACT, FRACTURED, BROKEN }
	
	var id : String = ""
	var status : int = card_status.INTACT
	var effect_per_slot : Dictionary = {}
	
	func _init(card_id : String, fracture_value : int = 0) -> void:
		id = card_id
		if fracture_value > 0:
			effect_per_slot[0] = {"id": "Fracture", "value": fracture_value, "uses": null, "side_effect": "exhaust"}
		
		var status_image := Sprite2D.new()
		status_image.name = "CardStatusImage"
		status_image.visible = false
		add_child(status_image)
	
	func apply_status_visuals() -> void:
		if status != card_status.INTACT:
			$CardStatusImage.visible = true
	
	func clear_status_visuals() -> void:
		status = card_status.INTACT
		$CardStatusImage.visible = false

#stub OpponentManager : porte la timeline des evenements ennemis
class OpponentStub extends Node2D:
	var incoming_hits : Array = []

#stub PlayerHand : porte la main
class HandStub extends Node2D:
	var player_hand : Array = []

func check(condition : bool, label : String) -> void:
	if condition:
		pass_count += 1
		print("[PASS] " + label)
	else:
		fail_count += 1
		print("[FAIL] " + label)

#construction en sous-arbre détaché : les @onready du manager se résolvent
#quand le sandbox entre dans l'arbre (comme l'instance de main.tscn en jeu reel)
func _build_sandbox() -> Dictionary:
	var sandbox := Node.new()
	sandbox.name = "Sandbox"
	
	var opponents := OpponentStub.new()
	opponents.name = "OpponentManager"
	sandbox.add_child(opponents)
	
	var hand := HandStub.new()
	hand.name = "PlayerHand"
	sandbox.add_child(hand)
	
	var manager := Node.new()
	manager.name = "FractureChainManager"
	manager.set_script(MANAGER_SCRIPT)
	sandbox.add_child(manager)
	
	add_child(sandbox)
	return {"sandbox": sandbox, "opponents": opponents, "hand": hand, "manager": manager}

func _attack_event() -> Dictionary:
	return {"slot": 0, "type": "ATTACK", "damage": 2, "hit_index": 0, "opponent": null}

func _cancel_event() -> Dictionary:
	return {"slot": 0, "type": "CANCEL_COMBO", "damage": 0, "hit_index": 0, "opponent": null}

func _ready() -> void:
	var env = _build_sandbox()
	var opponents = env["opponents"]
	var hand = env["hand"]
	var manager = env["manager"]
	
	#S1 : carte sans augment ciblee -> BROKEN, jamais de 2e fracture dessus
	var card_a := FakeCard.new("Carte_A")
	hand.player_hand = [card_a]
	
	opponents.incoming_hits = [_attack_event()]
	EventBus.activate_action_timer.emit()
	check(manager.get_active_chains().size() == 1, "S1 : une attaque -> une chaine")
	check(card_a.status == CARD_DATA.card_status.BROKEN and card_a.get_node("CardStatusImage").visible, "S1 : carte sans augment ciblee -> BROKEN avec visuel")
	
	opponents.incoming_hits = [_attack_event()]
	EventBus.activate_action_timer.emit()
	check(manager.get_active_chains().size() == 1, "S1 : 2e attaque -> jamais de 2e fracture sur une carte sans augment")
	check(manager.get_fracture_count(card_a) == 1, "S1 : la carte porte toujours une seule fracture")
	
	#S2 : augment Fracture -> INTACT tant que value > fractures, BROKEN a capacite atteinte
	EventBus.new_turn.emit(6, false)
	var sponge := FakeCard.new("Carte_S", 3)
	hand.player_hand = [sponge]
	
	opponents.incoming_hits = [_attack_event()]
	EventBus.activate_action_timer.emit()
	check(manager.get_active_chains().size() == 1 and sponge.status == CARD_DATA.card_status.INTACT and not sponge.get_node("CardStatusImage").visible, "S2 : value(3) > fractures(1) -> INTACT, l'augment absorbe visuellement")
	
	opponents.incoming_hits = [_attack_event(), _cancel_event()]
	EventBus.activate_action_timer.emit()
	check(manager.get_active_chains().size() == 2 and sponge.status == CARD_DATA.card_status.INTACT, "S2 : value(3) > fractures(2) -> toujours INTACT (le Cancel_Combo est ignore)")
	
	opponents.incoming_hits = [_attack_event()]
	EventBus.activate_action_timer.emit()
	check(manager.get_active_chains().size() == 3 and sponge.status == CARD_DATA.card_status.BROKEN and sponge.get_node("CardStatusImage").visible, "S2 : fractures(3) >= value(3) -> BROKEN avec visuel")
	
	opponents.incoming_hits = [_attack_event()]
	EventBus.activate_action_timer.emit()
	check(manager.get_active_chains().size() == 3, "S2 : capacite atteinte et main saturee -> pas de 4e fracture")
	
	#S3 : transfert des fractures d'une carte jouee -> une carte differente par fracture
	EventBus.new_turn.emit(6, false)
	var sponge_played := FakeCard.new("Carte_SP", 2)
	hand.player_hand = [sponge_played]
	opponents.incoming_hits = [_attack_event(), _attack_event()]
	EventBus.activate_action_timer.emit()
	check(manager.get_fracture_count(sponge_played) == 2 and sponge_played.status == CARD_DATA.card_status.BROKEN, "S3 setup : la carte value(2) porte 2 fractures -> BROKEN")
	
	var card_e := FakeCard.new("Carte_E")
	var card_f := FakeCard.new("Carte_F")
	hand.player_hand = [card_e, card_f] #la carte est jouee : retiree de la main comme dans le vrai flux
	manager.transfer_chains_to_hand(sponge_played, hand.player_hand)
	
	check(sponge_played.status == CARD_DATA.card_status.INTACT and not sponge_played.get_node("CardStatusImage").visible, "S3 : la carte jouee est nettoyee (statut + visuel)")
	check(manager.get_fracture_count(card_e) == 1 and manager.get_fracture_count(card_f) == 1, "S3 : les 2 fractures se repartissent sur 2 cartes distinctes")
	check(card_e.status == CARD_DATA.card_status.BROKEN and card_f.status == CARD_DATA.card_status.BROKEN, "S3 : les nouvelles porteuses sans augment sont BROKEN")
	
	#S4 : transfert main vide -> fermeture de toutes les chaines (regle brique 1 conservee)
	EventBus.new_turn.emit(6, false)
	var card_g := FakeCard.new("Carte_G")
	hand.player_hand = [card_g]
	opponents.incoming_hits = [_attack_event()]
	EventBus.activate_action_timer.emit()
	
	manager.transfer_chains_to_hand(card_g, [])
	check(manager.get_active_chains().size() == 0, "S4 : main vide -> toutes les chaines fermees")
	check(card_g.status == CARD_DATA.card_status.INTACT and not card_g.get_node("CardStatusImage").visible, "S4 : la carte jouee est nettoyee")
	
	#S5 : transfert vers une carte protegee sous capacite -> elle reste INTACT
	EventBus.new_turn.emit(6, false)
	hand.player_hand = [card_g]
	opponents.incoming_hits = [_attack_event()]
	EventBus.activate_action_timer.emit()
	
	var sponge2 := FakeCard.new("Carte_S2", 2)
	hand.player_hand = [sponge2] #card_g est jouee
	manager.transfer_chains_to_hand(card_g, hand.player_hand)
	check(manager.get_fracture_count(sponge2) == 1, "S5 : la fracture s'est deplacee sur la carte protegee")
	check(sponge2.status == CARD_DATA.card_status.INTACT and not sponge2.get_node("CardStatusImage").visible, "S5 : la cible sous capacite reste INTACT (absorption visuelle)")
	
	#S6 : transfert sans cible disponible -> la chaine se clot
	EventBus.new_turn.emit(6, false)
	var card_h := FakeCard.new("Carte_H")
	var card_i := FakeCard.new("Carte_I")
	hand.player_hand = [card_h, card_i]
	opponents.incoming_hits = [_attack_event(), _attack_event()]
	EventBus.activate_action_timer.emit()
	check(manager.get_active_chains().size() == 2, "S6 setup : 2 fractures sur 2 cartes distinctes")
	
	hand.player_hand = [card_i] #card_h est jouee, card_i reste mais porte deja sa fracture
	manager.transfer_chains_to_hand(card_h, hand.player_hand)
	check(manager.get_active_chains().size() == 1, "S6 : aucune cible disponible -> la fracture de la carte jouee se dissipe")
	check(manager.get_fracture_count(card_i) == 1, "S6 : card_i ne recoit jamais une 2e fracture sans augment")
	
	#S7 : reset au tour suivant
	EventBus.new_turn.emit(6, false)
	check(manager.get_active_chains().size() == 0, "S7 : reset -> 0 chaine active")
	
	print("BILAN : %d PASS / %d FAIL" % [pass_count, fail_count])
	get_tree().quit(fail_count)
