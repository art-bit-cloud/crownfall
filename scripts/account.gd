extends Node
## Autoload. The account of the player. The launcher opens the game with the ticket of the account; the progress is kept there, and in a folder
## of its own in this computer, so that the game also works without the net. Opened without the launcher, nothing here changes the game.
## The server is server/accounts.py.

signal changed

enum Line {
	OFF,
	GOOD,
	## No answer: it tries again later.
	AWAY,
	## The ticket is worth nothing any more: he has to come in again in the launcher.
	OUT,
	## Another computer went farther while this one played.
	BEHIND,
}

const WORDS: Dictionary[Line, StringName] = {Line.GOOD: &"ACCOUNT_GOOD", Line.AWAY: &"ACCOUNT_AWAY", Line.OUT: &"ACCOUNT_OUT", Line.BEHIND: &"ACCOUNT_BEHIND"}
## Seconds that the start, a common call and the goodbye wait.
const START_SECONDS: float = 6.0
const CALL_SECONDS: float = 15.0
const LAST_SECONDS: float = 4.0
## Seconds between one sending and the next, and after one that failed.
const GAP: float = 15.0
const LONG_GAP: float = 60.0
## Seconds between one "playing" and the next, for the friends to see. The server forgets it after PRESENCE seconds.
const BEAT: float = 45.0
const MOST_BYTES: int = 2 * 1024 * 1024
## The name in the certificate of the server, when it is one made by hand.
const CERTIFICATE_NAME: String = "crownfall"
const NOTE: String = "conta.json"
## The progress that lost to the one of another computer stays in this file.
const OTHER: String = "hero.outro_pc.json"
const CLAIMED: String = "na_conta.txt"

var line: Line = Line.OFF
var nick: String = ""
## Null: the portrait of the class.
var photo: Texture2D
## Asks the server: (command, path, body, seconds) -> [code, answer]. Code 0: no answer. The tests put another one here.
var ask: Callable = _call_server

var _address: String = ""
var _certificate: X509Certificate
var _ticket: String = ""
## What this computer knows of the progress on the server, and the mark of the file that is equal to it.
var _revision: int = 0
var _kept: String = ""
var _task: int = -1
var _sent: String = ""
var _answer: Array = []
var _wait: float = 0.0
var _beat: float = 2.0
var _is_beat: bool = false
## The file changed since the last look.
var _is_fresh: bool = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_address = _take_word("CROWNFALL_CONTAS").trim_suffix("/")
	_ticket = _take_word("CROWNFALL_FICHA")
	var certificate: String = _take_word("CROWNFALL_CERT")
	var picture: String = _take_word("CROWNFALL_FOTO")
	if _address == "" or _ticket == "" or Settings.nick == "":
		return
	if certificate != "":
		_certificate = X509Certificate.new()
		if _certificate.load(certificate) != OK:
			_certificate = null
	if picture != "" and FileAccess.file_exists(picture):
		var image: Image = Image.load_from_file(picture)
		if image != null and not image.is_empty():
			photo = ImageTexture.create_from_image(image)
	begin(Settings.nick)


## Out of the environment at once: nothing that the game opens needs it.
static func _take_word(word: String) -> String:
	var value: String = OS.get_environment(word)
	OS.unset_environment(word)
	return value


func is_on() -> bool:
	return line != Line.OFF


func words() -> String:
	return tr(WORDS[line]) % nick if is_on() else ""


## Before the title reads the save: chooses between the progress of this computer and the one of the account.
func begin(p_nick: String) -> void:
	nick = p_nick
	var old: String = Session.store.folder
	Session.store.folder = old.path_join("contas").path_join(nick.to_lower().sha256_text().left(16))
	DirAccess.make_dir_recursive_absolute(Session.store.folder)
	_read_note()
	_is_fresh = true
	if not Session.written.is_connected(_on_written):
		Session.written.connect(_on_written)
	var got: Array = ask.call(HTTPClient.METHOD_GET, "/progresso", "", START_SECONDS)
	if got[0] != 200 or not got[1].get("revisao") is float:
		_wait = LONG_GAP
		_turn(Line.OUT if got[0] == 401 else Line.AWAY)
		return
	_turn(Line.GOOD)
	_wait = 0.0
	_settle(int(got[1]["revisao"]), got[1].get("progresso"), old)


func _settle(there: int, progress: Variant, old: String) -> void:
	var store: SaveStore = Session.store
	if not progress is Dictionary:
		_revision = there
		_kept = ""
		if _text() == "":
			_claim(old)
		_write_note()
		return
	if there == _revision and _text() != "":
		return
	var here: String = _text()
	var is_ours_new: bool = here != "" and here.sha256_text() != _kept
	# The server went back to an older copy: what is here is newer than all it has.
	if here != "" and there < _revision or is_ours_new and _is_ahead(_parse(here), progress):
		_keep_aside(JSON.stringify(progress, "\t"))
		_revision = there
		_kept = ""
		_write_note()
		return
	if is_ours_new:
		_keep_aside(here)
	if store.take(progress):
		_revision = there
		_kept = _text().sha256_text()
		_write_note()


## The progress of before the accounts goes to the first account of this computer, once.
func _claim(old: String) -> void:
	var from: String = old.path_join("hero.json")
	if FileAccess.file_exists(old.path_join(CLAIMED)) or not FileAccess.file_exists(from):
		return
	if DirAccess.copy_absolute(from, Session.store.folder.path_join("hero.json")) != OK:
		return
	var mark: FileAccess = FileAccess.open(old.path_join(CLAIMED), FileAccess.WRITE)
	if mark != null:
		mark.store_string(nick)


static func _is_ahead(ours: Dictionary, theirs: Dictionary) -> bool:
	for word: String in ["level", "xp", "gold"]:
		var a: int = int(ours.get(word, 0))
		var b: int = int(theirs.get(word, 0))
		if a != b:
			return a > b
	return true


func _process(delta: float) -> void:
	if not is_on():
		return
	if _task >= 0:
		if WorkerThreadPool.is_task_completed(_task):
			_finish()
		return
	_wait -= delta
	_beat -= delta
	if _wait <= 0.0 and _is_fresh and (line == Line.GOOD or line == Line.AWAY):
		_send()
	if _task < 0 and _beat <= 0.0 and (line == Line.GOOD or line == Line.BEHIND):
		_beat = BEAT
		_is_beat = true
		_task = WorkerThreadPool.add_task(_tell_playing)


func _tell_playing() -> void:
	_answer = ask.call(HTTPClient.METHOD_POST, "/presenca", "{\"onde\":\"jogo\"}", LAST_SECONDS)


func _on_written() -> void:
	_is_fresh = true


## Starts to send, when there is something that the account does not have.
func _send() -> void:
	var text: String = _text()
	_is_fresh = false
	if text == "" or text.sha256_text() == _kept:
		return
	_sent = text
	_wait = GAP
	_task = WorkerThreadPool.add_task(_push.bind(text, _revision, CALL_SECONDS))


func _push(text: String, base: int, seconds: float) -> void:
	_answer = ask.call(HTTPClient.METHOD_PUT, "/progresso", "{\"base\":%d,\"progresso\":%s}" % [base, text], seconds)


func _finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _is_beat:
		_is_beat = false
		if _answer[0] == 401:
			_turn(Line.OUT)
		return
	_hear(_answer[0], _answer[1])


func _hear(code: int, answer: Dictionary) -> void:
	match code:
		200:
			_revision = int(answer.get("revisao", _revision + 1))
			_kept = _sent.sha256_text()
			_write_note()
			_turn(Line.GOOD)
		409:
			var theirs: Variant = answer.get("progresso")
			if theirs is Dictionary and not _is_ahead(_parse(_sent), theirs):
				_turn(Line.BEHIND)
				return
			_revision = int(answer.get("revisao", 0))
			_is_fresh = true
			_wait = 0.0
		401:
			_turn(Line.OUT)
		400, 413:
			push_warning("The account refused this progress: %s" % str(answer.get("erro", code)))
		_:
			_is_fresh = true
			_wait = LONG_GAP
			_turn(Line.AWAY)


## When the game closes. Without the net nobody waits: the progress goes up the next time.
func finish() -> void:
	if not is_on():
		return
	Session.finish_saving()
	if _task >= 0:
		_finish()
	# Twice: the first may only tell that another computer wrote in between.
	for i: int in 2:
		var text: String = _text()
		if line != Line.GOOD or text == "" or text.sha256_text() == _kept:
			return
		_sent = text
		_push(text, _revision, LAST_SECONDS)
		_hear(_answer[0], _answer[1])


func _exit_tree() -> void:
	finish()


func _turn(p_line: Line) -> void:
	if line != p_line:
		line = p_line
		changed.emit()


func _text() -> String:
	var path: String = Session.store.folder.path_join("hero.json")
	var text: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	return text if not _parse(text).is_empty() else ""


static func _parse(text: String) -> Dictionary:
	var json: JSON = JSON.new()
	return json.data if text != "" and json.parse(text) == OK and json.data is Dictionary else {}


func _keep_aside(text: String) -> void:
	var file: FileAccess = FileAccess.open(Session.store.folder.path_join(OTHER), FileAccess.WRITE)
	if file != null:
		file.store_string(text)


func _read_note() -> void:
	var path: String = Session.store.folder.path_join(NOTE)
	var note: Dictionary = _parse(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	_revision = int(note.get("revision", 0))
	_kept = str(note.get("kept", ""))


func _write_note() -> void:
	var file: FileAccess = FileAccess.open(Session.store.folder.path_join(NOTE), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"revision": _revision, "kept": _kept}))


## Stops who calls until the answer: at the start, at the end, or in another thread.
func _call_server(command: HTTPClient.Method, path: String, body: String, seconds: float) -> Array:
	var ends: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	var is_safe: bool = _address.begins_with("https://")
	var place: String = _address.get_slice("://", 1)
	var host: String = place.get_slice(":", 0)
	# The ticket never goes in the open to another computer.
	if not is_safe and host != "127.0.0.1" and host != "localhost":
		return [0, {}]
	var port: int = int(place.get_slice(":", 1)) if place.contains(":") else 443 if is_safe else 80
	var tls: TLSOptions = null
	if is_safe:
		tls = TLSOptions.client(_certificate, CERTIFICATE_NAME) if _certificate != null else TLSOptions.client()
	var client: HTTPClient = HTTPClient.new()
	if client.connect_to_host(host, port, tls) != OK:
		return [0, {}]
	if not _wait_while(client, [HTTPClient.STATUS_RESOLVING, HTTPClient.STATUS_CONNECTING], ends) or client.get_status() != HTTPClient.STATUS_CONNECTED:
		return [0, {}]
	if client.request(command, path, ["Authorization: Bearer " + _ticket, "Content-Type: application/json"], body) != OK:
		return [0, {}]
	if not _wait_while(client, [HTTPClient.STATUS_REQUESTING], ends) or not client.has_response():
		return [0, {}]
	var code: int = client.get_response_code()
	var data: PackedByteArray = PackedByteArray()
	while client.get_status() == HTTPClient.STATUS_BODY:
		client.poll()
		var part: PackedByteArray = client.read_response_body_chunk()
		if part.is_empty():
			OS.delay_msec(3)
		data.append_array(part)
		if data.size() > MOST_BYTES or Time.get_ticks_msec() > ends:
			return [0, {}]
	return [code, _parse(data.get_string_from_utf8())]


static func _wait_while(client: HTTPClient, states: Array, ends: int) -> bool:
	while client.get_status() in states:
		if Time.get_ticks_msec() > ends:
			return false
		client.poll()
		OS.delay_msec(3)
	return true
