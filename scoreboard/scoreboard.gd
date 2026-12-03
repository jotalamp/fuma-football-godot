extends Node2D


# Declare member variables here. Examples:
# var a = 2
# var b = "text"
@onready var time = %Time
@onready var score = %Score
@onready var timer = %Timer
@onready var scoreHome = $"/root/Root/GoalA"
@onready var scoreAway = $"/root/Root/GoalB"
@onready var teamNameLabelHome = %TeamNameLabelHome
@onready var teamNameLabelAway = %TeamNameLabelAway
@onready var teamHome = %TeamHome
@onready var teamAway = %TeamAway

var timeStart = 0
var timeNow = 0


# Called when the node enters the scene tree for the first time.
func _ready():
	teamNameLabelHome.set_text(teamHome.getTeamData().shortName)
	teamNameLabelAway.set_text(teamAway.getTeamData().shortName)
	timeStart = int(Time.get_unix_time_from_system()*1000)
	pass # Replace with function body.

func updateScore():
	score.set_text( "{h} - {a}".format({"h": scoreHome.goals, "a": scoreAway.goals}))
	#score.set_text( scoreHome.goals + " - " + scoreAway.goals)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	#timeNow = OS.get_unix_time()
	timeNow = int(Time.get_unix_time_from_system()*1000)
	var timeElapsed = timeNow - timeStart
	timeElapsed /= 1000 # milliseconds to seconds
	@warning_ignore("integer_division") 
	var minutes = timeElapsed / 60
	var seconds = timeElapsed % 60
	
	var secondsString
	
	if seconds < 10:
		secondsString = "0" + String( "%1.0f" % seconds )
	else:
		secondsString = String( "%2.0f" % seconds )
		
	time.set_text( String( "%3.0f" % minutes ) + ":" + secondsString )
	
#	pass
