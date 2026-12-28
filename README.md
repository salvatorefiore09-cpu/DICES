# DICES — Godot 4.8

*A serious world.. full of unserious people..*

Apri Godot 4.8 → Importa → seleziona `project.godot` → F5.

Incluso: menu, Veyrath, Portale, draft Tank/DPS/Supporto (3 scelte/ruolo), Lordran 50 piani, checkpoint 1/18/35, boss 17/34/50, mercanti, tesori, aree ristorative, combattimento a dadi 8 facce, assegnazione dado/eroe, Cura/Difendi, Supporto rianima max 3/fight, Tank Difendi assorbe danno attenuato 25%, Nix singolo con Fuoco/Veleno/Fulmine, stati, Estus/Pozione 25%/Grande 50%, sconfitta 25% oro e 10% Schegge minimo 1, salvataggio `user://dices_save.json`, sprite eroi/nemici/boss, OST Veyrath/Lordran/fight alternate/boss.

Limiti onesti: conversione core giocabile, non parità 1:1 con HTML. Kit completi 13 eroi, rune, Codex, continenti III-VIII, animazioni frame, Devil Trigger film e bilanciamento fine restano da portare/espandere in Godot. Asset IP/licenze da verificare prima pubblicazione commerciale.

## Esplorazione continentale (prototipo Veyrath)
Portale → I Veyrath: mappa isometrica, 10 località, fog of war, percorsi open/blocked/hidden, viaggio automatico con eventi, location giocabili, persistenza geografica nel save. Dettagli e conflitti aperti: `ARCHITETTURA_ESPLORAZIONE.md`.

## Sviluppo collaborativo (umani e agenti AI)
Repository GitHub privata `DICES`, separata da `DarkFantasyRPG`.
Agenti AI (Codex, Gemini, Muse): leggere `AGENTS.md`, lavorare su branch dedicati e aprire Pull Request verso `main`. Accesso concesso dal proprietario tramite invito GitHub o app/integrazione autorizzata dell'agente; mai condividere token o password in chat o nel repo.
