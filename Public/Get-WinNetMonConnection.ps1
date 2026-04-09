function Get-WinNetMonConnection {
    [CmdletBinding()]
    [OutputType([object])]
    param(
        [ValidateSet('All', 'Tcp', 'Udp')]
        [string]$Protocol = 'Tcp',

        [switch]$IncludeRisk,

        [switch]$UseNetstatOnly
    )

    $procById = @{}
    try {
        Get-Process | ForEach-Object { $procById[$_.Id] = $_ }
    }
    catch { }

    $rows = [System.Collections.Generic.List[object]]::new()

    if (-not $UseNetstatOnly) {
        $cmdletOk = $true
        if ($Protocol -in @('All', 'Tcp')) {
            try {
                Get-NetTCPConnection -ErrorAction Stop | ForEach-Object {
                    $p = $null
                    if ($_.OwningProcess -and $procById.ContainsKey([int]$_.OwningProcess)) {
                        $p = $procById[[int]$_.OwningProcess]
                    }
                    $rows.Add([pscustomobject]@{
                        Protocol       = 'TCP'
                        LocalAddress   = $_.LocalAddress.ToString()
                        LocalPort      = [int]$_.LocalPort
                        RemoteAddress  = if ($_.RemoteAddress) { $_.RemoteAddress.ToString() } else { '' }
                        RemotePort     = if ($_.RemotePort) { [int]$_.RemotePort } else { $null }
                        State          = $_.State.ToString()
                        OwningProcess  = [int]$_.OwningProcess
                        ProcessName    = if ($p) { $p.ProcessName } else { '' }
                        Path           = if ($p -and $p.Path) { $p.Path } else { '' }
                        Source         = 'Get-NetTCPConnection'
                    })
                }
            }
            catch {
                Write-Verbose "Get-NetTCPConnection failed, will try netstat: $($_.Exception.Message)"
                $cmdletOk = $false
            }
        }
        if ($cmdletOk -and $Protocol -in @('All', 'Udp')) {
            try {
                Get-NetUDPEndpoint -ErrorAction Stop | ForEach-Object {
                    $p = $null
                    if ($_.OwningProcess -and $procById.ContainsKey([int]$_.OwningProcess)) {
                        $p = $procById[[int]$_.OwningProcess]
                    }
                    $rows.Add([pscustomobject]@{
                        Protocol       = 'UDP'
                        LocalAddress   = $_.LocalAddress.ToString()
                        LocalPort      = [int]$_.LocalPort
                        RemoteAddress  = ''
                        RemotePort     = $null
                        State          = ''
                        OwningProcess  = [int]$_.OwningProcess
                        ProcessName    = if ($p) { $p.ProcessName } else { '' }
                        Path           = if ($p -and $p.Path) { $p.Path } else { '' }
                        Source         = 'Get-NetUDPEndpoint'
                    })
                }
            }
            catch {
                Write-Verbose "Get-NetUDPEndpoint failed, will try netstat: $($_.Exception.Message)"
                $cmdletOk = $false
            }
        }
        if (-not $cmdletOk) {
            $rows.Clear()
            $raw = ConvertFrom-WinNetMonNetstat
            foreach ($r in $raw) {
                if ($Protocol -eq 'Tcp' -and $r.Protocol -ne 'TCP') { continue }
                if ($Protocol -eq 'Udp' -and $r.Protocol -ne 'UDP') { continue }
                if ($Protocol -eq 'All' -and $r.Protocol -notin @('TCP', 'UDP')) { continue }
                $p = $null
                if ($r.OwningProcess -and $procById.ContainsKey([int]$r.OwningProcess)) {
                    $p = $procById[[int]$r.OwningProcess]
                }
                $rows.Add([pscustomobject]@{
                    Protocol       = $r.Protocol
                    LocalAddress   = $r.LocalAddress
                    LocalPort      = $r.LocalPort
                    RemoteAddress  = $r.RemoteAddress
                    RemotePort     = $r.RemotePort
                    State          = $r.State
                    OwningProcess  = $r.OwningProcess
                    ProcessName    = if ($p) { $p.ProcessName } else { '' }
                    Path           = if ($p -and $p.Path) { $p.Path } else { '' }
                    Source         = $r.Source
                })
            }
        }
    }
    else {
        $raw = ConvertFrom-WinNetMonNetstat
        foreach ($r in $raw) {
            if ($Protocol -eq 'Tcp' -and $r.Protocol -ne 'TCP') { continue }
            if ($Protocol -eq 'Udp' -and $r.Protocol -ne 'UDP') { continue }
            $p = $null
            if ($r.OwningProcess -and $procById.ContainsKey([int]$r.OwningProcess)) {
                $p = $procById[[int]$r.OwningProcess]
            }
            $rows.Add([pscustomobject]@{
                Protocol       = $r.Protocol
                LocalAddress   = $r.LocalAddress
                LocalPort      = $r.LocalPort
                RemoteAddress  = $r.RemoteAddress
                RemotePort     = $r.RemotePort
                State          = $r.State
                OwningProcess  = $r.OwningProcess
                ProcessName    = if ($p) { $p.ProcessName } else { '' }
                Path           = if ($p -and $p.Path) { $p.Path } else { '' }
                Source         = $r.Source
            })
        }
    }

    $arr = @($rows)
    if ($IncludeRisk) {
        return Invoke-WinNetMonRiskEngine -Connections $arr
    }
    return $arr
}
