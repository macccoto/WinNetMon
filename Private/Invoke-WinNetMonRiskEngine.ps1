function Invoke-WinNetMonRiskEngine {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object[]]$Connections
    )

    $moduleRoot = Split-Path -Parent $PSScriptRoot
    $exe = Join-Path $moduleRoot 'csharp\WinNetMon.RiskEngine\bin\Release\net8.0\WinNetMon.RiskEngine.exe'
    if (-not (Test-Path -LiteralPath $exe)) {
        $exe = Join-Path $moduleRoot 'csharp\WinNetMon.RiskEngine\bin\Debug\net8.0\WinNetMon.RiskEngine.exe'
    }
    if (Test-Path -LiteralPath $exe) {
        try {
            $json = $Connections | ConvertTo-Json -Depth 6 -Compress
            $psi = [System.Diagnostics.ProcessStartInfo]::new()
            $psi.FileName = $exe
            $psi.RedirectStandardInput = $true
            $psi.RedirectStandardOutput = $true
            $psi.RedirectStandardError = $true
            $psi.UseShellExecute = $false
            $psi.CreateNoWindow = $true
            $p = [System.Diagnostics.Process]::Start($psi)
            $p.StandardInput.Write($json)
            $p.StandardInput.Close()
            $out = $p.StandardOutput.ReadToEnd()
            $err = $p.StandardError.ReadToEnd()
            $p.WaitForExit()
            if ($p.ExitCode -eq 0 -and $out) {
                return ($out | ConvertFrom-Json)
            }
            if ($err) { Write-Verbose "RiskEngine stderr: $err" }
        }
        catch {
            Write-Verbose "RiskEngine invocation failed: $($_.Exception.Message)"
        }
    }
    return (Add-WinNetMonRiskPowerShell -Connections $Connections)
}

function Add-WinNetMonRiskPowerShell {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][object[]]$Connections
    )

    $byProc = @{}
    foreach ($c in $Connections) {
        $k = [string]$c.OwningProcess
        if (-not $byProc.ContainsKey($k)) { $byProc[$k] = 0 }
        $byProc[$k]++
    }

    $out = foreach ($c in $Connections) {
        $score = 0
        $factors = [System.Collections.Generic.List[string]]::new()

        $ra = [string]$c.RemoteAddress
        $st = [string]$c.State
        $rp = $c.RemotePort
        $lp = [int]$c.LocalPort

        $isLoopback = ($ra -eq '127.0.0.1' -or $ra -eq '::1' -or $ra -eq '0.0.0.0')
        $isPrivate = $isLoopback
        if (-not $isPrivate -and $ra) {
            if ($ra -match '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[0-1])\.)') { $isPrivate = $true }
            if ($ra -eq '::' -or $ra -eq '*') { $isPrivate = $true }
        }

        if ($st -eq 'Listen' -and $lp -gt 1024 -and ($c.LocalAddress -eq '0.0.0.0' -or $c.LocalAddress -eq '::')) {
            $score += 12; $factors.Add('Listener on all interfaces, non-well-known local port')
        }

        if ($st -match 'Established|SynSent|SynReceived' -and -not $isPrivate -and $ra -and $ra -ne '*') {
            $score += 22; $factors.Add('Active session to non-RFC1918 / non-loopback remote')
        }

        $riskPorts = @(22, 23, 25, 135, 139, 445, 1433, 3389, 5900)
        if ($null -ne $rp -and $riskPorts -contains [int]$rp) {
            $score += 14; $factors.Add("Remote port $rp is commonly targeted")
        }

        $procCount = $byProc[[string]$c.OwningProcess]
        if ($procCount -gt 80) {
            $score += 10; $factors.Add('High connection count for same PID')
        }

        $name = [string]$c.ProcessName
        if ($name -match 'powershell|pwsh|cmd|wscript|cscript' -and $st -match 'Established') {
            $score += 8; $factors.Add('Shell-like process with outbound session')
        }

        if ($score -gt 100) { $score = 100 }

        $c | Add-Member -NotePropertyName RiskScore -NotePropertyValue $score -Force
        $c | Add-Member -NotePropertyName RiskFactors -NotePropertyValue ([string[]]$factors) -Force
        $c
    }
    return @($out)
}
