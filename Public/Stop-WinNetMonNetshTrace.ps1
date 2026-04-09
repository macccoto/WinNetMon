function Stop-WinNetMonNetshTrace {
    [CmdletBinding()]
    param()

    if (-not (Test-WinNetMonAdmin)) {
        Write-Warning 'netsh trace stop may require elevation.'
    }

    $p = Start-Process -FilePath 'netsh' -ArgumentList @('trace', 'stop') -Wait -PassThru -NoNewWindow
    if ($p.ExitCode -ne 0) {
        throw "netsh trace stop failed with exit $($p.ExitCode)"
    }

    Write-Host 'netsh trace stopped.' -ForegroundColor Green
}
