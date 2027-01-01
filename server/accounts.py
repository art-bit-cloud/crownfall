#!/usr/bin/env python3
"""The accounts of Crownfall: nick, password, photo and progress. Only what comes with Python; on the VPS, the Python of Ubuntu.

Usage:  accounts.py --folder=where the data stays [--port=24566] [--cert=cert.pem --key=key.pem]
        accounts.py --folder=... --new-code=NICK     a new recovery code for who lost the password and the code
Without a certificate it only listens to this computer: a password never crosses the internet in the open.

POST /conta        {nick, senha, foto?}           -> {nick, ficha, codigo}
POST /entrar       {nick, senha}                  -> {nick, ficha}
POST /recuperar    {nick, codigo, senha}          -> {nick, ficha, codigo}    every other computer has to come in again
With "Authorization: Bearer <ficha>":
POST /sair
GET  /conta                                       -> {nick, foto, revisao, heroi}    heroi: null, or {classe, nivel, xp, ouro, reis} of the progress
PUT  /foto         {foto}
GET  /progresso                                   -> {revisao, progresso}
PUT  /progresso    {base, progresso}              -> {revisao}, or 409 with the newer one: another computer wrote in between
POST /presenca     {onde: jogo or fora}                                        the game says it from time to time
GET  /amigos                                      -> {amigos: [{nick, marca, onde, heroi}], pedidos: [{nick, marca, heroi}], enviados: [nick]}    who asks is in the launcher
POST /amigos       {nick}                         -> {amigos: true when the other had asked before}
POST /amigos/aceitar, /amigos/tirar  {nick}       tirar: refuses, gives up asking or ends the friendship
POST /amigos/foto  {nick}                         -> {foto}    of a friend, or of who asks. marca changes when the photo changes
Photos travel as JPEG in base64. What goes wrong comes as {erro, texto}.
"""
import base64
import binascii
import hashlib
import hmac
import json
import os
import secrets
import socketserver
import sqlite3
import ssl
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

PORT = 24566
NICK_MAX = 16
PASSWORD = (6, 128)
PHOTO_BYTES = 96 * 1024
PHOTO_SIDE = 512
PROGRESS_BYTES = 512 * 1024
BODY_BYTES = 768 * 1024
TICKET_DAYS = 90
TICKETS_KEPT = 10
OLD_SAVES = 10
KINGS = ["king_%d" % i for i in range(1, 8)]
# Wrong passwords in a window of seconds, for one nick from one address, and for one address.
WINDOW = 600
WRONG_NICK = 8
WRONG_ADDRESS = 40
NEW_ACCOUNTS = 10
SECONDS_OF_A_CALL = 20
MOST_CALLS = 64
FRIENDS = 50
FRIENDS_ASKED = 20
# Who said nothing for these seconds is away.
PRESENCE = 100
# No letters or numbers that look like another.
CODE_LETTERS = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"

TABLES = """
CREATE TABLE IF NOT EXISTS accounts (
	id INTEGER PRIMARY KEY, nick TEXT NOT NULL, fold TEXT NOT NULL UNIQUE, salt BLOB NOT NULL, secret BLOB NOT NULL,
	code BLOB NOT NULL, photo BLOB, revision INTEGER NOT NULL DEFAULT 0, progress TEXT, born INTEGER NOT NULL, hero TEXT);
CREATE TABLE IF NOT EXISTS tickets (
	hash BLOB PRIMARY KEY, account INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, seen INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS old_saves (
	account INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, revision INTEGER NOT NULL, progress TEXT NOT NULL,
	PRIMARY KEY (account, revision));
CREATE TABLE IF NOT EXISTS friends (
	asker INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, asked INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
	accepted INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (asker, asked));
CREATE INDEX IF NOT EXISTS friends_asked ON friends (asked);
"""


def hero_of(data):
	"""What others may see of a progress. It was written by the computer of the player: nothing in it is trusted to be what it should."""
	if not isinstance(data.get("class"), str):
		return None

	def number(name, least):
		value = data.get(name)
		return int(min(max(value, least), 10 ** 9)) if type(value) in (int, float) and value == value else least
	campaign = data.get("campaign")
	fallen = campaign.get("fallen") if isinstance(campaign, dict) else None
	return {"classe": data["class"][:32], "nivel": number("level", 1), "xp": number("xp", 0), "ouro": number("gold", 0),
		"reis": sum(king in fallen for king in KINGS) if isinstance(fallen, list) else 0}


class Refused(Exception):
	def __init__(self, status, error, text, **more):
		super().__init__(text)
		self.status = status
		self.answer = dict(more, erro=error, texto=text)


def clean_nick(text):
	"""The same rule of the launcher and of the game: letters, numbers, spaces, - and _. One letter is enough."""
	if not isinstance(text, str):
		return ""
	nick = text.strip()
	good = all(c in " -_" or c in "0123456789" or c.lower() != c.upper() for c in nick)
	if not good or "  " in nick or not any(c.isalnum() for c in nick) or len(nick) > NICK_MAX:
		return ""
	return nick


def fold(nick):
	return nick.casefold()


def scramble(password, salt):
	return hashlib.scrypt(password.encode(), salt=salt, n=2 ** 15, r=8, p=1, maxmem=64 * 1024 * 1024, dklen=32)


def hash_of(text):
	return hashlib.sha256(text.encode()).digest()


def new_code():
	letters = "".join(secrets.choice(CODE_LETTERS) for _ in range(16))
	return "-".join(letters[i:i + 4] for i in range(0, 16, 4))


def plain_code(text):
	return "".join(c for c in str(text).upper() if c.isalnum())


def jpeg_size(data):
	"""Width and height written in a JPEG, or None when it is not one."""
	if data[:3] != b"\xff\xd8\xff" or data[-2:] != b"\xff\xd9":
		return None
	at = 2
	while at + 9 < len(data):
		if data[at] != 0xFF:
			return None
		mark = data[at + 1]
		if mark == 0xFF:
			at += 1
			continue
		if 0xC0 <= mark <= 0xCF and mark not in (0xC4, 0xC8, 0xCC):
			return int.from_bytes(data[at + 7:at + 9], "big"), int.from_bytes(data[at + 5:at + 7], "big")
		if mark == 0xDA:
			return None
		at += 2 + int.from_bytes(data[at + 2:at + 4], "big")
	return None


def read_photo(text):
	if text is None:
		return None
	try:
		data = base64.b64decode(text, validate=True)
	except (TypeError, ValueError, binascii.Error):
		data = b""
	size = jpeg_size(data)
	if size is None or len(data) > PHOTO_BYTES or not 0 < size[0] <= PHOTO_SIDE or not 0 < size[1] <= PHOTO_SIDE:
		raise Refused(400, "foto", "Essa foto não serve. Escolha outra.")
	return data


def read_password(text):
	if not isinstance(text, str) or not PASSWORD[0] <= len(text) <= PASSWORD[1]:
		raise Refused(400, "senha_curta", "A senha precisa ter pelo menos %d letras ou números." % PASSWORD[0])
	try:
		text.encode()
	except UnicodeEncodeError:
		raise Refused(400, "senha_curta", "A senha tem uma letra que não serve.")
	return text


class Counter:
	"""What happened too often lately."""

	def __init__(self):
		self._lock = threading.Lock()
		self._times = {}

	def _recent(self, key):
		now = time.monotonic()
		kept = [t for t in self._times.get(key, ()) if now - t < WINDOW]
		if kept:
			self._times[key] = kept
		else:
			self._times.pop(key, None)
		return kept

	def take(self, limits):
		"""Counts one try in each key, unless one of them is full. Counting before checking leaves no gap for tries at the same time."""
		with self._lock:
			if len(self._times) > 20000:
				for key in list(self._times):
					self._recent(key)
			if any(len(self._recent(key)) >= most for key, most in limits):
				raise Refused(429, "espere", "Muitas tentativas. Espere alguns minutos.")
			for key, _ in limits:
				self._times.setdefault(key, []).append(time.monotonic())

	def give_back(self, limits):
		with self._lock:
			for key, _ in limits:
				if self._times.get(key):
					self._times[key].pop()


class Accounts:
	def __init__(self, folder):
		os.makedirs(folder, mode=0o700, exist_ok=True)
		self._lock = threading.RLock()
		self._hashing = threading.BoundedSemaphore(2)
		self._tries = Counter()
		self._base = sqlite3.connect(os.path.join(folder, "contas.db"), check_same_thread=False, isolation_level=None)
		self._base.row_factory = sqlite3.Row
		self._base.execute("PRAGMA journal_mode=WAL")
		self._base.execute("PRAGMA foreign_keys=ON")
		self._base.executescript(TABLES)
		if "hero" not in [column["name"] for column in self._base.execute("PRAGMA table_info(accounts)")]:
			self._base.execute("ALTER TABLE accounts ADD COLUMN hero TEXT")
		# Account and place -> when it was last heard from there.
		self._heard = {}
		# An unknown nick takes as long as a wrong password: the time does not tell who has an account.
		self._nobody = secrets.token_bytes(16)

	def close(self):
		self._base.close()

	def _do(self, work):
		with self._lock:
			self._base.execute("BEGIN IMMEDIATE")
			try:
				result = work(self._base)
				self._base.execute("COMMIT")
				return result
			except BaseException:
				self._base.execute("ROLLBACK")
				raise

	def _scramble(self, password, salt):
		with self._hashing:
			return scramble(password, salt)

	def _find(self, nick):
		with self._lock:
			return self._base.execute("SELECT * FROM accounts WHERE fold = ?", (fold(nick),)).fetchone()

	@staticmethod
	def _give_ticket(base, account):
		ticket = secrets.token_urlsafe(32)
		now = int(time.time())
		base.execute("DELETE FROM tickets WHERE seen < ?", (now - TICKET_DAYS * 86400,))
		base.execute("INSERT INTO tickets VALUES (?, ?, ?)", (hash_of(ticket), account, now))
		base.execute("DELETE FROM tickets WHERE account = ? AND hash NOT IN (SELECT hash FROM tickets WHERE account = ? ORDER BY seen DESC, rowid DESC LIMIT ?)",
			(account, account, TICKETS_KEPT))
		return ticket

	def create(self, address, asked):
		nick = clean_nick(asked.get("nick"))
		if not nick:
			raise Refused(400, "nick", "O nick pode ter de 1 a %d letras ou números." % NICK_MAX)
		password = read_password(asked.get("senha"))
		photo = read_photo(asked.get("foto"))
		taken = Refused(409, "nick_usado", "Esse nick já tem dono. Escolha outro.")
		if self._find(nick):
			raise taken
		self._tries.take([(("new", address), NEW_ACCOUNTS)])
		salt, code = secrets.token_bytes(16), new_code()
		secret = self._scramble(password, salt)

		def work(base):
			try:
				account = base.execute("INSERT INTO accounts (nick, fold, salt, secret, code, photo, born) VALUES (?, ?, ?, ?, ?, ?, ?)",
					(nick, fold(nick), salt, secret, hash_of(plain_code(code)), photo, int(time.time()))).lastrowid
			except sqlite3.IntegrityError:
				raise taken
			return self._give_ticket(base, account)
		return {"nick": nick, "ficha": self._do(work), "codigo": code}

	def _limits(self, address, nick):
		return [(("nick", address, fold(nick)), WRONG_NICK), (("address", address), WRONG_ADDRESS)]

	def enter(self, address, asked):
		nick, password = clean_nick(asked.get("nick")), asked.get("senha")
		wrong = Refused(401, "entrada", "Nick ou senha errados.")
		if not nick or not isinstance(password, str) or len(password) > PASSWORD[1]:
			raise wrong
		limits = self._limits(address, nick)
		self._tries.take(limits)
		found = self._find(nick)
		try:
			secret = self._scramble(password, found["salt"] if found else self._nobody)
		except UnicodeEncodeError:
			raise wrong
		if not found or not hmac.compare_digest(secret, found["secret"]):
			raise wrong
		self._tries.give_back(limits)
		return {"nick": found["nick"], "ficha": self._do(lambda base: self._give_ticket(base, found["id"]))}

	def recover(self, address, asked):
		nick = clean_nick(asked.get("nick"))
		limits = self._limits(address, nick)
		self._tries.take(limits)
		found = self._find(nick) if nick else None
		given = hash_of(plain_code(asked.get("codigo", "")))
		wrong = Refused(401, "codigo", "Nick ou código errados.")
		if not found or not hmac.compare_digest(given, found["code"]):
			raise wrong
		password = read_password(asked.get("senha"))
		self._tries.give_back(limits)
		salt, code = secrets.token_bytes(16), new_code()
		secret = self._scramble(password, salt)

		def work(base):
			# The code is worth one time, even for two calls at once.
			if base.execute("UPDATE accounts SET salt = ?, secret = ?, code = ? WHERE id = ? AND code = ?",
					(salt, secret, hash_of(plain_code(code)), found["id"], given)).rowcount != 1:
				raise wrong
			base.execute("DELETE FROM tickets WHERE account = ?", (found["id"],))
			return self._give_ticket(base, found["id"])
		return {"nick": found["nick"], "ficha": self._do(work), "codigo": code}

	def new_code_for(self, nick):
		code = new_code()
		changed = self._do(lambda base: base.execute("UPDATE accounts SET code = ? WHERE fold = ?", (hash_of(plain_code(code)), fold(nick))).rowcount)
		return code if changed else None

	def who(self, ticket):
		now = int(time.time())
		with self._lock:
			found = self._base.execute("SELECT accounts.*, tickets.seen FROM tickets JOIN accounts ON accounts.id = tickets.account WHERE hash = ? AND seen >= ?",
				(hash_of(ticket), now - TICKET_DAYS * 86400)).fetchone()
			if found is None:
				raise Refused(401, "ficha", "Entre de novo na sua conta.")
			if now - found["seen"] > 3600:
				self._base.execute("UPDATE tickets SET seen = ? WHERE hash = ?", (now, hash_of(ticket)))
			return found

	def leave(self, ticket):
		self._do(lambda base: base.execute("DELETE FROM tickets WHERE hash = ?", (hash_of(ticket),)))
		return {}

	def card(self, account):
		photo = account["photo"]
		return {"nick": account["nick"], "foto": base64.b64encode(photo).decode() if photo else None, "revisao": account["revision"],
			"heroi": json.loads(account["hero"]) if account["hero"] else None}

	def change_photo(self, account, asked):
		photo = read_photo(asked.get("foto"))
		self._do(lambda base: base.execute("UPDATE accounts SET photo = ? WHERE id = ?", (photo, account["id"])))
		return {}

	def progress(self, account):
		return {"revisao": account["revision"], "progresso": json.loads(account["progress"]) if account["progress"] else None}

	def keep_progress(self, account, asked):
		data, known = asked.get("progresso"), asked.get("base")
		if not isinstance(data, dict) or not data or type(known) is not int:
			raise Refused(400, "progresso", "O progresso chegou estragado.")
		text = json.dumps(data, ensure_ascii=False, separators=(",", ":"), allow_nan=False)
		if len(text.encode()) > PROGRESS_BYTES:
			raise Refused(413, "progresso", "O progresso é grande demais.")
		seen = hero_of(data)
		hero = json.dumps(seen, ensure_ascii=False) if seen else None

		def work(base):
			now = base.execute("SELECT revision, progress FROM accounts WHERE id = ?", (account["id"],)).fetchone()
			if now["revision"] != known:
				raise Refused(409, "outro_pc", "Outro computador salvou depois deste.", revisao=now["revision"],
					progresso=json.loads(now["progress"]) if now["progress"] else None)
			if now["progress"]:
				base.execute("INSERT OR REPLACE INTO old_saves VALUES (?, ?, ?)", (account["id"], known, now["progress"]))
				base.execute("DELETE FROM old_saves WHERE account = ? AND revision <= ?", (account["id"], known - OLD_SAVES))
			base.execute("UPDATE accounts SET revision = ?, progress = ?, hero = ? WHERE id = ?", (known + 1, text, hero, account["id"]))
			return known + 1
		return {"revisao": self._do(work)}

	def hear(self, account, place):
		if place not in ("jogo", "launcher", "fora"):
			raise Refused(400, "pedido", "Pedido estragado.")
		now = time.monotonic()
		with self._lock:
			if len(self._heard) > 20000:
				self._heard = {key: when for key, when in self._heard.items() if now - when < PRESENCE}
			if place == "fora":
				for one in ("jogo", "launcher"):
					self._heard.pop((account["id"], one), None)
			else:
				self._heard[(account["id"], place)] = now
		return {}

	def _place(self, account):
		now = time.monotonic()
		return next((place for place in ("jogo", "launcher") if now - self._heard.get((account, place), -PRESENCE) < PRESENCE), "fora")

	@staticmethod
	def _seen(row):
		"""What a friend sees: the gold is nobody's business."""
		hero = json.loads(row["hero"]) if row["hero"] else None
		return {"nick": row["nick"], "marca": hashlib.sha256(row["photo"]).hexdigest()[:16] if row["photo"] else None,
			"heroi": {word: hero[word] for word in ("classe", "nivel", "reis")} if hero else None}

	def friends(self, account):
		self.hear(account, "launcher")
		me = account["id"]
		with self._lock:
			rows = self._base.execute("""SELECT accounts.id, nick, photo, hero, accepted, asker FROM friends
				JOIN accounts ON accounts.id = CASE WHEN asker = ? THEN asked ELSE asker END WHERE asker = ? OR asked = ? ORDER BY fold""", (me, me, me)).fetchall()
			return {"amigos": [dict(self._seen(row), onde=self._place(row["id"])) for row in rows if row["accepted"]],
				"pedidos": [self._seen(row) for row in rows if not row["accepted"] and row["asker"] != me],
				"enviados": [row["nick"] for row in rows if not row["accepted"] and row["asker"] == me]}

	def _other(self, asked):
		nick = clean_nick(asked.get("nick"))
		found = self._find(nick) if nick else None
		if not found:
			raise Refused(404, "ninguem", "Não achei ninguém com esse nick.")
		return found

	@staticmethod
	def _make_room(base, *accounts):
		"""Friends and askings count together, so that nobody fills the list of another."""
		for account in accounts:
			if base.execute("SELECT COUNT(*) FROM friends WHERE asker = ? OR (asked = ? AND accepted)", (account, account)).fetchone()[0] >= FRIENDS:
				raise Refused(409, "cheio", "Uma das listas de amigos está cheia.")

	def ask_friend(self, account, asked):
		self._tries.take([(("friend", account["id"]), FRIENDS_ASKED)])
		other, me = self._other(asked), account["id"]
		if other["id"] == me:
			raise Refused(400, "voce", "Esse é o seu próprio nick.")

		def work(base):
			row = base.execute("SELECT * FROM friends WHERE (asker = ? AND asked = ?) OR (asker = ? AND asked = ?)", (me, other["id"], other["id"], me)).fetchone()
			if row and row["accepted"]:
				raise Refused(409, "ja_amigo", "Vocês já são amigos.")
			if row and row["asker"] == me:
				raise Refused(409, "ja_pediu", "Você já pediu. Falta a resposta.")
			self._make_room(base, me)
			if row:
				base.execute("UPDATE friends SET accepted = 1 WHERE asker = ? AND asked = ?", (other["id"], me))
			else:
				base.execute("INSERT INTO friends (asker, asked) VALUES (?, ?)", (me, other["id"]))
			return {"amigos": bool(row)}
		return self._do(work)

	def accept_friend(self, account, asked):
		other = self._other(asked)

		def work(base):
			waiting = base.execute("SELECT 1 FROM friends WHERE asker = ? AND asked = ? AND NOT accepted", (other["id"], account["id"])).fetchone()
			if not waiting:
				raise Refused(404, "sem_pedido", "Esse pedido não existe mais.")
			self._make_room(base, account["id"])
			base.execute("UPDATE friends SET accepted = 1 WHERE asker = ? AND asked = ?", (other["id"], account["id"]))
			return {}
		return self._do(work)

	def drop_friend(self, account, asked):
		pair = (account["id"], self._other(asked)["id"])
		self._do(lambda base: base.execute("DELETE FROM friends WHERE (asker = ? AND asked = ?) OR (asker = ? AND asked = ?)", pair + pair[::-1]))
		return {}

	def photo_of(self, account, asked):
		other, me = self._other(asked), account["id"]
		with self._lock:
			known = self._base.execute("SELECT 1 FROM friends WHERE (asker = ? AND asked = ?) OR (asker = ? AND asked = ? AND accepted)", (other["id"], me, me, other["id"])).fetchone()
		if not known:
			raise Refused(404, "ninguem", "Não achei ninguém com esse nick.")
		return {"foto": base64.b64encode(other["photo"]).decode() if other["photo"] else None}


class Call(BaseHTTPRequestHandler):
	protocol_version = "HTTP/1.1"
	server_version = "Crownfall"
	sys_version = ""
	timeout = SECONDS_OF_A_CALL

	def setup(self):
		# The handshake is done here, in the thread of this call: who connects and says nothing does not stop the others.
		self.request.settimeout(SECONDS_OF_A_CALL)
		if self.server.safe:
			self.request = self.server.safe.wrap_socket(self.request, server_side=True)
		super().setup()

	def log_message(self, *_):
		pass

	def _body(self):
		size = self.headers.get("Content-Length", "0")
		if "Transfer-Encoding" in self.headers or not size.isascii() or not size.isdigit():
			raise Refused(400, "pedido", "Pedido estragado.")
		if int(size) > BODY_BYTES:
			raise Refused(413, "pedido", "Isso é grande demais.")
		data = self.rfile.read(int(size))
		try:
			asked = json.loads(data) if data else {}
		except (ValueError, RecursionError):
			asked = None
		if not isinstance(asked, dict):
			raise Refused(400, "pedido", "Pedido estragado.")
		return asked

	def _answer_to(self):
		accounts, address = self.server.accounts, self.client_address[0]
		asked = self._body()
		door = (self.command, self.path)
		free = {("POST", "/conta"): accounts.create, ("POST", "/entrar"): accounts.enter, ("POST", "/recuperar"): accounts.recover}
		if door in free:
			return free[door](address, asked)
		closed = {
			("POST", "/sair"): lambda account: accounts.leave(ticket),
			("GET", "/conta"): accounts.card,
			("PUT", "/foto"): lambda account: accounts.change_photo(account, asked),
			("GET", "/progresso"): accounts.progress,
			("PUT", "/progresso"): lambda account: accounts.keep_progress(account, asked),
			("POST", "/presenca"): lambda account: accounts.hear(account, asked.get("onde")),
			("GET", "/amigos"): accounts.friends,
			("POST", "/amigos"): lambda account: accounts.ask_friend(account, asked),
			("POST", "/amigos/aceitar"): lambda account: accounts.accept_friend(account, asked),
			("POST", "/amigos/tirar"): lambda account: accounts.drop_friend(account, asked),
			("POST", "/amigos/foto"): lambda account: accounts.photo_of(account, asked),
		}
		if door not in closed:
			raise Refused(404, "pedido", "Isso não existe aqui.")
		kind, _, ticket = self.headers.get("Authorization", "").partition(" ")
		return closed[door](accounts.who(ticket if kind == "Bearer" else ""))

	def _serve(self):
		try:
			status, answer = 200, self._answer_to()
		except Refused as no:
			status, answer = no.status, no.answer
		except OSError:
			raise
		except Exception as trouble:
			# Never what was asked: it may have a password.
			print("ERRO em %s %s: %s" % (self.command, self.path[:40], type(trouble).__name__), file=sys.stderr, flush=True)
			status, answer = 500, {"erro": "servidor", "texto": "O servidor tropeçou. Tente de novo."}
		data = json.dumps(answer, ensure_ascii=False).encode()
		self.send_response(status)
		self.send_header("Content-Type", "application/json; charset=utf-8")
		self.send_header("Content-Length", str(len(data)))
		self.send_header("Cache-Control", "no-store")
		self.send_header("Connection", "close")
		self.end_headers()
		self.wfile.write(data)
		self.close_connection = True

	do_GET = do_POST = do_PUT = _serve


class Server(ThreadingHTTPServer):
	daemon_threads = True

	def __init__(self, accounts, port, cert=None, key=None):
		self.accounts = accounts
		self.safe = None
		self._room = threading.BoundedSemaphore(MOST_CALLS)
		if cert:
			self.safe = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
			self.safe.minimum_version = ssl.TLSVersion.TLSv1_2
			self.safe.load_cert_chain(cert, key)
		super().__init__(("0.0.0.0" if cert else "127.0.0.1", port), Call)

	def server_bind(self):
		# The one of HTTPServer asks the network for the name of this computer, and that may take seconds.
		socketserver.TCPServer.server_bind(self)
		self.server_name, self.server_port = self.server_address[:2]

	def process_request(self, request, address):
		if not self._room.acquire(blocking=False):
			self.shutdown_request(request)
			return
		try:
			super().process_request(request, address)
		except BaseException:
			self._room.release()
			raise

	def process_request_thread(self, request, address):
		try:
			super().process_request_thread(request, address)
		finally:
			self._room.release()

	def handle_error(self, request, address):
		# Somebody hung up, or does not speak TLS.
		pass


def option(name, other=None):
	return next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--%s=" % name)), other)


def main():
	folder = option("folder")
	if not folder:
		sys.exit(__doc__)
	accounts = Accounts(folder)
	lost = option("new-code")
	if lost:
		code = accounts.new_code_for(lost)
		sys.exit("Ninguém tem esse nick." if code is None else print("Código novo de %s: %s" % (lost, code)))
	cert, key = option("cert"), option("key")
	if bool(cert) != bool(key):
		sys.exit("Faltou --cert ou --key.")
	server = Server(accounts, int(option("port", PORT)), cert, key)
	print("Contas do Crownfall na porta %d%s" % (server.server_address[1], "" if cert else ", só neste computador"), flush=True)
	try:
		server.serve_forever()
	except KeyboardInterrupt:
		pass


if __name__ == "__main__":
	main()
