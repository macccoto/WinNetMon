#requires -Version 5.1
# WinNetMon launcher — run with: powershell -ExecutionPolicy Bypass -File .\winnetmon.ps1
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('list', 'snapshot', 'diff', 'watch', 'gui', 'trace-start', 'trace-stop', 'pktmon-start', 'pktmon-stop', 'help')]
    [string]$Command = 'help',

    [string]$Out,

    [string]$Baseline,

    [string]$Current,

    [int]$Interval = 15,

    [ValidateSet('All', 'Tcp', 'Udp')]
    [string]$Protocol = 'Tcp',

    [switch]$Netstat,

    [switch]$Risk,

    [int]$MaxTicks = 0
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$ModuleRoot = $PSScriptRoot
Import-Module -Name (Join-Path $ModuleRoot 'WinNetMon.psd1') -Force

switch ($Command) {
    'list' {
        Get-WinNetMonConnection -Protocol $Protocol -UseNetstatOnly:$Netstat -IncludeRisk:$Risk | Format-Table -AutoSize
    }
    'snapshot' {
        if (-not $Out) {
            $dir = Join-Path $env:TEMP 'WinNetMon'
            if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
            $Out = Join-Path $dir ("snapshot-{0}.json" -f (Get-Date).ToUniversalTime().ToString('yyyyMMddHHmmss'))
        }
        $item = Save-WinNetMonSnapshot -Path $Out -Protocol $Protocol -UseNetstatOnly:$Netstat -IncludeRisk:$Risk
        Write-Host ("Saved {0}" -f $item.FullName) -ForegroundColor Green
    }
    'diff' {
        if (-not $Baseline -or -not $Current) {
            Write-Error 'diff requires -Baseline and -Current JSON paths.'
            exit 1
        }
        Compare-WinNetMonSnapshot -BaselinePath $Baseline -CurrentPath $Current
    }
    'watch' {
        Invoke-WinNetMonMonitor -IntervalSec $Interval -Protocol $Protocol -UseNetstatOnly:$Netstat -IncludeRisk:$Risk -MaxIterations:$MaxTicks
    }
    'gui' {
        $gui = Join-Path $ModuleRoot 'WinNetMon.Gui.ps1'
        Start-Process -FilePath 'powershell.exe' -ArgumentList @(
            '-NoProfile', '-Sta', '-ExecutionPolicy', 'Bypass', '-File', $gui
        )
    }
    'trace-start' {
        $r = Start-WinNetMonNetshTrace
        Write-Host $r.Message
        Write-Host ("Trace file: {0}" -f $r.TraceFile)
    }
    'trace-stop' {
        Stop-WinNetMonNetshTrace
    }
    'pktmon-start' {
        Start-WinNetMonPktmon
    }
    'pktmon-stop' {
        Stop-WinNetMonPktmon
    }
    default {
        @'
WinNetMon — Windows-native connection monitor (no extra packet drivers).

Usage:
  .\winnetmon.ps1 list   [-Protocol Tcp|Udp|All] [-Netstat] [-Risk]
  .\winnetmon.ps1 snapshot -Out path.json [-Protocol ...] [-Netstat] [-Risk]
  .\winnetmon.ps1 diff -Baseline a.json -Current b.json
  .\winnetmon.ps1 watch [-Interval sec] [-MaxTicks n] [-Protocol ...] [-Netstat] [-Risk]
  .\winnetmon.ps1 trace-start | trace-stop
  .\winnetmon.ps1 pktmon-start | pktmon-stop   (elevated)
  .\winnetmon.ps1 gui                          (WPF UI, opens in a new window)

Notes:
  • Risk scoring uses the C# engine if built (.\build.ps1); otherwise PowerShell fallback.
  • Some actions work without admin; pktmon and netsh trace are more reliable elevated.
  • Get-NetTCPConnection may fail on older hosts; -Netstat forces netstat -ano parsing.

'@ | Write-Host
    }
}
