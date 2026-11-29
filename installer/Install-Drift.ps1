<#
    Drift installer for Windows
    ---------------------------
    Gets everything ready to put Drift on an iPhone:
      1. checks the Apple device driver (iTunes / Apple Devices)
      2. installs iloader (free, open-source sideloading tool) if it is missing
      3. downloads the latest Drift.ipa from GitHub Releases
      4. opens iloader and shows the remaining two clicks

    Nothing is sent anywhere except the downloads from github.com.
    Your Apple ID is only ever typed into iloader itself.

    Usage:  double-click "Install Drift.bat"
            or: powershell -ExecutionPolicy Bypass -File Install-Drift.ps1 [-CheckOnly] [-German]
#>
param(
    [switch]$CheckOnly,
    [switch]$German
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Repo        = 'Leo3ing/drift'
$IpaUrl      = "https://github.com/$Repo/releases/latest/download/Drift.ipa"
$ILoaderUrl  = 'https://github.com/nab138/iloader/releases/latest/download/iloader-windows-x64.msi'
$ITunesUrl   = 'https://www.apple.com/itunes/download/win64'
# English by default; pass -German for German messages.

function T([string]$de, [string]$en) { if ($German) { $de } else { $en } }

function Write-Step([int]$n, [string]$text) {
    Write-Host ''
    Write-Host " [$n/4] $text" -ForegroundColor Magenta
}
function Write-Ok([string]$text)   { Write-Host "   OK  $text" -ForegroundColor Green }
function Write-Warn([string]$text) { Write-Host "   !   $text" -ForegroundColor Yellow }
function Write-Info([string]$text) { Write-Host "       $text" -ForegroundColor Gray }

function Find-ILoader {
    $roots = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    foreach ($entry in (Get-ItemProperty $roots -ErrorAction SilentlyContinue)) {
        if ($entry.DisplayName -and $entry.DisplayName -like '*iloader*') {
            $dir = $entry.InstallLocation
            if ($dir) {
                $exe = Get-ChildItem -Path $dir -Filter '*.exe' -ErrorAction SilentlyContinue |
                    Where-Object { $_.Name -notlike '*unins*' } | Select-Object -First 1
                if ($exe) { return $exe.FullName }
            }
        }
    }
    $candidates = @(
        "$env:LOCALAPPDATA\Programs\iloader\iloader.exe",
        "$env:LOCALAPPDATA\iloader\iloader.exe",
        "$env:ProgramFiles\iloader\iloader.exe"
    )
    foreach ($c in $candidates) { if (Test-Path $c) { return $c } }
    return $null
}

function Get-File([string]$url, [string]$target) {
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $url -OutFile $target -UseBasicParsing
    if (-not (Test-Path $target) -or (Get-Item $target).Length -lt 1024) {
        throw (T "Download fehlgeschlagen: $url" "Download failed: $url")
    }
}

Clear-Host
Write-Host ''
Write-Host '   ____       _  __ _   ' -ForegroundColor Magenta
Write-Host '  |  _ \ _ __(_)/ _| |_ ' -ForegroundColor Magenta
Write-Host '  | | | | ''__| | |_| __|' -ForegroundColor Magenta
Write-Host '  | |_| | |  | |  _| |_ ' -ForegroundColor Magenta
Write-Host '  |____/|_|  |_|_|  \__|' -ForegroundColor Magenta
Write-Host ''
Write-Host (T '  Installer - Standort am iPhone aendern, direkt am iPhone.' '  Installer - change your iPhone location, right on the iPhone.') -ForegroundColor White
if ($CheckOnly) { Write-Warn (T 'Nur-Pruefen-Modus: es wird nichts installiert oder geladen.' 'Check-only mode: nothing will be installed or downloaded.') }

# --- 1. Apple driver -------------------------------------------------------
Write-Step 1 (T 'Apple-Treiber pruefen' 'Checking the Apple device driver')
$appleService = Get-Service -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -like 'Apple Mobile Device*' -or $_.DisplayName -like 'Apple Mobile Device*' }
if ($appleService) {
    Write-Ok (T 'Apple-Treiber gefunden.' 'Apple driver found.')
} else {
    Write-Warn (T 'Kein Apple-Treiber gefunden. Bitte iTunes von apple.com installieren (nicht aus dem Microsoft Store).' 'No Apple driver found. Please install iTunes from apple.com (not from the Microsoft Store).')
    if (-not $CheckOnly) {
        Start-Process $ITunesUrl
        Read-Host (T '       Nach der Installation hier Enter druecken' '       Press Enter once iTunes is installed') | Out-Null
    }
}

# --- 2. iloader --------------------------------------------------------------
Write-Step 2 (T 'iloader pruefen' 'Checking iloader')
$iloader = Find-ILoader
if ($iloader) {
    Write-Ok (T "iloader ist installiert ($iloader)." "iloader is installed ($iloader).")
} elseif ($CheckOnly) {
    Write-Warn (T 'iloader fehlt (wuerde jetzt installiert).' 'iloader is missing (would be installed now).')
} else {
    Write-Info (T 'iloader wird geladen (kostenlos, Open Source: github.com/nab138/iloader) ...' 'Downloading iloader (free, open source: github.com/nab138/iloader) ...')
    $msi = Join-Path $env:TEMP 'iloader-windows-x64.msi'
    Get-File $ILoaderUrl $msi
    Write-Info (T 'Installiere iloader - bitte Windows-Abfrage bestaetigen ...' 'Installing iloader - please confirm the Windows prompt ...')
    $p = Start-Process msiexec.exe -ArgumentList @('/i', "`"$msi`"", '/passive') -Wait -PassThru
    if ($p.ExitCode -ne 0) { throw (T "iloader-Installation fehlgeschlagen (Code $($p.ExitCode))." "iloader installation failed (code $($p.ExitCode)).") }
    $iloader = Find-ILoader
    Write-Ok (T 'iloader installiert.' 'iloader installed.')
}

# --- 3. Drift.ipa -----------------------------------------------------------
Write-Step 3 (T 'Neueste Drift-Version laden' 'Downloading the latest Drift')
$downloads = Join-Path $env:USERPROFILE 'Downloads'
if (-not (Test-Path $downloads)) { $downloads = $env:TEMP }
$ipa = Join-Path $downloads 'Drift.ipa'
if ($CheckOnly) {
    try {
        $head = Invoke-WebRequest -Uri $IpaUrl -Method Head -UseBasicParsing
        Write-Ok (T "Drift.ipa ist online verfuegbar ($($head.StatusCode))." "Drift.ipa is available online ($($head.StatusCode)).")
    } catch {
        Write-Warn (T "Drift.ipa nicht erreichbar: $IpaUrl" "Drift.ipa not reachable: $IpaUrl")
    }
} else {
    Get-File $IpaUrl $ipa
    Write-Ok (T "Gespeichert: $ipa" "Saved: $ipa")
}

# --- 4. Hand over to iloader -------------------------------------------------
Write-Step 4 (T 'Auf das iPhone installieren' 'Installing on your iPhone')
Write-Host ''
Write-Host (T '   Jetzt nur noch:' '   Only a few clicks left:') -ForegroundColor White
Write-Host (T '   1. iPhone per USB anschliessen, entsperren, "Vertrauen" tippen' '   1. Connect your iPhone via USB, unlock it, tap "Trust"') -ForegroundColor White
Write-Host (T '   2. In iloader mit deiner Apple-ID anmelden (nur beim ersten Mal)' '   2. Sign in to iloader with your Apple ID (first time only)') -ForegroundColor White
Write-Host (T '   3. "Import IPA" klicken und Drift.ipa auswaehlen' '   3. Click "Import IPA" and choose Drift.ipa') -ForegroundColor White
Write-Host (T '      (der Dateipfad ist schon in der Zwischenablage - einfach Strg+V)' '      (the file path is already on your clipboard - just press Ctrl+V)') -ForegroundColor Gray
Write-Host (T '   4. Am iPhone Drift oeffnen - der Assistent erklaert den Rest' '   4. Open Drift on the iPhone - the setup assistant explains the rest') -ForegroundColor White
Write-Host ''

if (-not $CheckOnly) {
    Set-Clipboard -Value $ipa
    Start-Process explorer.exe -ArgumentList "/select,`"$ipa`""
    if ($iloader) {
        Start-Process $iloader
    } else {
        Write-Warn (T 'iloader bitte ueber das Startmenue oeffnen.' 'Please open iloader from the Start menu.')
    }
}

Write-Host (T '   Fertig! Dieses Fenster kann geschlossen werden.' '   Done! You can close this window.') -ForegroundColor Green
Write-Host ''
