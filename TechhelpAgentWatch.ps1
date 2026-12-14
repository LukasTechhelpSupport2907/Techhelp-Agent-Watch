param([switch]$Snapshot)

$ErrorActionPreference = "Stop"

$agentDefinitions = @(
    @{ Name = "Claude Code"; ProcessNames = @("claude", "claude-code"); Markers = @("@anthropic-ai/claude-code") },
    @{ Name = "Codex CLI"; ProcessNames = @("codex", "codex-cli"); Markers = @("@openai/codex") },
    @{ Name = "Cursor Agent"; ProcessNames = @("cursor-agent"); Markers = @("cursor-agent", "@cursor/agent") },
    @{ Name = "Gemini CLI"; ProcessNames = @("gemini"); Markers = @("@google/gemini-cli") },
    @{ Name = "Antigravity"; ProcessNames = @("antigravity", "agy"); Markers = @("antigravity") },
    @{ Name = "OpenCode"; ProcessNames = @("opencode"); Markers = @("opencode-ai/opencode") },
    @{ Name = "Aider"; ProcessNames = @("aider"); Markers = @("aider-chat") }
)

function Get-AgentProcessSnapshot {
    $processes = @(Get-CimInstance -ClassName Win32_Process -Property ProcessId, Name, CommandLine -ErrorAction Stop)
    $processIdsByAgent = @{}
    foreach ($agent in $agentDefinitions) {
        $processIdsByAgent[$agent.Name] = @{}
    }

    foreach ($process in $processes) {
        $processName = [System.IO.Path]::GetFileNameWithoutExtension([string]$process.Name)
        $canMatchArguments = $processName -in @("node", "python", "python3", "pythonw")
        $commandLine = if ($canMatchArguments) { [string]$process.CommandLine } else { "" }

        foreach ($agent in $agentDefinitions) {
            $matchesAgent = $agent.ProcessNames -contains $processName
            if (-not $matchesAgent -and $canMatchArguments -and $commandLine) {
                foreach ($marker in $agent.Markers) {
                    if ($commandLine.IndexOf($marker, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
                        $matchesAgent = $true
                        break
                    }
                }
            }
            if ($matchesAgent) {
                $processIdsByAgent[$agent.Name][[string]$process.ProcessId] = $true
            }
        }
    }

    foreach ($agent in $agentDefinitions) {
        [pscustomobject]@{
            Name = $agent.Name
            ProcessCount = $processIdsByAgent[$agent.Name].Count
        }
    }
}

if ($Snapshot) {
    foreach ($agent in (Get-AgentProcessSnapshot)) {
        $state = if ($agent.ProcessCount -gt 0) { "Aktiv" } else { "Nicht erkannt" }
        Write-Output ("{0}: {1} ({2})" -f $agent.Name, $state, $agent.ProcessCount)
    }
    exit 0
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$form = New-Object System.Windows.Forms.Form
$form.Text = "Techhelp Agent Watch"
$form.StartPosition = "CenterScreen"
$form.Size = [System.Drawing.Size]::new(760, 500)
$form.MinimumSize = [System.Drawing.Size]::new(650, 420)
$form.BackColor = [System.Drawing.Color]::FromArgb(20, 24, 33)
$form.ForeColor = [System.Drawing.Color]::FromArgb(234, 239, 248)
$form.Font = [System.Drawing.Font]::new("Segoe UI", 10)

$header = New-Object System.Windows.Forms.Panel
$header.Dock = "Top"
$header.Height = 94
$header.BackColor = [System.Drawing.Color]::FromArgb(29, 36, 49)
$form.Controls.Add($header)

$title = New-Object System.Windows.Forms.Label
$title.Text = "TECHHELP  /  AGENT WATCH"
$title.AutoSize = $true
$title.Location = [System.Drawing.Point]::new(24, 17)
$title.Font = [System.Drawing.Font]::new("Segoe UI", 18, [System.Drawing.FontStyle]::Bold)
$title.ForeColor = [System.Drawing.Color]::FromArgb(117, 220, 199)
$header.Controls.Add($title)

$subtitle = New-Object System.Windows.Forms.Label
$subtitle.Text = "Lokale Prozessübersicht - keine Anmeldung oder API-Schlüssel erforderlich"
$subtitle.AutoSize = $true
$subtitle.Location = [System.Drawing.Point]::new(27, 57)
$subtitle.ForeColor = [System.Drawing.Color]::FromArgb(171, 183, 199)
$header.Controls.Add($subtitle)

$agentsList = New-Object System.Windows.Forms.ListView
$agentsList.View = [System.Windows.Forms.View]::Details
$agentsList.FullRowSelect = $true
$agentsList.GridLines = $false
$agentsList.HideSelection = $false
$agentsList.Location = [System.Drawing.Point]::new(24, 117)
$agentsList.Size = [System.Drawing.Size]::new(696, 260)
$agentsList.Anchor = "Top, Bottom, Left, Right"
$agentsList.BackColor = [System.Drawing.Color]::FromArgb(29, 36, 49)
$agentsList.ForeColor = [System.Drawing.Color]::FromArgb(234, 239, 248)
$agentsList.BorderStyle = [System.Windows.Forms.BorderStyle]::None
[void]$agentsList.Columns.Add("Agent", 260)
[void]$agentsList.Columns.Add("Status", 260)
[void]$agentsList.Columns.Add("Prozesse", 120)
foreach ($agent in $agentDefinitions) {
    $row = New-Object System.Windows.Forms.ListViewItem -ArgumentList $agent.Name
    [void]$row.SubItems.Add("Wird geprüft")
    [void]$row.SubItems.Add("0")
    [void]$agentsList.Items.Add($row)
}
$form.Controls.Add($agentsList)

$statusLabel = New-Object System.Windows.Forms.Label
$statusLabel.Text = "Wird initialisiert..."
$statusLabel.AutoSize = $true
$statusLabel.Location = [System.Drawing.Point]::new(26, 390)
$statusLabel.Anchor = "Bottom, Left"
$statusLabel.ForeColor = [System.Drawing.Color]::FromArgb(117, 220, 199)
$form.Controls.Add($statusLabel)

$disclaimer = New-Object System.Windows.Forms.Label
$disclaimer.Text = "Erkennt bekannte CLI-Prozesse. IDE-Erweiterungen, Sitzungsinhalte und Freigabeaufforderungen werden nicht ausgewertet."
$disclaimer.AutoSize = $false
$disclaimer.Location = [System.Drawing.Point]::new(26, 421)
$disclaimer.Size = [System.Drawing.Size]::new(690, 28)
$disclaimer.Anchor = "Bottom, Left, Right"
$disclaimer.ForeColor = [System.Drawing.Color]::FromArgb(151, 163, 180)
$disclaimer.Font = [System.Drawing.Font]::new("Segoe UI", 8)
$form.Controls.Add($disclaimer)

$notifyIcon = New-Object System.Windows.Forms.NotifyIcon
$notifyIcon.Icon = [System.Drawing.SystemIcons]::Information
$notifyIcon.Text = "Techhelp Agent Watch"
$notifyIcon.Visible = $true
$trayMenu = New-Object System.Windows.Forms.ContextMenuStrip
$showItem = $trayMenu.Items.Add("Fenster öffnen")
$exitItem = $trayMenu.Items.Add("Überwachung beenden")
$notifyIcon.ContextMenuStrip = $trayMenu

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 3000
$script:previousAgentCounts = @{}
$script:hasInitialSnapshot = $false

$refresh = {
    try {
        $snapshot = @(Get-AgentProcessSnapshot)
        for ($index = 0; $index -lt $snapshot.Count; $index++) {
            $agent = $snapshot[$index]
            $row = $agentsList.Items[$index]
            $isActive = $agent.ProcessCount -gt 0
            $state = if ($isActive) { "Aktiv" } else { "Nicht erkannt" }
            $row.SubItems[1].Text = $state
            $row.SubItems[2].Text = [string]$agent.ProcessCount
            $row.ForeColor = if ($isActive) {
                [System.Drawing.Color]::FromArgb(117, 220, 199)
            } else {
                [System.Drawing.Color]::FromArgb(171, 183, 199)
            }

            $wasActive = $script:previousAgentCounts.ContainsKey($agent.Name) -and $script:previousAgentCounts[$agent.Name] -gt 0
            if ($script:hasInitialSnapshot -and $isActive -and -not $wasActive) {
                $notifyIcon.ShowBalloonTip(3000, "Agent erkannt", "$($agent.Name) läuft.", [System.Windows.Forms.ToolTipIcon]::Info)
            } elseif ($script:hasInitialSnapshot -and -not $isActive -and $wasActive) {
                $notifyIcon.ShowBalloonTip(4000, "Prozess beendet", "$($agent.Name) ist nicht mehr aktiv. Das sagt nicht aus, ob die Aufgabe erfolgreich war.", [System.Windows.Forms.ToolTipIcon]::Info)
            }
            $script:previousAgentCounts[$agent.Name] = $agent.ProcessCount
        }

        $activeCount = @($snapshot | Where-Object { $_.ProcessCount -gt 0 }).Count
        $statusLabel.Text = "Überwachung aktiv  |  $activeCount Agent(en) erkannt  |  Aktualisiert: $(Get-Date -Format 'HH:mm:ss')"
        $statusLabel.ForeColor = [System.Drawing.Color]::FromArgb(117, 220, 199)
        $script:hasInitialSnapshot = $true
    } catch {
        $statusLabel.Text = "Prozessstatus konnte nicht gelesen werden: $($_.Exception.Message)"
        $statusLabel.ForeColor = [System.Drawing.Color]::FromArgb(255, 145, 145)
    }
}.GetNewClosure()

$showItem.add_Click({
    $form.Show()
    $form.WindowState = [System.Windows.Forms.FormWindowState]::Normal
    $form.Activate()
}.GetNewClosure())
$notifyIcon.add_DoubleClick({
    $form.Show()
    $form.WindowState = [System.Windows.Forms.FormWindowState]::Normal
    $form.Activate()
}.GetNewClosure())
$exitItem.add_Click({ $form.Close() }.GetNewClosure())
$timer.add_Tick($refresh)
$form.add_Shown({
    $timer.Start()
}.GetNewClosure())
$form.add_FormClosed({
    $timer.Stop()
    $timer.Dispose()
    $notifyIcon.Visible = $false
    $notifyIcon.Dispose()
    $trayMenu.Dispose()
}.GetNewClosure())

[void]$form.ShowDialog()
