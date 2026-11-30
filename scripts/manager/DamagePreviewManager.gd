extends Node
class_name DamagePreviewManager

@onready var player: PLAYER = $".."
@onready var player_hand: Node2D = $"../../PlayerHand"
@onready var action_zone_ref : Node = $"../../ActionZone"

var incoming_hits: Array = [] #timeline des événements ennemis impactant le joueur

func _ready() -> void:
	EventBus.player_incoming_hits_updated.connect(_on_incoming_hits)

###########################################################################
#                          SIGNALS INTERCEPTION                           #
###########################################################################

func _on_incoming_hits(hits:Array)-> void:
	incoming_hits = hits
	refresh_player_preview()

###########################################################################
#                        SIMULATION DE LA RESOLUTION                      #
###########################################################################

#Simulation des degats sur le joueur à chaque ajout, retrait ou réordonnancement de cartes dans l'Action_Zone 
func refresh_player_preview() -> void:
	var chronological : Array = action_zone_ref.action_zone.duplicate()
	chronological.reverse() #ordre d'exécution : dernier au premier
	
	var slot_count : int = chronological.size()
	var state : Dictionary = {
		"block": 0,
		"dodge": false,
		"uncovered": 0,
		"hp_damage": 0,
	}
	
	for slot in range(1, slot_count + 1):
		var card = chronological[slot - 1]
		
		#Stockage de l'action du joueur si la carte est retournée
		if card.is_flipped and card.slot_number:
			for slot_index in card.effect_per_slot:
				var effect : Dictionary = card.effect_per_slot[slot_index]
				
				if effect.has("uses") and effect["uses"] == 0:
					continue
				
				match str(effect["id"]):
					"Block":
						state["block"] = int(state["block"]) + int(effect["value"])
					"Dodge":
						state["dodge"] = true #ressource unique (max 1 pip)
		
		#frappes à seuil de ce créneau
		for event in incoming_hits:
			if int(event["slot"]) == slot:
				_resolve_hit(event, state)
		
		#Expiration de la fenêtre d'esquive (le dernier créneau couvre la fin de tour)
		if slot < slot_count:
			state["dodge"] = false
	
	#fin de tour : événements non déclenchés à un seuil (slot 0 = fin de tour)
	for event in incoming_hits:
		if int(event["slot"]) == 0 or int(event["slot"]) > slot_count:
			_resolve_hit(event, state)
	
	#mise à jour du preview sans aucun effet sur l'état réel du combat
	#les frappes non couvertes ciblent les cartes de main (marquage du risque de fracture)
	EventBus.card_preview_hits_requested.emit(int(state["uncovered"]))
	player.update_preview(int(state["hp_damage"]))

#résolution simulée d'une frappe ennemie
func _resolve_hit(event : Dictionary, state : Dictionary) -> void:
	#un Cancel_Combo ne touche ni les HP ni le Block : il consomme uniquement l'esquive
	if event["type"] == "CANCEL_COMBO":
		if state["dodge"]:
			state["dodge"] = false
		return
	
	if state["dodge"]: #l'esquive annule intégralement la frappe
		state["dodge"] = false
		return
	
	if int(state["block"]) > 0: #un pip Block bloque la frappe entière
		state["block"] = int(state["block"]) - 1
		return

	state["uncovered"] = int(state["uncovered"]) + 1
	state["hp_damage"] = int(state["hp_damage"]) + int(event["damage"])
