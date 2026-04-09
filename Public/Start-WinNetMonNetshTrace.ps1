function Start-WinNetMonNetshTrace {
    [CmdletBinding()]
    param(
        [string]$TraceFile = (Join-Path (Join-Path $env:TEMP 'WinNetMon') ('trace-{0}.etl' -f (Get-Date).ToString('yyyyMMddHHmmss'))),

        [int]$MaxSizeMB = 256,

        [switch]$Persistent,

        [switch]$NoOverwrite
    )

    $dir = Split-Path -Parent $TraceFile
    if ($dir -and -not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }

    if (-not (Test-WinNetMonAdmin)) {
        Write-Warning 'netsh trace usually requires an elevated session for reliable capture.'
    }

    $persistentFlag = if ($Persistent) { 'yes' } else { 'no' }
    $overwrite = if ($NoOverwrite) { 'no' } else { 'yes' }

    $argsList = @(
        'trace', 'start',
        'capture=yes',
        'report=disabled',
        "tracefile=$TraceFile",
        "maxsize=$MaxSizeMB",
        "persistent=$persistentFlag",
        "filemode=$overwrite"
    )

    Write-Host "Running: netsh $($argsList -join ' ')" -ForegroundColor DarkGray
    $p = Start-Process -FilePath 'netsh' -ArgumentList $argsList -Wait -PassThru -NoNewWindow
    if ($p.ExitCode -ne 0) {
        throw "netsh trace start failed with exit $($p.ExitCode)"
    }

    return [pscustomobject]@{
        TraceFile = $TraceFile
        Message   = 'Started. Use Stop-WinNetMonNetshTrace to stop and finalize.'
    }
}
