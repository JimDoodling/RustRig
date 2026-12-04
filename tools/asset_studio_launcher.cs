// IRONROAD Asset Studio launcher: AssetStudio.exe beside the project folder opens the studio (no console window),
// and when it closes has Godot reimport anything that was changed so the game picks the edits up.
// Build: csc /target:winexe /win32icon:project\studio_icon.ico /reference:System.Windows.Forms.dll /out:AssetStudio.exe tools\asset_studio_launcher.cs
using System;
using System.Diagnostics;
using System.IO;
using System.Windows.Forms;

static class AssetStudioLauncher
{
    [STAThread]
    static void Main()
    {
        string root = AppDomain.CurrentDomain.BaseDirectory;
        string project = Path.Combine(root, "project");
        string godot = Path.Combine(root, "tools", "Godot_v4.4.1-stable_win64.exe");
        string godotConsole = Path.Combine(root, "tools", "Godot_v4.4.1-stable_win64_console.exe");
        if (!File.Exists(godot) || !File.Exists(Path.Combine(project, "project.godot")))
        {
            MessageBox.Show("AssetStudio.exe needs to sit in the IRONROAD folder, next to the 'project' and 'tools' folders.\n\nLooked for:\n" + godot + "\n" + project,
                "IRONROAD Asset Studio", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return;
        }
        var studio = Process.Start(new ProcessStartInfo(godot, "--path \"" + project + "\" res://scenes/studio.tscn --resolution 1600x900")
        {
            WorkingDirectory = project,
            UseShellExecute = false
        });
        studio.WaitForExit();
        // reimport what was edited, quietly, so the game uses the new art
        if (File.Exists(godotConsole))
        {
            var imp = Process.Start(new ProcessStartInfo(godotConsole, "--headless --path \"" + project + "\" --import")
            {
                WorkingDirectory = project,
                UseShellExecute = false,
                CreateNoWindow = true
            });
            imp.WaitForExit();
        }
    }
}
