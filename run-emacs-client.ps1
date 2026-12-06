$ErrorActionPreference = 'Stop'
$env:EMACS_SERVER_FILE = Join-Path $PSScriptRoot 'data\server\server'
if ($env:TERM -eq 'dumb') { Remove-Item Env:TERM }
$client = & (Join-Path $PSScriptRoot 'resolve-emacs-program.ps1') 'emacsclientw.exe'

$files = $args
if ($files.Count -gt 0 -and $files[0] -eq '--') {
    $files = @($files | Select-Object -Skip 1)
}
if (-not ($files -cmatch '[^\x00-\x7F]') -or ($files -match '^[-+]')) {
    & $client -n -r @args
    exit $LASTEXITCODE
}

# The Windows client uses the system code page for raw filename arguments.
# Send Unicode file paths as base64 data inside an ASCII Lisp request instead.
$openFiles = foreach ($file in $files) {
    $path = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($file)
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($path))
    '(find-file (decode-coding-string (base64-decode-string "' + $encoded + '") ''utf-8))'
}
# With --eval, Emacs 31 may reuse the daemon's hidden terminal frame.
# Select a graphical frame before visiting the files.
$expression = '(let ((frame (or (and (display-graphic-p) (selected-frame)) ' +
    '(seq-find (function display-graphic-p) (frame-list)) (make-frame-on-display "w32")))) ' +
    '(with-selected-frame frame ' + ($openFiles -join ' ') + ') (select-frame-set-input-focus frame))'
$launch = [Diagnostics.ProcessStartInfo]::new()
$launch.FileName = $client
$launch.Arguments = '-n -r --eval "' + $expression.Replace('"', '\"') + '"'
$launch.UseShellExecute = $false
$launch.CreateNoWindow = $true
$process = [Diagnostics.Process]::Start($launch)
try {
    $process.WaitForExit()
    exit $process.ExitCode
} finally {
    $process.Dispose()
}
