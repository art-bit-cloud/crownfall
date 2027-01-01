// The account of the player: what the launcher says to server/accounts.py, and what it keeps on this computer.
using System;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Net.Security;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

namespace Crownfall
{
	public class AccountTrouble : Trouble
	{
		/// The word of the server for what went wrong, or "sem_conexao".
		public readonly string Kind;
		public AccountTrouble(string kind, string text) : base(text) { Kind = kind; }
	}

	/// What the server tells of the progress of an account.
	public class Hero
	{
		public const int Kings = 7;
		const int MostLevel = 30;
		static readonly Dictionary<string, string> Names = new Dictionary<string, string>
		{
			{ "warrior", "Guerreiro" }, { "fighter", "Lutador" }, { "ninja", "Ninja" }, { "reaper", "Ceifador" }, { "necromancer", "Necromante" },
			{ "algoz", "Algoz" }, { "bellringer", "Sineira" }, { "crow_mage", "Mago dos Corvos" }
		};
		public readonly string Class;
		public readonly int Level, Gold, Fallen;
		/// Of the way to the next level, from 0 to 1.
		public readonly double Share;

		Hero(Dictionary<string, object> told)
		{
			string id = (string)told["classe"];
			Class = Names.ContainsKey(id) ? Names[id] : "Herói";
			Level = Math.Max(1, Math.Min(MostLevel, Convert.ToInt32(told["nivel"])));
			Gold = Math.Max(0, Convert.ToInt32(told["ouro"]));
			Fallen = Math.Max(0, Math.Min(Kings, Convert.ToInt32(told["reis"])));
			// Formulas.xp_to_next of the game.
			double step = Level - 1, next = Math.Round((40 + 30 * step + 40 * step * step + 1.3 * step * step * step) / 10, MidpointRounding.AwayFromZero) * 10;
			Share = Level == MostLevel ? 1 : Math.Max(0, Math.Min(1, Convert.ToInt32(told["xp"]) / next));
		}

		/// Null for who never played, and from a server that does not tell it.
		public static Hero From(Dictionary<string, object> card)
		{
			object told;
			if (!card.TryGetValue("heroi", out told) || !(told is Dictionary<string, object>)) return null;
			try { return new Hero((Dictionary<string, object>)told); }
			catch (Exception e) { if (e is KeyNotFoundException || e is InvalidCastException || e is FormatException || e is OverflowException || e is ArgumentNullException) return null; throw; }
		}
	}

	public class Accounts
	{
		const int Timeout = 15000;
		const int MostAnswer = 2 * 1024 * 1024;
		static readonly byte[] Salt = Encoding.ASCII.GetBytes("Crownfall.conta");

		public readonly string Address;
		/// SHA-256 of the certificate of the server. Null: the usual rules of Windows.
		public readonly string Seal;
		readonly string _folder;
		public string Nick { get; private set; }
		public string Ticket { get; private set; }
		/// A JPEG, or null.
		public byte[] Photo { get; private set; }
		/// As the server told it the last time. Null before that.
		public Hero Hero { get; private set; }

		public bool IsIn { get { return Ticket != null; } }
		public string PhotoPath { get { return Path.Combine(_folder, "foto.jpg"); } }
		/// For the game, that needs the certificate and not only its mark.
		public string CertificatePath { get { return Path.Combine(_folder, "contas.crt"); } }
		string Note { get { return Path.Combine(_folder, "conta.dat"); } }

		public Accounts(string folder, string address, string seal)
		{
			Uri place = new Uri(address);
			// A password never crosses the internet in the open.
			if (place.Scheme != "https" && !(place.Scheme == "http" && place.IsLoopback))
				throw new ArgumentException("address");
			ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12;
			_folder = folder;
			Address = address.TrimEnd('/');
			Seal = string.IsNullOrEmpty(seal) ? null : seal.Replace(":", "").ToLowerInvariant();
			Remember();
		}

		public string Create(string nick, string password, byte[] photo)
		{
			Dictionary<string, object> asked = new Dictionary<string, object> { { "nick", nick }, { "senha", password } };
			if (photo != null) asked["foto"] = Convert.ToBase64String(photo);
			Dictionary<string, object> answer = Ask("POST", "/conta", asked, null);
			Take(answer, photo);
			return (string)answer["codigo"];
		}

		public void Enter(string nick, string password)
		{
			Take(Ask("POST", "/entrar", new Dictionary<string, object> { { "nick", nick }, { "senha", password } }, null), null);
			Refresh();
		}

		/// Returns the next code: the one used is worth nothing now.
		public string Recover(string nick, string code, string password)
		{
			Dictionary<string, object> answer = Ask("POST", "/recuperar", new Dictionary<string, object> { { "nick", nick }, { "codigo", code }, { "senha", password } }, null);
			Take(answer, null);
			// The code has to be shown, whatever happens to the photo.
			try { Refresh(); } catch (Trouble) { }
			return (string)answer["codigo"];
		}

		/// The photo may have changed on another computer. When the server no longer knows this one, it goes out.
		public void Refresh()
		{
			try
			{
				Dictionary<string, object> card = Ask("GET", "/conta", null, Ticket);
				Nick = (string)card["nick"];
				Photo = card["foto"] == null ? null : Convert.FromBase64String((string)card["foto"]);
				Hero = Hero.From(card);
				Keep();
			}
			catch (AccountTrouble t)
			{
				if (t.Kind == "ficha") Forget();
				throw;
			}
		}

		public void ChangePhoto(byte[] photo)
		{
			Ask("PUT", "/foto", new Dictionary<string, object> { { "foto", Convert.ToBase64String(photo) } }, Ticket);
			Photo = photo;
			Keep();
		}

		public void Leave()
		{
			string ticket = Ticket;
			Forget();
			try { Ask("POST", "/sair", null, ticket); } catch (Trouble) { }
		}

		void Take(Dictionary<string, object> answer, byte[] photo)
		{
			Nick = (string)answer["nick"];
			Ticket = (string)answer["ficha"];
			Photo = photo;
			Hero = null;
			Keep();
		}

		/// Only this user of this Windows can read it.
		void Keep()
		{
			try
			{
				Directory.CreateDirectory(_folder);
				string text = new JavaScriptSerializer().Serialize(new Dictionary<string, object> { { "address", Address }, { "nick", Nick }, { "ticket", Ticket } });
				File.WriteAllBytes(Note, ProtectedData.Protect(Encoding.UTF8.GetBytes(text), Salt, DataProtectionScope.CurrentUser));
				if (Photo != null) File.WriteAllBytes(PhotoPath, Photo); else File.Delete(PhotoPath);
			}
			catch (IOException) { }
			catch (UnauthorizedAccessException) { }
		}

		void Remember()
		{
			try
			{
				if (!File.Exists(Note)) return;
				string text = Encoding.UTF8.GetString(ProtectedData.Unprotect(File.ReadAllBytes(Note), Salt, DataProtectionScope.CurrentUser));
				Dictionary<string, object> kept = (Dictionary<string, object>)new JavaScriptSerializer().DeserializeObject(text);
				// The ticket of one server is never shown to another.
				if ((string)kept["address"] != Address) return;
				Nick = (string)kept["nick"];
				Ticket = (string)kept["ticket"];
				if (File.Exists(PhotoPath)) Photo = File.ReadAllBytes(PhotoPath);
			}
			catch (Exception e)
			{
				if (!(e is IOException || e is UnauthorizedAccessException || e is CryptographicException || e is ArgumentException || e is InvalidOperationException || e is KeyNotFoundException || e is InvalidCastException || e is NullReferenceException)) throw;
			}
		}

		void Forget()
		{
			Nick = null; Ticket = null; Photo = null; Hero = null;
			try { File.Delete(Note); File.Delete(PhotoPath); }
			catch (IOException) { }
			catch (UnauthorizedAccessException) { }
		}

		bool IsKnown(X509Certificate certificate, SslPolicyErrors errors)
		{
			if (Seal == null) return errors == SslPolicyErrors.None;
			if (certificate == null) return false;
			byte[] raw = certificate.GetRawCertData();
			if (Manifest.HashOf(raw, raw.Length) != Seal) return false;
			try
			{
				Directory.CreateDirectory(_folder);
				File.WriteAllText(CertificatePath, "-----BEGIN CERTIFICATE-----\n" + Convert.ToBase64String(raw, Base64FormattingOptions.InsertLineBreaks) + "\n-----END CERTIFICATE-----\n");
			}
			catch (IOException) { }
			catch (UnauthorizedAccessException) { }
			return true;
		}

		Dictionary<string, object> Ask(string command, string path, Dictionary<string, object> body, string ticket)
		{
			HttpWebRequest call = (HttpWebRequest)WebRequest.Create(Address + path);
			call.Method = command;
			call.Timeout = call.ReadWriteTimeout = Timeout;
			call.AllowAutoRedirect = false;
			call.KeepAlive = false;
			call.ServerCertificateValidationCallback = (a, certificate, b, errors) => IsKnown(certificate, errors);
			if (ticket != null) call.Headers["Authorization"] = "Bearer " + ticket;
			try
			{
				if (body != null)
				{
					byte[] data = Encoding.UTF8.GetBytes(new JavaScriptSerializer().Serialize(body));
					call.ContentType = "application/json";
					call.ContentLength = data.Length;
					using (Stream to = call.GetRequestStream()) to.Write(data, 0, data.Length);
				}
				else if (command != "GET") call.ContentLength = 0;
				using (WebResponse answer = call.GetResponse()) return Read(answer);
			}
			catch (WebException e)
			{
				if (e.Response != null)
				{
					Dictionary<string, object> no;
					using (e.Response) no = Read(e.Response);
					object kind, text;
					if (no.TryGetValue("erro", out kind) && no.TryGetValue("texto", out text))
						throw new AccountTrouble(kind as string, text as string);
				}
				throw Away();
			}
			catch (IOException) { throw Away(); }
		}

		static AccountTrouble Away() { return new AccountTrouble("sem_conexao", "O servidor das contas não respondeu. Tente daqui a pouco."); }

		static Dictionary<string, object> Read(WebResponse answer)
		{
			using (Stream from = answer.GetResponseStream())
			using (MemoryStream held = new MemoryStream())
			{
				byte[] buffer = new byte[16384];
				int read;
				while ((read = from.Read(buffer, 0, buffer.Length)) > 0)
				{
					held.Write(buffer, 0, read);
					if (held.Length > MostAnswer) throw Away();
				}
				try { return (new JavaScriptSerializer { MaxJsonLength = MostAnswer }.DeserializeObject(Encoding.UTF8.GetString(held.ToArray())) as Dictionary<string, object>) ?? new Dictionary<string, object>(); }
				catch (ArgumentException) { throw Away(); }
				catch (InvalidOperationException) { throw Away(); }
			}
		}
	}
}
