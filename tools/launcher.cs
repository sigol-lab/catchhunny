// Windows x64, .NET Framework. The exact portable ZIP is a managed resource.
// The program never changes the registry, firewall, startup list, or saved farm.
using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Security.Cryptography;
using System.Windows.Forms;

[assembly: AssemblyTitle("Catch hunny")]
[assembly: AssemblyProduct("Catch hunny")]
[assembly: AssemblyCompany("sigol-lab")]

internal static class Launcher
{
    const string Title = "Catch hunny";
    static string Hash(Stream data)
    {
        using (var digest = SHA256.Create())
            return BitConverter.ToString(digest.ComputeHash(data)).Replace("-", "").ToLowerInvariant();
    }

    static void Extract(string output, ProgressBar progress)
    {
        if (Directory.Exists(output) || File.Exists(output))
            throw new IOException("이미 사용 중인 폴더입니다.");
        string root = Path.GetFullPath(output) + Path.DirectorySeparatorChar;
        string prefix = Build.Folder + "/";
        using (var bytes = Assembly.GetExecutingAssembly().GetManifestResourceStream("Windows.zip"))
        {
            if (bytes == null || Hash(bytes) != Build.Digest)
                throw new InvalidDataException("게임 파일을 확인할 수 없습니다. 릴리즈 파일을 다시 받아 주세요.");
            bytes.Position = 0;
            using (var zip = new ZipArchive(bytes, ZipArchiveMode.Read))
            {
                if (progress != null) progress.Maximum = zip.Entries.Count;
                foreach (var entry in zip.Entries)
                {
                    if (!entry.FullName.StartsWith(prefix, StringComparison.Ordinal))
                        throw new InvalidDataException(entry.FullName);
                    string path = Path.GetFullPath(Path.Combine(root, entry.FullName.Substring(prefix.Length)));
                    if (!path.StartsWith(root, StringComparison.OrdinalIgnoreCase))
                        throw new InvalidDataException(entry.FullName);
                    Directory.CreateDirectory(Path.GetDirectoryName(path));
                    entry.ExtractToFile(path, false);
                    if (progress != null)
                    {
                        ++progress.Value;
                        progress.Refresh();
                        Application.DoEvents();
                    }
                }
            }
        }
        if (!Ready(output)) throw new InvalidDataException("게임 구성 파일이 빠졌습니다.");
    }

    static bool Ready(string path)
    {
        foreach (string file in new[] {"Godot.exe", "project.godot", "yard.gd", @"runtime\python.exe", @"net\room.py"})
            if (!File.Exists(Path.Combine(path, file))) return false;
        return true;
    }

    static string Prepare()
    {
        string folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
            Title, "Versions", Build.Folder + "-" + Build.Digest.Substring(0, 12));
        if (Ready(folder)) return folder;
        string stage = folder + "-new-" + Guid.NewGuid().ToString("N");
        using (var window = new Form())
        {
            window.Text = Title;
            window.ClientSize = new Size(432, 106);
            window.BackColor = Color.FromArgb(255, 249, 230);
            window.StartPosition = FormStartPosition.CenterScreen;
            window.FormBorderStyle = FormBorderStyle.FixedDialog;
            window.ControlBox = false;
            window.Controls.Add(new Label {
                Text = "두 사람의 작업장을 준비하는 중이에요.",
                AutoSize = true, Location = new Point(24, 21),
                Font = new Font("Malgun Gothic", 12, FontStyle.Bold),
                ForeColor = Color.FromArgb(32, 105, 94)
            });
            var meter = new ProgressBar {Location = new Point(24, 64), Size = new Size(384, 17)};
            window.Controls.Add(meter);
            window.Show();
            window.Refresh();
            Extract(stage, meter);
            // Only publish a complete directory. A concurrent launch can win the race.
            try { Directory.Move(stage, folder); }
            catch (IOException) { if (!Ready(folder)) return stage; }
        }
        return folder;
    }

    [STAThread]
    static int Main(string[] args)
    {
        bool extract = args.Length == 2 && args[0] == "--extract-only";
        try
        {
            if (extract)
            {
                Extract(args[1], null);
                return 0;
            }
            if (args.Length != 0) return 2;
            Application.EnableVisualStyles();
            string folder = Prepare();
#if SOLO
            const string options = "--path . -- --solo";
#elif DUO
            const string options = "--path . -- --duo-practice";
#else
            const string options = "--path .";
#endif
            var game = new ProcessStartInfo(Path.Combine(folder, "Godot.exe"), options);
            game.WorkingDirectory = folder;
            game.UseShellExecute = false;
            Process.Start(game);
            return 0;
        }
        catch (Exception error)
        {
            if (!extract) MessageBox.Show(error.Message, Title, MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }
    }
}
