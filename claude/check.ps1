$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot '..')
try {
    $env:Path = "$HOME\.rokit\bin;$env:Path"
    function Invoke-VoxelBuildStep {
        param([string]$Tool, [string[]]$Arguments)
        & $Tool @Arguments
        if ($LASTEXITCODE -ne 0) { throw "$Tool exited $LASTEXITCODE" }
    }
    New-Item -ItemType Directory -Force build | Out-Null
    Invoke-VoxelBuildStep stylua @('--check','src')
    Invoke-VoxelBuildStep selene @('src')
    Invoke-VoxelBuildStep rojo @('build','-o','build/P0.rbxl')
    foreach ($test in Get-ChildItem tests/*.luau) {
        Invoke-VoxelBuildStep lune @('run',$test.FullName)
    }
    Invoke-VoxelBuildStep lune @('run','tests/playerKit.luau','build/P0.rbxl')
} finally {
    Pop-Location
}
