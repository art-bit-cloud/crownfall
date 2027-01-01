extends TestCase
## The progress that goes with the account: two computers, the net that falls, and who wins when both played. The server here is a few lines.

const ACCOUNT: GDScript = preload("res://scripts/account.gd")
const ROOT: String = "user://account_test"

var _revision: int
var _progress: Variant
## When not zero, this is all that the server says.
var _trouble: int
var _told: Array[String] = []
var _real_folder: String


func _serve(command: HTTPClient.Method, path: String, body: String, _seconds: float) -> Array:
	if _trouble != 0:
		return [_trouble if _trouble > 0 else 0, {}]
	if path == "/presenca":
		_told.append(body)
		return [200, {}]
	if command == HTTPClient.METHOD_GET:
		return [200, JSON.parse_string(JSON.stringify({"revisao": _revision, "progresso": _progress}))]
	var asked: Dictionary = JSON.parse_string(body)
	if int(asked["base"]) != _revision:
		return [409, {"revisao": float(_revision), "progresso": _progress}]
	_revision += 1
	_progress = asked["progresso"]
	return [200, {"revisao": float(_revision)}]


func _clean(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for inner: String in DirAccess.get_directories_at(folder):
		_clean(folder.path_join(inner))
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))


func _begin() -> void:
	_real_folder = Session.store.folder
	_revision = 0
	_progress = null
	_trouble = 0
	_told.clear()
	_clean(ROOT)


## Opens the game in a computer, with this nick.
func _open(computer: String, nick: String = "A") -> Node:
	Session.store = SaveStore.new()
	Session.store.folder = ROOT.path_join(computer)
	var account: Node = ACCOUNT.new()
	tree.root.add_child(account)
	account.ask = _serve
	account.begin(nick)
	Session.load_save()
	Session.is_saving = true
	return account


func _play(level: int) -> void:
	Session.level = level
	Session.save_now()
	Session.finish_saving()


func _close(account: Node) -> void:
	account.free()
	Session.is_saving = false


func _end() -> void:
	Session.is_saving = false
	Session.store = SaveStore.new()
	Session.store.folder = _real_folder
	Session.reset()
	_clean(ROOT)


func test_nobody_without_the_launcher() -> void:
	check(not Account.is_on() and Account.photo == null and Account.words() == "", "the game alone has no account")


func test_progress_goes_to_another_computer() -> void:
	_begin()
	var here: Node = _open("one")
	check(not Session.has_save(), "a new account begins from nothing")
	_play(7)
	_close(here)
	check(_revision == 1 and int(_progress["level"]) == 7, "it goes up when the game closes")
	var there: Node = _open("two")
	check(Session.level == 7, "and is there in the other computer: %d" % Session.level)
	_close(there)
	check(_revision == 1, "nothing new, nothing sent")
	_end()


func test_sends_while_he_plays() -> void:
	_begin()
	var here: Node = _open("one")
	_play(3)
	for i: int in 200:
		await tree.process_frame
		if _revision > 0 and here._task < 0:
			break
		OS.delay_msec(2)
	check(_revision == 1 and int(_progress["level"]) == 3, "without closing the game")
	_close(here)
	_end()


func test_without_the_net() -> void:
	_begin()
	var here: Node = _open("one")
	_play(4)
	_close(here)
	_trouble = -1
	here = _open("one")
	check(here.line == ACCOUNT.Line.AWAY and Session.level == 4, "the progress of this computer opens")
	_play(5)
	_close(here)
	check(_revision == 1, "nothing went up")
	_trouble = 0
	here = _open("one")
	check(Session.level == 5, "the newer one of here stays")
	_close(here)
	check(_revision == 2 and int(_progress["level"]) == 5, "and goes up")
	_end()


func test_both_played() -> void:
	_begin()
	for computer: String in ["one", "two"]:
		var first: Node = _open(computer)
		if computer == "one":
			_play(4)
		_close(first)
	_trouble = -1
	var here: Node = _open("one")
	_play(6)
	_close(here)
	_trouble = 0
	var there: Node = _open("two")
	_play(9)
	_close(there)
	here = _open("one")
	check(Session.level == 9, "who went farther wins: %d" % Session.level)
	var aside: String = FileAccess.get_file_as_string(Session.store.folder.path_join(ACCOUNT.OTHER))
	check(aside.contains("\"level\": 6"), "the other one is kept in a file")
	_close(here)
	_end()


func test_both_open_at_once() -> void:
	_begin()
	var here: Node = _open("one")
	_play(5)
	_revision = 3
	_progress = {"version": 3.0, "level": 8.0}
	here.finish()
	check(here.line == ACCOUNT.Line.BEHIND and int(_progress["level"]) == 8, "the one behind does not erase the other")
	here.line = ACCOUNT.Line.GOOD
	_play(10)
	here.finish()
	check(_revision == 4 and int(_progress["level"]) == 10, "the one ahead goes over it")
	_close(here)
	_end()


func test_ticket_that_ended() -> void:
	_begin()
	_trouble = 401
	var here: Node = _open("one")
	check(here.line == ACCOUNT.Line.OUT and here.words().contains("A"), "it says so")
	_play(2)
	_close(here)
	check(_revision == 0 and FileAccess.file_exists(Session.store.folder.path_join("hero.json")), "and the progress stays here")
	_end()


func test_progress_of_before_goes_to_the_first_account() -> void:
	_begin()
	Session.store = SaveStore.new()
	Session.store.folder = ROOT.path_join("one")
	Session.reset()
	Session.is_saving = true
	_play(12)
	Session.is_saving = false
	var first: Node = _open("one", "A")
	check(Session.level == 12, "the hero of before the accounts")
	_close(first)
	check(int(_progress["level"]) == 12, "is in the account now")
	_revision = 0
	_progress = null
	var second: Node = _open("one", "B")
	check(not Session.has_save(), "and not in the next one")
	_close(second)
	_end()


func test_progress_of_a_newer_game_is_not_touched() -> void:
	_begin()
	_revision = 5
	_progress = {"version": 99.0, "level": 30.0}
	var here: Node = _open("one")
	check(not Session.has_save() and Session.store.is_from_the_future, "it is not read")
	_play(1)
	_close(here)
	check(_revision == 5 and int(_progress["level"]) == 30, "and not written over")
	_end()


func test_server_that_went_back() -> void:
	_begin()
	var here: Node = _open("one")
	_play(8)
	_close(here)
	_revision = 0
	_progress = {"version": 3.0, "level": 2.0}
	here = _open("one")
	check(Session.level == 8, "what is here stays")
	_close(here)
	check(_revision == 1 and int(_progress["level"]) == 8, "and goes up again")
	_end()


func test_the_friends_see_who_plays() -> void:
	_begin()
	var account: Node = _open("one")
	account._is_fresh = false
	account._process(3.0)
	check(account._task >= 0, "it tells that he plays")
	account._finish()
	check(_told.size() == 1 and _told[0] == "{\"onde\":\"jogo\"}", "to the friends")
	account._is_fresh = false
	account._process(10.0)
	check(account._task < 0, "not all the time")
	_trouble = 401
	account._process(40.0)
	account._finish()
	check(account.line == ACCOUNT.Line.OUT, "a ticket worth nothing")
	_close(account)
	_end()
