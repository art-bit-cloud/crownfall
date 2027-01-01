// Finds, downloads and puts in place each version of the game. It knows nothing about the window.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

namespace Crownfall
{
	/// Something that the person can understand and solve. The text goes to the screen.
	public class Trouble : Exception
	{
		public Trouble(string text) : base(text) { }
	}

	public class Installer
	{
		public const string Source = "https://github.com/art-bit-cloud/crownfall/releases";
		const int Timeout = 20000;
		/// Asked in one go. A line that falls loses only the piece of the moment.
		const long AskedAtOnce = 64L * 1024 * 1024;
		const int Tries = 5;
		const long SpareRoom = 200L * 1024 * 1024;

		public readonly string Root;
		readonly string _source;
		public Manifest Installed;
		public Manifest Latest;
		/// Milliseconds of the first wait before trying again.
		public int Patience = 1000;

		public string GameFolder { get { return Path.Combine(Root, "jogo"); } }
		string InstalledList { get { return Path.Combine(Root, "instalado.json"); } }

		public Installer(string root, string source)
		{
			ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12;
			ServicePointManager.Expect100Continue = false;
			Root = root;
			_source = source.TrimEnd('/');
			Directory.CreateDirectory(GameFolder);
			try { Installed = Manifest.Parse(File.ReadAllText(InstalledList, Encoding.UTF8)); }
			catch (Exception e) { if (!(e is IOException || e is InvalidDataException || e is UnauthorizedAccessException)) throw; }
		}

		/// The game that is here can be opened.
		public bool CanPlay()
		{
			return Installed != null && Installed.Files.All(f => IsThere(f));
		}

		public bool IsUpToDate()
		{
			return CanPlay() && (Latest == null || SameFiles(Installed, Latest));
		}

		static bool SameFiles(Manifest a, Manifest b)
		{
			return a.Version == b.Version && a.Files.Count == b.Files.Count && a.Files.All(f => b.Files.Any(o => o.Path == f.Path && o.Hash == f.Hash));
		}

		string PlaceOf(string path)
		{
			return Path.Combine(GameFolder, path.Replace('/', '\\'));
		}

		bool IsThere(GameFile file)
		{
			FileInfo info = new FileInfo(PlaceOf(file.Path));
			return info.Exists && info.Length == file.Size;
		}

		public void Check()
		{
			try
			{
				HttpWebRequest ask = Ask(_source + "/latest/download/manifesto.json");
				ask.CachePolicy = new System.Net.Cache.RequestCachePolicy(System.Net.Cache.RequestCacheLevel.NoCacheNoStore);
				using (WebResponse answer = ask.GetResponse())
				using (StreamReader reader = new StreamReader(answer.GetResponseStream(), Encoding.UTF8))
					Latest = Manifest.Parse(reader.ReadToEnd());
			}
			catch (WebException e)
			{
				HttpWebResponse answer = e.Response as HttpWebResponse;
				if (answer != null && answer.StatusCode == HttpStatusCode.NotFound)
					throw new Trouble("Nenhuma versão do jogo foi publicada ainda.");
				throw new Trouble("Não deu para procurar atualizações. Confira a sua internet.");
			}
			catch (IOException) { throw new Trouble("A internet caiu enquanto eu procurava atualizações."); }
			catch (InvalidDataException) { throw new Trouble("A lista da versão nova veio com defeito. Tente de novo mais tarde."); }
		}

		static HttpWebRequest Ask(string address)
		{
			HttpWebRequest ask = (HttpWebRequest)WebRequest.Create(address);
			ask.UserAgent = "CrownfallLauncher";
			ask.Timeout = Timeout;
			ask.ReadWriteTimeout = Timeout;
			return ask;
		}

		class Place
		{
			public GameFile File;
			public long At;
		}

		public static string NewOf(string place) { return place + ".novo"; }

		/// Bytes that the last call of Update() took from the net.
		public long Downloaded;

		/// Brings the latest version. tell(what it does, done, whole): bytes. With deep, what is already here is read again as well.
		/// What was downloaded stays when it is stopped, and counts the next time.
		public void Update(bool deep, Action<string, long, long> tell, CancellationToken stop)
		{
			Manifest next = Latest;
			Downloaded = 0;
			List<GameFile> work = next.Files.Where(f => deep || !(IsThere(f) && Installed != null && Installed.Files.Any(o => o.Path == f.Path && o.Hash == f.Hash))).ToList();
			if (deep)
				work = work.Where(f => !(IsThere(f) && Manifest.HashOf(PlaceOf(f.Path)) == f.Hash)).ToList();
			if (work.Count > 0)
			{
				NeedRoom(work);
				Dictionary<int, List<Place>> missing = Gather(next, work, tell, stop);
				Download(next, missing, tell, stop);
				stop.ThrowIfCancellationRequested();
				tell("Terminando", 0, 0);
				if (IsGameOpen())
					throw new Trouble("Feche o Crownfall para terminar a atualização.");
				foreach (GameFile file in work)
					Swap(PlaceOf(file.Path));
			}
			if (Installed != null)
				foreach (GameFile old in Installed.Files)
					if (!next.Files.Any(f => string.Equals(f.Path, old.Path, StringComparison.OrdinalIgnoreCase)))
						try { File.Delete(PlaceOf(old.Path)); } catch (IOException) { } catch (UnauthorizedAccessException) { }
			string list = InstalledList + ".novo";
			File.WriteAllText(list, next.ToJson(), new UTF8Encoding(false));
			Swap(InstalledList);
			Installed = next;
		}

		void NeedRoom(List<GameFile> work)
		{
			long needed = SpareRoom;
			foreach (GameFile file in work)
			{
				FileInfo begun = new FileInfo(NewOf(PlaceOf(file.Path)));
				needed += file.Size - (begun.Exists ? Math.Min(begun.Length, file.Size) : 0);
			}
			long free = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(Root))).AvailableFreeSpace;
			if (free < needed)
				throw new Trouble(string.Format("Falta espaço no disco: libere mais {0:0.0} GB.", (needed - free) / 1073741824.0 + 0.05));
		}

		/// Fills the new files with what is already in this computer. Returns the pieces that are not.
		Dictionary<int, List<Place>> Gather(Manifest next, List<GameFile> work, Action<string, long, long> tell, CancellationToken stop)
		{
			Dictionary<string, KeyValuePair<string, long>> here = new Dictionary<string, KeyValuePair<string, long>>();
			if (Installed != null)
				foreach (GameFile file in Installed.Files.Where(f => IsThere(f)))
				{
					long at = 0;
					foreach (int i in file.Chunks)
					{
						here[Installed.Chunks[i].Hash] = new KeyValuePair<string, long>(PlaceOf(file.Path), at);
						at += Installed.Chunks[i].Size;
					}
				}
			Dictionary<int, List<Place>> missing = new Dictionary<int, List<Place>>();
			Dictionary<string, FileStream> open = new Dictionary<string, FileStream>();
			long whole = work.Sum(f => f.Size), done = 0;
			byte[] buffer = new byte[Cutter.Most];
			try
			{
				foreach (GameFile file in work)
				{
					string place = NewOf(PlaceOf(file.Path));
					Directory.CreateDirectory(Path.GetDirectoryName(place));
					bool wasBegun = File.Exists(place) && new FileInfo(place).Length == file.Size;
					using (FileStream to = new FileStream(place, FileMode.OpenOrCreate, FileAccess.ReadWrite))
					{
						to.SetLength(file.Size);
						long at = 0;
						foreach (int i in file.Chunks)
						{
							stop.ThrowIfCancellationRequested();
							Chunk chunk = next.Chunks[i];
							bool isGood = wasBegun && ReadPiece(to, at, chunk, buffer);
							KeyValuePair<string, long> source;
							if (!isGood && here.TryGetValue(chunk.Hash, out source))
							{
								FileStream from;
								if (!open.TryGetValue(source.Key, out from))
									open[source.Key] = from = File.OpenRead(source.Key);
								if (ReadPiece(from, source.Value, chunk, buffer))
								{
									to.Position = at;
									to.Write(buffer, 0, chunk.Size);
									isGood = true;
								}
							}
							if (!isGood)
							{
								if (!missing.ContainsKey(i))
									missing[i] = new List<Place>();
								missing[i].Add(new Place { File = file, At = at });
							}
							at += chunk.Size;
							done += chunk.Size;
							tell("Conferindo os arquivos", done, whole);
						}
					}
				}
			}
			finally
			{
				foreach (FileStream file in open.Values)
					file.Dispose();
			}
			return missing;
		}

		static bool ReadPiece(FileStream from, long at, Chunk chunk, byte[] buffer)
		{
			from.Position = at;
			return ReadAll(from, buffer, chunk.Size) && Manifest.HashOf(buffer, chunk.Size) == chunk.Hash;
		}

		static bool ReadAll(Stream from, byte[] into, int length)
		{
			int held = 0, read;
			while (held < length && (read = from.Read(into, held, length - held)) > 0)
				held += read;
			return held == length;
		}

		void Download(Manifest next, Dictionary<int, List<Place>> missing, Action<string, long, long> tell, CancellationToken stop)
		{
			List<int> order = missing.Keys.OrderBy(i => next.Chunks[i].Blob).ThenBy(i => next.Chunks[i].At).ToList();
			long whole = order.Sum(i => (long)next.Chunks[i].Packed);
			Dictionary<string, FileStream> open = new Dictionary<string, FileStream>();
			int at = 0, failed = 0;
			try
			{
				while (at < order.Count)
				{
					stop.ThrowIfCancellationRequested();
					// The pieces that are side by side come together.
					Chunk first = next.Chunks[order[at]];
					int last = at;
					long end = first.At + first.Packed;
					while (last + 1 < order.Count && next.Chunks[order[last + 1]].Blob == first.Blob && next.Chunks[order[last + 1]].At == end && end - first.At < AskedAtOnce)
						end += next.Chunks[order[++last]].Packed;
					try
					{
						HttpWebRequest ask = Ask(_source + "/download/" + next.Blobs[first.Blob]);
						ask.AddRange(first.At, end - 1);
						using (HttpWebResponse answer = (HttpWebResponse)ask.GetResponse())
						using (stop.Register(ask.Abort))
						using (Stream from = answer.GetResponseStream())
						{
							if (answer.StatusCode != HttpStatusCode.PartialContent)
								throw new IOException("range");
							while (at <= last)
							{
								Chunk chunk = next.Chunks[order[at]];
								byte[] packed = new byte[chunk.Packed];
								int held = 0, read;
								while (held < packed.Length && (read = from.Read(packed, held, Math.Min(packed.Length - held, 131072))) > 0)
								{
									held += read;
									tell("Baixando", Downloaded + held, whole);
								}
								if (held != packed.Length)
									throw new IOException("short");
								byte[] piece = Manifest.Unpack(packed, chunk);
								if (piece == null)
									throw new IOException("hash");
								foreach (Place place in missing[order[at]])
								{
									FileStream to;
									string path = NewOf(PlaceOf(place.File.Path));
									if (!open.TryGetValue(path, out to))
										open[path] = to = new FileStream(path, FileMode.Open, FileAccess.Write);
									to.Position = place.At;
									to.Write(piece, 0, piece.Length);
								}
								Downloaded += chunk.Packed;
								at++;
								failed = 0;
							}
						}
					}
					catch (Exception e)
					{
						if (stop.IsCancellationRequested)
							throw new OperationCanceledException(stop);
						if (!(e is WebException || e is IOException))
							throw;
						if (++failed >= Tries)
							throw new Trouble("O download parou no meio. O que já veio está guardado: tente de novo.");
						tell("Tentando de novo", Downloaded, whole);
						stop.WaitHandle.WaitOne(Patience << (failed - 1));
					}
				}
			}
			finally
			{
				foreach (FileStream file in open.Values)
					file.Dispose();
			}
		}

		static void Swap(string place)
		{
			try
			{
				if (File.Exists(place))
					File.Replace(NewOf(place), place, null, true);
				else
					File.Move(NewOf(place), place);
			}
			catch (Exception e)
			{
				if (e is IOException || e is UnauthorizedAccessException)
					throw new Trouble("O Windows está segurando um arquivo do jogo. Feche o Crownfall e tente de novo.");
				throw;
			}
		}

		/// The folder of the game inside the one that was chosen. Throws Trouble when it is no good.
		public string RootIn(string chosen)
		{
			string full = Path.GetFullPath(chosen);
			if (full.StartsWith("\\\\"))
				throw new Trouble("Escolha uma pasta deste computador.");
			string to = string.Equals(Path.GetFileName(full.TrimEnd('\\')), "Crownfall", StringComparison.OrdinalIgnoreCase) ? full.TrimEnd('\\') : Path.Combine(full, "Crownfall");
			string mine = Path.GetFullPath(Root).TrimEnd('\\');
			if (string.Equals(to, mine, StringComparison.OrdinalIgnoreCase))
				return mine;
			if (to.StartsWith(mine + "\\", StringComparison.OrdinalIgnoreCase) || mine.StartsWith(to + "\\", StringComparison.OrdinalIgnoreCase))
				throw new Trouble("Escolha uma pasta fora da pasta atual do jogo.");
			try
			{
				Directory.CreateDirectory(to);
				string proof = Path.Combine(to, "teste.novo");
				File.WriteAllText(proof, "");
				File.Delete(proof);
			}
			catch (Exception e)
			{
				if (e is IOException || e is UnauthorizedAccessException)
					throw new Trouble("O Windows não deixa gravar nessa pasta. Escolha outra.");
				throw;
			}
			return to;
		}

		/// Copies the installed game to another folder and checks the copy. What is here stays: see Leave().
		public Installer CopyTo(string root, Action<string, long, long> tell, CancellationToken stop)
		{
			if (IsGameOpen())
				throw new Trouble("Feche o Crownfall para mudar o jogo de pasta.");
			Installer other = new Installer(root, _source) { Latest = Latest, Patience = Patience };
			if (Installed == null)
				return other;
			List<GameFile> work = Installed.Files.Where(f => IsThere(f)).ToList();
			long whole = work.Sum(f => f.Size), done = 0;
			long free = new DriveInfo(Path.GetPathRoot(Path.GetFullPath(root))).AvailableFreeSpace;
			if (free < whole + SpareRoom)
				throw new Trouble(string.Format("Falta espaço nesse disco: libere mais {0:0.0} GB.", (whole + SpareRoom - free) / 1073741824.0 + 0.05));
			byte[] buffer = new byte[1024 * 1024];
			try
			{
				foreach (GameFile file in work)
				{
					string fresh = NewOf(other.PlaceOf(file.Path)), hash;
					Directory.CreateDirectory(Path.GetDirectoryName(fresh));
					using (SHA256 sum = new SHA256CryptoServiceProvider())
					{
						using (FileStream from = File.OpenRead(PlaceOf(file.Path)))
						using (FileStream to = File.Create(fresh))
						{
							int read;
							while ((read = from.Read(buffer, 0, buffer.Length)) > 0)
							{
								stop.ThrowIfCancellationRequested();
								to.Write(buffer, 0, read);
								sum.TransformBlock(buffer, 0, read, null, 0);
								done += read;
								tell("Mudando o jogo de pasta", done, whole);
							}
						}
						sum.TransformFinalBlock(new byte[0], 0, 0);
						hash = Manifest.Hex(sum.Hash);
					}
					if (Manifest.HashOf(fresh) != hash)
						throw new Trouble("A cópia saiu com defeito. O jogo continua onde estava.");
				}
				stop.ThrowIfCancellationRequested();
				foreach (GameFile file in work)
					Swap(other.PlaceOf(file.Path));
				File.WriteAllText(NewOf(other.InstalledList), Installed.ToJson(), new UTF8Encoding(false));
				Swap(other.InstalledList);
			}
			catch
			{
				foreach (GameFile file in work)
					Erase(NewOf(other.PlaceOf(file.Path)));
				throw;
			}
			other.Installed = Installed;
			return other;
		}

		/// Takes the game out of this folder, after it was copied: only its own files, never what someone else put here.
		public void Leave()
		{
			foreach (Manifest one in new[] { Installed, Latest })
				if (one != null)
					foreach (GameFile file in one.Files)
					{
						Erase(PlaceOf(file.Path));
						Erase(NewOf(PlaceOf(file.Path)));
						for (string folder = Path.GetDirectoryName(PlaceOf(file.Path)); folder.Length >= GameFolder.Length; folder = Path.GetDirectoryName(folder))
							EraseEmpty(folder);
					}
			Erase(InstalledList);
			EraseEmpty(GameFolder);
			EraseEmpty(Root);
		}

		static void Erase(string file)
		{
			try { File.Delete(file); } catch (IOException) { } catch (UnauthorizedAccessException) { }
		}

		static void EraseEmpty(string folder)
		{
			try { Directory.Delete(folder); } catch (IOException) { } catch (UnauthorizedAccessException) { }
		}

		string GamePath { get { return PlaceOf(Installed.Run); } }

		public bool IsGameOpen()
		{
			if (Installed == null)
				return false;
			foreach (Process one in Process.GetProcessesByName(Path.GetFileNameWithoutExtension(Installed.Run)))
				using (one)
					try
					{
						if (string.Equals(one.MainModule.FileName, GamePath, StringComparison.OrdinalIgnoreCase))
							return true;
					}
					catch (System.ComponentModel.Win32Exception) { }
					catch (InvalidOperationException) { }
			return false;
		}

		/// The nick has only letters, numbers, spaces, - and _: see CleanNick.
		/// The ticket of the account goes in the environment: other programs can read the words of a command.
		public Process Play(string nick, Accounts accounts)
		{
			ProcessStartInfo start = new ProcessStartInfo(GamePath, nick == "" ? "" : "-- \"--nick=" + nick + "\"") { WorkingDirectory = GameFolder, UseShellExecute = false };
			if (accounts != null && accounts.IsIn)
			{
				start.EnvironmentVariables["CROWNFALL_CONTAS"] = accounts.Address;
				start.EnvironmentVariables["CROWNFALL_CERT"] = accounts.Seal == null ? "" : accounts.CertificatePath;
				start.EnvironmentVariables["CROWNFALL_FICHA"] = accounts.Ticket;
				start.EnvironmentVariables["CROWNFALL_FOTO"] = accounts.Photo == null ? "" : accounts.PhotoPath;
			}
			return Process.Start(start);
		}

		/// The same rule of Net.clean_nick in the game. Empty when it is no good.
		public static string CleanNick(string text)
		{
			string kept = new string(text.Trim().Where(c => c == ' ' || c == '-' || c == '_' || (c >= '0' && c <= '9') || char.ToLowerInvariant(c) != char.ToUpperInvariant(c)).ToArray());
			kept = Regex.Replace(kept, " {2,}", " ");
			kept = (kept.Length > 16 ? kept.Substring(0, 16) : kept).Trim();
			return kept.Any(c => c != ' ' && c != '-' && c != '_') ? kept : "";
		}

		/// The new launcher, downloaded and checked, or null when this one is the latest.
		public string FetchLauncher(Version own)
		{
			LauncherFile file = Latest == null ? null : Latest.Launcher;
			if (file == null || new Version(file.Version) <= own)
				return null;
			string place = Path.Combine(Root, "launcher.novo");
			using (WebResponse answer = Ask(_source + "/download/" + file.Blob).GetResponse())
			using (Stream from = answer.GetResponseStream())
			using (FileStream to = File.Create(place))
				from.CopyTo(to);
			if (new FileInfo(place).Length == file.Size && Manifest.HashOf(place) == file.Hash)
				return place;
			File.Delete(place);
			return null;
		}
	}
}
