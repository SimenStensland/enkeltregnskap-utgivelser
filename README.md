# Installere EnkeltRegnskap (beta)

EnkeltRegnskap er et regnskapsprogram for enkeltpersonforetak. Det kjører på din egen maskin, og dataene dine
ligger bare der. Dette er en tidlig testversjon.

Installasjonen er én kommando som du limer inn. Den laster ned programmet, sjekker at fila er ekte, legger det på
riktig plass og åpner det. Samme kommando oppdaterer til ny versjon senere. Dataene dine blir ikke rørt.

## Mac (M1 eller nyere)

1. Åpne **Terminal** (trykk ⌘ + mellomrom, skriv «Terminal» og trykk Enter).
2. Lim inn denne linjen og trykk Enter:

   ```bash
   curl -fsSL https://raw.githubusercontent.com/SimenStensland/enkeltregnskap-utgivelser/main/installer-mac.sh | bash
   ```

3. Vent til det står «Ferdig!». Appen åpnes av seg selv, og ligger i Programmer.

## Windows 10 og 11

1. Trykk på Start, skriv **PowerShell** og åpne «Windows PowerShell» (ikke som administrator).
2. Lim inn denne linjen (høyreklikk limer inn) og trykk Enter:

   ```powershell
   irm https://raw.githubusercontent.com/SimenStensland/enkeltregnskap-utgivelser/main/installer-windows.ps1 | iex
   ```

3. Vent til det står «Ferdig!». Appen åpnes av seg selv, og ligger i Start-menyen og på skrivebordet.

## Ny versjon

Kjør den samme kommandoen igjen. Du får beskjed når det kommer en ny versjon.

## Er det trygt å lime inn en kommando?

Bare lim inn kommandoer fra kilder du stoler på. Denne henter programmet fra GitHub, sjekker sjekksummen og
installerer bare i din egen brukermappe/Programmer. Du kan lese hele skriptet først: åpne adressen i kommandoen
i nettleseren.

## Hvor ting ligger

| | Mac | Windows |
|---|---|---|
| Programmet | Programmer → EnkeltRegnskap | `%LOCALAPPDATA%\Programs\EnkeltRegnskap` |
| Dataene dine | `~/Library/Application Support/EnkeltRegnskap` | `%APPDATA%\EnkeltRegnskap` |

Ta sikkerhetskopi under Innstillinger før du fører mye ekte. Feil eller spørsmål: gi beskjed til den som sendte
deg lenken.

## Avinstallere

- **Mac:** Flytt EnkeltRegnskap fra Programmer til papirkurven.
- **Windows:** Slett mappen `%LOCALAPPDATA%\Programs\EnkeltRegnskap` og snarveiene.

Dataene blir liggende til du sletter datamappen selv.
