$ErrorActionPreference = 'Stop'

$destination = Join-Path $PSScriptRoot 'data\tree-sitter'
$versions = [ordered]@{ c = 'v0.24.2'; cpp = 'v0.23.4'; python = 'v0.25.0' }
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\') + '\'
$staging = Join-Path $tempRoot ('jemacs-treesit-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $destination, $staging -Force | Out-Null

try {
    foreach ($grammar in $versions.GetEnumerator()) {
        $language = $grammar.Key
        $library = "libtree-sitter-$language.dll"
        $installed = Join-Path $destination $library
        if (Test-Path -LiteralPath $installed -PathType Leaf) { continue }

        $checkout = Join-Path $staging $language
        $source = "https://github.com/tree-sitter/tree-sitter-$language.git"
        & git.exe -c advice.detachedHead=false clone --quiet --depth 1 --branch $grammar.Value -- $source $checkout
        if ($LASTEXITCODE -ne 0) { throw "Could not fetch the $language grammar." }

        $output = Join-Path $staging $library
        & tree-sitter.exe build --output $output $checkout
        if ($LASTEXITCODE -ne 0) { throw "Could not build the $language grammar." }

        Copy-Item -LiteralPath $output -Destination $installed
        Write-Host "Installed the $language grammar $($grammar.Value)"
    }
} finally {
    $resolved = (Resolve-Path -LiteralPath $staging).ProviderPath
    if ($resolved.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase)) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
