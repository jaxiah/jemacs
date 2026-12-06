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

# Explorer needs an application executable for Open with. This GUI launcher
# forwards the Unicode filename to run-emacs-client.ps1.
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
using System.Reflection;

[assembly: AssemblyTitle("Emacs Client")]

static class EmacsClient
{
    static void Main(string[] args)
    {
        string directory = AppDomain.CurrentDomain.BaseDirectory;
        string script = Path.GetFullPath(Path.Combine(directory, @"..\..\run-emacs-client.ps1"));
        string powershell = Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe");
        string arguments = "-NoProfile -NonInteractive -File \"" + script + "\"";
        if (args.Length > 0)
            arguments += " \"" + args[0] + "\"";

        var launch = new ProcessStartInfo(powershell, arguments)
        {
            UseShellExecute = false,
            CreateNoWindow = true
        };
        using (Process.Start(launch)) { }
    }
}
'@ | Set-Content -LiteralPath $source -Encoding ASCII
    $compiler = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
    & $compiler /nologo /target:winexe "/out:$stagedLauncher" "/win32icon:$icon" $source
    if ($LASTEXITCODE -ne 0) { throw 'Could not build the Emacs Client launcher.' }
    Copy-Item -LiteralPath $stagedLauncher -Destination $launcher -Force
} finally {
    Remove-Item -LiteralPath $source, $stagedLauncher, $fallbackIcon -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $staging
}

[IO.File]::WriteAllText((Join-Path $bin 'emacs-bin.txt'), $installation)
$classes = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Software\Classes', $true)
$command = '"{0}" "%1"' -f $launcher
$applicationKey = $classes.CreateSubKey('Applications\emacs-client.exe')
$applicationKey.SetValue('FriendlyAppName', 'Emacs Client')
$applicationKey.CreateSubKey('DefaultIcon').SetValue('', ('"{0}",0' -f $launcher))
$applicationKey.CreateSubKey('shell\open\command').SetValue('', $command)
$appPaths = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Software\Microsoft\Windows\CurrentVersion\App Paths\emacs-client.exe')
$appPaths.SetValue('', $launcher)

Add-Type -Name ShellAssociation -Namespace EmacsClient -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("shell32.dll")]
public static extern void SHChangeNotify(int eventId, uint flags, IntPtr first, IntPtr second);
'@
[EmacsClient.ShellAssociation]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)
Write-Host "Registered Emacs Client for this user using $installation"
