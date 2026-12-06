param([Parameter(Mandatory)][string]$Name)

$settings = Join-Path $PSScriptRoot 'data\bin\emacs-bin.txt'
if (Test-Path -LiteralPath $settings -PathType Leaf) {
    $program = Join-Path ([IO.File]::ReadAllText($settings).Trim()) $Name
    if (Test-Path -LiteralPath $program -PathType Leaf) { return $program }
    throw "Could not find $program. Run register-emacs-client.ps1 to select the Emacs installation again."
}

(Get-Command $Name -CommandType Application -ErrorAction Stop).Source
