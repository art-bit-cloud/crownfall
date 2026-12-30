# Pretends to be the releases of GitHub on this computer, to try the launcher without publishing: each folder of build/versoes is a release.
# Usage: powershell -ExecutionPolicy Bypass -File launcher/try_server.ps1 -Latest 0.2 [-MBps 40] [-Seconds 600]
#        build/launcher/CrownfallLauncher.exe --fonte=http://localhost:24598 --pasta=C:\some\test\folder
param([Parameter(Mandatory)][string]$Latest, [double]$MBps = 0, [int]$Seconds = 600)
$site = Join-Path (Split-Path $PSScriptRoot) 'build\versoes'
Add-Type -TypeDefinition @'
using System; using System.IO; using System.Net; using System.Threading; using System.Diagnostics;
public static class Site {
	static Timer _end;
	public static void Run(string site, string latest, double rate, int seconds) {
		HttpListener door = new HttpListener(); door.Prefixes.Add("http://localhost:24598/"); door.Start();
		_end = new Timer(_ => door.Stop(), null, seconds * 1000, -1);
		while (true) {
			HttpListenerContext call;
			try { call = door.GetContext(); } catch { return; }
			ThreadPool.QueueUserWorkItem(_ => { try { Answer(call, site, latest, rate); } catch (Exception) { try { call.Response.Abort(); } catch { } } });
		}
	}
	static void Answer(HttpListenerContext call, string site, string latest, double rate) {
		string asked = call.Request.Url.AbsolutePath.TrimStart('/');
		string path = asked == "latest/download/manifesto.json" ? Path.Combine(site, latest, "manifesto.json") : Path.Combine(site, asked.Replace("download/v", ""));
		if (asked.Contains("..") || !File.Exists(path)) { call.Response.StatusCode = 404; call.Response.Close(); return; }
		using (FileStream file = File.OpenRead(path)) {
			long from = 0, to = file.Length - 1; string range = call.Request.Headers["Range"];
			if (range != null) { string[] e = range.Replace("bytes=", "").Split('-'); from = long.Parse(e[0]); to = long.Parse(e[1]); call.Response.StatusCode = 206; call.Response.Headers["Content-Range"] = "bytes " + from + "-" + to + "/" + file.Length; }
			call.Response.ContentLength64 = to - from + 1; file.Position = from;
			byte[] b = new byte[262144]; Stopwatch clock = Stopwatch.StartNew(); long sent = 0; int read;
			while (sent < to - from + 1 && (read = file.Read(b, 0, (int)Math.Min(b.Length, to - from + 1 - sent))) > 0) {
				call.Response.OutputStream.Write(b, 0, read); sent += read;
				if (rate > 0) { double ahead = sent / (rate * 1048576) - clock.Elapsed.TotalSeconds; if (ahead > 0) Thread.Sleep((int)(ahead * 1000)); }
			}
		}
		call.Response.Close();
	}
}
'@
[Site]::Run($site, $Latest, $MBps, $Seconds)
