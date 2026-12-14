$ErrorActionPreference = "Stop"
$installDir = Join-Path $env:LOCALAPPDATA "TechhelpSupportAssistent"
New-Item -ItemType Directory -Force -Path $installDir | Out-Null
$sourceDir = Split-Path -Parent $MyInvocation.MyCommand.Path
Copy-Item (Join-Path $sourceDir "TechhelpSupportAssistent.ps1") $installDir -Force
Copy-Item (Join-Path $sourceDir "TechhelpAgentWatch.ps1") $installDir -Force
$configPath = Join-Path $installDir "config.json"
if (-not (Test-Path -LiteralPath $configPath)) {
    Copy-Item (Join-Path $sourceDir "config.example.json") $configPath
}

$target = Join-Path $installDir "TechhelpSupportAssistent.ps1"
$startupDir = [Environment]::GetFolderPath("Startup")
$shortcutPath = Join-Path $startupDir "Techhelp Support Assistent.lnk"
$wsh = New-Object -ComObject WScript.Shell
$shortcut = $wsh.CreateShortcut($shortcutPath)
$shortcut.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$shortcut.Arguments = "-NoLogo -NoProfile -ExecutionPolicy Bypass -File `"$target`""
$shortcut.WorkingDirectory = $installDir
$shortcut.Description = "Startet den Techhelp Support Assistenten"
$shortcut.Save()

Write-Host ""
Write-Host "Installation abgeschlossen." -ForegroundColor Green
Write-Host "Startordner: $installDir"
Write-Host "Autostart-Verknüpfung: $shortcutPath"
Write-Host "Der Assistent startet beim nächsten Windows-Login automatisch."
Write-Host "Zum sofortigen Testen starte jetzt:"
Write-Host "powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$target`""
