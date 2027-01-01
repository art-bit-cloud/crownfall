// Turns the folder of the exported game into what goes to a release: manifesto.json and one package with the pieces that no older version has.
// Usage: empacotar.exe <folder> <version> <net version> <notes.txt> <out folder> [manifesto.json of the last version] [launcher.exe]
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Threading.Tasks;

namespace Crownfall
{
	public static class Packer
	{
		/// Returns the bytes that are new on the net.
		public static long Pack(string folder, string version, int net, IEnumerable<string> notes, string into, Manifest last, string launcher)
		{
			Directory.CreateDirectory(into);
			Manifest m = new Manifest { Version = version, Net = net, Notes = notes.ToList() };
			if (last != null)
				m.Past = new[] { new Tale { Version = last.Version, Notes = last.Notes } }.Concat(last.Past).Take(30).ToList();
			string tag = "v" + version;
			string blobName = "crownfall-" + version + ".dat";
			Dictionary<string, Chunk> known = new Dictionary<string, Chunk>();
			if (last != null)
				foreach (Chunk c in last.Chunks)
					known[c.Hash] = new Chunk { Hash = c.Hash, Size = c.Size, Blob = UseBlob(m, last.Blobs[c.Blob]), At = c.At, Packed = c.Packed };
			Dictionary<string, int> placed = new Dictionary<string, int>();
			string blobPath = Path.Combine(into, blobName);
			string root = Path.GetFullPath(folder).TrimEnd('\\', '/');
			using (FileStream blob = File.Create(blobPath))
			{
				foreach (string path in Directory.GetFiles(root, "*", SearchOption.AllDirectories).OrderBy(p => p, StringComparer.Ordinal))
				{
					List<int> list = new List<int>();
					using (SHA256 whole = new SHA256CryptoServiceProvider())
					using (FileStream from = File.OpenRead(path))
					{
						foreach (List<byte[]> group in Groups(Cutter.Cut(from), 24))
						{
							string[] hashes = new string[group.Count];
							byte[][] packed = new byte[group.Count][];
							Parallel.For(0, group.Count, new ParallelOptions { MaxDegreeOfParallelism = Math.Max(1, Environment.ProcessorCount / 2) }, i =>
							{
								hashes[i] = Manifest.HashOf(group[i], group[i].Length);
								if (!known.ContainsKey(hashes[i]))
									packed[i] = Manifest.Pack(group[i]);
							});
							for (int i = 0; i < group.Count; i++)
							{
								whole.TransformBlock(group[i], 0, group[i].Length, null, 0);
								if (!known.ContainsKey(hashes[i]))
								{
									known[hashes[i]] = new Chunk { Hash = hashes[i], Size = group[i].Length, Blob = UseBlob(m, tag + "/" + blobName), At = blob.Position, Packed = packed[i].Length };
									blob.Write(packed[i], 0, packed[i].Length);
								}
								int number;
								if (!placed.TryGetValue(hashes[i], out number))
								{
									number = m.Chunks.Count;
									placed[hashes[i]] = number;
									m.Chunks.Add(known[hashes[i]]);
								}
								list.Add(number);
							}
						}
						whole.TransformFinalBlock(new byte[0], 0, 0);
						m.Files.Add(new GameFile { Path = path.Substring(root.Length + 1).Replace('\\', '/'), Size = from.Length, Hash = Manifest.Hex(whole.Hash), Chunks = list.ToArray() });
					}
				}
			}
			long added = new FileInfo(blobPath).Length;
			if (added == 0)
				File.Delete(blobPath);
			if (launcher != null)
			{
				string name = "CrownfallLauncher.exe";
				File.Copy(launcher, Path.Combine(into, name), true);
				m.Launcher = new LauncherFile { Version = FileVersionInfo.GetVersionInfo(launcher).FileVersion, Blob = tag + "/" + name, Hash = Manifest.HashOf(launcher), Size = new FileInfo(launcher).Length };
			}
			string text = m.ToJson();
			Manifest.Parse(text);
			File.WriteAllText(Path.Combine(into, "manifesto.json"), text, new UTF8Encoding(false));
			return added;
		}

		static int UseBlob(Manifest m, string blob)
		{
			int at = m.Blobs.IndexOf(blob);
			if (at < 0)
			{
				at = m.Blobs.Count;
				m.Blobs.Add(blob);
			}
			return at;
		}

		static IEnumerable<List<byte[]>> Groups(IEnumerable<byte[]> all, int most)
		{
			List<byte[]> group = new List<byte[]>();
			foreach (byte[] one in all)
			{
				group.Add(one);
				if (group.Count == most)
				{
					yield return group;
					group = new List<byte[]>();
				}
			}
			if (group.Count > 0)
				yield return group;
		}

#if PACKER
		static int Main(string[] args)
		{
			if (args.Length < 5)
			{
				Console.WriteLine("empacotar.exe <folder> <version> <net> <notes.txt> <out> [last manifesto.json or -] [launcher.exe]");
				return 1;
			}
			Manifest last = args.Length > 5 && args[5] != "-" ? Manifest.Parse(File.ReadAllText(args[5], Encoding.UTF8)) : null;
			if (last != null && new Version(args[1]) <= new Version(last.Version))
			{
				Console.WriteLine("The version has to be higher than " + last.Version);
				return 1;
			}
			string[] notes = File.ReadAllLines(args[3], Encoding.UTF8).Where(l => l.Trim() != "").ToArray();
			long added = Pack(args[0], args[1], int.Parse(args[2]), notes, args[4], last, args.Length > 6 ? args[6] : null);
			if (added > 2000000000)
			{
				Console.WriteLine("The package is over the 2 GB that a release takes.");
				return 1;
			}
			Console.WriteLine("Version {0}: {1:0.0} MB new to download", args[1], added / 1048576.0);
			return 0;
		}
#endif
	}
}
