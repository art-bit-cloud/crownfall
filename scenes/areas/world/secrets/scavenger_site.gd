class_name ScavengerSite
extends SecretSite
## Where the Scavenger eats, at the end of a trail of blood. He is there while the hero is around.

signal came(thief: Scavenger)

const COMES: float = 48.0

var thief: Scavenger

var _meal: Carcass


func _build() -> void:
	_meal = Carcass.new()
	add_child(_meal)
	_meal.lay(world, at, randf() * TAU)


func _tick(distance: float) -> void:
	if thief == null:
		if not foes.is_empty():
			thief = foes[0] as Scavenger
			thief.eat(_meal.way_from(0))
			came.emit(thief)
		elif distance < COMES and _to_come.is_empty():
			var seat: Vector3 = world.to_local(_meal.seat(0))
			_to_come.append([Arena.SCAVENGER, Vector2(seat.x, seat.z), 1.0, 1.0])
		return
	if not is_instance_valid(thief) or not thief.is_alive():
		finish()
	elif not thief.is_busy() and distance > LEAVES:
		gather()


func gather() -> void:
	super()
	thief = null
