extends Control

@onready var talk_label: Label =  $text
@onready var continue_button: TextureButton = $"tick button"
@onready var name_label: Label = $name
@onready var player = $"../../player"

var intro_shown: bool = false

func _ready() -> void:
	visible = false
	continue_button.pressed.connect(close_talk)
	
	await get_tree().process_frame
	await get_tree().process_frame
	
	if not intro_shown:
		show_talk("Oh no! My parents must be crazy to punish me like this...I didn't even know why they got mad! I just like to have fun! Now I got to figure out how to get back home...oh, look up there, a farmer! I'll ask him!")

func show_talk(message: String) -> void:
	talk_label.text = message
	name_label.text = "Lemon (Player)"
	visible = true
	
	if player:
		player.set_physics_process(false)

func close_talk() -> void:
	intro_shown = true
	visible = false
	
	if player:
		player.set_physics_process(true)
