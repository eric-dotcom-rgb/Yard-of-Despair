extends CanvasLayer

const SETTINGS_PATH = "user://settings.cfg"
@onready var volume_slider: HSlider = $volume/slider
@onready var resume: Button = $"centercontainer/menu buttons/resume"
@onready var new_game: Button = $"centercontainer/menu buttons/new game"
@onready var exit: Button = $"centercontainer/menu buttons/exit"
@onready var confirmation_dialog: ConfirmationDialog = $"ConfirmationDialog"

var is_paused: bool = false

#controlla i segnali dei bottoni e della finestra
func _ready() -> void:
	resume.pressed.connect(_on_resume_pressed)
	new_game.pressed.connect(_on_new_game_pressed)
	exit.pressed.connect(_on_exit_pressed)
	confirmation_dialog.confirmed.connect(_on_exit_confirmed)
	var config = ConfigFile.new()
	
	if config.load(SAVE_PATH) == OK:   # controlla se sul pc c'è un gioco salvato
		resume.visible = true
	else:
		resume.visible = false
	
	var settings = ConfigFile.new()
	var saved_vol: float = 1.0
	
	if settings.load(SETTINGS_PATH) == OK:
		saved_vol = settings.get_value("audio", "master_volume", 1.0)
	
	volume_slider.value = saved_vol
	_on_volume_changed(saved_vol)
	volume_slider.value_changed.connect(_on_volume_changed)

#vede che tasti premi
func _unhandled_input(event: InputEvent) -> void:
	
	if event.is_action_pressed("esc"):
			toggle_pause()

#menu esc
func toggle_pause() -> void:
	is_paused = !is_paused
	visible = is_paused
	get_tree().paused = is_paused    #congela gioco
	
	if is_paused:
		resume.visible = true
		
	var hud = get_tree().current_scene.get_node_or_null("hud")
	
	if hud:
		hud.visible = not is_paused          #nasconde hotbar

#bottone resume
func _on_resume_pressed() -> void:
	resume.release_focus()
	get_tree().paused = false     #scongela gioco
	is_paused = false
	visible = false          
	var hud = get_tree().current_scene.get_node_or_null("hud")
	
	if hud:
		hud.visible = true
		
	if get_tree().current_scene.name !="world":   #controlla se sei in game
		get_tree().change_scene_to_file("res://scenes/world.tscn")   #ricarica scena
		await get_tree().tree_changed                                #cambia 2 frame e quindi carica il game
		await get_tree().process_frame
	load_game()

#bottone new game
func _on_new_game_pressed() -> void:
	new_game.release_focus()
	var dir = DirAccess.open("user://")
	
	if dir and dir.file_exists("save_game.cfg"):      #se esiste file, lo elimina
		dir.remove("save_game.cfg")
		
	get_tree().paused = false
	is_paused = false
	visible = false
	var hud = get_tree().current_scene.get_node_or_null("hud")
	
	if hud:
		hud.visible = true
		
	if get_tree().current_scene.name == "world":           #ricarica il gioco da zero e carica la scena
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file("res://scenes/world.tscn")

#cliccando exit salva tutto
func _on_exit_pressed() -> void:
	if get_tree().current_scene.name == "world":
		save_game()
	confirmation_dialog.popup_centered()

#confermando exit chiude tutto
func _on_exit_confirmed() -> void:
	get_tree().quit()

func _on_volume_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(value))	#converte il valore lineare (0.0 - 1.0) in decibel reali per l'orecchio umano
	AudioServer.set_bus_mute(0, value <= 0.01)
	
	var settings = ConfigFile.new()
	
	settings.load(SETTINGS_PATH)
	settings.set_value("audio", "master_volume", value)
	settings.save(SETTINGS_PATH)

#per salvare il game se si chiude da x di windows
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if get_tree().current_scene.name == "world":
			save_game()
		get_tree().quit()




#SALVATAGGIO SU DISCO
const SAVE_PATH = "user://save_game.cfg"

#----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

#salva 4 gruppi di dati
func save_game():
	var config = ConfigFile.new()
	var current_scene = get_tree().current_scene
	
	#giocatore
	var player = get_tree().current_scene.get_node_or_null("player")
	
	if player:
		config.set_value("player", "position", player.global_position)
	
	#telecamera
	var cam = player.get_node_or_null("Camera2D") if player else null
	
	if cam:
		config.set_value("player", "cam_locked", cam.top_level)
		config.set_value("player", "cam_pos", cam.global_position)
	
	#tile modificati
	var dirt_layer = get_tree().current_scene.get_node_or_null("tiles/dirt")
	
	if dirt_layer:
		var tile_saved = {}
		var used_cells = dirt_layer.get_used_cells()
		for cell in used_cells:
			var source_id = dirt_layer.get_cell_source_id(cell)
			tile_saved[var_to_str(cell)] = source_id
		config.set_value("map", "farmed_tiles", tile_saved)
		
	#tile dei crop
	var active_crops_saved = {}
	
	for cell in current_scene.active_crops:
		var data = current_scene.active_crops[cell]
		active_crops_saved[var_to_str(cell)] = {
			"crop_path": data["crop"].resource_path,
			"stage": data["stage"]
		} 
	config.set_value("map", "planted_crops", active_crops_saved)
	
	#inventario per intero(monete, semi, crop e slot attivo
	var hotbar = current_scene.get_node_or_null("hud/hotbar")
	
	if hotbar:
		config.set_value("inventory", "coins", hotbar.coins)
		config.set_value("inventory", "selected_index", hotbar.selected_index)
		var inv_saved = {}
		
		for crop in hotbar.items:
			if crop != null and crop.resource_path != "":
				inv_saved[crop.resource_path] = hotbar.items[crop]
		config.set_value("inventory", "items", inv_saved)
		config.set_value("inventory", "emeralds", hotbar.emeralds)
	
	#Progresso missioni salvato
	var farmer_area = current_scene.get_node_or_null("farmer 1/Area2D")

	if farmer_area:
		config.set_value("quests", "mission_index", farmer_area.current_mission_index)
		config.set_value("quests", "mission_accepted", farmer_area.mission_accepted)
	
	#salva talk del player così nn si ripete
	var player_talk = current_scene.get_node_or_null("hud/player talk")
	if player_talk:
		config.set_value("story", "intro_shown", player_talk.intro_shown)
	
	#scrive effettivamente i dati
	config.save(SAVE_PATH)
	print("game saved on user")

#---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

#carica il game salvato, se ce n'è
func load_game():
	var config = ConfigFile.new()
	
	if config.load(SAVE_PATH) != OK:
		return
		
	var current_scene = get_tree().current_scene
	
	#giocatore
	var player= get_tree().current_scene.get_node_or_null("player")
	
	if player:
		player.global_position = config.get_value("player", "position", player.global_position)
	
	#ripristina telecamera in base a posiz salvata
	var cam = player.get_node_or_null("Camera2D") if player else null
	
	if cam:
		var is_locked: bool = config.get_value("player", "cam_locked", false)
		cam.top_level = is_locked
		if is_locked:
			cam.global_position = config.get_value("player", "cam_pos", cam.global_position)
		else:
			cam.position = Vector2.ZERO

	
	#tile modificati
	var dirt_layer = get_tree().current_scene.get_node_or_null("tiles/dirt")
	
	if dirt_layer:
		var tile_saved = config.get_value("map", "farmed_tiles", {})
		for cell_str in tile_saved:
			var cell = str_to_var(cell_str)
			var saved_source_id = tile_saved[cell_str]
			dirt_layer.set_cell(cell, saved_source_id, Vector2i(0,0))
	
	#tile dei crop
	var crops_layer = current_scene.get_node_or_null("tiles/crops")
	
	if crops_layer and current_scene.has_method("restore_crop"):
		crops_layer.clear()
		current_scene.active_crops.clear()
		var active_crops_saved = config.get_value("map", "planted_crops", {})
		for cell_str in active_crops_saved:
			var cell: Vector2i = str_to_var(cell_str)
			var info: Dictionary = active_crops_saved[cell_str]
			var crop_res: CropData = load(info["crop_path"])
			if crop_res:
				current_scene.restore_crop(cell, crop_res, info["stage"])
	
	#inventario per intero(monete, semi, crop e slot attivo)
	var hotbar = current_scene.get_node_or_null("hud/hotbar")
	
	if hotbar:
		hotbar.coins = config.get_value("inventory", "coins", 0)
		hotbar.selected_index = config.get_value("inventory", "selected_index", 0)
		hotbar.emeralds = config.get_value("inventory", "emeralds", 0)
		
		var inv_saved = config.get_value("inventory", "items", {})
		for crop_path in inv_saved:
			var crop_res: CropData = load(crop_path)
			if crop_res:
				hotbar.items[crop_res] = inv_saved[crop_path]
		hotbar.update_ui()
	
	#Progresso missioni su load
	var farmer_area = current_scene.get_node_or_null("farmer 1/Area2D")
	
	if farmer_area:
		farmer_area.current_mission_index = config.get_value("quests", "mission_index", 0)
		farmer_area.mission_accepted = config.get_value("quests", "mission_accepted", false)
	
	#talk del player se chiuso già o no (nn lo mostra se già chiuso)
	var player_talk = current_scene.get_node_or_null("hud/player talk")
	
	if player_talk:
		player_talk.intro_shown = config.get_value("story", "intro_shown", false)
		if player_talk.intro_shown:
			player_talk.close_talk()
	
	print("game loaded!")
