// The account side of the launcher against a real server/accounts.py. test_accounts.ps1 opens the servers and calls this.
// Usage: testes_contas.exe <http address> <https address> <SHA-256 of its certificate> <folder thrown away>
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;

namespace Crownfall
{
	static class AccountTests
	{
		static int _failed, _checks;

		static void Check(bool good, string what)
		{
			_checks++;
			if (good) return;
			_failed++;
			Console.WriteLine("FAIL " + what);
		}

		static string Fails(Action work)
		{
			try { work(); return null; }
			catch (AccountTrouble t) { return t.Kind; }
			catch (ArgumentException) { return "address"; }
		}

		static byte[] Jpeg(byte mark)
		{
			return new byte[] { 0xFF, 0xD8, 0xFF, 0xC0, 0, 11, 8, 1, 0, 1, 0, 1, 1, 0x11, 0, mark, 0xFF, 0xD9 };
		}

		static int Main(string[] args)
		{
			string plain = args[0], safe = args[1], seal = args[2], work = args[3];
			Func<string, Accounts> at = name => new Accounts(Path.Combine(work, name), plain, null);

			Accounts here = at("here");
			Check(!here.IsIn, "nobody at first");
			string code = here.Create("É", "segredo çã\"1", Jpeg(1));
			Check(here.IsIn && here.Nick == "É" && code.Length == 19, "an account with a nick of one letter");
			Check(at("here").IsIn && at("here").Nick == "É" && at("here").Photo.SequenceEqual(Jpeg(1)), "it stays when the launcher opens again");
			string kept = Encoding.UTF8.GetString(File.ReadAllBytes(Path.Combine(work, "here", "conta.dat")));
			Check(!kept.Contains(here.Ticket) && !kept.Contains("segredo"), "nothing readable on the disk");
			Check(!new Accounts(Path.Combine(work, "here"), safe, seal).IsIn, "the ticket of one server is not for another");

			Accounts there = at("there");
			Check(Fails(() => there.Create("é", "segredo", null)) == "nick_usado" && !there.IsIn, "one owner for each nick");
			Check(Fails(() => there.Enter("É", "errada")) == "entrada" && !there.IsIn, "a wrong password");
			there.Enter("é", "segredo çã\"1");
			Check(there.IsIn && there.Nick == "É" && there.Photo.SequenceEqual(Jpeg(1)), "another computer gets the photo");
			Check(there.Hero == null, "no hero before the first match");
			using (System.Net.WebClient game = new System.Net.WebClient { Encoding = Encoding.UTF8 })
			{
				game.Headers["Authorization"] = "Bearer " + there.Ticket;
				game.Headers["Content-Type"] = "application/json";
				game.UploadString(plain + "/progresso", "PUT", "{\"base\":0,\"progresso\":{\"class\":\"ninja\",\"level\":2.0,\"xp\":55.0,\"gold\":1480.0,\"campaign\":{\"fallen\":[\"king_1\",\"king_2\"]}}}");
			}
			here.Refresh();
			Check(here.Hero != null && here.Hero.Class == "Ninja" && here.Hero.Level == 2 && here.Hero.Gold == 1480 && here.Hero.Fallen == 2 && here.Hero.Share == 0.5, "the hero of the other computer");
			Check(Hero.From(new Dictionary<string, object> { { "heroi", new Dictionary<string, object> { { "classe", null } } } }) == null, "a spoiled hero is no hero");
			Accounts friend = at("friend");
			friend.Create("Bia", "segredo", Jpeg(3));
			Check(Fails(() => here.AskFriend("Ninguém")) == "ninguem", "nobody with this nick");
			Check(!here.AskFriend("bia") && here.Friends().Sent.SequenceEqual(new[] { "Bia" }), "a friend is asked");
			FriendList asked = friend.Friends();
			Check(asked.Asking.Count == 1 && asked.Asking[0].Nick == "É" && asked.Asking[0].Hero.Level == 2 && asked.Asking[0].Hero.Gold == 0, "who asks is seen, without the gold");
			Check(friend.FriendPhoto("É").SequenceEqual(Jpeg(1)), "the photo of who asks");
			friend.AcceptFriend("É");
			FriendList mine = here.Friends();
			Check(mine.Sent.Count == 0 && mine.Friends.Count == 1 && mine.Friends[0].Nick == "Bia" && mine.Friends[0].Hero == null && mine.Friends[0].Mark != null, "friends");
			Check(mine.Friends[0].Place == Place.Launcher, "the friend is in the launcher");
			friend.DropFriend("É");
			Check(here.Friends().Friends.Count == 0 && friend.Friends().Friends.Count == 0, "no longer friends");
			there.ChangePhoto(Jpeg(2));
			here.Refresh();
			Check(here.Photo.SequenceEqual(Jpeg(2)), "a new photo reaches the first computer");

			Check(Fails(() => at("lost").Recover("É", "AAAA-AAAA-AAAA-AAAA", "novasenha")) == "codigo", "a wrong code");
			Accounts lost = at("lost");
			string next = lost.Recover("É", code, "novasenha");
			Check(lost.IsIn && next != code && lost.Photo.SequenceEqual(Jpeg(2)), "the code opens the account");
			Check(Fails(here.Refresh) == "ficha" && !here.IsIn && !at("here").IsIn, "the other computers go out");
			lost.Leave();
			Check(!lost.IsIn && !File.Exists(Path.Combine(work, "lost", "conta.dat")) && !File.Exists(Path.Combine(work, "lost", "foto.jpg")), "going out leaves nothing");

			Accounts closed = new Accounts(Path.Combine(work, "safe"), safe, seal.ToUpperInvariant());
			closed.Create("Cofre", "segredo", null);
			Check(closed.IsIn, "through a safe line");
			Check(new System.Security.Cryptography.X509Certificates.X509Certificate2(closed.CertificatePath).Subject == "CN=crownfall", "the certificate waits for the game");
			Check(Fails(() => new Accounts(Path.Combine(work, "fake"), safe, new string('0', 64)).Enter("Cofre", "segredo")) == "sem_conexao", "another certificate is refused");
			Check(Fails(() => new Accounts(Path.Combine(work, "fake"), safe, null).Enter("Cofre", "segredo")) == "sem_conexao", "a certificate nobody signed, without its seal, is refused");
			Check(Fails(() => new Accounts(work, "http://example.com", null)) == "address", "no open line out of this computer");

			Accounts off = at("off");
			off.Create("Longe", "segredo", null);
			File.Copy(Path.Combine(work, "off", "conta.dat"), Path.Combine(work, "spoiled.dat"));
			File.WriteAllText(Path.Combine(work, "off", "conta.dat"), "estragado");
			Check(!at("off").IsIn, "a spoiled note only asks to come in again");
			Check(Fails(() => new Accounts(Path.Combine(work, "none"), "http://127.0.0.1:9", null).Enter("A", "segredo")) == "sem_conexao", "a server that is away");

			Console.WriteLine("{0} checks, {1} failed", _checks, _failed);
			return _failed == 0 ? 0 : 1;
		}
	}
}
