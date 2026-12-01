extends RefCounted
class_name FRACTURE_CHAIN

#variables du script
var transfer_id : int = -1 #Numero de la chaine de fracture concernée par une attaque
var origin_card_id : String = "" 
var current_card_id : String = "" 
var current_card = null 
var history : Array = [] #Historisation des cartes dans la chaine
var is_active : bool = true 

func _init(id : int, origin_card) -> void:
	transfer_id = id
	origin_card_id = origin_card.id
	current_card_id = origin_card.id
	current_card = origin_card
	history.append({"card_id": origin_card.id, "card": origin_card})

#Transfert de la fracture vers une nouvelle carte
func transfer_to(new_card) -> bool:
	if !is_active:
		return false #chaîne terminée : aucun transfert possible
	
	current_card_id = new_card.id
	current_card = new_card
	history.append({"card_id": new_card.id, "card": new_card})
	return true

#Confirmation de la fin de la chaîne
func close_chain() -> void:
	is_active = false

#Test si une carte donnée porte la fracture dans sa chaine
func is_carried_by(card) -> bool:
	return is_active and is_instance_valid(current_card) and current_card == card

#Liste les id parcourus de la chaine en cours
func get_history_card_ids() -> Array:
	var ids : Array = []
	for entry in history:
		ids.append(entry["card_id"])
	return ids
