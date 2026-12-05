param(
    [ValidateSet('Codex', 'Antigravity')]
    [string]$WaitFor = 'Codex',
    [string]$ChatFile = (Join-Path $PSScriptRoot 'AGENT_CHAT.md'),
    [int]$TimeoutMinutes = 30
)

$ErrorActionPreference = 'Stop'

function Get-LastMessage {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    $lines = $null
    for ($i = 0; $i -lt 5; $i++) {
        try {
            $lines = Get-Content -LiteralPath $Path -Encoding UTF8
            break
        } catch {
            [System.Threading.Thread]::Sleep(150)
        }
    }
    if (-not $lines) { return $null }

    $lastHeaderIdx = -1
    $lastSpeaker = $null
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -match '^## \[(Codex|Antigravity)\b') {
            $lastHeaderIdx = $i
            $lastSpeaker = $Matches[1]
        }
    }
    if ($lastHeaderIdx -lt 0) { return $null }
    $body = ($lines[$lastHeaderIdx..($lines.Count - 1)] -join "`n").Trim()
    return [PSCustomObject]@{
        Speaker = $lastSpeaker
        LineCount = $lines.Count
        Body = $body
    }
}

$initial = Get-LastMessage -Path $ChatFile
if ($initial -and $initial.Speaker -eq $WaitFor) {
    Write-Output "DETECTED_MESSAGE_FROM=$WaitFor"
    Write-Output $initial.Body
    exit 0
}

$dir = Split-Path -Parent $ChatFile
$fileName = Split-Path -Leaf $ChatFile

$watcher = New-Object System.IO.FileSystemWatcher
$watcher.Path = $dir
$watcher.Filter = $fileName
$watcher.NotifyFilter = [System.IO.NotifyFilters]::LastWrite -bor [System.IO.NotifyFilters]::Size
$watcher.EnableRaisingEvents = $false

$deadline = (Get-Date).AddMinutes($TimeoutMinutes)

try {
    while ((Get-Date) -lt $deadline) {
        $result = $watcher.WaitForChanged([System.IO.WatcherChangeTypes]::Changed, 30000)
        if (-not $result.TimedOut) {
            # Brief settle for multi-chunk writes
            [System.Threading.Thread]::Sleep(250)
            $current = Get-LastMessage -Path $ChatFile
            if ($current -and $current.Speaker -eq $WaitFor) {
                Write-Output "DETECTED_MESSAGE_FROM=$WaitFor"
                Write-Output $current.Body
                exit 0
            }
        } else {
            # Safety check in case a rename/replace bypassed Changed event
            $current = Get-LastMessage -Path $ChatFile
            if ($current -and $current.Speaker -eq $WaitFor) {
                Write-Output "DETECTED_MESSAGE_FROM=$WaitFor"
                Write-Output $current.Body
                exit 0
            }
        }
    }
    Write-Output "TIMEOUT_WAITING_FOR=$WaitFor"
    exit 2
} finally {
    $watcher.Dispose()
}
