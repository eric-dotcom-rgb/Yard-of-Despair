extends Resource

class_name PowerUpData

enum Type { DOUBLE_COINS, WALK_FASTER }

@export var type: Type = Type.DOUBLE_COINS
@export var coin_cost: int = 0
@export var row_texture: Texture2D
@export var icon_texture: Texture2D
