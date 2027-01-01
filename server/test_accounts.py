"""The server of accounts, on this computer, with a folder thrown away. Usage: python server/test_accounts.py [part/parts]
Each test has its own folder and port: the parts may run at the same time, as in 1/3, 2/3 and 3/3."""
import base64
import http.client
import json
import os
import pathlib
import socket
import sys
import tempfile
import threading
import unittest
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import accounts  # noqa: E402


def jpeg(width, height, size=200):
	head = b"\xff\xd8\xff\xe0\x00\x04ab\xff\xc0\x00\x0b\x08" + height.to_bytes(2, "big") + width.to_bytes(2, "big") + b"\x01\x01\x11\x00"
	return base64.b64encode(head + b"\x00" * size + b"\xff\xd9").decode()


class AccountsTest(unittest.TestCase):
	def setUp(self):
		self.folder = tempfile.TemporaryDirectory()
		self.accounts = accounts.Accounts(self.folder.name)
		self.server = accounts.Server(self.accounts, 0)
		threading.Thread(target=self.server.serve_forever, kwargs={"poll_interval": 0.02}, daemon=True).start()

	def tearDown(self):
		self.server.shutdown()
		self.server.server_close()
		self.accounts.close()
		self.folder.cleanup()

	def call(self, command, path, body=None, ticket=None, raw=None):
		line = http.client.HTTPConnection("127.0.0.1", self.server.server_address[1], timeout=15)
		line.request(command, path, raw if raw is not None else json.dumps(body) if body is not None else None, {"Authorization": "Bearer " + ticket} if ticket else {})
		answer = line.getresponse()
		data = json.loads(answer.read())
		line.close()
		return answer.status, data

	def make(self, nick="Zé", password="segredo", **more):
		status, data = self.call("POST", "/conta", dict(more, nick=nick, senha=password))
		self.assertEqual(status, 200, data)
		return data

	def test_nicks(self):
		for good in ("A", "é", "7", "Rei do Sul", "a-b_c", "x" * 16):
			self.assertEqual(accounts.clean_nick(good), good)
		for bad in ("", " ", "-", "_ _", "a  b", "x" * 17, "a\"b", "a\nb", "<b>", None, 5, "\ud800"):
			self.assertEqual(accounts.clean_nick(bad), "", repr(bad))

	def test_one_letter_and_one_owner(self):
		self.assertEqual(self.make("A")["nick"], "A")
		self.assertEqual(self.call("POST", "/conta", {"nick": "a", "senha": "outrasenha"})[1]["erro"], "nick_usado")

	def test_two_at_once_want_the_same_nick(self):
		with ThreadPoolExecutor(4) as crowd:
			got = [s for s, _ in crowd.map(lambda _: self.call("POST", "/conta", {"nick": "Rei", "senha": "segredo"}), range(4))]
		self.assertEqual(sorted(got), [200, 409, 409, 409])

	def test_enter_and_leave(self):
		self.make()
		status, data = self.call("POST", "/entrar", {"nick": "zé", "senha": "segredo"})
		self.assertEqual((status, data["nick"]), (200, "Zé"))
		self.assertEqual(self.call("GET", "/conta", ticket=data["ficha"])[1]["nick"], "Zé")
		self.call("POST", "/sair", ticket=data["ficha"])
		self.assertEqual(self.call("GET", "/conta", ticket=data["ficha"])[0], 401)

	def test_wrong_ones_say_the_same(self):
		self.make()
		wrong = self.call("POST", "/entrar", {"nick": "Zé", "senha": "errada"})
		self.assertEqual(wrong[0], 401)
		self.assertEqual(wrong, self.call("POST", "/entrar", {"nick": "Ninguém", "senha": "errada"}))

	def test_guessing_stops_even_all_at_once(self):
		self.make()
		with ThreadPoolExecutor(12) as crowd:
			got = [s for s, _ in crowd.map(lambda _: self.call("POST", "/entrar", {"nick": "Zé", "senha": "errada"}), range(12))]
		self.assertEqual(got.count(401), accounts.WRONG_NICK)
		self.assertEqual(self.call("POST", "/entrar", {"nick": "Zé", "senha": "segredo"})[0], 429)

	def test_coming_in_right_is_never_too_often(self):
		self.make()
		for _ in range(accounts.WRONG_NICK + 2):
			self.assertEqual(self.call("POST", "/entrar", {"nick": "Zé", "senha": "segredo"})[0], 200)

	def test_short_password(self):
		self.assertEqual(self.call("POST", "/conta", {"nick": "B", "senha": "12345"})[1]["erro"], "senha_curta")

	def test_nothing_secret_in_the_folder(self):
		made = self.make(password="minhasenhasecreta")
		kept = b"".join(pathlib.Path(self.folder.name, f).read_bytes() for f in os.listdir(self.folder.name))
		self.assertIn("Zé".encode(), kept)
		for secret in ("minhasenhasecreta", made["ficha"], made["codigo"], accounts.plain_code(made["codigo"])):
			self.assertNotIn(secret.encode(), kept)

	def test_recover(self):
		made = self.make()
		self.assertEqual(self.call("POST", "/recuperar", {"nick": "Zé", "codigo": "AAAA-AAAA", "senha": "novasenha"})[0], 401)
		status, back = self.call("POST", "/recuperar", {"nick": "Zé", "codigo": made["codigo"].lower().replace("-", " "), "senha": "novasenha"})
		self.assertEqual(status, 200)
		self.assertEqual(self.call("GET", "/conta", ticket=made["ficha"])[0], 401)
		self.assertEqual(self.call("GET", "/conta", ticket=back["ficha"])[0], 200)
		self.assertEqual(self.call("POST", "/entrar", {"nick": "Zé", "senha": "segredo"})[0], 401)
		self.assertEqual(self.call("POST", "/recuperar", {"nick": "Zé", "codigo": made["codigo"], "senha": "outravez"})[0], 401)

	def test_code_given_by_the_owner_of_the_server(self):
		self.make()
		code = self.accounts.new_code_for("zé")
		self.assertEqual(self.call("POST", "/recuperar", {"nick": "Zé", "codigo": code, "senha": "novasenha"})[0], 200)
		self.assertIsNone(self.accounts.new_code_for("Ninguém"))

	def test_photo(self):
		photo = jpeg(256, 256)
		made = self.make(foto=photo)
		self.assertEqual(self.call("GET", "/conta", ticket=made["ficha"])[1]["foto"], photo)
		other = jpeg(128, 128)
		self.assertEqual(self.call("PUT", "/foto", {"foto": other}, made["ficha"])[0], 200)
		for bad in ("isto não é foto", base64.b64encode(b"MZ" * 50).decode(), jpeg(5000, 5000), jpeg(256, 256, 100 * 1024), 7):
			self.assertEqual(self.call("PUT", "/foto", {"foto": bad}, made["ficha"])[0], 400)
		self.assertEqual(self.call("GET", "/conta", ticket=made["ficha"])[1]["foto"], other)

	def test_progress_goes_to_another_computer(self):
		here = self.make()["ficha"]
		there = self.call("POST", "/entrar", {"nick": "Zé", "senha": "segredo"})[1]["ficha"]
		self.assertEqual(self.call("GET", "/progresso", ticket=here)[1], {"revisao": 0, "progresso": None})
		self.assertEqual(self.call("PUT", "/progresso", {"base": 0, "progresso": {"level": 4, "nome": "Zé"}}, here)[1], {"revisao": 1})
		self.assertEqual(self.call("GET", "/progresso", ticket=there)[1], {"revisao": 1, "progresso": {"level": 4, "nome": "Zé"}})

	def test_the_hero_on_the_card(self):
		ticket = self.make()["ficha"]
		hero = lambda: self.call("GET", "/conta", ticket=ticket)[1]["heroi"]
		self.assertIsNone(hero())
		for base, (progress, seen) in enumerate((
			({"class": "ninja", "level": 12.0, "xp": 300.0, "gold": 1480.0, "campaign": {"fallen": ["king_1", "king_3", "king_1", "king_99", 7]}}, {"classe": "ninja", "nivel": 12, "xp": 300, "ouro": 1480, "reis": 2}),
			({"class": "ninja", "level": "x", "xp": True, "gold": -5, "campaign": ["king_1"]}, {"classe": "ninja", "nivel": 1, "xp": 0, "ouro": 0, "reis": 0}),
			({"class": "ninja", "level": 1e300, "campaign": {"fallen": "king_1"}}, {"classe": "ninja", "nivel": 10 ** 9, "xp": 0, "ouro": 0, "reis": 0}),
			({"class": 7}, None), ({"level": 4}, None))):
			self.assertEqual(self.call("PUT", "/progresso", {"base": base, "progresso": progress}, ticket)[0], 200)
			self.assertEqual(hero(), seen)

	def friends(self, ticket):
		status, data = self.call("GET", "/amigos", ticket=ticket)
		self.assertEqual(status, 200, data)
		return data

	def test_friends(self):
		photo = jpeg(256, 256)
		a, b, c = self.make("A", foto=photo)["ficha"], self.make("B")["ficha"], self.make("C")["ficha"]
		self.call("PUT", "/progresso", {"base": 0, "progresso": {"class": "ninja", "level": 7, "gold": 99}}, a)
		for nick, kind in (("A", "voce"), ("Ninguém", "ninguem"), (None, "ninguem"), ("", "ninguem")):
			self.assertEqual(self.call("POST", "/amigos", {"nick": nick}, a)[1]["erro"], kind)
		self.assertEqual(self.call("POST", "/amigos", {"nick": "b"}, a), (200, {"amigos": False}))
		self.assertEqual(self.call("POST", "/amigos", {"nick": "B"}, a)[1]["erro"], "ja_pediu")
		self.assertEqual(self.friends(a), {"amigos": [], "pedidos": [], "enviados": ["B"]})
		self.assertEqual([one["nick"] for one in self.friends(b)["pedidos"]], ["A"])
		# The photo of who asks is seen; the one of who was only asked, or of a stranger, is not.
		self.assertEqual(self.call("POST", "/amigos/foto", {"nick": "A"}, b), (200, {"foto": photo}))
		self.assertEqual(self.call("POST", "/amigos/foto", {"nick": "B"}, a)[0], 404)
		self.assertEqual(self.call("POST", "/amigos/foto", {"nick": "A"}, c)[0], 404)
		self.assertEqual(self.call("POST", "/amigos/aceitar", {"nick": "B"}, a)[1]["erro"], "sem_pedido")
		self.assertEqual(self.call("POST", "/amigos/aceitar", {"nick": "A"}, b)[0], 200)
		seen = self.friends(b)["amigos"][0]
		self.assertEqual((seen["nick"], seen["heroi"], seen["onde"], len(seen["marca"])), ("A", {"classe": "ninja", "nivel": 7, "reis": 0}, "launcher", 16))
		self.assertEqual(self.call("POST", "/amigos", {"nick": "A"}, b)[1]["erro"], "ja_amigo")
		self.assertEqual(self.friends(c), {"amigos": [], "pedidos": [], "enviados": []})
		self.assertEqual(self.call("POST", "/amigos/tirar", {"nick": "A"}, b)[0], 200)
		self.assertEqual(self.friends(a)["amigos"], [])
		self.assertEqual(self.call("GET", "/amigos")[0], 401)

	def test_both_ask_and_are_friends(self):
		a, b = self.make("A")["ficha"], self.make("B")["ficha"]
		self.call("POST", "/amigos", {"nick": "B"}, a)
		self.assertEqual(self.call("POST", "/amigos", {"nick": "A"}, b), (200, {"amigos": True}))
		self.assertEqual(self.friends(a)["amigos"][0]["nick"], "B")
		self.assertIsNone(self.friends(a)["amigos"][0]["marca"])

	def test_who_is_online(self):
		a, b = self.make("A")["ficha"], self.make("B")["ficha"]
		self.call("POST", "/amigos", {"nick": "B"}, a)
		self.call("POST", "/amigos", {"nick": "A"}, b)
		place = lambda: self.friends(a)["amigos"][0]["onde"]
		self.assertEqual(place(), "fora")
		self.friends(b)
		self.assertEqual(place(), "launcher")
		self.assertEqual(self.call("POST", "/presenca", {"onde": "jogo"}, b)[0], 200)
		self.friends(b)
		self.assertEqual(place(), "jogo")
		self.accounts._heard = {key: when - accounts.PRESENCE for key, when in self.accounts._heard.items()}
		self.assertEqual(place(), "fora")
		self.call("POST", "/presenca", {"onde": "jogo"}, b)
		self.call("POST", "/presenca", {"onde": "fora"}, b)
		self.assertEqual(place(), "fora")
		for bad in ("lua", None, [], {}):
			self.assertEqual(self.call("POST", "/presenca", {"onde": bad}, b)[0], 400)

	def test_friends_have_limits(self):
		a = self.make("A")["ficha"]
		for name in "BCD":
			self.make(name)
		before = accounts.FRIENDS, accounts.FRIENDS_ASKED
		accounts.FRIENDS, accounts.FRIENDS_ASKED = 2, 4
		try:
			answers = [self.call("POST", "/amigos", {"nick": name}, a)[0] for name in "BCDDD"]
		finally:
			accounts.FRIENDS, accounts.FRIENDS_ASKED = before
		self.assertEqual(answers, [200, 200, 409, 409, 429])

	def test_an_old_computer_does_not_erase_the_new_progress(self):
		ticket = self.make()["ficha"]
		self.call("PUT", "/progresso", {"base": 0, "progresso": {"level": 9}}, ticket)
		status, data = self.call("PUT", "/progresso", {"base": 0, "progresso": {"level": 2}}, ticket)
		self.assertEqual((status, data["revisao"], data["progresso"]), (409, 1, {"level": 9}))

	def test_old_saves_stay_for_a_while(self):
		ticket = self.make()["ficha"]
		for i in range(accounts.OLD_SAVES + 5):
			self.assertEqual(self.call("PUT", "/progresso", {"base": i, "progresso": {"level": i}}, ticket)[0], 200)
		kept = [r[0] for r in self.accounts._base.execute("SELECT revision FROM old_saves ORDER BY revision")]
		self.assertEqual(kept, list(range(5, accounts.OLD_SAVES + 5)))

	def test_one_account_does_not_see_another(self):
		one, two = self.make("A")["ficha"], self.make("B")["ficha"]
		self.call("PUT", "/progresso", {"base": 0, "progresso": {"level": 30}}, one)
		self.assertIsNone(self.call("GET", "/progresso", ticket=two)[1]["progresso"])

	def test_spoiled_calls(self):
		ticket = self.make()["ficha"]
		for raw in ("{", "[]", "[" * 100000, b"\xff\xfe"):
			self.assertEqual(self.call("POST", "/entrar", raw=raw)[0], 400)
		for body in ({"base": "0", "progresso": {"a": 1}}, {"base": True, "progresso": {"a": 1}}, {"base": 0, "progresso": []}, {"base": 0}):
			self.assertEqual(self.call("PUT", "/progresso", body, ticket)[0], 400)
		self.assertEqual(self.call("PUT", "/progresso", {"base": 0, "progresso": {"a": "x" * 600000}}, ticket)[0], 413)
		self.assertEqual(self.call("GET", "/contas")[0], 404)
		self.assertEqual(self.call("GET", "/progresso")[0], 401)

	def test_who_says_nothing_stops_nobody(self):
		quiet = [socket.create_connection(self.server.server_address) for _ in range(20)]
		self.make()
		for line in quiet:
			line.close()

	def test_without_certificate_only_this_computer(self):
		self.assertEqual(self.server.server_address[0], "127.0.0.1")


if __name__ == "__main__":
	part, parts = (int(n) for n in (sys.argv[1] if len(sys.argv) > 1 else "1/1").split("/"))
	names = unittest.defaultTestLoader.getTestCaseNames(AccountsTest)[part - 1::parts]
	sys.exit(not unittest.TextTestRunner().run(unittest.TestSuite(AccountsTest(n) for n in names)).wasSuccessful())
