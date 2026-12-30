// The window of Windows to choose a folder, the same one of the Explorer. WPF does not bring it.
using System;
using System.Runtime.InteropServices;

namespace Crownfall
{
	public static class FolderPicker
	{
		const uint PickFolders = 0x20, OnlyDisk = 0x40, HasToExist = 0x800;
		const uint DiskPath = 0x80058000;

		[ComImport, Guid("DC1C5A9C-E88A-4dde-A5A1-60F82A20AEF7")]
		class Dialog { }

		// The order is the one of Windows (IFileDialog): what is not used only keeps the place.
		[ComImport, Guid("42f85136-db7e-439c-85f1-e4075d135fc8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
		interface IFileDialog
		{
			[PreserveSig] int Show(IntPtr owner);
			void SetFileTypes(uint count, IntPtr types);
			void SetFileTypeIndex(uint index);
			void GetFileTypeIndex(out uint index);
			void Advise(IntPtr events, out uint cookie);
			void Unadvise(uint cookie);
			void SetOptions(uint options);
			void GetOptions(out uint options);
			void SetDefaultFolder(IShellItem folder);
			void SetFolder(IShellItem folder);
			void GetFolder(out IShellItem folder);
			void GetCurrentSelection(out IShellItem item);
			void SetFileName([MarshalAs(UnmanagedType.LPWStr)] string name);
			void GetFileName([MarshalAs(UnmanagedType.LPWStr)] out string name);
			void SetTitle([MarshalAs(UnmanagedType.LPWStr)] string title);
			void SetOkButtonLabel([MarshalAs(UnmanagedType.LPWStr)] string text);
			void SetFileNameLabel([MarshalAs(UnmanagedType.LPWStr)] string text);
			void GetResult(out IShellItem item);
		}

		[ComImport, Guid("43826D1E-E718-42EE-BC55-A1E261C37BFE"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
		interface IShellItem
		{
			void BindToHandler(IntPtr context, ref Guid handler, ref Guid what, out IntPtr result);
			void GetParent(out IShellItem parent);
			void GetDisplayName(uint kind, [MarshalAs(UnmanagedType.LPWStr)] out string name);
		}

		[DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
		static extern void SHCreateItemFromParsingName(string path, IntPtr context, ref Guid what, out IShellItem item);

		/// Null when the person gives up.
		public static string Ask(IntPtr owner, string title, string start)
		{
			IFileDialog dialog = (IFileDialog)new Dialog();
			try
			{
				uint options;
				dialog.GetOptions(out options);
				dialog.SetOptions(options | PickFolders | OnlyDisk | HasToExist);
				dialog.SetTitle(title);
				try
				{
					Guid what = typeof(IShellItem).GUID;
					IShellItem folder;
					SHCreateItemFromParsingName(start, IntPtr.Zero, ref what, out folder);
					dialog.SetFolder(folder);
				}
				catch (Exception) { }
				if (dialog.Show(owner) != 0)
					return null;
				IShellItem chosen;
				dialog.GetResult(out chosen);
				string path;
				chosen.GetDisplayName(DiskPath, out path);
				return path;
			}
			finally { Marshal.FinalReleaseComObject(dialog); }
		}
	}
}
