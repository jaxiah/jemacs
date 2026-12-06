$ErrorActionPreference = 'Stop'
$env:EMACS_SERVER_FILE = Join-Path $PSScriptRoot 'data\server\server'

function Test-EmacsServer {
    if (!(Test-Path -LiteralPath $env:EMACS_SERVER_FILE -PathType Leaf)) { return $false }
    $ErrorActionPreference = 'SilentlyContinue'
    & $client --timeout=1 --eval t *> $null
    $LASTEXITCODE -eq 0
}

try {
    $resolve = Join-Path $PSScriptRoot 'resolve-emacs-program.ps1'
    $client = & $resolve 'emacsclient.exe'
    if (Test-EmacsServer) {
        Write-Host 'Emacs server is already running.'
    } else {
        Write-Host 'Starting Emacs server...'
        $runemacs = & $resolve 'runemacs.exe'
        Start-Process -FilePath $runemacs -ArgumentList ('--init-directory="{0}" --daemon' -f $PSScriptRoot) -WindowStyle Hidden

        $deadline = [DateTime]::UtcNow.AddSeconds(35)
        while (!(Test-EmacsServer)) {
            if ([DateTime]::UtcNow -ge $deadline) {
                throw 'Could not connect to the Emacs server after launching it.'
            }
            Start-Sleep -Milliseconds 500
        }
        Write-Host 'Emacs server is ready.'
    }
    if (![Console]::IsOutputRedirected) { Start-Sleep -Seconds 3 }
    exit 0
} catch {
    Write-Host $_.Exception.Message
    if (![Console]::IsOutputRedirected) { Start-Sleep -Seconds 10 }
    exit 1
}
