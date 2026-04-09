function ConvertFrom-WinNetMonNetstat {
    [CmdletBinding()]
    param()

    $lines = netstat -ano 2>$null
    if (-not $lines) { return @() }

    $results = [System.Collections.Generic.List[object]]::new()
    foreach ($line in $lines) {
        if ($line -notmatch '^\s*(TCP|UDP)\s+(\S+)\s+(\S+)\s+(\S+)?\s+(\d+)\s*$') { continue }

        $proto = $Matches[1]
        $local = $Matches[2]
        $remote = $Matches[3]
        $state = if ($Matches[4]) { $Matches[4] } else { '' }
        $pid = [int]$Matches[5]

        if ($local -match '^\[([^\]]+)\]:(\d+)$') {
            $la = $Matches[1]; $lp = [int]$Matches[2]
        } elseif ($local -match '^([^:]+):(\d+)$') {
            $la = $Matches[1]; $lp = [int]$Matches[2]
        } else { continue }

        if ($remote -match '^\[([^\]]+)\]:(\d+)$') {
            $ra = $Matches[1]; $rp = if ([int]$Matches[2] -eq 0) { $null } else { [int]$Matches[2] }
        } elseif ($remote -match '^([^:]+):(\d+)$') {
            $ra = $Matches[1]; $rp = if ([int]$Matches[2] -eq 0) { $null } else { [int]$Matches[2] }
        } else {
            $ra = $remote; $rp = $null
        }

        $results.Add([pscustomobject]@{
            Protocol       = $proto
            LocalAddress   = $la
            LocalPort      = $lp
            RemoteAddress  = $ra
            RemotePort     = $rp
            State          = $state
            OwningProcess  = $pid
            Source         = 'netstat'
        })
    }
    return $results
}
