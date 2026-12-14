# Techhelp Support Assistent
# Safe-by-default PowerShell startup assistant. AI answers questions but cannot execute arbitrary commands.
$ErrorActionPreference = "Continue"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$ConfigPath = Join-Path $Root "config.json"
$Config = Get-Content $ConfigPath -Raw | ConvertFrom-Json

function Write-Line($Text, $Color = "Gray") {
    Write-Host $Text -ForegroundColor $Color
}
function Find-AppPath([string[]]$Candidates, [string]$CommandName) {
    foreach ($candidate in $Candidates) {
        if ($candidate -and (Test-Path $candidate)) { return $candidate }
    }
    if ($CommandName) {
        $cmd = Get-Command $CommandName -ErrorAction SilentlyContinue
        if ($cmd) { return $cmd.Source }
    }
    return $null
}
function Start-ConfiguredApps {
    Write-Line "`n[START] Starte deine Programme..." Cyan
    $homeDir = $env:USERPROFILE
    $apps = @(
        @{Name="Browser"; Paths=@(); Command=""; Url="https://www.google.com"},
        @{Name="Visual Studio Code"; Paths=@("$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe", "$env:ProgramFiles\Microsoft VS Code\Code.exe"); Command="code"},
        @{Name="Kiro"; Paths=@("$env:LOCALAPPDATA\Programs\Kiro\Kiro.exe", "$env:LOCALAPPDATA\Programs\Kiro\Kiro"); Command="kiro"},
        @{Name="Discord"; Paths=@("$env:LOCALAPPDATA\Discord\Update.exe"); Command=""},
        @{Name="Spotify"; Paths=@("$env:APPDATA\Spotify\Spotify.exe", "$env:LOCALAPPDATA\Microsoft\WindowsApps\Spotify.exe"); Command="spotify"},
        @{Name="Thunderbird"; Paths=@("$env:ProgramFiles\Mozilla Thunderbird\thunderbird.exe", "$env:ProgramFiles(x86)\Mozilla Thunderbird\thunderbird.exe", "$env:LOCALAPPDATA\Programs\Thunderbird\thunderbird.exe"); Command="thunderbird"}
    )
    foreach ($name in $Config.Autostart) {
        if ($name -eq "Eigene Projekte") {
            $projectDir = Join-Path $homeDir "Projekte"
            if (Test-Path $projectDir) {
                Start-Process explorer.exe -ArgumentList "`"$projectDir`""
                Write-Line "[OK] Eigene Projekte: $projectDir" Green
            } else {
                Start-Process explorer.exe -ArgumentList "`"$homeDir`""
                Write-Line "[INFO] Ordner 'Projekte' nicht gefunden; Benutzerordner geöffnet." Yellow
            }
            continue
        }
        $app = $apps | Where-Object { $_.Name -eq $name } | Select-Object -First 1
        if (-not $app) { continue }
        if ($name -eq "Browser") {
            Start-Process $app.Url
            Write-Line "[OK] Browser geöffnet" Green
            continue
        }
        $path = Find-AppPath -Candidates $app.Paths -CommandName $app.Command
        if ($path) {
            if ($name -eq "Discord" -and $path -like "*Update.exe") {
                Start-Process $path -ArgumentList "--processStart Discord.exe"
            } else {
                Start-Process $path
            }
            Write-Line "[OK] $name gestartet" Green
        } elseif ($name -eq "Spotify") {
            try { Start-Process "spotify:"; Write-Line "[INFO] Spotify über App-Link gestartet" Yellow }
            catch { Write-Line "[FEHLER] Spotify nicht gefunden" Yellow }
        } else {
            Write-Line "[FEHLER] $name nicht gefunden. Bitte Installationspfad prüfen." Yellow
        }
    }
}
function Show-Help {
    Write-Line "`nVerfügbare Befehle:" White
    Write-Line "  hilfe                  Diese Hilfe anzeigen"
    Write-Line "  status                 Windows- und Netzwerkstatus anzeigen"
    Write-Line "  programme              Ausgewählte Programme erneut öffnen"
    Write-Line "  projekte               Projektordner öffnen"
    Write-Line "  browser                Standardbrowser öffnen"
    Write-Line "  vscode                 Visual Studio Code öffnen"
    Write-Line "  agenten                Coding-Agenten überwachen"
    Write-Line "  ki <frage>             Gemini fragen"
    Write-Line "  beenden                Assistent schließen"
    Write-Line "`nBeispiele: ki Erkläre mir diesen PowerShell-Fehler | projekte" DarkGray
}
function Show-Status {
    Write-Line "`nSYSTEMSTATUS" White
    Write-Line ("Computer: " + $env:COMPUTERNAME)
    Write-Line ("Windows-Benutzer: " + $env:USERNAME)
    Write-Line ("PowerShell: " + $PSVersionTable.PSVersion)
    try {
        $net = Test-NetConnection -ComputerName "www.google.com" -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue
        if ($net) { Write-Line "Internet: verbunden" Green } else { Write-Line "Internet: nicht erreichbar" Yellow }
    } catch { Write-Line "Internet: Status konnte nicht geprüft werden" Yellow }
}
function Ask-Gemini([string]$Question) {
    if ([string]::IsNullOrWhiteSpace($Config.GeminiApiKey)) {
        Write-Line "Gemini ist noch nicht eingerichtet. Trage deinen API-Schlüssel in config.json ein (GeminiApiKey)." Yellow
        return
    }
    $model = $Config.GeminiModel
    $uri = "https://generativelanguage.googleapis.com/v1beta/models/$model`:generateContent"
    $body = @{
        system_instruction = @{ parts = @(@{ text = "Du bist der Techhelp Support Assistent. Antworte auf Deutsch, klar und praktisch. Du darfst keine Befehle ausführen und keine Änderungen am PC behaupten. Gib nur Erklärungen und sichere Vorschläge." }) }
        contents = @(@{ role = "user"; parts = @(@{ text = $Question }) })
        generationConfig = @{ temperature = 0.6; maxOutputTokens = 1200 }
    } | ConvertTo-Json -Depth 10
    try {
        $response = Invoke-RestMethod -Method Post -Uri ($uri + "?key=" + [uri]::EscapeDataString($Config.GeminiApiKey)) -ContentType "application/json" -Body $body -TimeoutSec 60
        $answer = ($response.candidates[0].content.parts | ForEach-Object { $_.text }) -join "`n"
        if ($answer) { Write-Line "`nGEMINI" Cyan; Write-Host $answer }
        else { Write-Line "Die KI hat keine Textantwort geliefert." Yellow }
    } catch {
        Write-Line ("Gemini-Fehler: " + $_.Exception.Message) Red
        Write-Line "Prüfe API-Schlüssel, Modellname und dein verfügbares API-Kontingent." Yellow
    }
}
function Open-ProjectFolder {
    $projectDir = Join-Path $env:USERPROFILE "Projekte"
    if (-not (Test-Path $projectDir)) { $projectDir = $env:USERPROFILE }
    Start-Process explorer.exe -ArgumentList "`"$projectDir`""
}

function Open-AgentWatch {
    $watchScript = Join-Path $Root "TechhelpAgentWatch.ps1"
    if (-not (Test-Path -LiteralPath $watchScript -PathType Leaf)) {
        Write-Line "Techhelp Agent Watch wurde nicht gefunden. Bitte die Installation reparieren." Yellow
        return
    }
    $powershell = Join-Path $env:SystemRoot "System32\WindowsPowerShell\v1.0\powershell.exe"
    try {
        Start-Process -FilePath $powershell -ArgumentList "-NoLogo -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$watchScript`"" -WorkingDirectory $Root -ErrorAction Stop
        Write-Line "Techhelp Agent Watch geöffnet." Green
    } catch {
        Write-Line ("Agent Watch konnte nicht gestartet werden: " + $_.Exception.Message) Red
    }
}

function Open-App([string]$AppName) {
    switch ($AppName.ToLowerInvariant()) {
        { $_ -in @("browser","chrome","edge") } { Start-Process "https://www.google.com"; return }
        { $_ -in @("vscode","visual studio code","code") } { Open-VSCode; return }
        { $_ -in @("agenten","agent watch","techhelp agent watch") } { Open-AgentWatch; return }
        "kiro" {
            $path = Find-AppPath -Candidates @("$env:LOCALAPPDATA\Programs\Kiro\Kiro.exe") -CommandName "kiro"
            if ($path) { Start-Process $path } else { Write-Line "Kiro wurde nicht gefunden." Yellow }
            return
        }
        "discord" {
            $path = Find-AppPath -Candidates @("$env:LOCALAPPDATA\Discord\Update.exe") -CommandName ""
            if ($path) { Start-Process $path -ArgumentList "--processStart Discord.exe" } else { Write-Line "Discord wurde nicht gefunden." Yellow }
            return
        }
        "spotify" {
            $path = Find-AppPath -Candidates @("$env:APPDATA\Spotify\Spotify.exe", "$env:LOCALAPPDATA\Microsoft\WindowsApps\Spotify.exe") -CommandName "spotify"
            if ($path) { Start-Process $path } else { Start-Process "spotify:" }
            return
        }
        "thunderbird" {
            $path = Find-AppPath -Candidates @("$env:ProgramFiles\Mozilla Thunderbird\thunderbird.exe", "${env:ProgramFiles(x86)}\Mozilla Thunderbird\thunderbird.exe", "$env:LOCALAPPDATA\Programs\Thunderbird\thunderbird.exe") -CommandName "thunderbird"
            if ($path) { Start-Process $path } else { Write-Line "Thunderbird wurde nicht gefunden." Yellow }
            return
        }
        { $_ -in @("projekte","projektordner","eigene projekte") } { Open-ProjectFolder; return }
        default { Write-Line "Diese App ist nicht in der sicheren Startliste." Yellow }
    }
}

function Open-VSCode {
    $path = Find-AppPath -Candidates @("$env:LOCALAPPDATA\Programs\Microsoft VS Code\Code.exe", "$env:ProgramFiles\Microsoft VS Code\Code.exe") -CommandName "code"
    if ($path) { Start-Process $path } else { Write-Line "VS Code wurde nicht gefunden." Yellow }
}

Clear-Host
Write-Line "====================================================" DarkCyan
Write-Line "          TECHHELP SUPPORT ASSISTENT" Cyan
Write-Line "====================================================" DarkCyan
Write-Line "Assistent gestartet. Warte auf deinen Befehl..." Gray
Write-Line "`nAssistent bereit. Gemini: $(if ($Config.GeminiApiKey) {'konfiguriert'} else {'API-Schlüssel fehlt'})" Green
Show-Help

$running = $true
while ($running) {
    $inputText = Read-Host "`nTECHHELP"
    if ([string]::IsNullOrWhiteSpace($inputText)) { continue }
    $parts = $inputText.Trim() -split '\s+', 2
    $command = $parts[0].ToLowerInvariant()
    $argument = if ($parts.Count -gt 1) { $parts[1] } else { "" }
    switch ($command) {
        { $_ -in @("hilfe","help","?") } { Show-Help }
        "status" { Show-Status }
        "programme" { Start-ConfiguredApps }
        "projekte" { Open-ProjectFolder }
        "browser" { Start-Process "https://www.google.com" }
        "vscode" { Open-VSCode }
        { $_ -in @("agenten","agentwatch") } { Open-AgentWatch }
        "ki" {
            if ($argument) { Ask-Gemini $argument }
            else { Write-Line "Bitte eine Frage anhängen: ki Wie kann ich ...?" Yellow }
        }
        { $_ -in @("beenden","exit","quit") } { Write-Line "Assistent beendet." Cyan; $running = $false }
        default {
            if ($inputText -match '^(öffne|starte)\s+(.+)$') { Open-App $Matches[2] }
            else { Ask-Gemini $inputText }
        }
    }
}
