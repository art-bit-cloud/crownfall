// The window of the launcher. The work is in Installer.cs.
// Usage: CrownfallLauncher.exe [--pasta=where the game stays] [--fonte=address of the versions] [--contas=address of the accounts] [--selo=SHA-256 of its certificate] [--tela=Enter, Create, Recover, Code, Signed, Guest, Photo or Friends] [--foto=picture.png: draws the window without showing it]
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Shapes;
using System.Windows.Threading;
using IoPath = System.IO.Path;

[assembly: AssemblyTitle("Crownfall")]
[assembly: AssemblyProduct("Crownfall")]
[assembly: AssemblyVersion("1.1.0.0")]
[assembly: AssemblyFileVersion("1.1.0.0")]

namespace Crownfall
{
	public partial class Launcher
	{
		enum Step { Looking, Install, Working, Play, Retry }

		readonly Window _window;
		/// Where the launcher keeps its things, and the game while nobody chooses another folder.
		readonly string _base;
		Installer _installer;
		string _lost;
		readonly TextBox _nick;
		readonly Button _go, _repair, _folder;
		readonly TextBlock _status, _which, _nickRule;
		readonly StackPanel _news;
		readonly Grid _road;
		readonly Rectangle _done;
		readonly string[] _args;
		CancellationTokenSource _stop = new CancellationTokenSource();
		Step _step = Step.Looking;
		bool _isLeaving;
		/// The last work was a repair: trying again has to read everything again.
		bool _isRepair;

		static Version Own { get { return Assembly.GetExecutingAssembly().GetName().Version; } }

		static string Option(string[] args, string name, string other)
		{
			string found = args.FirstOrDefault(a => a.StartsWith("--" + name + "="));
			return found == null ? other : found.Substring(name.Length + 3);
		}

		[STAThread]
		static int Main(string[] args)
		{
			string root = IoPath.GetFullPath(Option(args, "pasta", IoPath.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Crownfall")));
			bool isFirst;
			using (new Mutex(true, "CrownfallLauncher_" + Manifest.HashOf(Encoding.UTF8.GetBytes(root.ToLowerInvariant()), Encoding.UTF8.GetByteCount(root.ToLowerInvariant())).Substring(0, 16), out isFirst))
			{
				// The one of before is still leaving when a new launcher takes its place.
				if (!isFirst && !args.Contains("--trocado"))
				{
					MessageBox.Show("O launcher do Crownfall já está aberto.", "Crownfall");
					return 0;
				}
				try
				{
					new Application().Run(new Launcher(root, args)._window);
				}
				catch (Exception e)
				{
					MessageBox.Show("O launcher não conseguiu abrir.\n\n" + e.Message, "Crownfall");
					return 1;
				}
			}
			return 0;
		}

		static Stream Inside(string name) { return Assembly.GetExecutingAssembly().GetManifestResourceStream(name); }

		T Find<T>(string name) where T : class { return (T)_window.FindName(name); }

		Launcher(string root, string[] args)
		{
			_args = args;
			_base = root;
			_installer = Open(Option(args, "fonte", Installer.Source));
			using (Stream xaml = Inside("Window.xaml"))
				_window = (Window)XamlReader.Load(xaml);
			_nick = Find<TextBox>("Nick"); _go = Find<Button>("Go"); _repair = Find<Button>("Repair"); _folder = Find<Button>("Folder"); _status = Find<TextBlock>("Status"); _which = Find<TextBlock>("Which");
			_news = Find<StackPanel>("News"); _road = Find<Grid>("Road"); _done = Find<Rectangle>("Done"); _nickRule = Find<TextBlock>("NickRule");
			BitmapImage picture = new BitmapImage();
			picture.BeginInit(); picture.StreamSource = Inside("fundo.jpg"); picture.CacheOption = BitmapCacheOption.OnLoad; picture.EndInit();
			Find<Image>("Picture").Source = picture;
			_window.Icon = BitmapFrame.Create(Inside("icone.ico"), BitmapCreateOptions.None, BitmapCacheOption.OnLoad);
			_window.Resources["Carved"] = Letters(root, "cinzel.ttf", "Cinzel");
			_window.Resources["Written"] = Letters(root, "alegreya.ttf", "Alegreya");
			_nick.Text = SavedNick();
			Find<Button>("Close").Click += (a, b) => _window.Close();
			Find<Button>("Small").Click += (a, b) => _window.WindowState = WindowState.Minimized;
			_window.MouseLeftButtonDown += (a, b) => { if (b.ButtonState == MouseButtonState.Pressed) _window.DragMove(); };
			_window.Closing += (a, b) => { _isLeaving = true; _stop.Cancel(); };
			_nick.TextChanged += (a, b) => TellNick(true);
			_nick.KeyDown += (a, b) => { if (b.Key == Key.Enter && _go.IsEnabled) Go(); };
			_go.Click += (a, b) => Go();
			_repair.Click += (a, b) => { if (_step == Step.Retry && !_isRepair) Play(); else Work(true); };
			_folder.Click += (a, b) => ChooseFolder();
			OpenAccounts();
			OpenFriends();
			if (Option(args, "tela", null) == "Friends") ShowFriends(true);
			ShowVersion();
			string photo = Option(args, "foto", null);
			if (photo != null)
			{
				_window.ShowInTaskbar = false; _window.ShowActivated = false;
				_window.WindowStartupLocation = WindowStartupLocation.Manual; _window.Left = -5000; _window.Top = 0;
				DispatcherTimer timer = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(double.Parse(Option(args, "espera", "2500"))) };
				timer.Tick += (a, b) => { timer.Stop(); Photograph(photo); _window.Close(); };
				_window.Loaded += (a, b) => timer.Start();
			}
			_window.Loaded += (a, b) => { Look(); Greet(); LookForFriends(); };
		}

		string FolderNote { get { return IoPath.Combine(_base, "pasta.txt"); } }

		/// The game in the chosen folder. With the disk of that folder away, the one of always.
		Installer Open(string source)
		{
			string chosen = null;
			try { chosen = File.ReadAllText(FolderNote, Encoding.UTF8).Trim(); }
			catch (IOException) { }
			catch (UnauthorizedAccessException) { }
			if (!string.IsNullOrEmpty(chosen))
				try { return new Installer(chosen, source); }
				catch (Exception e)
				{
					if (!(e is IOException || e is UnauthorizedAccessException || e is ArgumentException || e is NotSupportedException)) throw;
					_lost = chosen;
				}
			return new Installer(_base, source);
		}

		void KeepFolder(string root)
		{
			Directory.CreateDirectory(_base);
			File.WriteAllText(FolderNote, root, new UTF8Encoding(false));
			_lost = null;
		}

		void ChooseFolder()
		{
			string chosen = FolderPicker.Ask(new System.Windows.Interop.WindowInteropHelper(_window).Handle, "Onde o Crownfall deve ficar? O launcher cria a pasta Crownfall", IoPath.GetDirectoryName(_installer.Root));
			if (chosen == null) return;
			ChangeFolder(chosen);
		}

		async void ChangeFolder(string chosen)
		{
			Installer from = _installer, to = null;
			bool hadGame = from.Installed != null;
			string trouble = await Carry(hadGame ? "Mudando" : "Aguarde", tell =>
			{
				string root = from.RootIn(chosen);
				if (string.Equals(root, IoPath.GetFullPath(from.Root).TrimEnd('\\'), StringComparison.OrdinalIgnoreCase)) return;
				to = from.CopyTo(root, tell, _stop.Token);
				KeepFolder(root);
				from.Leave();
			});
			if (_isLeaving) return;
			if (trouble == null && to != null) _installer = to;
			Settle(trouble ?? (to == null ? "O jogo já está nessa pasta." : hadGame ? "Pronto. O jogo agora está em " + to.Root : null));
		}

		/// What can be done now, with this to tell. Null: the usual words of a game to install.
		void Settle(string status)
		{
			_isRepair = false;
			if (_installer.IsUpToDate()) Show(Step.Play, "Jogar", status ?? "Tudo atualizado.");
			else if (_installer.Installed == null && _installer.Latest != null) Show(Step.Install, "Instalar", status ?? InstallWords());
			else Show(Step.Retry, "Tentar de novo", status ?? "Falta atualizar o jogo.");
		}

		string InstallWords()
		{
			return (_lost == null ? "" : "Não achei a pasta " + _lost + ". ") + "O jogo vai ocupar " + Size(_installer.Latest.Files.Sum(f => f.Size)) + " em " + _installer.Root;
		}

		/// WPF only takes letters from a file.
		static FontFamily Letters(string root, string name, string family)
		{
			try
			{
				string folder = IoPath.Combine(root, "letras");
				string file = IoPath.Combine(folder, name);
				Directory.CreateDirectory(folder);
				using (Stream from = Inside(name))
					if (!File.Exists(file) || new FileInfo(file).Length != from.Length)
						using (FileStream to = File.Create(file))
							from.CopyTo(to);
				return new FontFamily(new Uri(folder + "\\"), "./#" + family);
			}
			catch (IOException) { return new FontFamily("Georgia"); }
			catch (UnauthorizedAccessException) { return new FontFamily("Georgia"); }
		}

		/// The game keeps it: it can be changed there too.
		static string SavedNick()
		{
			try
			{
				string options = File.ReadAllText(IoPath.Combine(Environment.GetEnvironmentVariable("APPDATA") ?? "", "rpg-acao", "options.cfg"), Encoding.UTF8);
				Match found = Regex.Match(options, "^nick=\"([^\"]*)\"", RegexOptions.Multiline);
				return found.Success ? Installer.CleanNick(found.Groups[1].Value) : "";
			}
			catch (IOException) { return ""; }
			catch (UnauthorizedAccessException) { return ""; }
		}

		bool TellNick(bool isTyping)
		{
			bool good = Installer.CleanNick(_nick.Text) != "";
			bool isEmpty = _nick.Text.Trim() == "";
			_nickRule.Text = good || (isTyping && isEmpty) ? "Aparece em cima do seu herói. De 1 a 16 letras ou números." : "O nick precisa ter pelo menos uma letra ou número.";
			_nickRule.Foreground = good || (isTyping && isEmpty) ? new SolidColorBrush(Color.FromRgb(0xC9, 0xC4, 0xBA)) : new SolidColorBrush(Color.FromRgb(0xFF, 0xB0, 0x7A));
			return good;
		}

		void ShowVersion()
		{
			_which.Text = _installer.Installed == null ? "Jogo não instalado" : "Versão " + _installer.Installed.Version;
			Manifest told = _installer.Latest ?? _installer.Installed;
			_news.Children.Clear();
			if (told == null) { Tell("As notícias chegam com a internet.", "Line"); return; }
			foreach (Tale tale in new[] { new Tale { Version = told.Version, Notes = told.Notes } }.Concat(told.Past))
			{
				Tell("Versão " + tale.Version, "Chapter");
				foreach (string line in tale.Notes) Tell("•  " + line, "Line");
			}
		}

		void Tell(string text, string style)
		{
			_news.Children.Add(new TextBlock { Text = text, Style = (Style)_window.FindResource(style) });
		}

		void Show(Step step, string button, string status)
		{
			_step = step;
			_go.Content = button.ToUpperInvariant();
			System.Windows.Automation.AutomationProperties.SetName(_go, button);
			TellDoor();
			_status.Text = status;
			_road.Visibility = step == Step.Working ? Visibility.Visible : Visibility.Hidden;
			// When an update fails, the version that is here still opens.
			_repair.Content = step == Step.Retry && !_isRepair ? "Jogar sem atualizar" : "Reparar o jogo";
			_repair.Visibility = step != Step.Working && step != Step.Looking && _installer.Installed != null && _installer.Latest != null && (step != Step.Retry || _isRepair || _installer.CanPlay()) ? Visibility.Visible : Visibility.Collapsed;
			_folder.Visibility = step != Step.Working && step != Step.Looking ? Visibility.Visible : Visibility.Collapsed;
			_folder.Content = _installer.Installed == null ? "Escolher a pasta" : "Mudar de pasta";
			_folder.ToolTip = _installer.Root;
			ShowVersion();
		}

		async void Look()
		{
			Show(Step.Looking, "Aguarde", "Procurando atualizações...");
			string trouble = null;
			try { await Task.Run(() => _installer.Check()); }
			catch (Trouble t) { trouble = t.Message; }
			if (_isLeaving) return;
			if (trouble == null && await ChangeLauncher()) return;
			if (trouble != null)
			{
				// Without the net, or with the versions out of the air, what is here still opens.
				if (_installer.CanPlay()) Show(Step.Play, "Jogar", trouble + " Dá para jogar com a versão que você tem.");
				else Show(Step.Retry, "Tentar de novo", trouble);
			}
			else if (_installer.IsUpToDate()) Show(Step.Play, "Jogar", "Tudo atualizado.");
			else if (_installer.Installed == null) Show(Step.Install, "Instalar", InstallWords());
			else Work(false);
		}

		void Go()
		{
			if (_step == Step.Install) Work(false);
			else if (_step == Step.Retry) { if (_installer.Latest == null) Look(); else Work(_isRepair); }
			else if (_step == Step.Play) Play();
		}

		void Play()
		{
			if (_accounts == null && !TellNick(false)) { _status.Text = "Escolha o seu nick para jogar."; _nick.Focus(); return; }
			if (_accounts != null && !_accounts.IsIn) { _status.Text = "Entre na sua conta para jogar."; return; }
			if (_installer.IsGameOpen()) { _status.Text = "O Crownfall já está aberto."; return; }
			try
			{
				_installer.Play(_accounts == null ? Installer.CleanNick(_nick.Text) : _accounts.Nick, _accounts).Dispose();
				_window.Close();
			}
			catch (System.ComponentModel.Win32Exception)
			{
				Show(Step.Play, "Jogar", "O Windows não deixou abrir o jogo. Se o antivírus o bloqueou, use \"Reparar o jogo\".");
			}
		}

		async void Work(bool deep)
		{
			_isRepair = deep;
			string trouble = await Carry(deep ? "Reparando" : _installer.Installed == null ? "Instalando" : "Atualizando", tell =>
			{
				if (_installer.IsGameOpen()) throw new Trouble("Feche o Crownfall para atualizar.");
				if (_lost != null) KeepFolder(_installer.Root);
				_installer.Update(deep, tell, _stop.Token);
			});
			if (_isLeaving) return;
			if (trouble != null) Show(Step.Retry, "Tentar de novo", trouble);
			else { Show(Step.Play, "Jogar", deep ? "Tudo conferido. O jogo está inteiro." : "Pronto. Bom jogo!"); _go.Focus(); }
		}

		/// Does a long work with the road of progress on. Returns what went wrong, or null.
		async Task<string> Carry(string button, Action<Action<string, long, long>> work)
		{
			Show(Step.Working, button, "Conferindo os arquivos...");
			_done.Width = 0;
			string trouble = null;
			Stopwatch clock = Stopwatch.StartNew();
			long told = -1000, speedAt = 0, speedFrom = 0;
			double speed = 0;
			Action<string, long, long> tell = (what, done, whole) =>
			{
				long now = clock.ElapsedMilliseconds;
				if (now - told < 100 && done != whole) return;
				told = now;
				if (what == "Baixando" && now - speedAt > 1000)
				{
					double latest = Math.Max(0, done - speedFrom) * 1000.0 / (now - speedAt);
					speed = speedFrom == 0 ? latest : speed * 0.7 + latest * 0.3;
					speedAt = now; speedFrom = done;
				}
				string text = whole == 0 ? what + "..." : what == "Baixando"
					? string.Format("Baixando {0} de {1}{2}", Size(done), Size(whole), speed > 0 ? "  ·  " + Size((long)speed) + "/s" + Left((whole - done) / speed) : "")
					: string.Format("{0}: {1}%", what, done * 100 / whole);
				double share = whole == 0 ? 1.0 : (double)done / whole;
				_window.Dispatcher.BeginInvoke((Action)(() => { if (_step != Step.Working) return; _status.Text = text; _done.Width = _road.ActualWidth * share; }));
			};
			try
			{
				await Task.Run(() => work(tell));
			}
			catch (OperationCanceledException) { trouble = "Parado."; }
			catch (Trouble t) { trouble = t.Message; }
			catch (IOException e) { trouble = "Não deu para gravar o jogo: " + e.Message; }
			catch (UnauthorizedAccessException) { trouble = "O Windows não deixou gravar na pasta do jogo."; }
			return trouble;
		}

		static string Left(double seconds)
		{
			if (seconds < 60) return "  ·  menos de 1 min";
			return seconds > 36000 ? "" : "  ·  " + Math.Ceiling(seconds / 60) + " min";
		}

		static string Size(long bytes)
		{
			return bytes >= 1073741824 ? string.Format("{0:0.0} GB", bytes / 1073741824.0) : bytes >= 1048576 ? string.Format("{0:0} MB", bytes / 1048576.0) : string.Format("{0:0} KB", bytes / 1024.0);
		}

		/// Puts the new launcher in the place of this one and opens it. Whatever goes wrong, this one goes on.
		async Task<bool> ChangeLauncher()
		{
			string me = Assembly.GetExecutingAssembly().Location, old = me + ".antigo";
			if (_args.Any(a => a.StartsWith("--foto="))) return false;
			try
			{
				if (File.Exists(old)) File.Delete(old);
				if (_args.Contains("--trocado")) return false;
				string fresh = await Task.Run(() => _installer.FetchLauncher(Own));
				if (fresh == null || _isLeaving) return false;
				File.Move(me, old);
				try { File.Move(fresh, me); }
				catch { File.Move(old, me); throw; }
				Process.Start(new ProcessStartInfo(me, string.Join(" ", _args.Concat(new[] { "--trocado" }).Select(a => "\"" + a.TrimEnd('\\') + "\""))) { UseShellExecute = false }).Dispose();
				_window.Close();
				return true;
			}
			catch (IOException) { }
			catch (WebException) { }
			catch (UnauthorizedAccessException) { }
			catch (System.ComponentModel.Win32Exception) { }
			return false;
		}

		void Photograph(string path)
		{
			FrameworkElement whole = Find<Grid>("Whole");
			RenderTargetBitmap map = new RenderTargetBitmap((int)(whole.ActualWidth * 1.5), (int)(whole.ActualHeight * 1.5), 144, 144, PixelFormats.Pbgra32);
			map.Render(whole);
			PngBitmapEncoder png = new PngBitmapEncoder();
			png.Frames.Add(BitmapFrame.Create(map));
			using (FileStream to = File.Create(path)) png.Save(to);
		}
	}
}
