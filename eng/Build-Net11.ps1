<#
.SYNOPSIS
    Builds and tests the whole solution against net11.0 with the .NET 11 SDK.

.DESCRIPTION
    net10.0 is the shipping target and global.json pins the .NET 10 SDK, which cannot target
    net11.0. This script swaps in a .NET 11 global.json for the duration of the run, builds and
    tests with DnaXTargetFramework=net11.0, and always puts the original global.json back.

    Nothing is packed: packages are only ever produced from the net10.0 build. The net11.0 build
    restores into obj/net11/ (see Directory.Build.props), so it does not disturb a net10.0 restore.
#>
[CmdletBinding()]
param(
    [string]$Configuration = 'Release',
    [string]$SdkVersion = '11.0.100'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$globalJson = Join-Path $root 'global.json'
$solution = Join-Path $root 'DNAX.slnx'
$original = [System.IO.File]::ReadAllText($globalJson)

function Invoke-Dotnet {
    & dotnet @args
    if ($LASTEXITCODE -ne 0) { throw "dotnet $($args[0]) failed with exit code $LASTEXITCODE." }
}

try {
    $net11 = [ordered]@{ sdk = [ordered]@{ version = $SdkVersion; rollForward = 'latestFeature'; allowPrerelease = $false } }
    [System.IO.File]::WriteAllText($globalJson, ($net11 | ConvertTo-Json))

    Push-Location $root
    try {
        Invoke-Dotnet --version
        Invoke-Dotnet restore $solution -p:DnaXTargetFramework=net11.0
        Invoke-Dotnet build $solution --configuration $Configuration --no-restore -p:DnaXTargetFramework=net11.0
        Invoke-Dotnet test $solution --configuration $Configuration --no-build --no-restore -p:DnaXTargetFramework=net11.0
    }
    finally {
        Pop-Location
    }
}
finally {
    [System.IO.File]::WriteAllText($globalJson, $original)
}
