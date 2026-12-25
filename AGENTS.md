# DICES — istruzioni per agenti AI collaboratori

Progetto Godot 4.8, portrait 720×1280. Repository privata.

## Regole
- Leggi `README.md` e `ARCHITETTURA_ESPLORAZIONE.md` prima di modificare.
- Non eliminare sistemi, sprite approvati o salvataggi senza approvazione esplicita di Salvatore.
- Lavora su branch dedicati (`feature/...`, `fix/...`), mai commit diretti su `main` senza approvazione.
- Commit piccoli e descrittivi; apri Pull Request verso `main` con cosa cambia, come è stato testato e limiti noti.
- Non committare `.godot/`, build esportate, credenziali, token o salvataggi locali.
- Asset nuovi: nomi inglesi minuscoli con underscore, documenta fonte/licenza; attenzione a IP (Dante, Kratos, Lordran) prima di qualsiasi pubblicazione.
- Meccaniche: numeri espliciti in gioco, niente modificatori nascosti; draft per ruolo Tank/DPS/Supporto, dadi 8 facce, party di 3.
- Verifica in Godot 4.8 (import + run) prima di dichiarare finito; riporta onestamente cosa non è stato testato.

## Struttura
- `project.godot` — configurazione progetto
- `scenes/` — scene Godot
- `scripts/` — GDScript
- `assets/heroes|enemies|backgrounds|music/` — sprite, sfondi, OST
- `data/` — dati di gioco
