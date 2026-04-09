@{
    RootModule        = 'WinNetMon.psm1'
    ModuleVersion     = '1.0.0'
    GUID              = '7f2c8b0a-4e9d-4c1f-9b6a-2d8e0f4a1c3e'
    Author            = 'WinNetMon'
    Description       = 'Windows-native connection monitor with process correlation, snapshot diff, trace helpers, and risk scoring.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @(
        'Get-WinNetMonConnection',
        'Save-WinNetMonSnapshot',
        'Compare-WinNetMonSnapshot',
        'Invoke-WinNetMonMonitor',
        'Start-WinNetMonNetshTrace',
        'Stop-WinNetMonNetshTrace',
        'Start-WinNetMonPktmon',
        'Stop-WinNetMonPktmon'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
}
