# Kit di sviluppo di Grafite

## Preparazione (una volta)

1. Installa Python 3, poi apri il terminale e scrivi `pip install lupa`.
2. Metti questa cartella `grafite-dev` e la cartella `pfQuest` di Keldurn una accanto all'altra:
   ```
   progetto/
     grafite-dev/   (questo kit)
     pfQuest/       (pfQuest per Keldurn, solo da consultare)
   ```
   Non lavorare dentro la cartella AddOns del gioco.
3. Apri Claude Code nella cartella `grafite-dev`. Legge da solo `CLAUDE.md`, dove ci sono le regole di Keldurn.

## Comandi

- `python tools/build.py`: crea `dist/Grafite.zip` e controlla i limiti di Lua di Keldurn.
- `python tools/run_tests.py`: prova Grafite in un gioco finto.

Lo ZIP in `dist/` si installa dal sito: AddOns → Install ZIP, poi Ctrl+Shift+R.
