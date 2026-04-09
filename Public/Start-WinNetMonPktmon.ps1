function Start-WinNetMonPktmon {
    [CmdletBinding()]
    param(
        [switch]$ResetCounters,

        [switch]$Etw
    )

    if (-not (Test-WinNetMonAdmin)) {
        throw 'pktmon typically requires an elevated PowerShell session.'
    }

    if ($ResetCounters) {
        $z = Start-Process -FilePath 'pktmon' -ArgumentList @('reset') -Wait -PassThru -NoNewWindow
        if ($z.ExitCode -ne 0) { throw "pktmon reset failed: $($z.ExitCode)" }
    }

    if ($Etw) {
        $a = Start-Process -FilePath 'pktmon' -ArgumentList @('start', '--etw') -Wait -PassThru -NoNewWindow
        if ($a.ExitCode -ne 0) { throw "pktmon start --etw failed: $($a.ExitCode)" }
    }
    else {
        $a = Start-Process -FilePath 'pktmon' -ArgumentList @('start') -Wait -PassThru -NoNewWindow
        if ($a.ExitCode -ne 0) { throw "pktmon start failed: $($a.ExitCode)" }
    }

    Write-Host 'pktmon start issued. Use pktmon status / Stop-WinNetMonPktmon as needed.' -ForegroundColor Green
}
