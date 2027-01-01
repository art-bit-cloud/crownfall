// The left side of the window: coming in, making an account, a lost password, and who is playing.
using System;
using System.IO;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace Crownfall
{
	public partial class Launcher
	{
		static readonly string[] Pages = { "Enter", "Create", "Recover", "Code", "Signed", "Guest" };
		/// Null while this launcher does not know where the accounts are: then it only asks for the nick.
		Accounts _accounts;
		PhotoPicker _picker;
		byte[] _newPhoto;
		string _page;
		/// The account whose friends are on the scroll.
		string _friendsOf;
		bool _isAsking;

		void OpenAccounts()
		{
			string address = Option(_args, "contas", null), seal = Option(_args, "selo", null);
			if (address == null)
				using (Stream note = Inside("contas.txt"))
					if (note != null)
					{
						string[] words = new StreamReader(note, Encoding.UTF8).ReadToEnd().Split((char[])null, StringSplitOptions.RemoveEmptyEntries);
						address = words.ElementAtOrDefault(0); seal = words.ElementAtOrDefault(1);
					}
			if (address != null) _accounts = new Accounts(_base, address, seal);

			_picker = new PhotoPicker(Find<Canvas>("Cut"));
			foreach (string hero in PhotoPicker.Heroes)
			{
				BitmapSource face;
				using (Stream from = Inside(hero + ".png")) face = PhotoPicker.Read(from);
				Button pick = new Button { Style = (Style)_window.FindResource("Face"), Content = new Image { Source = face }, Margin = new Thickness(0, 0, 6, 6) };
				pick.Click += (a, b) => { Find<TextBlock>("PhotoSays").Text = ""; _picker.Open(face); };
				Find<WrapPanel>("Faces").Children.Add(pick);
			}
			using (Stream from = Inside(PhotoPicker.Heroes[0] + ".png")) _picker.Open(PhotoPicker.Read(from));
			_newPhoto = _picker.Cut();
			Find<Image>("CreatePhoto").Source = Picture(_newPhoto);

			On("EnterGo", ComeIn); On("CreateGo", MakeAccount); On("RecoverGo", RecoverAccount);
			On("ToCreate", () => Turn("Create")); On("ToRecover", () => { Find<TextBox>("RecoverNick").Text = Find<TextBox>("EnterNick").Text; Turn("Recover"); });
			On("CreateBack", () => Turn("Enter")); On("RecoverBack", () => Turn("Enter"));
			On("CreateFace", () => ShowPhoto(true)); On("SignedFace", () => ShowPhoto(true)); On("PhotoBack", () => ShowPhoto(false));
			On("PhotoFile", PickFile); On("PhotoGo", TakePhoto);
			On("CodeCopy", () => { try { Clipboard.SetText(Find<TextBox>("Code").Text); Say("Code", "Copiado.", false); } catch (System.Runtime.InteropServices.COMException) { Say("Code", "Não deu para copiar. Anote à mão.", true); } });
			On("CodeGo", () => Turn("Signed"));
			On("SignedOut", async () => { if (_isAsking) return; Accounts from = _accounts; await Ask("Signed", "Saindo...", from.Leave); Turn("Enter"); });
			OnEnter("EnterNick", ComeIn); OnEnter("EnterPassword", ComeIn); OnEnter("CreatePassword", MakeAccount); OnEnter("CreateAgain", MakeAccount); OnEnter("RecoverPassword", RecoverAccount);
			_window.PreviewKeyDown += (a, b) => { if (b.Key == Key.Escape && Find<Grid>("PhotoCard").Visibility == Visibility.Visible) { ShowPhoto(false); b.Handled = true; } };
			Turn(_accounts == null ? "Guest" : _accounts.IsIn ? "Signed" : "Enter");
			string shown = Option(_args, "tela", null);
			if (shown == "Photo") ShowPhoto(true);
			else if (Pages.Contains(shown)) Turn(shown);
		}

		void On(string button, Action act) { Find<Button>(button).Click += (a, b) => act(); }

		void OnEnter(string field, Action act)
		{
			((UIElement)_window.FindName(field)).KeyDown += (a, b) => { if (b.Key == Key.Enter) { act(); b.Handled = true; } };
		}

		static BitmapSource Picture(byte[] jpeg)
		{
			try { return PhotoPicker.Read(new MemoryStream(jpeg)); }
			catch (NotSupportedException) { return null; }
			catch (IOException) { return null; }
		}

		void Turn(string page)
		{
			string nick = _accounts == null ? null : _accounts.Nick;
			bool isOther = nick != _friendsOf;
			_friendsOf = nick;
			_page = page;
			Find<Grid>("Banner").Height = page == "Create" ? 492 : 456;
			foreach (string one in Pages) Find<FrameworkElement>(one + "Page").Visibility = one == page ? Visibility.Visible : Visibility.Collapsed;
			foreach (string one in Pages) Say(one, "", false);
			foreach (string field in new[] { "EnterPassword", "CreatePassword", "CreateAgain", "RecoverPassword" }) Find<PasswordBox>(field).Clear();
			if (page != "Code") Find<TextBox>("Code").Text = "";
			if (page == "Signed" && _accounts != null && _accounts.IsIn)
			{
				Find<TextBlock>("SignedNick").Text = _accounts.Nick;
				Hero hero = _accounts.Hero;
				Find<TextBlock>("SignedClass").Text = hero == null ? "" : hero.Class;
				Find<StackPanel>("SignedHero").Visibility = hero == null ? Visibility.Collapsed : Visibility.Visible;
				if (hero != null)
				{
					Find<TextBlock>("SignedLevel").Text = hero.Level.ToString();
					Find<TextBlock>("SignedGold").Text = hero.Gold.ToString("N0", System.Globalization.CultureInfo.GetCultureInfo("pt-BR"));
					Find<TextBlock>("SignedKings").Text = hero.Fallen + " de " + Hero.Kings;
					Find<ScaleTransform>("SignedXp").ScaleX = hero.Share;
				}
				Find<Image>("SignedPhoto").Source = _accounts.Photo == null ? null : Picture(_accounts.Photo);
			}
			TellDoor();
			if (isOther) ForgetFriends();
		}

		void Say(string page, string text, bool isBad)
		{
			TextBlock said = Find<TextBlock>(page + "Says");
			said.Text = text;
			said.Foreground = (Brush)_window.FindResource(isBad ? "Bad" : "Faint");
		}

		/// Without an account nobody goes through the gate; installing and updating do not need one.
		void TellDoor()
		{
			bool closed = _step == Step.Play && _accounts != null && (!_accounts.IsIn || _page == "Code");
			_go.IsEnabled = _step != Step.Looking && _step != Step.Working && !closed;
			_go.ToolTip = closed ? "Entre na sua conta para jogar" : null;
		}

		/// True when it went well.
		async Task<bool> Ask(string page, string meanwhile, Action work)
		{
			if (_isAsking) return false;
			_isAsking = true;
			FrameworkElement side = Find<FrameworkElement>(page + "Page");
			side.IsEnabled = false;
			Say(page, meanwhile, false);
			string trouble = null;
			try { await Task.Run(work); }
			catch (Trouble t) { trouble = t.Message; }
			_isAsking = false;
			side.IsEnabled = true;
			if (_isLeaving) return false;
			Say(page, trouble ?? "", trouble != null);
			return trouble == null;
		}

		async void ComeIn()
		{
			string nick = Installer.CleanNick(Find<TextBox>("EnterNick").Text), password = Find<PasswordBox>("EnterPassword").Password;
			if (nick == "" || password == "") { Say("Enter", "Escreva o nick e a senha.", true); return; }
			if (await Ask("Enter", "Abrindo os portões...", () => _accounts.Enter(nick, password))) { Turn("Signed"); _go.Focus(); }
			else if (_accounts.IsIn) Turn("Signed");
		}

		async void MakeAccount()
		{
			string written = Find<TextBox>("CreateNick").Text.Trim(), nick = Installer.CleanNick(written), password = Find<PasswordBox>("CreatePassword").Password;
			if (nick == "" || nick != written) { Say("Create", "O nick só pode ter letras, números, espaço, - e _.", true); return; }
			if (password.Length < 6) { Say("Create", "A senha precisa ter pelo menos 6 letras ou números.", true); return; }
			if (password != Find<PasswordBox>("CreateAgain").Password) { Say("Create", "As duas senhas estão diferentes.", true); return; }
			string code = null;
			if (await Ask("Create", "Escrevendo o seu nome no livro...", () => code = _accounts.Create(nick, password, _newPhoto))) ShowCode(code);
		}

		async void RecoverAccount()
		{
			string nick = Installer.CleanNick(Find<TextBox>("RecoverNick").Text), code = Find<TextBox>("RecoverCode").Text, password = Find<PasswordBox>("RecoverPassword").Password;
			if (nick == "" || code.Trim() == "") { Say("Recover", "Escreva o nick e o código.", true); return; }
			if (password.Length < 6) { Say("Recover", "A senha precisa ter pelo menos 6 letras ou números.", true); return; }
			string next = null;
			if (await Ask("Recover", "Conferindo o código...", () => next = _accounts.Recover(nick, code, password))) ShowCode(next);
		}

		void ShowCode(string code)
		{
			Turn("Code");
			Find<TextBox>("Code").Text = code;
		}

		/// Somebody may have changed the photo, or the password, on another computer.
		async void Greet()
		{
			if (_accounts == null || !_accounts.IsIn) return;
			string trouble = null;
			try { await Task.Run(() => _accounts.Refresh()); }
			catch (Trouble t) { trouble = t.Message; }
			if (_isLeaving || _page != "Signed") return;
			if (!_accounts.IsIn) { Turn("Enter"); Say("Enter", trouble, true); }
			else { Turn("Signed"); if (trouble != null) Say("Signed", "O servidor das contas não respondeu.", true); }
		}

		void ShowPhoto(bool on)
		{
			Find<Grid>("PhotoCard").Visibility = on ? Visibility.Visible : Visibility.Collapsed;
			Find<TextBlock>("PhotoSays").Text = "";
			if (on) Find<Button>("PhotoFile").Focus();
		}

		void PickFile()
		{
			Microsoft.Win32.OpenFileDialog ask = new Microsoft.Win32.OpenFileDialog { Title = "Escolha a sua foto", Filter = "Imagens|*.jpg;*.jpeg;*.png;*.bmp;*.gif;*.webp;*.tif;*.tiff" };
			if (ask.ShowDialog(_window) != true) return;
			BitmapSource picture = PhotoPicker.Read(ask.FileName);
			Find<TextBlock>("PhotoSays").Text = picture == null ? "Não consegui abrir essa imagem. Tente outra." : "";
			if (picture != null) _picker.Open(picture);
		}

		async void TakePhoto()
		{
			if (_isAsking) return;
			byte[] cut = _picker.Cut();
			ShowPhoto(false);
			if (_page != "Signed") { _newPhoto = cut; Find<Image>("CreatePhoto").Source = Picture(cut); return; }
			if (await Ask("Signed", "Trocando a foto...", () => _accounts.ChangePhoto(cut))) { Turn("Signed"); Say("Signed", "Foto trocada.", false); }
			else if (!_accounts.IsIn) Turn("Enter");
		}
	}
}
