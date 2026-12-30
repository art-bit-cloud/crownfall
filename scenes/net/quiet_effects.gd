class_name QuietEffects
extends Effects
## For the server: nobody sees, nobody hears, and the time never slows down.


func play(_sound: StringName, _softer_db: float = 0.0) -> void:
	pass


func play_at(_sound: StringName, _where: Vector3, _pitch: float = 1.0, _from: float = 0.0, _louder_db: float = 0.0) -> void:
	pass


func set_heartbeat(_on: bool) -> void:
	pass


func shake(_strength: float) -> void:
	pass


func slow_time(_scale: float = 1.0, _seconds: float = 0.0) -> void:
	pass


func damage_number(_where: Vector3, _amount: int, _critical: bool) -> void:
	pass


func heal_number(_where: Vector3, _amount: int) -> void:
	pass


func hit_burst(_where: Vector3, _direction: Vector3, _critical: bool, _armored: bool = false) -> void:
	pass


func body_fall(_where: Vector3, _speed: float, _size: float) -> void:
	pass


func dizzy(_who: Node3D, _height: float, _seconds: float) -> void:
	pass
