// The packer and the installer against a small server on this computer. Usage: testes.exe
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net;
using System.Text;
using System.Threading;

namespace Crownfall
{
	static class Tests
	{
		static int _failed, _checks;
		static string _site;
		static string _latest;
		/// The line falls after these bytes, this many times.
		static long _fallsAfter = -1;
		static int _falls;
		static bool _spoils;

		static void Check(bool good, string what)
		{
			_checks++;
			if (good) return;
			_failed++;
			Console.WriteLine("FAIL " + what);
		}

		static void Serve(HttpListener door)
		{
			while (door.IsListening)
			{
				HttpListenerContext call;
				try { call = door.GetContext(); } catch (HttpListenerException) { return; } catch (ObjectDisposedException) { return; }
				ThreadPool.QueueUserWorkItem(_ =>
				{
					try
					{
						string asked = call.Request.Url.AbsolutePath.TrimStart('/');
						string path = asked == "latest/download/manifesto.json" ? Path.Combine(_site, _latest ?? "none", "manifesto.json") : Path.Combine(_site, asked.Replace("download/", ""));
						if (!File.Exists(path)) { call.Response.StatusCode = 404; call.Response.Close(); return; }
						byte[] all = File.ReadAllBytes(path);
						long from = 0, to = all.Length - 1;
						string range = call.Request.Headers["Range"];
						if (range != null)
						{
							string[] ends = range.Replace("bytes=", "").Split('-');
							from = long.Parse(ends[0]); to = long.Parse(ends[1]);
							call.Response.StatusCode = 206;
							call.Response.Headers["Content-Range"] = "bytes " + from + "-" + to + "/" + all.Length;
						}
						if (_spoils && range != null) all[from + 100] ^= 0xFF;
						int length = (int)(to - from + 1);
						call.Response.ContentLength64 = length;
						if (range != null && _falls > 0 && length > _fallsAfter)
						{
							_falls--;
							call.Response.OutputStream.Write(all, (int)from, (int)_fallsAfter);
							call.Response.OutputStream.Flush();
							call.Response.Abort();
							return;
						}
						call.Response.OutputStream.Write(all, (int)from, length);
						call.Response.Close();
					}
					catch (HttpListenerException) { }
					catch (InvalidOperationException) { }
				});
			}
		}

		static bool Same(string a, string b)
		{
			string[] files = Directory.GetFiles(a, "*", SearchOption.AllDirectories).Select(f => f.Substring(a.Length)).OrderBy(f => f).ToArray();
			string[] others = Directory.GetFiles(b, "*", SearchOption.AllDirectories).Select(f => f.Substring(b.Length)).OrderBy(f => f).ToArray();
			return files.SequenceEqual(others) && files.All(f => Manifest.HashOf(a + f) == Manifest.HashOf(b + f));
		}

		static string Fails(Action what)
		{
			try { what(); return null; } catch (Trouble t) { return t.Message; } catch (OperationCanceledException) { return "stopped"; } catch (InvalidDataException) { return "invalid"; }
		}

		static int Main()
		{
			string work = Path.Combine(Path.GetTempPath(), "crownfall_launcher_tests_" + Process.GetCurrentProcess().Id);
			_site = Path.Combine(work, "site");
			string game = Path.Combine(work, "game"), root = Path.Combine(work, "root");
			Directory.CreateDirectory(Path.Combine(game, "data"));
			string address = "http://localhost:24597";
			HttpListener door = new HttpListener();
			door.Prefixes.Add(address + "/");
			door.Start();
			new Thread(() => Serve(door)) { IsBackground = true }.Start();
			Action<string, long, long> quiet = (a, b, c) => { };
			CancellationToken go = CancellationToken.None;
			try
			{
				byte[] big = new byte[30 * 1024 * 1024];
				new Random(5).NextBytes(big);
				File.WriteAllBytes(Path.Combine(game, "Crownfall.pck"), big);
				File.WriteAllBytes(Path.Combine(game, "Crownfall.exe"), big.Take(3000000).Reverse().ToArray());
				File.WriteAllText(Path.Combine(game, "data", "leia.txt"), "ola");

				Installer one = new Installer(root, address) { Patience = 5 };
				Check(!one.CanPlay() && Fails(one.Check) != null, "without a version, it says so");
				long first = Packer.Pack(game, "0.1", 1, new[] { "Olá" }, Path.Combine(_site, "v0.1"), null, null);
				_latest = "v0.1";
				one.Check();
				Check(!one.IsUpToDate() && one.Latest.Notes[0] == "Olá", "finds the first version");

				// Stopped in the middle, and then a line that falls three times.
				CancellationTokenSource stopper = new CancellationTokenSource();
				Check(Fails(() => one.Update(false, (a, b, c) => { if (a == "Baixando" && b > first / 2) stopper.Cancel(); }, stopper.Token)) == "stopped", "it stops when asked");
				Check(!one.CanPlay(), "half a game does not open");
				one = new Installer(root, address) { Patience = 5 };
				one.Check();
				_falls = 3; _fallsAfter = 3000000;
				one.Update(false, quiet, go);
				Check(Same(game, one.GameFolder), "the installed game is the one that was packed");
				Check(one.Downloaded < first * 0.6, "what had come before the stop is not downloaded again: " + one.Downloaded + " of " + first);
				Check(one.CanPlay() && one.IsUpToDate() && new Installer(root, address).CanPlay(), "ready to play");

				// Something new in the middle, one file less and one more.
				byte[] changed = big.Take(11000000).Concat(new byte[] { 1, 2, 3, 4, 5, 6, 7 }).Concat(big.Skip(11000000)).ToArray();
				File.WriteAllBytes(Path.Combine(game, "Crownfall.pck"), changed);
				File.Delete(Path.Combine(game, "data", "leia.txt"));
				File.WriteAllText(Path.Combine(game, "data", "novo.txt"), "novo");
				Manifest last = Manifest.Parse(File.ReadAllText(Path.Combine(_site, "v0.1", "manifesto.json")));
				long second = Packer.Pack(game, "0.2", 1, new string[0], Path.Combine(_site, "v0.2"), last, null);
				Check(second < 8 * 1024 * 1024, "a small change makes a small package: " + second);
				_latest = "v0.2";
				one = new Installer(root, address) { Patience = 5 };
				one.Check();
				Check(one.CanPlay() && !one.IsUpToDate(), "the old one still opens, and there is a new one");
				one.Update(false, quiet, go);
				Check(Same(game, one.GameFolder) && one.Downloaded == second, "updated with only what changed");

				// Who installs now takes pieces from both versions.
				Installer fresh = new Installer(Path.Combine(work, "fresh"), address) { Patience = 5 };
				fresh.Check();
				fresh.Update(false, quiet, go);
				Check(Same(game, fresh.GameFolder), "a new install of the second version");

				// Repair.
				using (FileStream file = File.OpenWrite(Path.Combine(one.GameFolder, "Crownfall.pck"))) { file.Position = 9000000; file.WriteByte(7); file.WriteByte(9); }
				one.Update(true, quiet, go);
				Check(Same(game, one.GameFolder) && one.Downloaded > 0 && one.Downloaded < 9000000, "the repair takes only the bad piece: " + one.Downloaded);

				// To another folder, without the net.
				string before = one.Root, stranger = Path.Combine(one.GameFolder, "foto.txt");
				File.WriteAllText(stranger, "de outra pessoa");
				string there = one.RootIn(Path.Combine(work, "outro lugar"));
				Check(there == Path.Combine(work, "outro lugar", "Crownfall") && one.RootIn(there) == there, "the folder of the game");
				Check(Fails(() => one.RootIn(Path.Combine(before, "jogo"))) != null && Fails(() => one.RootIn("\\\\servidor\\pasta")) != null, "refuses a folder inside the game, and the network");
				CancellationTokenSource halt = new CancellationTokenSource();
				Check(Fails(() => one.CopyTo(there, (a, b, c) => { if (b > c / 2) halt.Cancel(); }, halt.Token)) == "stopped" && one.CanPlay() && !new Installer(there, address).CanPlay()
					&& Directory.GetFiles(there, "*", SearchOption.AllDirectories).Length == 0, "a move stopped in the middle leaves nothing there");
				Installer moved = one.CopyTo(there, quiet, go);
				one.Leave();
				Check(Same(game, moved.GameFolder) && moved.IsUpToDate() && new Installer(there, address).CanPlay(), "the game is whole in the new folder");
				Check(File.Exists(stranger) && Directory.GetFiles(before, "*", SearchOption.AllDirectories).Length == 1, "the old folder keeps only what is not of the game");
				one = moved;

				// Spoiled on the way: never put in place.
				Installer bad = new Installer(Path.Combine(work, "bad"), address) { Patience = 1 };
				bad.Check();
				_spoils = true;
				Check(Fails(() => bad.Update(false, quiet, go)) != null && !bad.CanPlay(), "a spoiled piece is refused");
				_spoils = false;
				door.Stop();
				Check(Fails(one.Check) != null && one.CanPlay(), "without the net, the game still opens");

				Manifest told = Manifest.Parse(File.ReadAllText(Path.Combine(_site, "v0.2", "manifesto.json")));
				Check(told.Past.Count > 0 && told.Past.Last().Version == "0.1" && told.Past.Last().Notes[0] == "Olá", "the news of the versions before stay");
				string good = last.ToJson();
				foreach (string[] pair in new[] { new[] { "\"data/leia.txt\"", "\"../leia.txt\"" }, new[] { "\"data/leia.txt\"", "\"C:/leia.txt\"" }, new[] { "\"data/leia.txt\"", "\"data\\\\leia.txt\"" },
						new[] { "\"v0.1/", "\"https://x.com/" }, new[] { "\"v0.1/", "\"../" }, new[] { "\"format\":1", "\"format\":2" } })
				{
					Check(good.Contains(pair[0]), "the test finds " + pair[0]);
					Check(Fails(() => Manifest.Parse(good.Replace(pair[0], pair[1]))) == "invalid", "refuses " + pair[1]);
				}
				Check(Fails(() => Manifest.Parse("<html>")) == "invalid", "refuses a page");
				Check(Installer.CleanNick("  João  da Silva ") == "João da Silva" && Installer.CleanNick("é") == "é" && Installer.CleanNick(" - ") == "" && Installer.CleanNick("a\" --x") == "a --x", "nicks");
			}
			finally
			{
				if (door.IsListening) door.Stop();
				Directory.Delete(work, true);
			}
			Console.WriteLine("{0} checks, {1} failed", _checks, _failed);
			return _failed == 0 ? 0 : 1;
		}
	}
}
