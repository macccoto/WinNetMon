# WinNetMon

Windows 標準だけに寄せた **接続可視化・スナップショット差分・トレース補助** の CLI / WPF ツールです。Npcap 等の追加ドライバは不要です（Python / 第三者 NuGet パッケージも使いません）。

## 前提

- Windows PowerShell 5.1+（WPF GUI は STA 推奨）
- 接続一覧: `Get-NetTCPConnection` / `netstat` フォールバック
- リスクエンジン（任意）: [.NET SDK](https://dotnet.microsoft.com/download) で `.\build.ps1`

## 使い方

```powershell
Import-Module .\WinNetMon.psd1 -Force
Get-WinNetMonConnection -IncludeRisk | Format-Table -AutoSize

# CLI ランチャー
.\winnetmon.ps1 list -Risk
.\winnetmon.ps1 gui

# C# RiskEngine
.\build.ps1
```

詳細は各スクリプトのコメントと `winnetmon.ps1 help` を参照してください。

## 構成

| パス | 説明 |
|------|------|
| `WinNetMon.psd1` / `.psm1` | モジュール |
| `Public/` / `Private/` | コマンド実装 |
| `winnetmon.ps1` | CLI エントリ |
| `WinNetMon.Gui.ps1` | PowerShell + WPF UI |
| `csharp/WinNetMon.RiskEngine/` | 依存なしコンソール（SDK のみ） |

## ライセンス

プロジェクトにライセンスファイルが無い場合は、リポジトリ所有者の判断で追加してください。
