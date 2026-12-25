# DICES — Audit Milestone 0 e architettura esplorazione continentale

## Audit progetto esistente
- Godot 4.8, portrait 720×1280, una scena `scenes/main.tscn`, un monolite `scripts/main.gd`.
- Sistemi presenti: menu, Veyrath, Portale, draft per ruolo (3 scelte Tank/DPS/Supporto), Lordran legacy 50 piani, combat dadi 8 facce, Estus/pozioni, OST, salvataggio JSON `user://dices_save.json`.
- Assenti prima di questo prototipo: mappa continentale, fog, path network, eventi viaggio, persistenza geografica, dati continenti.

## Implementato (Milestone 1–5, prototipo Veyrath)
- Mappa isometrica placeholder (tile rombo generate da codice), 10 località maggiori (1 insediamento, 2 rovine, 2 territori, 2 speciali, 2 dungeon, 1 boss), marker spedizione animato con tween.
- Path network open/blocked/hidden, BFS, rotte alternative (mine/temple→depths; hidden fields→boss scoperto alle Rovine; blocked fortress→depths sbloccato al Santuario).
- Fog of war su località non scoperte; scoperta per prossimità; stati discovered/explored/completed distinti.
- Eventi viaggio: imboscata, mercante, tesoro, straniero, anomalia, sopravvissuto; pausa/risoluzione/ripresa.
- Location entry giocabile per tutte le 10 (servizi, cura/chiave, combat, boss, interazioni), revisita con obiettivo completato dichiarato.
- Persistenza in `state.world` nello stesso save JSON: scoperte, esplorate, completate, unlock, hidden, boss, eventi. Sconfitta non azzera world.
- Estrazione da mappa/avamposto; combat/draft esistenti riusati.

## Conflitti da decidere (non cambiati silenziosamente)
1. Draft: brief dice 5 eroi→scegli 3; canon recente Salvatore = draft per ruolo 3 scelte/ruolo. Mantenuto quest'ultimo.
2. Accesso continenti: brief precedente 1–5 liberi; canon 21/12 emisferi sequenziali. Portale mostra Lordran legacy; altri continenti non implementati.
3. Lordran 50 piani legacy coesiste col nuovo layer continentale finché Salvatore non decide ritiro/conversione in 10 località.
4. Portrait vs mappa continentale: prototipo portrait; valutare zoom/pan.
5. Asset: placeholder geometrici; servono tileset isometrici modulari Gemini prima dell'art finale.

## Roadmap
M6 art modulare; M7 configurazioni altri 7 continenti data-driven (estrarre LOCATIONS/PATHS in risorse/JSON per continente), kit/rune completi, test in editor Godot (non disponibile in questo ambiente: solo parse GDScript).
