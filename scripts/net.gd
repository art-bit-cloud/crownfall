extends Node
## Autoload. The match on the net: who is in it and where each one is. The server draws nothing and plays no hero. It knows everybody,
## checks what arrives and passes it on; nobody speaks straight to another player.
## Off, nothing here changes the game of one person.

## The server let this one in.
signal accepted
## It did not work, or it ended: a key of net_text.csv.
signal lost(why: StringName)
signal guest_came(number: int)
signal guest_changed(number: int)
signal guest_left(number: int)
signal guest_moved(number: int, moment: PackedFloat32Array)
signal guest_acted(number: int, deed: PackedFloat32Array)
## The enemies of the match, for a player. See FoeNews.
signal foes_told(news: Array)
signal foes_moved(time: float, places: PackedFloat32Array)
## Only for the server: somebody says that his blow landed on an enemy.
signal blow_claimed(number: int, blow: PackedFloat32Array)

enum Phase { OFF, CALLING, INSIDE }

## Both sides must speak the same version. Raise it with every change of what is sent.
const VERSION: int = 3
const PORT: int = 24565
const MOST_PLAYERS: int = 5
const NICK_MIN: int = 3
const NICK_MAX: int = 16
const CALL_SECONDS: float = 8.0
## Moments sent in a second.
const RATE: int = 20
## Seconds of the sender, x, y, z, turn of the body, push of the feet, armed, dodges so far, share of the life (0: he fell).
const MOMENT: int = 9
## What somebody did: seconds of the sender, which blow, the way of it, metres to who it is for (-1: nobody).
const DEED: int = 4
## Which blow: from 0 the ones of the combo, from here the abilities, from there their second parts, and the potion.
const SKILL: int = 10
const SECOND: int = 20
const POTION: int = 30
## More than this in a second is not a hand that plays.
const MOST_DEEDS: int = 12
## Blows that land in a second. An ability may strike a whole pack several times.
const MOST_BLOWS: int = 120
const SHEET_BYTES: int = 4096
## Farther than this from the middle of the world nobody has anything to do.
const WORLD_EDGE: float = 4000.0
## Seconds that the server waits for the name of who connected.
const NAME_SECONDS: float = 5.0
## Milliseconds without an answer before somebody is given up, at least and at most. A new place stops a slow computer for some seconds.
const PATIENCE: Vector2i = Vector2i(25000, 45000)


class Guest:
	var nick: String
	## Where he is born.
	var seat: int = 0
	## Empty until he is in the square.
	var sheet: Dictionary = {}
	## Only for the server: deeds in this second.
	var deeds: int = 0
	var blows: int = 0


var phase: Phase = Phase.OFF
var is_server: bool = false
## Of this computer, given by the server.
var seat: int = 0
## Everybody, for the server; everybody else, for a player.
var guests: Dictionary[int, Guest] = {}

var _nick: String = ""
var _calling: float = 0.0
var _moments: Dictionary[int, PackedFloat32Array] = {}
var _nameless: Dictionary[int, float] = {}
var _since_sent: int = 0
var _second: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	(multiplayer as SceneMultiplayer).server_relay = false
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: _end.call_deferred(&"NET_NO_ANSWER"))
	multiplayer.server_disconnected.connect(func() -> void: _end.call_deferred(&"NET_FELL"))


func _on_connected() -> void:
	_wait_for(1)
	_hello.rpc_id(1, VERSION, _nick)


func _wait_for(number: int) -> void:
	(multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(number).set_timeout(0, PATIENCE.x, PATIENCE.y)


## In a match with other people.
func is_on() -> bool:
	return phase == Phase.INSIDE


## Letters, numbers, space, - and _, without spaces at the ends. Empty when it is no good.
static func clean_nick(text: String) -> String:
	var kept: String = ""
	for letter: String in text.strip_edges().left(NICK_MAX * 4):
		if letter in " -_" or letter.is_valid_int() or letter.to_lower() != letter.to_upper():
			kept += letter
	while kept.contains("  "):
		kept = kept.replace("  ", " ")
	kept = kept.left(NICK_MAX).strip_edges()
	return kept if kept.length() >= NICK_MIN else ""


## "address" or "address:port". Port 0 when it is no good.
static func read_address(text: String) -> Array:
	var parts: PackedStringArray = text.strip_edges().split(":")
	if parts[0] == "" or parts[0].contains(" ") or parts.size() > 2:
		return ["", 0]
	if parts.size() == 1:
		return [parts[0], PORT]
	return [parts[0], parts[1].to_int() if parts[1].is_valid_int() and parts[1].to_int() in range(1, 65536) else 0]


## The sheet that came from outside, with only what the game knows. Empty when it is no good.
static func clean_sheet(data: Dictionary) -> Dictionary:
	if var_to_bytes(data).size() > SHEET_BYTES:
		return {}
	for key: Variant in data:
		if not key is String:
			return {}
		var value: Variant = data[key]
		if value is Dictionary and key in ["body", "weapon", "armor"]:
			for inner: Variant in value:
				if not inner is String or not (value[inner] is String or value[inner] is int or value[inner] is float or value[inner] is bool):
					return {}
				if inner in ["rarity", "power", "look"] and not (value[inner] is int or value[inner] is float):
					return {}
		elif key in ["level", "max_health"]:
			if not (value is int or value is float):
				return {}
		elif not (value is String or value is bool or value == null):
			return {}
	var sheet: HeroSheet = HeroSheet.from_data(data)
	# Nobody has empty hands.
	if sheet.weapon == null:
		sheet.weapon = ItemInstance.new(Session.CATALOG.find(&"sword_balanced"), Rarity.COMMON, 1)
	return sheet.to_data()


static func is_good_moment(moment: PackedFloat32Array) -> bool:
	if moment.size() != MOMENT:
		return false
	for value: float in moment:
		if not is_finite(value):
			return false
	return Vector3(moment[1], moment[2], moment[3]).length() < WORLD_EDGE


static func is_good_deed(deed: PackedFloat32Array) -> bool:
	if deed.size() != DEED:
		return false
	for value: float in deed:
		if not is_finite(value):
			return false
	return deed[1] >= 0.0 and deed[1] <= POTION and deed[3] >= -1.0 and deed[3] < 100.0


#region The player

func call_server(address: String, port: int, nick: String) -> void:
	leave()
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		lost.emit(&"NET_NO_ANSWER")
		return
	_nick = nick
	_calling = 0.0
	phase = Phase.CALLING
	multiplayer.multiplayer_peer = peer


func leave() -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	phase = Phase.OFF
	is_server = false
	seat = 0
	guests.clear()
	_moments.clear()
	_nameless.clear()


func _end(why: StringName) -> void:
	if phase == Phase.OFF:
		return
	leave()
	lost.emit(why)


## This hero is in the square, or looks different now.
func show_sheet(sheet: HeroSheet) -> void:
	if is_on():
		_take_sheet.rpc_id(1, sheet.to_data())


func tell(moment: PackedFloat32Array) -> void:
	if is_on():
		_take_moment.rpc_id(1, moment)


## This hero struck an enemy. The server takes the life away.
func claim_blow(blow: PackedFloat32Array) -> void:
	if is_on():
		_take_blow.rpc_id(1, blow)


func tell_deed(deed: PackedFloat32Array) -> void:
	if is_on():
		_take_deed.rpc_id(1, deed)


@rpc("authority", "call_remote", "reliable")
func _welcome(p_seat: int) -> void:
	seat = p_seat
	phase = Phase.INSIDE
	accepted.emit()


@rpc("authority", "call_remote", "reliable")
func _refuse(why: StringName) -> void:
	# Later: the line cannot be cut while it is being read.
	_end.call_deferred(why)


@rpc("authority", "call_remote", "reliable")
func _show_guest(number: int, nick: String, sheet: Dictionary) -> void:
	var is_new: bool = not guests.has(number)
	if is_new:
		guests[number] = Guest.new()
	guests[number].nick = nick
	guests[number].sheet = sheet
	if is_new:
		guest_came.emit(number)
	else:
		guest_changed.emit(number)


@rpc("authority", "call_remote", "reliable")
func _lose_guest(number: int) -> void:
	if guests.erase(number):
		guest_left.emit(number)


## Each one: his number and his moment.
@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _show_moments(all: Dictionary) -> void:
	for number: int in all:
		if guests.has(number):
			guest_moved.emit(number, all[number])


@rpc("authority", "call_remote", "reliable")
func _show_deed(number: int, deed: PackedFloat32Array) -> void:
	if guests.has(number):
		guest_acted.emit(number, deed)


@rpc("authority", "call_remote", "reliable", 2)
func _show_foes(news: Array) -> void:
	foes_told.emit(news)


@rpc("authority", "call_remote", "unreliable_ordered", 3)
func _move_foes(time: float, places: PackedFloat32Array) -> void:
	foes_moved.emit(time, places)

#endregion


#region The server

func serve(port: int = PORT) -> Error:
	leave()
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	# Some room more, so that who does not fit hears why.
	var failed: Error = peer.create_server(port, MOST_PLAYERS + 3)
	if failed == OK:
		multiplayer.multiplayer_peer = peer
		is_server = true
	return failed


func _on_peer_connected(number: int) -> void:
	if is_server:
		_nameless[number] = 0.0
		_wait_for(number)


func _on_peer_disconnected(number: int) -> void:
	if not is_server:
		return
	_nameless.erase(number)
	_moments.erase(number)
	if not guests.has(number):
		return
	print("Saiu: %s (%d na partida)" % [guests[number].nick, guests.size() - 1])
	guests.erase(number)
	guest_left.emit(number)
	for other: int in guests:
		_lose_guest.rpc_id(other, number)


@rpc("any_peer", "call_remote", "reliable")
func _hello(version: int, nick: String) -> void:
	var number: int = multiplayer.get_remote_sender_id()
	if not is_server or not _nameless.has(number):
		return
	var good: String = clean_nick(nick)
	if version != VERSION:
		_turn_away(number, &"NET_OTHER_VERSION")
	elif good == "":
		_turn_away(number, &"NET_BAD_NICK")
	elif guests.values().any(func(guest: Guest) -> bool: return guest.nick.to_lower() == good.to_lower()):
		_turn_away(number, &"NET_NICK_TAKEN")
	elif guests.size() >= MOST_PLAYERS:
		_turn_away(number, &"NET_FULL")
	else:
		_nameless.erase(number)
		var guest: Guest = Guest.new()
		guest.nick = good
		guest.seat = _free_seat()
		guests[number] = guest
		print("Entrou: %s (%d na partida)" % [good, guests.size()])
		_welcome.rpc_id(number, guest.seat)


func _free_seat() -> int:
	var taken: Array = guests.values().map(func(guest: Guest) -> int: return guest.seat)
	for i: int in MOST_PLAYERS:
		if not taken.has(i):
			return i
	return 0


## He hears why and hangs up by himself. If he does not, he is cut like who never said his name.
func _turn_away(number: int, why: StringName) -> void:
	_refuse.rpc_id(number, why)


@rpc("any_peer", "call_remote", "reliable")
func _take_sheet(data: Dictionary) -> void:
	var number: int = multiplayer.get_remote_sender_id()
	if not is_server or not guests.has(number):
		return
	var sheet: Dictionary = clean_sheet(data)
	if sheet.is_empty():
		return
	var guest: Guest = guests[number]
	var is_new: bool = guest.sheet.is_empty()
	guest.sheet = sheet
	guest_changed.emit(number)
	for other: int in guests:
		if other == number:
			continue
		_show_guest.rpc_id(other, number, guest.nick, sheet)
		if is_new and not guests[other].sheet.is_empty():
			_show_guest.rpc_id(number, other, guests[other].nick, guests[other].sheet)


@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _take_moment(moment: PackedFloat32Array) -> void:
	var number: int = multiplayer.get_remote_sender_id()
	if is_server and guests.has(number) and is_good_moment(moment):
		_moments[number] = moment
		guest_moved.emit(number, moment)


@rpc("any_peer", "call_remote", "reliable")
func _take_deed(deed: PackedFloat32Array) -> void:
	var number: int = multiplayer.get_remote_sender_id()
	if not is_server or not guests.has(number) or not is_good_deed(deed):
		return
	guests[number].deeds += 1
	if guests[number].deeds > MOST_DEEDS:
		return
	guest_acted.emit(number, deed)
	for other: int in guests:
		if other != number and not guests[other].sheet.is_empty():
			_show_deed.rpc_id(other, number, deed)


@rpc("any_peer", "call_remote", "reliable", 2)
func _take_blow(blow: PackedFloat32Array) -> void:
	var number: int = multiplayer.get_remote_sender_id()
	if not is_server or not guests.has(number) or not FoeNews.is_good_blow(blow):
		return
	guests[number].blows += 1
	if guests[number].blows <= MOST_BLOWS:
		blow_claimed.emit(number, blow)


func tell_foes(number: int, news: Array) -> void:
	if is_server and guests.has(number):
		_show_foes.rpc_id(number, news)


func move_foes(number: int, time: float, places: PackedFloat32Array) -> void:
	if is_server and guests.has(number):
		_move_foes.rpc_id(number, time, places)


## Nobody gets his own back.
func _pass_moments() -> void:
	for number: int in guests:
		var others: Dictionary = _moments.duplicate()
		others.erase(number)
		if not others.is_empty() and not guests[number].sheet.is_empty():
			_show_moments.rpc_id(number, others)
	_moments.clear()

#endregion


func _process(delta: float) -> void:
	if phase == Phase.CALLING:
		_calling += delta
		if _calling > CALL_SECONDS:
			_end(&"NET_NO_ANSWER")
	if is_server:
		_second += delta
		if _second >= 1.0:
			_second = 0.0
			for guest: Guest in guests.values():
				guest.deeds = 0
				guest.blows = 0
		for number: int in _nameless.keys():
			_nameless[number] += delta
			if _nameless[number] > NAME_SECONDS:
				_nameless.erase(number)
				multiplayer.multiplayer_peer.disconnect_peer(number)


func _physics_process(_delta: float) -> void:
	if not is_server:
		return
	_since_sent += 1
	if _since_sent >= Engine.physics_ticks_per_second / RATE:
		_since_sent = 0
		_pass_moments()
