extends TextureRect

@export var slots_data: Array[CropData] = []    #crea lista dei .tres modulabili degli ortaggi 
var selected_index: int = 0         #slot selezionato
var items: Dictionary = {}          #magazzino della memoria in cui son salvati i parametri degli ortaggi
var coins: int = 0          #memorizza le monete
var emeralds: int = 0      #smeraldi per uscire
var double_coins_active: bool = false  #in modo da nn attivarlo quando inizia gioco per sicurezza

#variabili collegate a hotbar
@onready var crop_icon: TextureRect = $"crop icon"
@onready var slot_num_label: Label = $"slot num"
@onready var seeds_num_label: Label = $"seeds num"
@onready var crop_num_label: Label = $"crop num"
@onready var coins_num_label: Label = $"coins num"
@onready var coin_sound: AudioStreamPlayer = $"coins sound"
@onready var harvest_sound: AudioStreamPlayer = $"harvest sound"
@onready var emeralds_num: Label = $"../emeralds/emeralds num"
@onready var selected_crop_label: Label = $"selected crop"
var crop_label_tween: Tween


#all'inizio del gioco, scorre nel file di salvataggio per riempire il dizionario
func _ready() -> void:
	for crop in slots_data:
		if crop != null:
			items[crop] = {"seeds": crop.starting_seeds, "harvested": 0}
	update_ui()

#sincronizza grafica con dati in memoria
func update_ui() -> void:
	coins_num_label.text = str(coins)              #aggiorna monete
	emeralds_num.text = str(emeralds)       #aggiorna smeraldi
	slot_num_label.text = str(selected_index + 1)    #aggiorna slot
	
	#se lo slot contiene qcosa, lo recupera
	if selected_index < slots_data.size() and slots_data[selected_index] != null:  
		var crop = slots_data[selected_index]
		var data = items.get(crop, {"seeds": 0, "harvested": 0})
		
		crop_icon.texture = crop.harvested_icon if data["harvested"] > 0 else crop.seed_icon    #mostra icona del seme se non hai crops
		seeds_num_label.text = str(data["seeds"])
		crop_num_label.text = str(data["harvested"])
	else:
		crop_icon.texture = null
		seeds_num_label.text = "0"
		crop_num_label.text = "0"

#vede tasti premuti
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_6:    #slot degli ortaggi
			var index= event.keycode - KEY_1          #trova numero slot
			if index < slots_data.size():           #e lo ridisegna
				selected_index = index
				update_ui()
				show_selected_crop_name()

#quando semina, viene richiamato da player per controllare se hai semi
func get_selected_crop() -> CropData:
	if selected_index < slots_data.size():
		var crop = slots_data[selected_index]
		if crop != null and items.has(crop) and items[crop]["seeds"] > 0:
			return crop
	return null

#scala di 1 il counter dei semi e quindi aggiorna la grafica 
func consume_seed(crop: CropData) -> void:
	if items.has(crop) and items[crop]["seeds"] > 0:
		items[crop]["seeds"] -= 1
		update_ui()

#aggiunge 1 al counter dei crop e fa effetto sonoro, aggiornando grafica
func add_harvested(crop: CropData) -> void:
	if not items.has(crop):
		items[crop] = {"seeds": 0, "harvested": 0}
	items[crop]["harvested"] += 1
	harvest_sound.play()
	queue_floating_text("+1 " + crop.crop_name, Color.WHITE)
	update_ui()

#ti aggiunge 1 seme sia se estirpi uno da terra o se ne compri dallo shop, aggiornando grafica
func add_seed(crop: CropData) -> void:
	if not items.has(crop):
		items[crop] = {"seeds":0, "harvested":0}
	items[crop]["seeds"] += 1
	update_ui()

#aggiunge qtità semi
func add_seed_amount(crop:CropData, amount: int) -> void:
	if crop == null or amount <= 0:
		return
	
	if not items.has(crop):
		items[crop] = {"seeds": 0, "harvested": 0}
	
	items[crop]["seeds"] += amount
	update_ui()

#ti vende 1 ortaggio, se lo hai, e ti da le monete, facendo il suono, aggiornando la grafica.
func sell_one_crop(crop: CropData) -> void:
	if items.has(crop) and items[crop]["harvested"] > 0:
		items[crop]["harvested"] -= 1
		var multiplier: int = 2 if double_coins_active else 1
		coins += crop.sell_price * multiplier
		play_coin_sound()
		update_ui()

#controlla se hai ortaggi, calcola il valore degli ortaggi e ti dà, azzera la scorta dei crop e fa il suono, e aggiorna la grafica
func sell_all_crop(crop: CropData) -> void:
	if items.has(crop) and items[crop]["harvested"] > 0:
		var amount: int = items[crop]["harvested"]
		var multiplier: int = 2 if double_coins_active else 1
		coins += amount * crop.sell_price * multiplier
		items[crop]["harvested"] = 0
		play_coin_sound()
		update_ui()

#funzione del suono delle monete
func play_coin_sound() -> void:
	if coin_sound:
		coin_sound.play()

# Verifica che il percorso del font corrisponda a dove hai salvato BlockCraft.otf
const PIXEL_FONT = preload("res://assets/font/BlockCraft.otf")

var floating_queue: Array[Dictionary] = []
var is_showing_floating: bool = false

func queue_floating_text(message: String, text_color: Color = Color.WHITE) -> void:
	floating_queue.append({"text": message, "color": text_color})
	
	if not is_showing_floating:
		_process_floating_queue()

func _process_floating_queue() -> void:
	is_showing_floating = true
	
	while floating_queue.size() > 0:
		var item = floating_queue.pop_front()
		_spawn_single_text(item["text"], item["color"])
		await get_tree().create_timer(0.7).timeout
	
	is_showing_floating = false

func _spawn_single_text(message: String, text_color: Color) -> void:
	var player = get_tree().current_scene.get_node_or_null("player")
	
	if not player:
		return
		
	var label = Label.new()
	label.text = message
	label.z_index = 100
	
	label.add_theme_font_override("font", PIXEL_FONT)
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", text_color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 1)
	
	get_tree().current_scene.add_child(label)
	label.global_position = player.global_position + Vector2(-18, -22)
	
	var tween = create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 26.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 1.5).set_ease(Tween.EASE_IN)
	
	await tween.finished
	label.queue_free()

func show_selected_crop_name() -> void:
	if selected_index < slots_data.size() and slots_data[selected_index] != null:
		selected_crop_label.text = slots_data[selected_index].crop_name
	else:
		selected_crop_label.text = ""
		return

	#se c'è già una dissolvenza in corso, la ferma prima di far partire quella nuova
	if crop_label_tween:
		crop_label_tween.kill()

	selected_crop_label.modulate.a = 1.0

	crop_label_tween = create_tween()
	crop_label_tween.tween_interval(0.8)                                  #leggibile per 0.8sec
	crop_label_tween.tween_property(selected_crop_label, "modulate:a", 0.0, 0.7)                  #svanisce in 0.7sec
