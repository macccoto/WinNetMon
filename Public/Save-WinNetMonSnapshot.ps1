function Save-WinNetMonSnapshot {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,

        [ValidateSet('All', 'Tcp', 'Udp')]
        [string]$Protocol = 'Tcp',

        [switch]$UseNetstatOnly,

        [switch]$IncludeRisk
    )

    $connections = Get-WinNetMonConnection -Protocol $Protocol -UseNetstatOnly:$UseNetstatOnly -IncludeRisk:$IncludeRisk
    $payload = [ordered]@{
        SchemaVersion = 1
        CapturedAtUtc = (Get-Date).ToUniversalTime().ToString('o')
        Machine       = $env:COMPUTERNAME
        User          = $env:USERNAME
        IsAdmin       = Test-WinNetMonAdmin
        Protocol      = $Protocol
        Connections   = @($connections)
    }
    $dir = Split-Path -Parent $Path
    if ($dir -and -not (Test-Path -LiteralPath $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    ($payload | ConvertTo-Json -Depth 10) | Set-Content -LiteralPath $Path -Encoding UTF8
    return Get-Item -LiteralPath $Path
}
