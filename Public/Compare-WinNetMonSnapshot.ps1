function Compare-WinNetMonSnapshot {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$BaselinePath,
        [Parameter(Mandatory)][string]$CurrentPath,

        [switch]$PassThru
    )

    if (-not (Test-Path -LiteralPath $BaselinePath)) {
        throw "Baseline not found: $BaselinePath"
    }
    if (-not (Test-Path -LiteralPath $CurrentPath)) {
        throw "Current not found: $CurrentPath"
    }

    $a = Get-Content -LiteralPath $BaselinePath -Raw | ConvertFrom-Json
    $b = Get-Content -LiteralPath $CurrentPath -Raw | ConvertFrom-Json

    $connsA = @($a.Connections)
    $connsB = @($b.Connections)

    function Get-Key($x) {
        $rp = if ($null -eq $x.RemotePort) { '' } else { [string]$x.RemotePort }
        return (@(
            [string]$x.Protocol,
            [string]$x.LocalAddress,
            [string]$x.LocalPort,
            [string]$x.RemoteAddress,
            $rp,
            [string]$x.State,
            [string]$x.OwningProcess,
            [string]$x.ProcessName
        ) -join '|')
    }

    $mapA = @{}
    foreach ($c in $connsA) {
        $k = Get-Key $c
        $mapA[$k] = $c
    }
    $mapB = @{}
    foreach ($c in $connsB) {
        $k = Get-Key $c
        $mapB[$k] = $c
    }

    $keysA = [string[]]$mapA.Keys
    $keysB = [string[]]$mapB.Keys

    $added = foreach ($k in $keysB) { if (-not $mapA.ContainsKey($k)) { $mapB[$k] } }
    $removed = foreach ($k in $keysA) { if (-not $mapB.ContainsKey($k)) { $mapA[$k] } }

    $result = [pscustomobject]@{
        BaselineCapturedAtUtc  = $a.CapturedAtUtc
        CurrentCapturedAtUtc   = $b.CapturedAtUtc
        BaselineCount          = $connsA.Count
        CurrentCount           = $connsB.Count
        Added                  = @($added)
        Removed                = @($removed)
        AddedCount             = @($added).Count
        RemovedCount           = @($removed).Count
    }

    if ($PassThru) { return $result }

    Write-Host "Baseline: $($a.CapturedAtUtc) ($($connsA.Count) rows)" -ForegroundColor Gray
    Write-Host "Current:  $($b.CapturedAtUtc) ($($connsB.Count) rows)" -ForegroundColor Gray
    Write-Host "Added:    $($result.AddedCount)" -ForegroundColor Yellow
    Write-Host "Removed:  $($result.RemovedCount)" -ForegroundColor Cyan

    if ($result.AddedCount -gt 0) {
        $result.Added | Format-Table Protocol, LocalAddress, LocalPort, RemoteAddress, RemotePort, State, OwningProcess, ProcessName, RiskScore -AutoSize
    }
    if ($result.RemovedCount -gt 0) {
        $result.Removed | Format-Table Protocol, LocalAddress, LocalPort, RemoteAddress, RemotePort, State, OwningProcess, ProcessName -AutoSize
    }

    return $null
}
