extends Node

@export var id = 0
@onready var teamDatas = $"/root/Root/TeamDatas"
var shortName = "BFC"
@export var teamColor:Color=Color.RED

# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.

func getTeamColor():
	return teamColor

func getTeamData():
	teamDatas = $"/root/Root/TeamDatas"
	return teamDatas.getTeamData(id)
	#pass

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#	pass
