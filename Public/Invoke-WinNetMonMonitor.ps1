function Invoke-WinNetMonMonitor {
    [CmdletBinding()]
    param(
        [int]$IntervalSec = 15,

        [ValidateSet('All', 'Tcp', 'Udp')]
        [string]$Protocol = 'Tcp',

        [string]$SnapshotDirectory = (Join-Path $env:TEMP 'WinNetMon'),

        [switch]$UseNetstatOnly,

        [switch]$IncludeRisk,

        [int]$MaxIterations = 0
    )

    if (-not (Test-Path -LiteralPath $SnapshotDirectory)) {
        New-Item -ItemType Directory -Path $SnapshotDirectory -Force | Out-Null
    }

    $prev = Join-Path $SnapshotDirectory '_last.json'
    $stamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddHHmmss')

    $first = Join-Path $SnapshotDirectory "baseline-$stamp.json"
    Save-WinNetMonSnapshot -Path $first -Protocol $Protocol -UseNetstatOnly:$UseNetstatOnly -IncludeRisk:$IncludeRisk | Out-Null
    Copy-Item -LiteralPath $first -Destination $prev -Force

    Write-Host "Baseline: $first" -ForegroundColor Green

    $i = 0
    while ($true) {
        if ($MaxIterations -gt 0 -and $i -ge $MaxIterations) { break }
        Start-Sleep -Seconds $IntervalSec
        $i++
        $curFile = Join-Path $SnapshotDirectory ("tick-{0:0000}-{1}.json" -f $i, (Get-Date).ToUniversalTime().ToString('HHmmss'))
        Save-WinNetMonSnapshot -Path $curFile -Protocol $Protocol -UseNetstatOnly:$UseNetstatOnly -IncludeRisk:$IncludeRisk | Out-Null

        $diff = Compare-WinNetMonSnapshot -BaselinePath $prev -CurrentPath $curFile -PassThru -ErrorAction Stop
        if ($diff.AddedCount -gt 0 -or $diff.RemovedCount -gt 0) {
            Write-Host "`n[$([datetime]::UtcNow.ToString('o'))] Change detected (tick $i)" -ForegroundColor Yellow
            Compare-WinNetMonSnapshot -BaselinePath $prev -CurrentPath $curFile
        }
        else {
            Write-Host "." -NoNewline
        }

        Copy-Item -LiteralPath $curFile -Destination $prev -Force
    }
}
