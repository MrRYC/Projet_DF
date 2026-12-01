extends Node

#variables de référence vers un autre Node
@onready var opponent_manager_ref : Node2D = $"../OpponentManager"
@onready var player_hand_ref : Node2D = $"../PlayerHand"

#variables du script
var chain_counter : int = 0 #compteur du nombre de chaine active sur le tour (fonction des attaques)
var chains : Dictionary = {} #registre des chaînes

func _ready() -> void:
	EventBus.new_turn.connect(_on_new_turn)
	EventBus.activate_action_timer.connect(_on_activate_action_timer)

###########################################################################
#                          CHAINS MANAGEMENT                              #
###########################################################################

#Création d'une nouvelle chaîne de fracture pour chaque attaque ce tour
func create_chain(origin_card) -> FRACTURE_CHAIN:
	chain_counter += 1
	var chain := FRACTURE_CHAIN.new(chain_counter, origin_card)
	chains[chain.transfer_id] = chain
	return chain

#Création des chaines en début de tour : une attaque = une fracture sur une carte ciblée
func create_chains_for_incoming_hits() -> void:
	for event in opponent_manager_ref.incoming_hits:
		if event["type"] != "ATTACK":
			continue #seules les attaques fracturent, pas les Cancel_Combo
		
		var target = pick_fracture_target()
		if target == null:
			continue #aucune carte ne peut recevoir de fracture : pas de chaine ce tour
		
		create_chain(target)
		apply_fracture_visual(target)

#Récupération de la chaîne active portée par une carte (null si aucune)
func get_chain_of(card):
	var carried := get_chains_of(card)
	if carried.is_empty():
		return null
	return carried[0]

#Récupération de toutes les chaînes actives pour une carte donnée
func get_chains_of(card) -> Array:
	var carried : Array = []
	for chain in chains.values():
		if chain.is_carried_by(card):
			carried.append(chain)
	return carried

#Transfert de la fracture portée par une carte vers une nouvelle carte
func transfer_chain(from_card, to_card) -> bool:
	if from_card == to_card:
		return true #La fracture est déjà sur la bonne carte : rien à faire
	
	var chain = get_chain_of(from_card)
	if chain == null:
		return false #Aucune fracture à transférer
	
	return chain.transfer_to(to_card)

#Transfert des chaînes portées par une carte jouée vers la main restante
#une fracture par carte différente : cible tirée parmi les cartes libres,
#sinon les cartes protégées sous capacité ; sans cible la chaîne se clôt
func transfer_chains_to_hand(played_card, remaining_hand : Array) -> void:
	var carried := get_chains_of(played_card)
	if carried.is_empty(): #si la carte jouee ne porte aucune fracture : rien a faire
		return 
	
	if remaining_hand.is_empty(): #si plus de carte en main : on vide les chaines actives
		for chain in get_active_chains():
			chain.close_chain()
		played_card.clear_status_visuals()
		return
	
	for chain in carried:
		var new_bearer = pick_fracture_target()
		if new_bearer == null:
			chain.close_chain() #plus aucune carte ne peut la recevoir : la fracture se dissipe
			continue
		
		chain.transfer_to(new_bearer)
		apply_fracture_visual(new_bearer)
	
	#la carte jouée perd la fracture et son effet visuel
	played_card.clear_status_visuals()

#Clôture de la chaîne active portée par une carte (fracture résolue)
func close_chain_of(card) -> bool:
	var chain = get_chain_of(card)
	if chain == null:
		return false
	
	chain.close_chain()
	return true

#Récupération de toutes les chaînes encore actives
func get_active_chains() -> Array:
	var active : Array = []
	for chain in chains.values():
		if chain.is_active:
			active.append(chain)
	return active

#Récupération d'une chaine en fonction de son identifiant (debug / affichage)
func get_chain_by_id(transfer_id : int):
	return chains.get(transfer_id, null)

#Réinitialisation du système de chaines de fracture en fin de tour
func reset_for_new_turn() -> void:
	for chain in chains.values():
		chain.close_chain()
	chains.clear()

###########################################################################
#                           FRACTURE TARGETING                            #
###########################################################################

#Capacité de fractures d'une carte : la value de l'augment Fracture (0 si absente)
func get_fracture_capacity(card) -> int:
	for slot_index in card.effect_per_slot.keys():
		var augment : Dictionary = card.effect_per_slot[slot_index]
		if str(augment.get("id", "")) == "Fracture":
			return int(augment.get("value", 0))
	return 0

#Nombre de fractures actives portées par une carte
func get_fracture_count(card) -> int:
	return get_chains_of(card).size()

#Sélection de la cible d'une nouvelle fracture dans la main :
#en priorité une carte libre (sans fracture), sinon une carte avec augment
#dont la capacité n'est pas atteinte ; null si aucune carte ne peut la recevoir
func pick_fracture_target():
	var hand : Array = player_hand_ref.player_hand
	var free_cards : Array = []
	var protected_cards : Array = []
	
	for card in hand:
		if get_fracture_count(card) == 0:
			free_cards.append(card) #carte sans fracture : cible standard
		elif get_fracture_count(card) < get_fracture_capacity(card):
			protected_cards.append(card) #carte fracturée mais protégée par son augment
	
	if free_cards.size() > 0:
		return free_cards[randi_range(0, free_cards.size() - 1)]
	if protected_cards.size() > 0:
		return protected_cards[randi_range(0, protected_cards.size() - 1)]
	return null

#Règle visuelle d'une fracture qui atterrit sur une carte :
#sans augment (ou capacité atteinte) -> statut BROKEN, aperçu rouge indiquant
#l'envoi dans la pile wound à la résolution de fin de tour ;
#sous capacité -> la carte reste INTACT, l'augment absorbe la fracture
func apply_fracture_visual(card) -> void:
	if get_fracture_count(card) >= get_fracture_capacity(card):
		card.status = CARD_DATA.card_status.BROKEN
		card.apply_status_visuals()

###########################################################################
#                          SIGNALS INTERCEPTION                           #
###########################################################################

func _on_new_turn(_new_hand_size, _is_first_turn) -> void:
	#fin du tour précédent : fermeture de toutes les chaînes avant la création du nouveau tour
	reset_for_new_turn()

func _on_activate_action_timer() -> void:
	#la pioche est faite et les intents sont connus : c'est LE moment de la création
	create_chains_for_incoming_hits()
