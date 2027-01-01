// What the launcher and the packer share: how a file is cut, and the list of a version.
using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

namespace Crownfall
{
	/// Cuts by what is written, not by the place: something new in the middle of a file changes only the pieces around it.
	public static class Cutter
	{
		public const int Least = 256 * 1024;
		public const int Most = 4 * 1024 * 1024;
		// A cut each 2^20 bytes, more or less.
		const int Shift = 64 - 20;
		static readonly ulong[] Gear = MakeGear();

		static ulong[] MakeGear()
		{
			ulong[] table = new ulong[256];
			ulong state = 0x43726F776E66616CUL;
			for (int i = 0; i < 256; i++)
			{
				state += 0x9E3779B97F4A7C15UL;
				ulong z = state;
				z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9UL;
				z = (z ^ (z >> 27)) * 0x94D049BB133111EBUL;
				table[i] = z ^ (z >> 31);
			}
			return table;
		}

		public static IEnumerable<byte[]> Cut(Stream from)
		{
			byte[] buffer = new byte[Most];
			int held = 0;
			while (true)
			{
				int read;
				while (held < Most && (read = from.Read(buffer, held, Most - held)) > 0)
					held += read;
				if (held == 0)
					yield break;
				int length = End(buffer, held);
				byte[] piece = new byte[length];
				Buffer.BlockCopy(buffer, 0, piece, 0, length);
				held -= length;
				Buffer.BlockCopy(buffer, length, buffer, 0, held);
				yield return piece;
			}
		}

		static int End(byte[] bytes, int held)
		{
			if (held <= Least)
				return held;
			ulong sum = 0;
			for (int i = Least - 64; i < held; i++)
			{
				sum = (sum << 1) + Gear[bytes[i]];
				if (i >= Least && (sum >> Shift) == 0)
					return i + 1;
			}
			return held;
		}
	}

	public class Chunk
	{
		public string Hash;
		public int Size;
		/// Where it is on the net: which package, from which byte, and how many bytes.
		public int Blob;
		public long At;
		public int Packed;
	}

	public class GameFile
	{
		public string Path;
		public long Size;
		public string Hash;
		public int[] Chunks;
	}

	public class LauncherFile
	{
		public string Version;
		public string Blob;
		public string Hash;
		public long Size;
	}

	/// What a version before this one brought.
	public class Tale
	{
		public string Version;
		public List<string> Notes;
	}

	public class Manifest
	{
		public const int Format = 1;
		static readonly Regex GoodBlob = new Regex(@"^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$");
		static readonly Regex GoodPath = new Regex(@"^[A-Za-z0-9_-][A-Za-z0-9._ -]*(/[A-Za-z0-9_-][A-Za-z0-9._ -]*)*$");
		static readonly Regex GoodHash = new Regex(@"^[0-9a-f]{64}$");

		public string Version = "";
		public int Net;
		public string Run = "Crownfall.exe";
		public List<string> Notes = new List<string>();
		/// The newest first.
		public List<Tale> Past = new List<Tale>();
		/// "tag/file" of the releases.
		public List<string> Blobs = new List<string>();
		public List<Chunk> Chunks = new List<Chunk>();
		public List<GameFile> Files = new List<GameFile>();
		public LauncherFile Launcher;

		public static string HashOf(byte[] bytes, int length)
		{
			using (SHA256 sha = new SHA256CryptoServiceProvider())
				return Hex(sha.ComputeHash(bytes, 0, length));
		}

		public static string HashOf(string path)
		{
			using (SHA256 sha = new SHA256CryptoServiceProvider())
			using (FileStream file = File.OpenRead(path))
				return Hex(sha.ComputeHash(file));
		}

		public static string Hex(byte[] bytes)
		{
			return BitConverter.ToString(bytes).Replace("-", "").ToLowerInvariant();
		}

		public string ToJson()
		{
			Dictionary<string, object> all = new Dictionary<string, object>();
			all["format"] = Format;
			all["version"] = Version;
			all["net"] = Net;
			all["run"] = Run;
			all["notes"] = Notes;
			all["past"] = Past.Select(t => new Dictionary<string, object> { { "version", t.Version }, { "notes", t.Notes } }).ToList();
			all["blobs"] = Blobs;
			if (Launcher != null)
				all["launcher"] = new Dictionary<string, object> { { "version", Launcher.Version }, { "blob", Launcher.Blob }, { "hash", Launcher.Hash }, { "size", Launcher.Size } };
			all["files"] = Files.Select(f => new Dictionary<string, object> { { "path", f.Path }, { "size", f.Size }, { "hash", f.Hash }, { "chunks", f.Chunks } }).ToList();
			all["chunks"] = Chunks.Select(c => new object[] { c.Hash, c.Size, c.Blob, c.At, c.Packed }).ToList();
			return Json().Serialize(all);
		}

		static JavaScriptSerializer Json()
		{
			return new JavaScriptSerializer { MaxJsonLength = 64 * 1024 * 1024 };
		}

		/// Everything is checked here: what comes from the net never chooses a place out of the folder of the game nor another site.
		public static Manifest Parse(string text)
		{
			try
			{
				Dictionary<string, object> all = (Dictionary<string, object>)Json().DeserializeObject(text);
				if (Convert.ToInt32(all["format"]) != Format)
					throw new InvalidDataException("format");
				Manifest m = new Manifest();
				m.Version = (string)all["version"];
				m.Net = Convert.ToInt32(all["net"]);
				m.Run = (string)all["run"];
				m.Notes = ((IEnumerable)all["notes"]).Cast<string>().ToList();
				m.Blobs = ((IEnumerable)all["blobs"]).Cast<string>().ToList();
				// The lists of before 0.3 do not have it.
				if (all.ContainsKey("past"))
					m.Past = ((IEnumerable)all["past"]).Cast<Dictionary<string, object>>().Select(t => new Tale { Version = (string)t["version"], Notes = ((IEnumerable)t["notes"]).Cast<string>().ToList() }).ToList();
				Need(Regex.IsMatch(m.Version, @"^\d+(\.\d+){1,3}$"));
				Need(m.Blobs.All(b => GoodBlob.IsMatch(b) && !b.Contains("..")));
				foreach (object[] c in (IEnumerable)all["chunks"])
				{
					Chunk chunk = new Chunk { Hash = (string)c[0], Size = Convert.ToInt32(c[1]), Blob = Convert.ToInt32(c[2]), At = Convert.ToInt64(c[3]), Packed = Convert.ToInt32(c[4]) };
					Need(GoodHash.IsMatch(chunk.Hash) && chunk.Size > 0 && chunk.Size <= Cutter.Most && chunk.Blob >= 0 && chunk.Blob < m.Blobs.Count && chunk.At >= 0 && chunk.Packed > 0 && chunk.Packed <= Cutter.Most * 2);
					m.Chunks.Add(chunk);
				}
				foreach (Dictionary<string, object> f in (IEnumerable)all["files"])
				{
					GameFile file = new GameFile { Path = (string)f["path"], Size = Convert.ToInt64(f["size"]), Hash = (string)f["hash"], Chunks = ((IEnumerable)f["chunks"]).Cast<object>().Select(o => Convert.ToInt32(o)).ToArray() };
					Need(GoodPath.IsMatch(file.Path) && GoodHash.IsMatch(file.Hash));
					Need(file.Chunks.All(i => i >= 0 && i < m.Chunks.Count) && file.Chunks.Sum(i => (long)m.Chunks[i].Size) == file.Size);
					m.Files.Add(file);
				}
				Need(m.Files.Any(f => f.Path == m.Run) && m.Files.Select(f => f.Path.ToLowerInvariant()).Distinct().Count() == m.Files.Count);
				if (all.ContainsKey("launcher"))
				{
					Dictionary<string, object> l = (Dictionary<string, object>)all["launcher"];
					m.Launcher = new LauncherFile { Version = (string)l["version"], Blob = (string)l["blob"], Hash = (string)l["hash"], Size = Convert.ToInt64(l["size"]) };
					Need(GoodBlob.IsMatch(m.Launcher.Blob) && !m.Launcher.Blob.Contains("..") && GoodHash.IsMatch(m.Launcher.Hash) && m.Launcher.Size < 100000000);
					new Version(m.Launcher.Version);
				}
				return m;
			}
			catch (InvalidDataException) { throw; }
			catch (Exception e) { throw new InvalidDataException("manifest", e); }
		}

		static void Need(bool good)
		{
			if (!good)
				throw new InvalidDataException("manifest");
		}

		public static byte[] Pack(byte[] piece)
		{
			using (MemoryStream to = new MemoryStream())
			{
				using (DeflateStream deflate = new DeflateStream(to, CompressionLevel.Optimal, true))
					deflate.Write(piece, 0, piece.Length);
				return to.ToArray();
			}
		}

		/// Null when it is not what the list promised.
		public static byte[] Unpack(byte[] packed, Chunk chunk)
		{
			byte[] piece = new byte[chunk.Size];
			try
			{
				using (DeflateStream inflate = new DeflateStream(new MemoryStream(packed), CompressionMode.Decompress))
				{
					int held = 0, read;
					while (held < piece.Length && (read = inflate.Read(piece, held, piece.Length - held)) > 0)
						held += read;
					if (held != piece.Length || inflate.ReadByte() >= 0)
						return null;
				}
			}
			catch (InvalidDataException) { return null; }
			return HashOf(piece, piece.Length) == chunk.Hash ? piece : null;
		}
	}
}
