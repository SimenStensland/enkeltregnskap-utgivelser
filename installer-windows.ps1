# Installerer (eller oppdaterer) EnkeltRegnskap på Windows. Brukeren limer inn én linje i PowerShell:
#
#   irm https://raw.githubusercontent.com/SimenStensland/enkeltregnskap-utgivelser/main/installer-windows.ps1 | iex
#
# Skriptet hentes fra raw.githubusercontent.com (tekst med utf-8), ikke som utgivelsesfil (binær), så æøå vises riktig.
#
# Hva skriptet gjør:
#   1. Laster ned siste utgave (zip) og sjekker sjekksummen mot SHA256SUMS i samme utgivelse.
#   2. Avslutter appen hvis den kjører (dataene i %APPDATA%\EnkeltRegnskap blir ikke rørt).
#   3. Legger programmet i %LOCALAPPDATA%\Programs\EnkeltRegnskap (krever ikke administrator), lager snarvei
#      i Start-menyen og på skrivebordet, og åpner appen.
# Filer som lastes ned slik får ikke «lastet ned fra Internett»-merket, så SmartScreen spør ikke.
#
# For testing: $env:ENKELTREGNSKAP_URL (mappe med filene), $env:ENKELTREGNSKAP_MAL (målmappe) og
# $env:ENKELTREGNSKAP_IKKE_APNE=1 (ikke åpne appen, ingen snarveier).
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'  # gjør Invoke-WebRequest mye raskere

# Ikke kall funksjoner «Si» o.l.: korte navn kan være innebygde kortnavn i PowerShell (si = Set-Item).
function Melding($tekst) { Write-Host "`n$tekst" -ForegroundColor Cyan }
function Avbryt($tekst) { Write-Host "`n$tekst" -ForegroundColor Red; throw $tekst }

$url = if ($env:ENKELTREGNSKAP_URL) { $env:ENKELTREGNSKAP_URL } else {
    'https://github.com/SimenStensland/enkeltregnskap-utgivelser/releases/latest/download' }
$zipNavn = 'EnkeltRegnskap-windows.zip'
$programmer = if ($env:ENKELTREGNSKAP_MAL) { $env:ENKELTREGNSKAP_MAL } else { Join-Path $env:LOCALAPPDATA 'Programs' }
$mal = Join-Path $programmer 'EnkeltRegnskap'
$exe = Join-Path $mal 'EnkeltRegnskap.exe'

$tmp = Join-Path ([IO.Path]::GetTempPath()) ("enkeltregnskap-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tmp | Out-Null
try {
    Melding 'Laster ned EnkeltRegnskap ...'
    $zip = Join-Path $tmp $zipNavn
    try {
        Invoke-WebRequest -UseBasicParsing "$url/$zipNavn" -OutFile $zip
        $summer = (Invoke-WebRequest -UseBasicParsing "$url/SHA256SUMS").Content
        if ($summer -is [byte[]]) { $summer = [Text.Encoding]::UTF8.GetString($summer) }
    } catch { Avbryt 'Nedlastingen feilet. Sjekk nettet og prøv igjen.' }

    $linje = ($summer -split "`n") | Where-Object { $_ -match " $([regex]::Escape($zipNavn))\s*$" } | Select-Object -First 1
    $forventet = if ($linje) { ($linje -split '\s+')[0].ToLower() } else { '' }
    $faktisk = (Get-FileHash -Algorithm SHA256 $zip).Hash.ToLower()
    if (-not $forventet -or $forventet -ne $faktisk) { Avbryt 'Fila er ikke som den skal (feil sjekksum). Ingenting er installert.' }

    Melding 'Pakker ut ...'
    $ut = Join-Path $tmp 'ut'
    Expand-Archive -Path $zip -DestinationPath $ut
    if (-not (Test-Path (Join-Path $ut 'EnkeltRegnskap\EnkeltRegnskap.exe'))) { Avbryt 'Fant ikke programmet i nedlastingen. Ingenting er installert.' }

    # Avslutt appen hvis den kjører, så filene kan byttes ut.
    if (Get-Process -Name 'EnkeltRegnskap' -ErrorAction SilentlyContinue) {
        Melding 'Avslutter EnkeltRegnskap som kjører ...'
        $dataMappe = if ($env:DATA_DIR) { $env:DATA_DIR } else { Join-Path $env:APPDATA 'EnkeltRegnskap' }
        $portFil = Join-Path $dataMappe 'kjorer.port'
        $port = if (Test-Path $portFil) { (Get-Content $portFil -Raw).Trim() } else { '8765' }
        try { Invoke-WebRequest -UseBasicParsing -Method Post "http://127.0.0.1:$port/api/avslutt" | Out-Null } catch { }
        for ($i = 0; $i -lt 20 -and (Get-Process -Name 'EnkeltRegnskap' -ErrorAction SilentlyContinue); $i++) { Start-Sleep -Milliseconds 500 }
        if (Get-Process -Name 'EnkeltRegnskap' -ErrorAction SilentlyContinue) {
            Avbryt 'Appen kjører fortsatt. Avslutt den (Innstillinger -> Avslutt) og kjør kommandoen på nytt.' }
    }

    Melding "Installerer i $mal ..."
    New-Item -ItemType Directory -Path $programmer -Force | Out-Null
    if (Test-Path $mal) { Move-Item $mal (Join-Path $tmp 'gammel') }  # den gamle utgaven fjernes med den midlertidige mappen
    Move-Item (Join-Path $ut 'EnkeltRegnskap') $mal

    if (-not $env:ENKELTREGNSKAP_IKKE_APNE) {
        $skall = New-Object -ComObject WScript.Shell
        $steder = @([Environment]::GetFolderPath('Programs'), [Environment]::GetFolderPath('Desktop'))
        foreach ($sted in $steder) {
            $snarvei = $skall.CreateShortcut((Join-Path $sted 'EnkeltRegnskap.lnk'))
            $snarvei.TargetPath = $exe
            $snarvei.WorkingDirectory = $mal
            $snarvei.Save()
        }
    }

    Melding 'Ferdig! EnkeltRegnskap ligger i Start-menyen og på skrivebordet.'
    Write-Host 'Dataene dine ligger i %APPDATA%\EnkeltRegnskap og blir med ved oppdateringer.'
    Write-Host 'Ny versjon senere: kjør den samme kommandoen igjen.'
    if (-not $env:ENKELTREGNSKAP_IKKE_APNE) { Start-Process $exe }
} finally {
    Remove-Item -Recurse -Force $tmp -ErrorAction SilentlyContinue
}
