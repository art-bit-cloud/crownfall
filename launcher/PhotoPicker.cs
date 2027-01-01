// The photo of the account: one of the heroes or a picture of the computer, moved and brought closer by the mouse, cut in a square.
using System;
using System.IO;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace Crownfall
{
	public class PhotoPicker
	{
		public const int Side = 256;
		const int MostPixels = 1600;
		const double Closest = 6.0;
		public static readonly string[] Heroes = { "warrior", "fighter", "ninja", "reaper", "necromancer", "algoz", "bellringer", "crow_mage" };

		readonly Canvas _frame;
		readonly Image _image = new Image { Stretch = Stretch.Fill };
		BitmapSource _picture;
		double _closer = 1.0;
		/// The point of the picture in the middle of the frame, from 0 to 1.
		Point _middle = new Point(0.5, 0.5);
		Point _held;

		public PhotoPicker(Canvas frame)
		{
			_frame = frame;
			_frame.Children.Add(_image);
			RenderOptions.SetBitmapScalingMode(_image, BitmapScalingMode.HighQuality);
			_frame.MouseLeftButtonDown += (a, b) => { _held = b.GetPosition(_frame); _frame.CaptureMouse(); b.Handled = true; };
			_frame.MouseLeftButtonUp += (a, b) => _frame.ReleaseMouseCapture();
			_frame.MouseMove += (a, b) =>
			{
				if (!_frame.IsMouseCaptured || _picture == null) return;
				Point now = b.GetPosition(_frame);
				_middle.Offset((_held.X - now.X) / _image.Width, (_held.Y - now.Y) / _image.Height);
				_held = now;
				Place();
			};
			_frame.MouseWheel += (a, b) => { _closer = Math.Max(1.0, Math.Min(Closest, _closer * (b.Delta > 0 ? 1.1 : 1 / 1.1))); Place(); b.Handled = true; };
		}

		public void Open(BitmapSource picture)
		{
			_picture = picture;
			_closer = 1.0;
			_middle = new Point(0.5, 0.5);
			_image.Source = picture;
			Place();
		}

		void Place()
		{
			if (_picture == null) return;
			double scale = _frame.Width / Math.Min(_picture.PixelWidth, _picture.PixelHeight) * _closer;
			_image.Width = _picture.PixelWidth * scale;
			_image.Height = _picture.PixelHeight * scale;
			// No empty edge inside the frame.
			double x = _frame.Width / 2 / _image.Width, y = _frame.Height / 2 / _image.Height;
			_middle = new Point(Math.Max(x, Math.Min(1 - x, _middle.X)), Math.Max(y, Math.Min(1 - y, _middle.Y)));
			Canvas.SetLeft(_image, _frame.Width / 2 - _middle.X * _image.Width);
			Canvas.SetTop(_image, _frame.Height / 2 - _middle.Y * _image.Height);
		}

		/// What is in the frame, as the JPEG that goes to the account.
		public byte[] Cut()
		{
			double scale = Side / _frame.Width;
			DrawingVisual drawn = new DrawingVisual();
			RenderOptions.SetBitmapScalingMode(drawn, BitmapScalingMode.HighQuality);
			using (DrawingContext to = drawn.RenderOpen())
			{
				to.DrawRectangle(new SolidColorBrush(Color.FromRgb(0x12, 0x10, 0x0E)), null, new Rect(0, 0, Side, Side));
				to.DrawImage(_picture, new Rect(Canvas.GetLeft(_image) * scale, Canvas.GetTop(_image) * scale, _image.Width * scale, _image.Height * scale));
			}
			RenderTargetBitmap map = new RenderTargetBitmap(Side, Side, 96, 96, PixelFormats.Pbgra32);
			map.Render(drawn);
			JpegBitmapEncoder jpeg = new JpegBitmapEncoder { QualityLevel = 90 };
			jpeg.Frames.Add(BitmapFrame.Create(map));
			using (MemoryStream held = new MemoryStream()) { jpeg.Save(held); return held.ToArray(); }
		}

		public static BitmapSource Read(Stream from)
		{
			BitmapImage picture = new BitmapImage();
			picture.BeginInit(); picture.StreamSource = from; picture.CacheOption = BitmapCacheOption.OnLoad; picture.EndInit();
			picture.Freeze();
			return picture;
		}

		/// Null when it is not a picture that Windows can read.
		public static BitmapSource Read(string path)
		{
			try
			{
				byte[] bytes = File.ReadAllBytes(path);
				BitmapFrame head = BitmapFrame.Create(new MemoryStream(bytes), BitmapCreateOptions.DelayCreation | BitmapCreateOptions.IgnoreColorProfile, BitmapCacheOption.None);
				int turn = TurnOf(head);
				BitmapImage picture = new BitmapImage();
				picture.BeginInit();
				picture.StreamSource = new MemoryStream(bytes);
				picture.CacheOption = BitmapCacheOption.OnLoad;
				picture.CreateOptions = BitmapCreateOptions.IgnoreColorProfile;
				// The photo of a phone is huge: only what the frame can show.
				if (head.PixelWidth >= head.PixelHeight && head.PixelWidth > MostPixels) picture.DecodePixelWidth = MostPixels;
				else if (head.PixelHeight > MostPixels) picture.DecodePixelHeight = MostPixels;
				picture.EndInit();
				BitmapSource found = turn == 0 ? (BitmapSource)picture : new TransformedBitmap(picture, new RotateTransform(turn));
				found.Freeze();
				return found;
			}
			catch (Exception e)
			{
				if (e is IOException || e is UnauthorizedAccessException || e is NotSupportedException || e is ArgumentException || e is InvalidOperationException || e is OverflowException || e is OutOfMemoryException || e is System.Runtime.InteropServices.COMException) return null;
				throw;
			}
		}

		/// A phone writes lying down and says in the file how to turn it.
		static int TurnOf(BitmapFrame head)
		{
			try
			{
				BitmapMetadata told = head.Metadata as BitmapMetadata;
				object way = told == null ? null : told.GetQuery("System.Photo.Orientation");
				return !(way is ushort) ? 0 : (ushort)way == 6 ? 90 : (ushort)way == 3 ? 180 : (ushort)way == 8 ? 270 : 0;
			}
			catch (NotSupportedException) { return 0; }
			catch (InvalidOperationException) { return 0; }
			catch (ArgumentException) { return 0; }
			catch (IOException) { return 0; }
		}
	}
}
