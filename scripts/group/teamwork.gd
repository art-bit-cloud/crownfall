class_name Teamwork
extends RefCounted
## What the blows of a hero do for the group: breaches and buffs. Each use of an ability gives its buff and its rally only once.

var status: StatusComponent

## How long the breaches that he opens last.
var open_ticks: int = Breach.OPEN_TICKS

var _cast: int = -1
var _has_given: bool = false
var _has_rallied: bool = false


func _init(p_status: StatusComponent) -> void:
	status = p_status


## A new blow begins. Its second part belongs to the same use.
func begin() -> void:
	_cast = Breach.next_cast()
	_has_given = false
	_has_rallied = false


## What multiplies the damage of a blow on somebody. Null has no breach.
func power(breach: Breach, attack: AttackData) -> float:
	return status.power() * closing(breach, attack)


## Above one when this blow closes the breach of somebody.
func closing(breach: Breach, attack: AttackData) -> float:
	return breach.bonus(status, _cast) if breach != null and attack.breach == AttackData.BreachUse.CLOSES else 1.0


## The ability of now does not close it.
func open(breach: Breach) -> bool:
	return breach.open(status, _cast, open_ticks)


## The blow counted on somebody.
func landed(breach: Breach, attack: AttackData, is_alive: bool) -> void:
	if breach != null and attack.breach == AttackData.BreachUse.CLOSES:
		var other: StatusComponent = breach.author
		if breach.close(status, _cast) and not _has_rallied:
			_has_rallied = true
			status.rallied.emit(Breach.RALLY)
			if is_instance_valid(other):
				other.rallied.emit(Breach.RALLY)
	elif breach != null and attack.breach == AttackData.BreachUse.OPENS and is_alive:
		open(breach)
	if attack.gives != null and not _has_given:
		_has_given = true
		status.share(attack.gives)
