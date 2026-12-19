$ErrorActionPreference = 'Stop'

$destination = Join-Path $PSScriptRoot 'data\tree-sitter'
$grammars = [ordered]@{
    c                 = @{ Repo = 'https://github.com/tree-sitter/tree-sitter-c.git';          Ref = 'v0.24.2' }
    cpp               = @{ Repo = 'https://github.com/tree-sitter/tree-sitter-cpp.git';        Ref = 'v0.23.4' }
    python            = @{ Repo = 'https://github.com/tree-sitter/tree-sitter-python.git';     Ref = 'v0.25.0' }
    bash              = @{ Repo = 'https://github.com/tree-sitter/tree-sitter-bash.git';       Ref = 'v0.25.1' }
    nu                = @{ Repo = 'https://github.com/nushell/tree-sitter-nu.git';             Ref = 'main' }
    rust              = @{ Repo = 'https://github.com/tree-sitter/tree-sitter-rust.git';       Ref = 'v0.24.2' }
    zig               = @{ Repo = 'https://github.com/tree-sitter-grammars/tree-sitter-zig.git'; Ref = 'v1.1.2' }
    ocaml             = @{ Repo = 'https://github.com/tree-sitter/tree-sitter-ocaml.git';      Ref = 'v0.26.0'; Subdir = 'grammars\ocaml' }
    'ocaml-interface' = @{ Repo = 'https://github.com/tree-sitter/tree-sitter-ocaml.git';      Ref = 'v0.26.0'; Subdir = 'grammars\interface' }
    lean              = @{ Repo = 'https://github.com/Julian/tree-sitter-lean.git';            Ref = 'main' }
}
$tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\') + '\'
$staging = Join-Path $tempRoot ('jemacs-treesit-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $destination, $staging -Force | Out-Null

try {
    foreach ($grammar in $grammars.GetEnumerator()) {
        $language = $grammar.Key
        $spec = $grammar.Value
        $library = "libtree-sitter-$language.dll"
        $installed = Join-Path $destination $library
        if (Test-Path -LiteralPath $installed -PathType Leaf) { continue }

        $checkout = Join-Path $staging $language
        & git.exe -c advice.detachedHead=false clone --quiet --depth 1 --branch $spec.Ref -- $spec.Repo $checkout
        if ($LASTEXITCODE -ne 0) { throw "Could not fetch the $language grammar." }

        $buildDir = if ($spec.Subdir) { Join-Path $checkout $spec.Subdir } else { $checkout }
        $output = Join-Path $staging $library
        & tree-sitter.exe build --output $output $buildDir
        if ($LASTEXITCODE -ne 0) { throw "Could not build the $language grammar." }

        Copy-Item -LiteralPath $output -Destination $installed
        Write-Host "Installed the $language grammar ($($spec.Ref))"
    }
} finally {
    $resolved = (Resolve-Path -LiteralPath $staging).ProviderPath
    if ($resolved.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase)) {
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
