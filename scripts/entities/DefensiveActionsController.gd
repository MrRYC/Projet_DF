extends Node
class_name DEFENSIVE_CONTROLLER

#signaux
signal block_changed(value: int)
signal dodge_changed(value: int)

#constantes
const MAX_DODGE_CHARGES : int = 1 #ressource dodge non accumulable

#variables du script
var block_charges: int = 0
var dodge_charges: int = 0

###########################################################################
#                           GESTION DU BLOCAGE                            #
###########################################################################

func get_block() -> int:
	return block_charges

func set_block(value: int) -> void:
	block_charges = value
	block_changed.emit(block_charges)

func add_block(value: int) -> void:
	block_charges += value
	block_changed.emit(block_charges)

func has_block() -> bool:
	return block_charges > 0

func try_to_block() -> bool:
	if !has_block():
		return false
	else:
		set_block(block_charges - 1)
	return true

###########################################################################
#                          GESTION DE L'ESQUIVE                           #
###########################################################################

func get_dodge() -> int:
	return dodge_charges

func set_dodge(value: int) -> void:
	dodge_charges = value
	dodge_changed.emit(dodge_charges)

func add_dodge(value: int) -> void:
	dodge_charges = mini(dodge_charges + value, MAX_DODGE_CHARGES)
	dodge_changed.emit(dodge_charges)

func has_dodge() -> bool:
	return dodge_charges > 0

func try_to_evade() -> bool:
	if !has_dodge():
		return false
	set_dodge(dodge_charges - 1)
	return true

#Expiration de l'esquive non consommée à la fin de l'action
func expire_dodge() -> void:
	if dodge_charges > 0:
		set_dodge(0)

###########################################################################
#                            RESET DES VALEURS                            #
###########################################################################

func reset_for_new_turn() -> void:
	set_block(0)
	set_dodge(0)
