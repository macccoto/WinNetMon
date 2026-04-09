function Stop-WinNetMonPktmon {
    [CmdletBinding()]
    param()

    if (-not (Test-WinNetMonAdmin)) {
        throw 'pktmon typically requires an elevated PowerShell session.'
    }

    $p = Start-Process -FilePath 'pktmon' -ArgumentList @('stop') -Wait -PassThru -NoNewWindow
    if ($p.ExitCode -ne 0) {
        throw "pktmon stop failed with exit $($p.ExitCode)"
    }

    Write-Host 'pktmon stop issued.' -ForegroundColor Green
}
