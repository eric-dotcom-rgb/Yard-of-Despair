extends Area2D

const POWERUP_ROW_SCENE =  preload("res://scenes/game world/power ups row.tscn")

@export var power_ups: Array[PowerUpData] = []

@onready var overlay: ColorRect = $"../hud/power ups borders"
@onready var close_button: TextureButton = $"../hud/power ups borders/power ups window/close button"
@onready var container: VBoxContainer = $"../hud/power ups borders/power ups window/power ups row container"
@onready var hotbar =  $"../hud/hotbar"
@onready var player = $"../player"

func _ready() -> void:
	overlay.visible = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	close_button.pressed.connect(close_window)
	
	await get_tree().process_frame
	build_rows()

func _on_body_entered(body: Node2D) -> void:
	if body.name == "player":
		build_rows()
		overlay.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.name == "player":
		close_window()

func close_window() -> void:
	overlay.visible = false

func build_rows() -> void:
	for child in container.get_children():
		child.queue_free()
	
	for item in power_ups:
		if item == null:
			continue
		
		var row = POWERUP_ROW_SCENE.instantiate()
		container.add_child(row)
		
		if item.row_texture != null:
			row.texture = item.row_texture
		
		row.get_node("powerup icon").texture = item.icon_texture
		
		var cost_label: Label = row.get_node("cost")
		var activate_button: TextureButton = row.get_node("activate")
		
		var already_active: bool = false
		
		if item.type == PowerUpData.Type.DOUBLE_COINS and hotbar.double_coins_active:
			already_active = true
		elif item.type == PowerUpData.Type.WALK_FASTER and player.speed > 100:
			already_active = true
			
		if already_active:
			cost_label.text = "ON"
			activate_button.disabled = true
			row.modulate = Color(0.7, 0.7, 0.7, 1.0)
		else:
			cost_label.text = str(item.coin_cost)
			activate_button.pressed.connect(_on_activate_pressed.bind(item))

func _on_activate_pressed(item: PowerUpData) -> void:
	if hotbar.coins >= item.coin_cost:
		hotbar.coins -= item.coin_cost
		
		if item.type == PowerUpData.Type.DOUBLE_COINS:
			hotbar.double_coins_active = true
		elif item.type == PowerUpData.Type.WALK_FASTER:
			player.speed = 250                                     #x2.5
		
		hotbar.play_coin_sound()
		hotbar.update_ui()
		build_rows()
