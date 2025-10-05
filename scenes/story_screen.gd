extends Control

var story_lines = [
	"A Long Long time ago there was a dino ....",
	"He was running away from extinction (it's unavoidable)",
	"He knows you have the ability to make rational decisions",
	"(you have to make sacrfies)",
	"Can you help him achieve his dream of staying just a little longer"
]

var current_index = 0
var story_finished = false

func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	$StoryLabel.text = ""

	if not $RevealTimer.is_connected("timeout", _on_timer_timeout):
		$RevealTimer.connect("timeout", _on_timer_timeout)
	
	$RevealTimer.wait_time = 3.0
	$RevealTimer.start() 

func _process(_delta):
	if story_finished and Input.is_action_just_pressed("ui_accept"):
		_start_game()

func _on_timer_timeout():
	if current_index < story_lines.size():
		$StoryLabel.text += story_lines[current_index] + "\n\n"
		current_index += 1
	else:
		$RevealTimer.stop()
		story_finished = true
		$StoryLabel.text += "\n[Press SPACE to begin your run...]"

func _start_game():
	hide()
	get_parent().new_game()
