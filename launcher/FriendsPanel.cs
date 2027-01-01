// The friends, on the other side of the scroll: who asks, who is in the game, and a nick to call.
using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Shapes;
using System.Windows.Threading;

namespace Crownfall
{
	public partial class Launcher
	{
		const int FriendsSeconds = 30;
		static readonly Dictionary<Place, string> Places = new Dictionary<Place, string> { { Place.Game, "Jogando" }, { Place.Launcher, "No launcher" }, { Place.Away, "Fora" } };
		static readonly Dictionary<Place, string> Lights = new Dictionary<Place, string> { { Place.Game, "#2F7D32" }, { Place.Launcher, "#B5730F" }, { Place.Away, "#7D6B4C" } };

		FriendList _friends;
		/// Nick and mark of the photo -> the photo. Null while it did not come.
		readonly Dictionary<string, BitmapSource> _faces = new Dictionary<string, BitmapSource>();
		bool _isCalling, _isLookingFriends;
		/// Who is about to leave the list, if the player says yes.
		string _dropping;
		string _drawn;

		void OpenFriends()
		{
			On("ToNews", () => ShowFriends(false)); On("ToFriends", () => ShowFriends(true));
			On("CallGo", CallFriend); OnEnter("CallNick", CallFriend);
			ShowFriends(false);
			DispatcherTimer timer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(FriendsSeconds) };
			timer.Tick += (a, b) => LookForFriends();
			if (_accounts == null) { Find<Button>("ToFriends").Visibility = Visibility.Collapsed; return; }
			timer.Start();
			_window.Closing += (a, b) => timer.Stop();
		}

		void ShowFriends(bool on)
		{
			Find<ScrollViewer>("NewsSide").Visibility = on ? Visibility.Collapsed : Visibility.Visible;
			Find<DockPanel>("FriendsSide").Visibility = on ? Visibility.Visible : Visibility.Collapsed;
			Find<Button>("ToNews").Opacity = on ? 0.55 : 1;
			Find<Button>("ToFriends").Opacity = on ? 1 : 0.55;
			if (on) DrawFriends();
		}

		/// Somebody came in or went out: nothing of one account stays for the next.
		void ForgetFriends()
		{
			_friends = null; _dropping = null;
			_faces.Clear();
			SayFriends("", false);
			DrawFriends();
			LookForFriends();
		}

		/// Only with the window open: before that, what comes back has no thread of the window to come back to.
		async void LookForFriends()
		{
			if (!_window.IsLoaded || _isLookingFriends || _isLeaving || _accounts == null || !_accounts.IsIn) return;
			_isLookingFriends = true;
			string nick = _accounts.Nick, trouble = null;
			FriendList found = null;
			try { found = await Task.Run(() => _accounts.Friends()); }
			catch (Trouble t) { trouble = t.Message; }
			_isLookingFriends = false;
			if (_isLeaving) return;
			if (!_accounts.IsIn) { if (_page == "Signed" && !_isAsking) { Turn("Enter"); Say("Enter", trouble, true); } return; }
			if (_accounts.Nick != nick) { LookForFriends(); return; }
			if (found == null)
			{
				if (_friends == null) SayFriends(trouble, true);
				return;
			}
			if (_friends == null) SayFriends("", false);
			_friends = found;
			DrawFriends();
			foreach (Friend one in found.Friends.Concat(found.Asking).Where(f => f.Mark != null && !_faces.ContainsKey(f.Nick + f.Mark)).ToList())
			{
				byte[] photo = null;
				try { photo = await Task.Run(() => _accounts.FriendPhoto(one.Nick)); }
				catch (Trouble) { }
				if (_isLeaving || _friends != found) return;
				if (photo != null) _faces[one.Nick + one.Mark] = Picture(photo);
				DrawFriends();
			}
		}

		void SayFriends(string text, bool isBad)
		{
			TextBlock said = Find<TextBlock>("FriendsSays");
			said.Text = text;
			said.Foreground = isBad ? Paint("#7E1D12") : Paint("#4A3418");
			said.Visibility = text == "" ? Visibility.Collapsed : Visibility.Visible;
		}

		async void CallFriend()
		{
			string nick = Installer.CleanNick(Find<TextBox>("CallNick").Text);
			if (nick == "") { SayFriends("Escreva o nick do seu amigo.", true); return; }
			bool already = false;
			if (await DoFriend(() => already = _accounts.AskFriend(nick), () => already ? nick + " agora é seu amigo." : "Pedido enviado para " + nick + ".")) Find<TextBox>("CallNick").Clear();
		}

		/// True when it went well. The list is asked again in any case: what failed may be because it is old.
		async Task<bool> DoFriend(Action work, Func<string> good)
		{
			if (_isCalling || _accounts == null || !_accounts.IsIn) return false;
			_isCalling = true;
			Find<DockPanel>("FriendsSide").IsEnabled = false;
			string nick = _accounts.Nick, trouble = null;
			try { await Task.Run(work); }
			catch (Trouble t) { trouble = t.Message; }
			_isCalling = false;
			Find<DockPanel>("FriendsSide").IsEnabled = true;
			if (_isLeaving || _accounts.IsIn && _accounts.Nick != nick) return false;
			if (!_accounts.IsIn) { Turn("Enter"); Say("Enter", trouble, true); return false; }
			_dropping = null;
			SayFriends(trouble ?? good(), trouble != null);
			LookForFriends();
			return trouble == null;
		}

		static Brush Paint(string color) { return (Brush)new BrushConverter().ConvertFromString(color); }

		void DrawFriends()
		{
			bool isIn = _accounts != null && _accounts.IsIn;
			Find<Grid>("Call").Visibility = isIn ? Visibility.Visible : Visibility.Collapsed;
			int asking = _friends == null ? 0 : _friends.Asking.Count;
			Find<Button>("ToFriends").Content = asking == 0 ? "Amigos" : "Amigos (" + asking + ")";
			// Drawn again only when something changed: the button under the mouse stays where it is.
			string now = isIn + "|" + _dropping + "|" + (_friends == null ? "" : string.Join(";", _friends.Friends.Concat(_friends.Asking).Select(f => f.Nick + f.Mark + f.Place + (f.Hero == null ? "" : f.Hero.Class + f.Hero.Level) + _faces.ContainsKey(f.Nick + f.Mark))) + "|" + string.Join(";", _friends.Sent) + "|" + asking);
			if (now == _drawn) return;
			_drawn = now;
			StackPanel list = Find<StackPanel>("Friends");
			list.Children.Clear();
			if (!isIn) { list.Children.Add(Words("Entre na sua conta para ver os seus amigos.")); return; }
			if (_friends == null) { list.Children.Add(Words("Procurando os seus amigos...")); return; }
			foreach (Friend one in _friends.Asking)
			{
				Friend who = one;
				StackPanel answers = new StackPanel { Orientation = Orientation.Horizontal };
				answers.Children.Add(Act("Aceitar", who.Nick, () => { var _ = DoFriend(() => _accounts.AcceptFriend(who.Nick), () => who.Nick + " agora é seu amigo."); }));
				answers.Children.Add(Act("Recusar", who.Nick, () => { var _ = DoFriend(() => _accounts.DropFriend(who.Nick), () => "Pedido recusado."); }));
				list.Children.Add(Row(who, "Quer ser seu amigo", "#6B1F17", answers, null));
			}
			foreach (Friend one in _friends.Friends.OrderBy(f => f.Place))
			{
				Friend who = one;
				StackPanel answers = null;
				if (_dropping == who.Nick)
				{
					answers = new StackPanel { Orientation = Orientation.Horizontal };
					answers.Children.Add(Act("Tirar", who.Nick, () => { var _ = DoFriend(() => _accounts.DropFriend(who.Nick), () => who.Nick + " saiu da sua lista."); }));
					answers.Children.Add(Act("Deixar", who.Nick, () => { _dropping = null; DrawFriends(); }));
				}
				list.Children.Add(Row(who, Places[who.Place], Lights[who.Place], answers, () => { _dropping = who.Nick; DrawFriends(); }));
			}
			if (_friends.Friends.Count + _friends.Asking.Count + _friends.Sent.Count == 0) list.Children.Add(Words("Ninguém por aqui ainda. Escreva o nick de um amigo e chame."));
			if (_friends.Sent.Count == 0) return;
			list.Children.Add(new TextBlock { Style = (Style)_window.FindResource("Chapter"), Text = "Sem resposta", Margin = new Thickness(0, 6, 0, 2) });
			foreach (string one in _friends.Sent)
			{
				string nick = one;
				DockPanel row = new DockPanel();
				Button undo = Act("Cancelar", nick, () => { var _ = DoFriend(() => _accounts.DropFriend(nick), () => "Pedido cancelado."); });
				undo.Margin = new Thickness(6, 0, 0, 0);
				DockPanel.SetDock(undo, Dock.Right);
				row.Children.Add(undo);
				row.Children.Add(new TextBlock { Text = nick, Foreground = Paint("#2C1E12"), FontSize = 15, TextTrimming = TextTrimming.CharacterEllipsis, VerticalAlignment = VerticalAlignment.Center });
				list.Children.Add(row);
			}
		}

		TextBlock Words(string text) { return new TextBlock { Style = (Style)_window.FindResource("Line"), Text = text }; }

		Button Act(string text, string nick, Action act)
		{
			Button made = new Button { Style = (Style)_window.FindResource("Quiet"), Content = text, Foreground = Paint("#6B1F17"), FontSize = 14, Margin = new Thickness(0, 0, 12, 0) };
			AutomationProperties.SetName(made, text + " " + nick);
			made.Click += (a, b) => act();
			return made;
		}

		UIElement Row(Friend who, string place, string light, UIElement answers, Action drop)
		{
			DockPanel row = new DockPanel { Margin = new Thickness(0, 0, 0, 9) };
			Grid face = new Grid { Width = 44, Height = 44, Margin = new Thickness(0, 0, 9, 0), VerticalAlignment = VerticalAlignment.Top };
			face.Children.Add(new Ellipse { Fill = Paint("#1A0F0B"), Stroke = Paint("#7C5623"), StrokeThickness = 2 });
			BitmapSource photo;
			if (_faces.TryGetValue(who.Nick + who.Mark, out photo) && photo != null)
				face.Children.Add(new Ellipse { Margin = new Thickness(2), Fill = new ImageBrush(photo) { Stretch = Stretch.UniformToFill } });
			else
				face.Children.Add(new TextBlock { Text = who.Nick.Substring(0, 1).ToUpperInvariant(), FontFamily = (FontFamily)_window.Resources["Carved"], FontSize = 20, Foreground = Paint("#E6C67F"), HorizontalAlignment = HorizontalAlignment.Center, VerticalAlignment = VerticalAlignment.Center });
			if (drop != null) face.Children.Add(new Ellipse { Width = 13, Height = 13, Fill = Paint(light), Stroke = Paint("#DCC592"), StrokeThickness = 2, HorizontalAlignment = HorizontalAlignment.Right, VerticalAlignment = VerticalAlignment.Bottom });
			row.Children.Add(face);
			if (drop != null && answers == null)
			{
				Button away = Act("×", who.Nick, drop);
				away.FontSize = 18; away.Margin = new Thickness(4, 0, 0, 0); away.Opacity = 0.7; away.Width = 20; away.VerticalAlignment = VerticalAlignment.Top; away.ToolTip = "Tirar da lista de amigos";
				AutomationProperties.SetName(away, "Tirar " + who.Nick + " da lista de amigos");
				DockPanel.SetDock(away, Dock.Right);
				row.Children.Add(away);
			}
			StackPanel words = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
			words.Children.Add(new TextBlock { Text = who.Nick, FontSize = 16, FontWeight = FontWeights.Bold, Foreground = Paint("#2C1E12"), TextTrimming = TextTrimming.CharacterEllipsis, ToolTip = who.Nick });
			if (who.Hero != null) words.Children.Add(new TextBlock { Text = "Nível " + who.Hero.Level + ", " + who.Hero.Class, ToolTip = who.Hero.Class, FontSize = 14, Foreground = Paint("#4A3418"), TextTrimming = TextTrimming.CharacterEllipsis });
			words.Children.Add(answers ?? new TextBlock { Text = place, FontSize = 14, FontWeight = FontWeights.Bold, Foreground = Paint(light == "#B5730F" ? "#7A4A05" : light == "#7D6B4C" ? "#5E4D30" : "#1E5A22") });
			row.Children.Add(words);
			return row;
		}
	}
}
