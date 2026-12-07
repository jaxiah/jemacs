[CmdletBinding()]
param([string]$EmacsBin)

$ErrorActionPreference = 'Stop'

$candidates = if ($EmacsBin) {
    (Resolve-Path -LiteralPath $EmacsBin).ProviderPath
} else {
    foreach ($application in (Get-Command runemacs.exe -All -CommandType Application -ErrorAction SilentlyContinue)) {
        $file = Get-Item -LiteralPath $application.Source
        foreach ($target in $file.Target) {
            if (![IO.Path]::IsPathRooted($target)) { $target = Join-Path $file.DirectoryName $target }
            Split-Path -Parent $target
        }
        $file.DirectoryName
    }
    $installFolders = @(
        Join-Path $env:SystemDrive 'tools\emacs'
        foreach ($programFiles in (@($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramW6432) | Select-Object -Unique)) {
            if (!$programFiles) { continue }
            Get-ChildItem -LiteralPath $programFiles -Directory -Filter 'Emacs*' -ErrorAction SilentlyContinue |
                Select-Object -ExpandProperty FullName
        }
    )
    foreach ($folder in $installFolders) {
        if (!(Test-Path -LiteralPath $folder -PathType Container)) { continue }
        Join-Path $folder 'bin'
        foreach ($version in (Get-ChildItem -LiteralPath $folder -Directory -Filter 'emacs*' | Sort-Object Name -Descending)) {
            Join-Path $version.FullName 'bin'
        }
    }
}

$installation = foreach ($candidate in $candidates) {
    $runemacs = Join-Path $candidate 'runemacs.exe'
    if (!(Test-Path -LiteralPath $runemacs -PathType Leaf)) { continue }
    if ((Get-Item -LiteralPath $runemacs).VersionInfo.ProductName -like '*Chocolatey Shim*') { continue }
    if (!(Test-Path -LiteralPath (Join-Path $candidate 'emacsclient.exe') -PathType Leaf)) { continue }
    if (!(Test-Path -LiteralPath (Join-Path $candidate 'emacsclientw.exe') -PathType Leaf)) { continue }
    $candidate
    break
}
if (!$installation) {
    throw 'GNU Emacs was not found. Install it or pass -EmacsBin with the path to its bin folder.'
}

$bin = Join-Path $PSScriptRoot 'data\bin'
$launcher = Join-Path $bin 'emacs-client.exe'
$staging = Join-Path $bin ([guid]::NewGuid().ToString())
New-Item -ItemType Directory -Path $staging -Force | Out-Null
$stagedLauncher = Join-Path $staging 'emacs-client.exe'
$source = Join-Path $staging 'emacs-client.cs'
$fallbackIcon = Join-Path $staging 'emacs.ico'

# Explorer needs a GUI executable for Open with. The command-line shortcut
# uses the same launcher so neither entry point needs PowerShell at runtime.
try {
    $icon = Join-Path (Split-Path -Parent $installation) 'share\icons\hicolor\scalable\apps\emacs.ico'
    if (!(Test-Path -LiteralPath $icon -PathType Leaf)) {
        Add-Type -AssemblyName System.Drawing
        $original = [Drawing.Icon]::ExtractAssociatedIcon((Join-Path $installation 'runemacs.exe'))
        $stream = [IO.File]::Create($fallbackIcon)
        try { $original.Save($stream) } finally { $stream.Dispose(); $original.Dispose() }
        $icon = $fallbackIcon
    }

    @'
using System;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows.Forms;

[assembly: AssemblyTitle("Emacs Client")]

static class EmacsClient
{
    static int Main(string[] args)
    {
        string directory = AppDomain.CurrentDomain.BaseDirectory;
        string settings = Path.Combine(directory, "emacs-bin.txt");
        string client = File.Exists(settings)
            ? Path.Combine(File.ReadAllText(settings).Trim(), "emacsclientw.exe")
            : null;
        if (!File.Exists(client))
        {
            MessageBox.Show("Emacs was not found. Run register-emacs-client.ps1 again.",
                "Emacs Client", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return 1;
        }

        var launch = new ProcessStartInfo(client, BuildArguments(args))
        {
            UseShellExecute = false,
            CreateNoWindow = true
        };
        launch.EnvironmentVariables["EMACS_SERVER_FILE"] =
            Path.GetFullPath(Path.Combine(directory, @"..\server\server"));
        if (launch.EnvironmentVariables["TERM"] == "dumb")
            launch.EnvironmentVariables.Remove("TERM");
        using (Process process = Process.Start(launch))
        {
            process.WaitForExit();
            return process.ExitCode;
        }
    }

    static string BuildArguments(string[] args)
    {
        string[] files = args.FirstOrDefault() == "--" ? args.Skip(1).ToArray() : args;
        if (!files.Any(path => path.Any(character => character > 127)) ||
            files.Any(path => path.StartsWith("-", StringComparison.Ordinal) ||
                              path.StartsWith("+", StringComparison.Ordinal)))
        {
            return "-n -r " + string.Join(" ", args.Select(QuoteArgument));
        }

        // The Windows client uses the system code page for filename arguments.
        // Pass the full Unicode paths as base64 inside an ASCII Lisp request.
        var visits = files.Select(path =>
        {
            string encoded = Convert.ToBase64String(Encoding.UTF8.GetBytes(Path.GetFullPath(path)));
            return "(find-file (decode-coding-string (base64-decode-string \"" + encoded + "\") 'utf-8))";
        });
        // An evaluation request can otherwise select the daemon's terminal frame.
        string expression =
            "(let ((frame (or (and (display-graphic-p) (selected-frame)) " +
            "(seq-find (function display-graphic-p) (frame-list)) (make-frame-on-display \"w32\")))) " +
            "(with-selected-frame frame " + string.Join(" ", visits) + ") (select-frame-set-input-focus frame))";
        return "-n -r --eval " + QuoteArgument(expression);
    }

    static string QuoteArgument(string argument)
    {
        // Escape quotes and keep any adjacent or final backslashes literal.
        string escaped = Regex.Replace(argument, @"(\\*)""", "$1$1\\\"");
        escaped = Regex.Replace(escaped, @"\\+$", "$&$&");
        return "\"" + escaped + "\"";
    }
}
'@ | Set-Content -LiteralPath $source -Encoding ASCII
    $compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
    & $compiler /nologo /target:winexe /reference:System.Windows.Forms.dll "/out:$stagedLauncher" "/win32icon:$icon" $source
    if ($LASTEXITCODE -ne 0) { throw 'Could not build the Emacs Client launcher.' }
    Copy-Item -LiteralPath $stagedLauncher -Destination $launcher -Force
} finally {
    Remove-Item -LiteralPath $source, $stagedLauncher, $fallbackIcon -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $staging
}

[IO.File]::WriteAllText((Join-Path $bin 'emacs-bin.txt'), $installation)
$classes = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Classes', $true)
$command = '"{0}" "%1"' -f $launcher
$launcherIcon = '"{0}",0' -f $launcher
$applicationKey = $classes.CreateSubKey('Applications\emacs-client.exe')
$applicationKey.SetValue('FriendlyAppName', 'Emacs Client')
$applicationKey.CreateSubKey('DefaultIcon').SetValue('', $launcherIcon)
$applicationKey.CreateSubKey('shell\open\command').SetValue('', $command)
$directoryMenuLabel = 'Open in Emacs Client'
$directoryVerb = $classes.CreateSubKey('Directory\shell\EmacsClient')
$directoryVerb.SetValue('', $directoryMenuLabel)
$directoryVerb.SetValue('Icon', $launcherIcon)
$directoryVerb.CreateSubKey('command').SetValue('', $command)

$backgroundVerb = $classes.CreateSubKey('Directory\Background\shell\EmacsClient')
$backgroundVerb.SetValue('', $directoryMenuLabel)
$backgroundVerb.SetValue('Icon', $launcherIcon)
# Keep a drive root's final backslash from escaping the closing quote.
$backgroundVerb.CreateSubKey('command').SetValue('', ('"{0}" "%V\."' -f $launcher))

$appPaths = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\Microsoft\Windows\CurrentVersion\App Paths\emacs-client.exe')
$previousLauncher = $appPaths.GetValue('')
$appPaths.SetValue('', $launcher)

$startMenuPrograms = [Environment]::GetFolderPath('Programs', 'Create')
$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut((Join-Path $startMenuPrograms 'Emacs Client.lnk'))
$shortcut.TargetPath = $launcher
$shortcut.Arguments = ''
$shortcut.WorkingDirectory = [Environment]::GetFolderPath('UserProfile')
$shortcut.IconLocation = "$launcher,0"
$shortcut.Save()

$commandDirectory = Join-Path $PSScriptRoot 'data\commands'
New-Item -ItemType Directory -Path $commandDirectory -Force | Out-Null
$commandScript = @'
@echo off
"%~dp0..\bin\emacs-client.exe" %*
exit /b %errorlevel%
'@
$commandScriptPath = Join-Path $commandDirectory 'emcl.cmd'
$commandScript = ($commandScript -replace '\r?\n', "`r`n") + "`r`n"
[IO.File]::WriteAllText($commandScriptPath, $commandScript, [Text.Encoding]::ASCII)

$previousCommandDirectory = if ($previousLauncher -and $previousLauncher -ne $launcher) {
    Join-Path (Split-Path -Parent (Split-Path -Parent $previousLauncher)) 'commands'
}

function Update-CommandPath([string]$value) {
    $entries = @($value -split ';' | Where-Object {
        !$previousCommandDirectory -or
            [Environment]::ExpandEnvironmentVariables($_.Trim('"')).TrimEnd('\') -ne $previousCommandDirectory
    })
    $current = $entries -join ';'
    $registered = $entries | Where-Object {
        [Environment]::ExpandEnvironmentVariables($_.Trim('"')).TrimEnd('\') -eq $commandDirectory
    }
    if ($registered) { return $current }
    if (!$current) { return $commandDirectory }
    return $current.TrimEnd(';') + ';' + $commandDirectory
}

$environment = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
$userPath = $environment.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
$updatedPath = Update-CommandPath $userPath
$pathChanged = $updatedPath -ne $userPath
if ($pathChanged) {
    $kind = if ($environment.GetValueNames() -contains 'Path') { $environment.GetValueKind('Path') } else { 'ExpandString' }
    $environment.SetValue('Path', $updatedPath, $kind)
}
$env:Path = Update-CommandPath $env:Path

Add-Type -Name ShellAssociation -Namespace EmacsClient -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("shell32.dll")]
public static extern void SHChangeNotify(int eventId, uint flags, IntPtr first, IntPtr second);

[System.Runtime.InteropServices.DllImport("user32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern IntPtr SendMessageTimeout(IntPtr window, uint message, IntPtr wParam,
    string lParam, uint flags, uint timeout, out UIntPtr result);
'@
[EmacsClient.ShellAssociation]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)
if ($pathChanged) {
    $result = [UIntPtr]::Zero
    [void][EmacsClient.ShellAssociation]::SendMessageTimeout(
        [IntPtr]0xffff, 0x001a, [IntPtr]::Zero, 'Environment', 2, 1000, [ref]$result)
}
Write-Host "Registered Emacs Client for this user using $installation"
Write-Host 'Search for Emacs Client in Start to open it.'
Write-Host 'Use emcl from a new terminal to open Emacs Client.'
