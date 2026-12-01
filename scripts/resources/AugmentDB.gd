extends Resource
class_name AUGMENTDB

const AUGMENTS = {
	"Block_Augment" : {
		"id" : "Block",
		"description" : "",
		"side_effect" : null,
		"condition" : null,
		"time_cost" : 1.0,
		"value" : 1,
		"uses" : null
	}, 
	"Dodge_Augment" : {
		"id" : "Dodge",
		"description" : "",
		"side_effect" : "inactivate",
		"condition" : null,
		"time_cost" : 1.0,
		"value" : 1,
		"uses" : 2
	}, 
	"Fracture_Augment" : {
		"id" : "Fracture",
		"description" : "",
		"side_effect" : "exhaust",
		"time_cost" : 1.0,
		"value" : 1,
		"uses" : 2,
	}
}
