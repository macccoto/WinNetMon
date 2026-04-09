#requires -Version 5.1
$ErrorActionPreference = 'Stop'
$proj = Join-Path $PSScriptRoot 'csharp\WinNetMon.RiskEngine\WinNetMon.RiskEngine.csproj'
dotnet build $proj -c Release
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Write-Host 'WinNetMon.RiskEngine built. Import the module or run .\winnetmon.ps1 with -Risk.' -ForegroundColor Green
