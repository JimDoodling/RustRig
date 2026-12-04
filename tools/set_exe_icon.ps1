# Replace the icon of a Windows .exe (used on a copy of the Godot export template, before the game is packed into it,
# because rewriting resources drops data appended after the PE image). No external tools: Win32 resource API.
#   powershell -ExecutionPolicy Bypass -File tools\set_exe_icon.ps1 -Exe <path.exe> -Ico <path.ico> [-ListOnly]
param([Parameter(Mandatory)][string]$Exe, [string]$Ico, [switch]$ListOnly)
$ErrorActionPreference = "Stop"
Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class ExeIcon {
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern IntPtr LoadLibraryEx(string f, IntPtr h, uint flags);
    [DllImport("kernel32.dll")] static extern bool FreeLibrary(IntPtr h);
    delegate bool EnumNameProc(IntPtr h, IntPtr type, IntPtr name, IntPtr p);
    delegate bool EnumLangProc(IntPtr h, IntPtr type, IntPtr name, ushort lang, IntPtr p);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode)] static extern bool EnumResourceNames(IntPtr h, IntPtr type, EnumNameProc cb, IntPtr p);
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode)] static extern bool EnumResourceLanguages(IntPtr h, IntPtr type, IntPtr name, EnumLangProc cb, IntPtr p);
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern IntPtr BeginUpdateResource(string f, bool del);
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern bool UpdateResource(IntPtr h, IntPtr type, IntPtr name, ushort lang, byte[] data, uint size);
    [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern bool UpdateResource(IntPtr h, IntPtr type, string name, ushort lang, byte[] data, uint size);
    [DllImport("kernel32.dll", SetLastError=true)] static extern bool EndUpdateResource(IntPtr h, bool discard);
    const int RT_ICON = 3, RT_GROUP_ICON = 14;
    static string Name(IntPtr n) { return ((long)n >> 16) == 0 ? "#" + (long)n : Marshal.PtrToStringUni(n); }
    // "type|name|lang" for every icon and icon group resource
    public static List<string> List(string exe) {
        var outl = new List<string>();
        IntPtr m = LoadLibraryEx(exe, IntPtr.Zero, 0x2);
        if (m == IntPtr.Zero) throw new Exception("cannot open " + exe);
        foreach (int t in new[] { RT_GROUP_ICON, RT_ICON }) {
            EnumResourceNames(m, (IntPtr)t, (h, ty, n, p) => {
                EnumResourceLanguages(h, ty, n, (h2, ty2, n2, lang, p2) => { outl.Add(t + "|" + Name(n2) + "|" + lang); return true; }, IntPtr.Zero);
                return true; }, IntPtr.Zero);
        }
        FreeLibrary(m);
        return outl;
    }
    static IntPtr Id(string n) { return (IntPtr)int.Parse(n.Substring(1)); }
    // replace every icon group and icon with the images of an .ico file (the first group keeps its name and language)
    public static void Set(string exe, byte[] ico) {
        var existing = List(exe);
        string group = null; ushort lang = 0;
        foreach (var e in existing) { var f = e.Split('|'); if (f[0] == "14") { group = f[1]; lang = ushort.Parse(f[2]); break; } }
        if (group == null) throw new Exception("no icon group in " + exe);
        int count = BitConverter.ToUInt16(ico, 4);
        IntPtr u = BeginUpdateResource(exe, false);
        if (u == IntPtr.Zero) throw new Exception("BeginUpdateResource failed: " + Marshal.GetLastWin32Error());
        foreach (var e in existing) {   // drop the old images and groups
            var f = e.Split('|');
            IntPtr type = (IntPtr)int.Parse(f[0]);
            bool ok = f[1].StartsWith("#") ? UpdateResource(u, type, Id(f[1]), ushort.Parse(f[2]), null, 0) : UpdateResource(u, type, f[1], ushort.Parse(f[2]), null, 0);
            if (!ok) throw new Exception("delete " + e + " failed: " + Marshal.GetLastWin32Error());
        }
        var grp = new byte[6 + 14 * count];
        Array.Copy(ico, 0, grp, 0, 6);
        for (int i = 0; i < count; i++) {
            int d = 6 + 16 * i;
            int size = BitConverter.ToInt32(ico, d + 8), off = BitConverter.ToInt32(ico, d + 12);
            var img = new byte[size]; Array.Copy(ico, off, img, 0, size);
            if (!UpdateResource(u, (IntPtr)RT_ICON, (IntPtr)(i + 1), lang, img, (uint)size)) throw new Exception("icon " + i + " failed: " + Marshal.GetLastWin32Error());
            Array.Copy(ico, d, grp, 6 + 14 * i, 12);                    // width .. bytes in resource
            BitConverter.GetBytes((ushort)(i + 1)).CopyTo(grp, 6 + 14 * i + 12);   // resource id instead of file offset
        }
        bool gok = group.StartsWith("#") ? UpdateResource(u, (IntPtr)RT_GROUP_ICON, Id(group), lang, grp, (uint)grp.Length) : UpdateResource(u, (IntPtr)RT_GROUP_ICON, group, lang, grp, (uint)grp.Length);
        if (!gok) throw new Exception("group failed: " + Marshal.GetLastWin32Error());
        if (!EndUpdateResource(u, false)) throw new Exception("EndUpdateResource failed: " + Marshal.GetLastWin32Error());
    }
}
"@
if ($ListOnly) { [ExeIcon]::List((Resolve-Path $Exe)) ; return }
[ExeIcon]::Set((Resolve-Path $Exe).Path, [IO.File]::ReadAllBytes((Resolve-Path $Ico).Path))
"icon set: " + ([ExeIcon]::List((Resolve-Path $Exe).Path) -join "  ")
