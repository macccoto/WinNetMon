#requires -Version 5.1
<#
.SYNOPSIS
  WinNetMon — WPF GUI (PowerShell + WPF, no extra dependencies).

.EXAMPLE
  powershell -Sta -ExecutionPolicy Bypass -File .\WinNetMon.Gui.ps1
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([System.Threading.Thread]::CurrentThread.GetApartmentState() -ne [System.Threading.ApartmentState]::STA) {
    $exe = (Get-Process -Id $PID -ErrorAction SilentlyContinue).Path
    if (-not $exe) { $exe = "$env:Windir\System32\WindowsPowerShell\v1.0\powershell.exe" }
    Start-Process -FilePath $exe -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Sta', '-File', "`"$PSCommandPath`""
    ) | Out-Null
    exit
}

$ModuleRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
Import-Module (Join-Path $ModuleRoot 'WinNetMon.psd1') -Force

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml

[xml]$xamlXml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="WinNetMon" Height="720" Width="1080"
        WindowStartupLocation="CenterScreen"
        Background="#FFF5F5F5"
        FontFamily="Segoe UI" FontSize="13">
  <Window.Resources>
    <Style TargetType="GroupBox">
      <Setter Property="Padding" Value="8"/>
      <Setter Property="Margin" Value="0,0,0,10"/>
    </Style>
    <Style TargetType="Button">
      <Setter Property="Padding" Value="10,4"/>
      <Setter Property="Margin" Value="0,0,8,0"/>
      <Setter Property="MinWidth" Value="88"/>
    </Style>
    <Style TargetType="DataGrid">
      <Setter Property="AutoGenerateColumns" Value="True"/>
      <Setter Property="IsReadOnly" Value="True"/>
      <Setter Property="SelectionMode" Value="Extended"/>
      <Setter Property="CanUserAddRows" Value="False"/>
      <Setter Property="CanUserDeleteRows" Value="False"/>
      <Setter Property="AlternationCount" Value="2"/>
      <Setter Property="GridLinesVisibility" Value="Horizontal"/>
      <Setter Property="HeadersVisibility" Value="Column"/>
    </Style>
  </Window.Resources>
  <DockPanel Margin="12">
    <Border DockPanel.Dock="Bottom" Background="#FFE8E8E8" Padding="8" Margin="0,8,0,0">
      <TextBlock x:Name="StatusText" TextWrapping="Wrap" Foreground="#FF333333"/>
    </Border>
    <TabControl x:Name="MainTabs" Background="Transparent">
      <TabItem Header="Connections">
        <DockPanel Margin="0,8,0,0">
          <GroupBox DockPanel.Dock="Top" Header="Query">
            <StackPanel>
              <WrapPanel Margin="0,0,0,8">
                <TextBlock VerticalAlignment="Center" Margin="0,0,8,0">Protocol</TextBlock>
                <ComboBox x:Name="ProtocolCombo" Width="96" SelectedIndex="0">
                  <ComboBoxItem Content="Tcp"/>
                  <ComboBoxItem Content="Udp"/>
                  <ComboBoxItem Content="All"/>
                </ComboBox>
                <CheckBox x:Name="NetstatCheck" Margin="16,0,0,0" VerticalAlignment="Center">Use netstat only</CheckBox>
                <CheckBox x:Name="RiskCheck" Margin="16,0,0,0" VerticalAlignment="Center" IsChecked="True">Risk score</CheckBox>
                <CheckBox x:Name="AutoRefreshCheck" Margin="16,0,0,0" VerticalAlignment="Center">Auto-refresh</CheckBox>
                <TextBlock VerticalAlignment="Center" Margin="12,0,4,0">Interval (s)</TextBlock>
                <TextBox x:Name="IntervalBox" Width="48" Text="15" VerticalAlignment="Center"/>
              </WrapPanel>
              <StackPanel Orientation="Horizontal">
                <Button x:Name="BtnRefresh" Content="Refresh now"/>
                <Button x:Name="BtnSaveSnap" Content="Save snapshot…"/>
              </StackPanel>
            </StackPanel>
          </GroupBox>
          <DataGrid x:Name="ConnGrid"/>
        </DockPanel>
      </TabItem>
      <TabItem Header="Snapshot diff">
        <Grid Margin="0,8,0,0">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="*"/>
          </Grid.RowDefinitions>
          <GroupBox Grid.Row="0" Header="Files">
            <DockPanel LastChildFill="True">
              <StackPanel DockPanel.Dock="Bottom" Orientation="Horizontal" Margin="0,12,0,0">
                <Button x:Name="BtnCompare" Content="Compare"/>
              </StackPanel>
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="Auto"/>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <Grid.RowDefinitions>
                  <RowDefinition Height="Auto"/>
                  <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>
                <TextBlock Grid.Row="0" Grid.Column="0" VerticalAlignment="Center" Margin="0,0,8,6">Baseline</TextBlock>
                <TextBox x:Name="BaselineBox" Grid.Row="0" Grid.Column="1" Margin="0,0,8,6" VerticalAlignment="Center"/>
                <Button x:Name="BtnBrowseBaseline" Grid.Row="0" Grid.Column="2" Content="Browse…" Margin="0,0,0,6"/>
                <TextBlock Grid.Row="1" Grid.Column="0" VerticalAlignment="Center" Margin="0,0,8,0">Current</TextBlock>
                <TextBox x:Name="CurrentBox" Grid.Row="1" Grid.Column="1" Margin="0,0,8,0" VerticalAlignment="Center"/>
                <Button x:Name="BtnBrowseCurrent" Grid.Row="1" Grid.Column="2" Content="Browse…"/>
              </Grid>
            </DockPanel>
          </GroupBox>
          <GroupBox Grid.Row="1" Header="Added" Margin="0,0,0,6">
            <DataGrid x:Name="AddedGrid"/>
          </GroupBox>
          <GroupBox Grid.Row="2" Header="Removed">
            <DataGrid x:Name="RemovedGrid"/>
          </GroupBox>
        </Grid>
      </TabItem>
      <TabItem Header="Trace helpers">
        <StackPanel Margin="0,16,0,0">
          <TextBlock TextWrapping="Wrap" Foreground="#FF555555" Margin="0,0,0,12">
            netsh trace and pktmon usually require an elevated PowerShell session. Errors are shown in the status bar.
          </TextBlock>
          <WrapPanel>
            <Button x:Name="BtnTraceStart" Content="netsh trace start"/>
            <Button x:Name="BtnTraceStop" Content="netsh trace stop"/>
            <Button x:Name="BtnPktStart" Content="pktmon start"/>
            <Button x:Name="BtnPktStop" Content="pktmon stop"/>
          </WrapPanel>
        </StackPanel>
      </TabItem>
    </TabControl>
  </DockPanel>
</Window>
'@

$reader = [System.Xml.XmlNodeReader]::new($xamlXml.Window)
$window = [Windows.Markup.XamlReader]::Load($reader)

function Get-SelectedProtocol {
    param([System.Windows.Controls.ComboBox]$Combo)
    $item = $Combo.SelectedItem
    if ($item -is [System.Windows.Controls.ComboBoxItem]) {
        return [string]$item.Content
    }
    return 'Tcp'
}

function ConvertTo-ConnectionRow {
    param([object[]]$Rows)
    $list = [System.Collections.Generic.List[object]]::new()
    foreach ($r in $Rows) {
        $rf = $r.RiskFactors
        if ($rf -is [string]) { $rfDisplay = $rf }
        elseif ($rf) { $rfDisplay = ($rf -join '; ') }
        else { $rfDisplay = '' }

        [void]$list.Add([pscustomobject]@{
            Protocol       = $r.Protocol
            LocalAddress   = $r.LocalAddress
            LocalPort      = $r.LocalPort
            RemoteAddress  = $r.RemoteAddress
            RemotePort     = $r.RemotePort
            State          = $r.State
            OwningProcess  = $r.OwningProcess
            ProcessName    = $r.ProcessName
            Path           = $r.Path
            Source         = $r.Source
            RiskScore      = $r.RiskScore
            RiskFactors    = $rfDisplay
          })
    }
    return ,$list
}

function Update-Status {
    param([string]$Message)
    $script:StatusText.Text = $Message
}

$ConnGrid = $window.FindName('ConnGrid')
$ProtocolCombo = $window.FindName('ProtocolCombo')
$NetstatCheck = $window.FindName('NetstatCheck')
$RiskCheck = $window.FindName('RiskCheck')
$AutoRefreshCheck = $window.FindName('AutoRefreshCheck')
$IntervalBox = $window.FindName('IntervalBox')
$BtnRefresh = $window.FindName('BtnRefresh')
$BtnSaveSnap = $window.FindName('BtnSaveSnap')
$BaselineBox = $window.FindName('BaselineBox')
$CurrentBox = $window.FindName('CurrentBox')
$BtnBrowseBaseline = $window.FindName('BtnBrowseBaseline')
$BtnBrowseCurrent = $window.FindName('BtnBrowseCurrent')
$BtnCompare = $window.FindName('BtnCompare')
$AddedGrid = $window.FindName('AddedGrid')
$RemovedGrid = $window.FindName('RemovedGrid')
$BtnTraceStart = $window.FindName('BtnTraceStart')
$BtnTraceStop = $window.FindName('BtnTraceStop')
$BtnPktStart = $window.FindName('BtnPktStart')
$BtnPktStop = $window.FindName('BtnPktStop')
$StatusText = $window.FindName('StatusText')

$script:RefreshTimer = $null

function Invoke-ConnRefresh {
    try {
        $proto = Get-SelectedProtocol -Combo $ProtocolCombo
        $net = $NetstatCheck.IsChecked -eq $true
        $risk = $RiskCheck.IsChecked -eq $true
        $raw = Get-WinNetMonConnection -Protocol $proto -UseNetstatOnly:$net -IncludeRisk:$risk
        $display = ConvertTo-ConnectionRow -Rows $raw
        $ConnGrid.ItemsSource = $display
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = [Security.Principal.WindowsPrincipal]::new($identity)
        $admin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        Update-Status ("Rows: {0} · Protocol: {1} · Admin: {2} · {3}" -f @($raw).Count, $proto, $admin, (Get-Date).ToString('HH:mm:ss'))
    }
    catch {
        Update-Status ("Refresh failed: {0}" -f $_.Exception.Message)
    }
}

$BtnRefresh.add_Click({ Invoke-ConnRefresh })

$BtnSaveSnap.add_Click({
    try {
        $dlg = [Microsoft.Win32.SaveFileDialog]::new()
        $dlg.Filter = 'JSON (*.json)|*.json|All files|*.*'
        $dlg.FileName = ('snapshot-{0}.json' -f (Get-Date).ToUniversalTime().ToString('yyyyMMddHHmmss'))
        $dlg.InitialDirectory = Join-Path $env:TEMP 'WinNetMon'
        if (-not (Test-Path -LiteralPath $dlg.InitialDirectory)) {
            New-Item -ItemType Directory -Path $dlg.InitialDirectory -Force | Out-Null
        }
        if ($dlg.ShowDialog() -ne $true) { return }
        $proto = Get-SelectedProtocol -Combo $ProtocolCombo
        $net = $NetstatCheck.IsChecked -eq $true
        $risk = $RiskCheck.IsChecked -eq $true
        Save-WinNetMonSnapshot -Path $dlg.FileName -Protocol $proto -UseNetstatOnly:$net -IncludeRisk:$risk | Out-Null
        Update-Status ("Saved snapshot: {0}" -f $dlg.FileName)
    }
    catch {
        Update-Status ("Save failed: {0}" -f $_.Exception.Message)
    }
})

$BtnBrowseBaseline.add_Click({
    $o = [Microsoft.Win32.OpenFileDialog]::new()
    $o.Filter = 'JSON (*.json)|*.json|All files|*.*'
    if ($o.ShowDialog() -eq $true) { $BaselineBox.Text = $o.FileName }
})

$BtnBrowseCurrent.add_Click({
    $o = [Microsoft.Win32.OpenFileDialog]::new()
    $o.Filter = 'JSON (*.json)|*.json|All files|*.*'
    if ($o.ShowDialog() -eq $true) { $CurrentBox.Text = $o.FileName }
})

$BtnCompare.add_Click({
    try {
        $b = $BaselineBox.Text.Trim()
        $c = $CurrentBox.Text.Trim()
        if (-not $b -or -not $c) {
            Update-Status 'Select baseline and current JSON files.'
            return
        }
        $diff = Compare-WinNetMonSnapshot -BaselinePath $b -CurrentPath $c -PassThru -ErrorAction Stop
        $AddedGrid.ItemsSource = @(ConvertTo-ConnectionRow -Rows @($diff.Added))
        $RemovedGrid.ItemsSource = @(ConvertTo-ConnectionRow -Rows @($diff.Removed))
        Update-Status ("Diff · Added: {0} · Removed: {1}" -f $diff.AddedCount, $diff.RemovedCount)
    }
    catch {
        Update-Status ("Compare failed: {0}" -f $_.Exception.Message)
    }
})

$BtnTraceStart.add_Click({
    try {
        $r = Start-WinNetMonNetshTrace
        Update-Status ("netsh trace started · {0}" -f $r.TraceFile)
    }
    catch {
        Update-Status ("netsh trace start: {0}" -f $_.Exception.Message)
    }
})

$BtnTraceStop.add_Click({
    try {
        Stop-WinNetMonNetshTrace
        Update-Status 'netsh trace stopped.'
    }
    catch {
        Update-Status ("netsh trace stop: {0}" -f $_.Exception.Message)
    }
})

$BtnPktStart.add_Click({
    try {
        Start-WinNetMonPktmon
        Update-Status 'pktmon start issued.'
    }
    catch {
        Update-Status ("pktmon start: {0}" -f $_.Exception.Message)
    }
})

$BtnPktStop.add_Click({
    try {
        Stop-WinNetMonPktmon
        Update-Status 'pktmon stop issued.'
    }
    catch {
        Update-Status ("pktmon stop: {0}" -f $_.Exception.Message)
    }
})

function Sync-TimerInterval {
    if (-not $script:RefreshTimer) { return }
    $parsed = 15
    [void][int]::TryParse($IntervalBox.Text, [ref]$parsed)
    if ($parsed -lt 3) { $parsed = 3 }
    $script:RefreshTimer.Interval = [TimeSpan]::FromSeconds($parsed)
}

$IntervalBox.add_TextChanged({ Sync-TimerInterval })

$AutoRefreshCheck.add_Checked({
    Sync-TimerInterval
    if ($script:RefreshTimer) { $script:RefreshTimer.Start() }
    Update-Status 'Auto-refresh on.'
})
$AutoRefreshCheck.add_Unchecked({
    if ($script:RefreshTimer) { $script:RefreshTimer.Stop() }
    Update-Status 'Auto-refresh off.'
})

$window.add_Loaded({
    $script:RefreshTimer = [System.Windows.Threading.DispatcherTimer]::new()
    $script:RefreshTimer.add_Tick({ Invoke-ConnRefresh })
    Sync-TimerInterval
    Invoke-ConnRefresh
    if ($AutoRefreshCheck.IsChecked -eq $true) {
        $script:RefreshTimer.Start()
    }
})

$window.ShowDialog() | Out-Null
