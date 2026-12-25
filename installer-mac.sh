#!/bin/bash
# Installerer (eller oppdaterer) EnkeltRegnskap på Mac. Brukeren limer inn én linje i Terminal:
#
#   curl -fsSL https://raw.githubusercontent.com/SimenStensland/enkeltregnskap-utgivelser/main/installer-mac.sh | bash
#
# Hva skriptet gjør:
#   1. Laster ned siste utgave (zip) og sjekker sjekksummen mot SHA256SUMS i samme utgivelse.
#   2. Avslutter appen hvis den kjører (dataene ligger et annet sted og blir ikke rørt).
#   3. Legger appen i Programmer (eller ~/Programmer hvis brukeren ikke kan skrive i Programmer) og åpner den.
# Filer som lastes ned med curl får ikke «lastet ned fra Internett»-merket, så macOS viser ingen advarsel.
# Appen er signert med det faste sertifikatet (se packaging/signer-mac.sh).
#
# For testing: ENKELTREGNSKAP_URL (mappe med filene) og ENKELTREGNSKAP_MAL (målmappe) kan overstyres,
# og ENKELTREGNSKAP_IKKE_APNE=1 hindrer at appen åpnes.
set -euo pipefail

URL="${ENKELTREGNSKAP_URL:-https://github.com/SimenStensland/enkeltregnskap-utgivelser/releases/latest/download}"
ZIP="EnkeltRegnskap-mac.zip"
APP="EnkeltRegnskap.app"

si() { printf '\n\033[1m%s\033[0m\n' "$*"; }
stopp() { printf '\n\033[31m%s\033[0m\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] || stopp "Dette skriptet er for Mac. På Windows: se installasjonsveiledningen."
[ "$(uname -m)" = "arm64" ] || stopp "Denne utgaven krever en Mac med Apple-brikke (M1 eller nyere). Gi beskjed, så ser vi på en utgave for Intel-Mac."

MAPPE="$(mktemp -d -t enkeltregnskap)"
trap 'rm -rf "$MAPPE"' EXIT

si "Laster ned EnkeltRegnskap …"
fremdrift="-sS"; [ -t 1 ] && fremdrift="--progress-bar"  # fremdriftslinje bare i Terminal, ikke i loggfila
curl -fL "$fremdrift" "$URL/$ZIP" -o "$MAPPE/$ZIP" || stopp "Nedlastingen feilet. Sjekk nettet og prøv igjen."
curl -fsSL "$URL/SHA256SUMS" -o "$MAPPE/SHA256SUMS" || stopp "Fant ikke sjekksummen. Prøv igjen om litt."

forventet="$(grep " $ZIP\$" "$MAPPE/SHA256SUMS" | awk '{print $1}')"
faktisk="$(shasum -a 256 "$MAPPE/$ZIP" | awk '{print $1}')"
[ -n "$forventet" ] && [ "$forventet" = "$faktisk" ] || stopp "Fila er ikke som den skal (feil sjekksum). Ingenting er installert."

si "Pakker ut …"
ditto -x -k "$MAPPE/$ZIP" "$MAPPE/ut"
[ -d "$MAPPE/ut/$APP" ] || stopp "Fant ikke appen i nedlastingen. Ingenting er installert."
codesign --verify --deep --strict "$MAPPE/ut/$APP" 2>/dev/null || stopp "Appens signatur stemmer ikke. Ingenting er installert."

# Avslutt appen hvis den kjører, så den kan byttes ut. «pgrep -a»: ellers hoppes appen over når det er den som
# startet skriptet («Oppdater nå» i appen), fordi pgrep som standard utelater sine egne foreldreprosesser.
if pgrep -af "/$APP/Contents/MacOS/" >/dev/null 2>&1; then
  si "Avslutter EnkeltRegnskap som kjører …"
  port="$(cat "${DATA_DIR:-$HOME/Library/Application Support/EnkeltRegnskap}/kjorer.port" 2>/dev/null || echo 8765)"
  curl -fs -X POST "http://127.0.0.1:${port}/api/avslutt" >/dev/null 2>&1 || true
  for _ in $(seq 1 20); do pgrep -af "/$APP/Contents/MacOS/" >/dev/null 2>&1 || break; sleep 0.5; done
  pgrep -af "/$APP/Contents/MacOS/" >/dev/null 2>&1 && stopp "Appen kjører fortsatt. Avslutt den (Innstillinger → Avslutt) og kjør kommandoen på nytt."
fi

if [ -n "${ENKELTREGNSKAP_MAL:-}" ]; then
  MAL="$ENKELTREGNSKAP_MAL"
elif [ -d "/Applications/$APP" ]; then  # oppdatering: bytt ut den som finnes, ikke lag en kopi til
  MAL="/Applications"
elif [ -d "$HOME/Applications/$APP" ]; then
  MAL="$HOME/Applications"
elif [ -w /Applications ]; then
  MAL="/Applications"
else
  MAL="$HOME/Applications"
fi
mkdir -p "$MAL"

si "Installerer i $MAL …"
if [ -d "$MAL/$APP" ]; then
  mv "$MAL/$APP" "$MAPPE/gammel.app"  # den gamle utgaven fjernes sammen med den midlertidige mappen
fi
ditto "$MAPPE/ut/$APP" "$MAL/$APP"

si "Ferdig! EnkeltRegnskap ligger i $MAL."
echo "Dataene dine ligger i ~/Library/Application Support/EnkeltRegnskap og blir med ved oppdateringer."
echo "Ny versjon senere: kjør den samme kommandoen igjen."
if [ -z "${ENKELTREGNSKAP_IKKE_APNE:-}" ]; then
  open "$MAL/$APP"
fi
