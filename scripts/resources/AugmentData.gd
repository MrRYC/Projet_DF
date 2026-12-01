
extends Node2D
class_name AUGMENT_DATA

# Variables du script
var title : String
var description : String
var effect : String
var side_effect : String = ""
var condition : String = ""
var time_cost : float = 0.0
var value : int = 0
var uses

###########################################################################
#                       ENHANCEMENT CONFIGURATION                         #
###########################################################################

func setup_enhancement(data: Dictionary):
	if data.has("title"):
		title = data["title"]

	if data.has("effect"):
		effect = data["effect"]
		
	if data.has("description"):
		description = data["description"]

	if data.has("side_effect"):
		side_effect = data["side_effect"]

	if data.has("condition"):
		condition = data["condition"]

	if data.has("time_cost"):
		time_cost = data["time_cost"]

	if data.has("value"):
		value = data["value"]

	if data.has("uses"):
		uses = data["uses"]

	print("Augment ID: ", data["id"])
	print("Value: ", value)
	print("Description: ", description)

func get_augment_description(augment_name: String, augment_value: int) -> String:
	match augment_name:
		"Block":
			return "Add %s block" % augment_value
		"Dodge":
			return "Add %s dodge" % augment_value
		"Fracture":
			return "Absorb %s direct damage" % augment_value
	return ""
