// "RustRig Helper.exe": starts the helper's own game, as "Play as helper.bat" does, as a program that can be
// pinned to the taskbar. It runs RustRig-New.exe from its own folder with "-- --helper".
// Built by build_windows.ps1 with the C# compiler that comes with Windows (.NET Framework 4).
using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

static class HelperLauncher {
	[STAThread]
	static void Main() {
		string here = AppDomain.CurrentDomain.BaseDirectory;
		string game = Path.Combine(here, "RustRig-New.exe");
		if (!File.Exists(game)) {
			MessageBox.Show("RustRig-New.exe was not found beside this program, in\n" + here, "RustRig Helper");
			return;
		}
		ProcessStartInfo start = new ProcessStartInfo(game, "-- --helper");
		start.WorkingDirectory = here;
		start.UseShellExecute = false;
		Process.Start(start);
	}
}
