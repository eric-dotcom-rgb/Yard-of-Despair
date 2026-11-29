extends Area2D

@export var emerald_cost: int = 8

@onready var hotbar = $"../hud/hotbar"
@onready var gate_fee_ui: Control = $"../hud/gate fee"
@onready var pay_button: Button = $"../hud/gate fee/pay"
@onready var cancel_button: Button = $"../hud/gate fee/cancel"

@onready var fade_screen: ColorRect = $"../hud/portal transition"
@onready var ending_screen: ColorRect = $"../hud/ending screen"
@onready var ending_label: Label = $"../hud/ending screen/ending text"
@onready var action_button: Button = $"../hud/ending screen/action button"
@onready var exit_button: Button = $"../hud/ending screen/exit"

var is_forgiven: bool = false

func _ready() -> void:
	gate_fee_ui.visible = false
	ending_screen.visible = false
	
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	pay_button.pressed.connect(_on_pay_pressed)
	cancel_button.pressed.connect(_close_gate_ui)
	action_button.pressed.connect(_on_action_pressed)
	exit_button.pressed.connect(_on_exit_pressed)


func _on_body_entered(body: Node2D) -> void:
	if body.name == "player":
		pay_button.disabled = hotbar.emeralds < emerald_cost
		
		gate_fee_ui.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.name == "player":
		_close_gate_ui()

func _close_gate_ui() -> void:
	gate_fee_ui.visible = false

func _on_pay_pressed() -> void:
	if hotbar.emeralds >= emerald_cost:
		hotbar.emeralds -= emerald_cost
		hotbar.play_coin_sound()
		hotbar.update_ui()
		
		gate_fee_ui.visible = false
		
		var tween_out = create_tween()
		tween_out.tween_property(fade_screen, "color:a", 1.0, 0.5)
		await tween_out.finished
		
		is_forgiven = randf() < 0.5
		
		if is_forgiven:
			ending_label.text = "You return to your home in the city and the parents are waiting on your arrival.
			Your parents forgave you!
			You are now free from any punishment!
			
			Thank you for playing Yard of Despair!
			@noobatcoding"
			action_button.text = "New Game"
		else:
			ending_label.text = "You return to your home in the city and your parents are waiting on your arrival.
			Your parents said you need to return to the farm to rethink about your actions.
			You need to go back to the farm and retry your escape...ugh.
			
			Thank you for playing Yard of Despair!
			@noobatcoding
			"
			action_button.text = "Return to Farm"
			
		ending_screen.visible = true
		
		var tween_in = create_tween()
		tween_in.tween_property(fade_screen, "color:a", 0.0, 0.5)
		await tween_in.finished
		
		get_tree().paused = true

func _on_action_pressed() -> void:
	get_tree().paused = false
	
	if is_forgiven:
		var dir = DirAccess.open("user://")
		
		if dir and dir.file_exists("save_game.cfg"):
			dir.remove("save_game.cfg")
		
		get_tree().reload_current_scene()
	else:
		ending_screen.visible = false

func _on_exit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()
