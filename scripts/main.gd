extends Control
# Sprite eroi/nemici a palette scura su fondi quasi neri (30 dicembre 2026,
# "continuano ad essere scuri"): i FILE sprite sono stati schiariti con gamma
# 0.62 (alpha invariata), perche' il solo modulate lineare bruciava i chiari
# (Tribilion/Tyrande: 25-31% pixel saturi gia' a 1.35) senza sollevare gli
# scuri (Dante/Nix). Con gamma la luminanza media sale ~+70% sugli scuri e
# ~+28% sui chiari, con <2% di canali quasi bianchi. Qui resta solo un
# piccolo gain finale; l'alone dietro e' piu' presente e i pannelli meno neri.
const SPRITE_BRIGHT=Color(1.50,1.50,1.50) # provvisorio finche gli sprite schiariti a gamma non sono caricati nel repo
const PACT_BRIGHT=Color(1.60,1.60,1.60) # icone Patti: gamma 0.58 sui file + questo gain
func sprite_backdrop(pos,size):
 # Alone chiaro tenue dietro lo sprite: contrasto senza redesign.
 var halo=Panel.new(); halo.position=pos; halo.size=size; halo.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var hs=panel_style(Color(.74,.63,.42,.32)); hs.set_corner_radius_all(18); hs.border_color=Color(.92,.74,.40,.50); hs.set_border_width_all(1); hs.shadow_size=0
 halo.add_theme_stylebox_override("panel",hs); overlay.add_child(halo); return halo
# Porzione occupata (bbox alpha misurata) degli sprite frontali 820x820:
# ritagliando su questa, la figura riempie davvero il suo spazio invece di
# galleggiare piccola in un canvas quadrato quasi vuoto.
const HERO_FRONT_BBOX={"julian":Rect2(25,50,770,760),"altair":Rect2(112,50,596,760),"dante":Rect2(114,50,592,760),"nix":Rect2(51,50,717,760),"malenia":Rect2(44,50,731,760),"deathwing":Rect2(77,50,666,760),"cassia":Rect2(10,128,800,682),"wraith":Rect2(126,50,568,760),"pharos":Rect2(10,50,800,760),"tribilion":Rect2(10,105,800,705),"tyrande":Rect2(60,50,699,760),"vesper":Rect2(81,50,658,760)}
func hero_front_texture(id):
 var path="res://assets/heroes/%s_front.webp"%id
 if not HERO_FRONT_BBOX.has(id) or not ResourceLoader.exists(path): return load(path)
 var atlas=AtlasTexture.new(); atlas.atlas=load(path); atlas.region=HERO_FRONT_BBOX[id]; return atlas
func hero_front_sprite(id,pos,size):
 # Sprite frontale ritagliato che riempie pos/size (aspect mantenuto, ancorato in basso).
 var t=TextureRect.new(); t.texture=hero_front_texture(id); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.mouse_filter=Control.MOUSE_FILTER_IGNORE; t.modulate=SPRITE_BRIGHT; t.position=pos; t.size=size; overlay.add_child(t); return t
const HEROES={
 "julian":{"name":"Julian Leblanc","role":"DPS","hp":95,"atk":22},"altair":{"name":"Altair","role":"DPS","hp":90,"atk":24},"dante":{"name":"Dante","role":"DPS","hp":110,"atk":23},"nix":{"name":"Nix Calder","role":"Supporto","hp":88,"atk":21},"malenia":{"name":"Malenia","role":"DPS","hp":105,"atk":24},
 "deathwing":{"name":"DeathWing","role":"Tank","hp":165,"atk":20},"cassia":{"name":"Cassia Vey","role":"Tank","hp":140,"atk":18},"wraith":{"name":"Wraith","role":"Tank","hp":130,"atk":19},
 "pharos":{"name":"Pharos","role":"Supporto","hp":100,"atk":17},"tribilion":{"name":"Tribilion","role":"Supporto","hp":92,"atk":16},"tyrande":{"name":"Tyrande","role":"Supporto","hp":98,"atk":17},"vesper":{"name":"Vesper","role":"Supporto","hp":90,"atk":19}}
const ENEMIES=[
 {"name":"Accolito Annegato","hp":66,"atk":11,"img":"enemy_lordran_acolyte_drowned_front.webp","pose_prefix":"enemy_lordran_acolyte_drowned"},
 {"name":"Cultista delle Campane","hp":76,"atk":13,"img":"enemy_lordran_cultist_bells_front.webp","pose_prefix":"enemy_lordran_cultist_bells"},
 {"name":"Gargouille","hp":88,"atk":16,"img":"enemy_lordran_gargouille_front.webp","pose_prefix":"enemy_lordran_gargouille"},
 {"name":"Revenant Sacerdote","hp":84,"atk":15,"img":"enemy_lordran_revenant_priest_front.webp","pose_prefix":"enemy_lordran_revenant_priest"},
 {"name":"Chierico Spettrale","hp":90,"atk":16,"img":"enemy_lordran_cleric_spectral_front.webp","pose_prefix":"enemy_lordran_cleric_spectral"},
 {"name":"Corista Spettrale","hp":96,"atk":17,"img":"enemy_lordran_chorister_spectral_front.webp","pose_prefix":"enemy_lordran_chorister_spectral"},
 {"name":"Inquisitore","hp":104,"atk":21,"img":"enemy_lordran_inquisitor_front.webp","pose_prefix":"enemy_lordran_inquisitor"},
 {"name":"Guardiano della Cattedrale","hp":116,"atk":23,"img":"enemy_lordran_guardian_cathedral_front.webp","pose_prefix":"enemy_lordran_guardian_cathedral"}]
const BOSSES=[
 {"name":"Cavaliere Campanaro","hp":280,"atk":34,"img":"campanaro_idle.png","music":"boss1"},
 {"name":"Sacerdotessa","hp":200,"atk":29,"img":"sacerdotessa_idle.png","music":"boss2"},
 {"name":"Aurelian, il Papa","hp":165,"atk":38,"img":"aurelian_idle.png","music":"boss3"}]
var bg:TextureRect; var shade:ColorRect; var margin:MarginContainer; var overlay:Control; var title:Label; var content:VBoxContainer; var music:AudioStreamPlayer; var current_music=""; var desired_music="veyrath"; var audio_unlocked=false; var has_save=false; var bg_cache={}; var bg_pending=[]
# Hub Veyrath: tre OST in sequenza infinita A-B-C-A-B-C (hub1 non ancora arrivata:
# finché manca il file, la rotazione usa le tracce presenti, B-C-B-C).
const VEYRATH_PLAYLIST=["veyrath","veyrath_hub2","veyrath_hub3"] # 1=vecchia OST hub, poi hub2, hub3, loop A-B-C
var veyrath_index=0; var veyrath_pos=0.0; var bob_welcome_step=0; var vehra_portal_step=0; var vehra_river_step=0; var garron_first_step=0; var garron_hammer_step=0; var garron_veyrath_step=0; var family_dialogue_id="madre_first_meeting"; var family_dialogue_step=0; var restore_dialogue_step=0; var restore_dialogue_id="lordran"; var guild_message="" # ripresa da dove la playlist hub era stata interrotta
const RELICS={
 "vampiric_crown":{"name":"Corona Vampirica","icon":"👑","desc":"Quando un nemico muore, il party cura 5% HP max."},
 "broken_hourglass":{"name":"Clessidra Rotta","icon":"⏳","desc":"Ogni 3° round: +20% danni degli eroi."},
 "greedy_goblet":{"name":"Calice Avido","icon":"🏆","desc":"+50% oro non assicurato · cure ricevute -20%."},
 "arcane_battery":{"name":"Batteria Arcana","icon":"🔋","desc":"Con un Tris: ulteriori +10% danni (totale Tris +20%, Tris di 6 +25%)."},
 "glass_heart":{"name":"Cuore di Vetro","icon":"💔","desc":"+25% danni degli eroi · danni subiti +15%."},
 "blood_contract":{"name":"Contratto di Sangue","icon":"📜","desc":"+20% danni degli eroi · a inizio combattimento party -5% HP max (minimo 1 HP)."},
 "cursed_dice":{"name":"Dadi Maledetti","icon":"🎲","desc":"Dado 6: +25% danni · dado Salta: quell'eroe perde 5 HP (minimo 1)."},
 "golden_bone":{"name":"Osso Dorato","icon":"🦴","desc":"+50% Schegge non assicurate (arrotondate per eccesso)."},
 "mushroom_shrine":{"name":"Santuario Fungino","icon":"🍄","desc":"Cure ricevute +30%."},
 "iron_key":{"name":"Chiave di Ferro","icon":"🗝️","desc":"Danni subiti dal party -15%."},
 "poison_vial":{"name":"Fiala Velenosa","icon":"🧪","desc":"A inizio combattimento tutti i nemici sono avvelenati 2 round (-3% HP max/round)."},
 "cathedral_bell":{"name":"Campana della Cattedrale","icon":"🔔","desc":"Danni dei nemici -10%."},
 "crimson_dagger":{"name":"Pugnale Cremisi","icon":"🗡️","desc":"+10% danni contro nemici sotto il 50% HP."},
 "eternal_ember":{"name":"Brace Eterna","icon":"🔥","desc":"Ogni attacco applica Brace 2 round: nemico -3% HP max a round."},
 "broken_sword":{"name":"Spada Spezzata","icon":"⚔️","desc":"+15% danni degli eroi · cure ricevute -10%."},
 "skull":{"name":"Teschio","icon":"💀","desc":"+20% danni contro i boss (Palude inclusa, elite esclusi)."},
 "fang":{"name":"Zanna","icon":"🦷","desc":"+15% danni contro nemici a HP pieni."},
 "volcano":{"name":"Vulcano","icon":"🌋","desc":"Ogni 4° round: +40% danni degli eroi."},
 "axe":{"name":"Ascia","icon":"🪓","desc":"+10% danni degli attacchi numerici."},
 "crimson_eye":{"name":"Occhio Cremisi","icon":"👁️","desc":"Dado 6 (colpo critico): +15% danni."},
 "spider":{"name":"Ragno","icon":"🕷️","desc":"Ogni 3° attacco degli eroi in spedizione: +25% danni."},
 "black_feather":{"name":"Piuma Nera","icon":"🪶","desc":"Se tutti gli eroi vivi sono sotto il 50% HP: +20% danni."},
 "serpent":{"name":"Serpente","icon":"🐍","desc":"+10% danni per ogni nemico avvelenato vivo."},
 "comet":{"name":"Cometa","icon":"☄️","desc":"Primo attacco degli eroi in ogni combattimento: +50% danni."},
 "ancient_shield":{"name":"Scudo Antico","icon":"🛡️","desc":"Danni subiti dal party -10%."},
 "runestone":{"name":"Pietra Runica","icon":"🪨","desc":"+15% HP massimi degli eroi durante la spedizione."},
 "shell":{"name":"Conchiglia","icon":"🐚","desc":"Primo round di combattimento: danni subiti -20%."},
 "frost_crystal":{"name":"Cristallo di Gelo","icon":"❄️","desc":"Primo attacco nemico di ogni combattimento: -30% danni."},
 "amulet":{"name":"Amuleto","icon":"🧿","desc":"Una volta per combattimento, un eroe sopravvive a un colpo letale con 1 HP."},
 "candle":{"name":"Candela","icon":"🕯️","desc":"Ogni 3 round di combattimento: party cura 3% HP max."},
 "mirror":{"name":"Specchio","icon":"🪞","desc":"Riflette il 10% dei danni subiti all'attaccante."},
 "talisman":{"name":"Talismano","icon":"📿","desc":"Danni da effetti negativi -20% · 20% probabilità di evitare Divoramento."},
 "horn":{"name":"Corno","icon":"📯","desc":"+10% HP massimi degli eroi · danni degli eroi -5%."},
 "root":{"name":"Radice","icon":"🌱","desc":"Cure ricevute +15%."},
 "wing":{"name":"Ala","icon":"🪽","desc":"15% probabilità di schivare gli attacchi nemici."},
 "wall":{"name":"Muro","icon":"🧱","desc":"Eroe sotto il 30% HP: danni subiti -25%."},
 "aim":{"name":"Mira","icon":"🎯","desc":"Dado 5: +15% danni."},
 "loaded_die":{"name":"Dado Truccato","icon":"🎲","desc":"Una volta per combattimento: seleziona un dado e ritiralo con il pulsante Ritira."},
 "oracle_sphere":{"name":"Sfera dell'Oracolo","icon":"🔮","desc":"Le facce Salta diventano 1: attacco debole con +10% danni."},
 "spiral":{"name":"Spirale","icon":"🌀","desc":"Ogni Tris in spedizione aumenta il bonus del prossimo Tris di +10% cumulativo."},
 "fortune":{"name":"Fortuna","icon":"🍀","desc":"Ogni dado tirato ha 10% probabilità di diventare 6."},
 "balance":{"name":"Equilibrio","icon":"⚖️","desc":"Eroe con dado numerico pari assegnato: danni subiti -10% quel round."},
 "joker":{"name":"Jolly","icon":"🃏","desc":"Il dado numerico più basso tirato viene trattato come 3 se è inferiore."},
 "cube":{"name":"Cubo","icon":"🧊","desc":"+5% danni per ogni risultato diverso tra i dadi assegnati."},
 "royal_die":{"name":"Dado Reale","icon":"👑","desc":"Tris di 6: ulteriori +25% danni."},
 "golden_pouch":{"name":"Borsa Dorata","icon":"👝","desc":"+25% oro dai combattimenti."},
 "diamond":{"name":"Diamante","icon":"💎","desc":"+25% Schegge dai boss."},
 "amphora":{"name":"Anfora","icon":"🏺","desc":"20% probabilità a fine combattimento: ricompensa extra +30 oro · +2 Schegge."},
 "ancient_coin":{"name":"Moneta Antica","icon":"🪙","desc":"Ogni 100 oro raccolto in spedizione: +2% danni, massimo +10%."},
 "treasure_chest":{"name":"Scrigno del Tesoro","icon":"🧰","desc":"Ricompense degli elite +20% oro e Schegge."},
 "compass":{"name":"Bussola","icon":"🧭","desc":"+15% probabilità di eventi speciali durante i viaggi."},
 "debt":{"name":"Debito","icon":"💸","desc":"Subito +200 oro non assicurato · a fine spedizione perdi 10% dell'oro non assicurato."},
 "spiderweb":{"name":"Ragnatela","icon":"🕸️","desc":"I nemici iniziano il combattimento con -10% HP."},
 "bat":{"name":"Pipistrello","icon":"🦇","desc":"+20% danni negli incontri al buio: Caverna, Palude e Castello."},
 "black_ice":{"name":"Ghiaccio Nero","icon":"🧊","desc":"Nemici avvelenati: danni inflitti -15%."},
 "rib_cage":{"name":"Gabbia Toracica","icon":"🦴","desc":"Quando un eroe muore, gli eroi sopravvissuti curano 20% HP max."},
 "gravestone":{"name":"Lapide","icon":"🪦","desc":"+20% danni per ogni eroe morto in questa spedizione."},
 "broken_clock":{"name":"Orologio Rotto","icon":"🕰️","desc":"I nemici saltano il primo round di combattimento."},
 "dragon_blood":{"name":"Sangue di Drago","icon":"🩸","desc":"Eroe sotto il 25% HP: +30% danni."},
 "eclipse":{"name":"Eclissi","icon":"🌑","desc":"+20% danni degli eroi · nemici +10% HP massimi."},
 "berserkers_blood":{"name":"Berserker's Blood","icon":"🩸","rarity":"epic","desc":"Eroe sotto il 40% HP: +20% danni."},
 "executioners_blade":{"name":"Executioner's Blade","icon":"🪓","rarity":"epic","desc":"+25% danni contro nemici sotto il 25% HP."},
 "infernal_mark":{"name":"Infernal Mark","icon":"🔥","rarity":"epic","desc":"Nemici avvelenati subiscono +20% danni da tutti gli attacchi."},
 "crimson_fury":{"name":"Crimson Fury","icon":"🔴","rarity":"epic","desc":"Ogni nemico ucciso: +5% danni del party fino a fine combattimento, cumulativo."},
 "predators_claw":{"name":"Predator's Claw","icon":"🐾","rarity":"epic","desc":"Primi 2 round di ogni combattimento: +20% danni."},
 "martyrs_armor":{"name":"Martyr's Armor","icon":"🛡️","rarity":"epic","desc":"+25% HP massimi · danni degli eroi -10%."},
 "phoenix_tear":{"name":"Phoenix Tear","icon":"🔥","rarity":"epic","desc":"Una volta per combattimento, quando un eroe scende sotto il 20% HP cura 15% HP max."},
 "regenerative_blood":{"name":"Regenerative Blood","icon":"🩸","rarity":"epic","desc":"Ogni round: party cura 1% HP max."},
 "spectral_veil":{"name":"Spectral Veil","icon":"👻","rarity":"epic","desc":"Secondo round di ogni combattimento: danni subiti -25%."},
 "pact_of_resilience":{"name":"Pact of Resilience","icon":"✊","rarity":"epic","desc":"Quando il party subisce danni, il prossimo attacco +5% danni, cumulativo fino a +25%."},
 "fates_die":{"name":"Fate's Die","icon":"🎲","rarity":"epic","desc":"Ogni risultato 6 aumenta del 10% i danni del prossimo dado assegnato."},
 "trinity":{"name":"Trinity","icon":"🔱","rarity":"epic","desc":"Tris: ulteriori +25% danni."},
 "cursed_die_epic":{"name":"Cursed Die","icon":"🎲","rarity":"epic","desc":"Risultati 1, 2 e 3: +20% danni. Risultati 4, 5 e 6: nessun bonus da questa reliquia."},
 "six_faces":{"name":"Six Faces","icon":"🎲","rarity":"epic","desc":"Eroe con dado 6 assegnato: cura 2% HP max."},
 "gamblers_hand":{"name":"Gambler's Hand","icon":"🃏","rarity":"epic","desc":"Tutti e tre gli eroi con lo stesso risultato: +20% danni del party."},
 "pillagers_crown":{"name":"Pillager's Crown","icon":"👑","rarity":"epic","desc":"+100% oro dagli incontri elite."},
 "crystal_heart":{"name":"Crystal Heart","icon":"💎","rarity":"epic","desc":"Cure +50% · HP massimi -15%."},
 "toxic_mist":{"name":"Toxic Mist","icon":"☠️","rarity":"epic","desc":"Nemici iniziano avvelenati: -5% HP max per round."},
 "seal_of_greed":{"name":"Seal of Greed","icon":"🔏","rarity":"epic","desc":"+50% Schegge · oro -20%."},
 "eye_of_the_abyss":{"name":"Eye of the Abyss","icon":"👁️","rarity":"epic","desc":"Quando un nemico muore, gli altri subiscono danni pari al 5% dei loro HP max."},
 "dragons_heart":{"name":"Dragon's Heart","icon":"🐉","rarity":"legendary","desc":"+40% danni · +20% HP massimi."},
 "tyrants_crown":{"name":"Tyrant's Crown","icon":"👑","rarity":"legendary","desc":"+35% danni · danni subiti +20%."},
 "black_sun":{"name":"Black Sun","icon":"🌑","rarity":"legendary","desc":"Ogni round: +5% danni del party, cumulativo fino a +30%."},
 "apocalypse_blade":{"name":"Apocalypse Blade","icon":"⚔️","rarity":"legendary","desc":"+50% danni contro i boss · +20% contro gli altri nemici."},
 "soul_devourer":{"name":"Soul Devourer","icon":"👻","rarity":"legendary","desc":"Quando un nemico muore, l'eroe che lo ha ucciso cura 10% HP max."},
 "immortal_heart":{"name":"Immortal Heart","icon":"💖","rarity":"legendary","desc":"Una volta per eroe per combattimento: invece di morire, resta al 25% HP max."},
 "fortress_of_the_gods":{"name":"Fortress of the Gods","icon":"🏰","rarity":"legendary","desc":"Danni subiti -25%."},
 "tear_of_eternity":{"name":"Tear of Eternity","icon":"💧","rarity":"legendary","desc":"Quando un eroe viene curato, il 25% della cura va anche agli altri due eroi."},
 "chains_of_hell":{"name":"Chains of Hell","icon":"⛓️","rarity":"legendary","desc":"I nemici iniziano il combattimento con danni -20%."},
 "phoenix_blessing":{"name":"Phoenix Blessing","icon":"🔥","rarity":"legendary","desc":"A fine di ogni combattimento: party cura 20% HP max."},
 "primordial_die":{"name":"Primordial Die","icon":"🎲","rarity":"legendary","desc":"I risultati 6 contano doppi per i bonus legati ai dadi, senza creare dadi extra né cambiare il risultato."},
 "divine_tris":{"name":"Divine Tris","icon":"✨","rarity":"legendary","desc":"Ogni Tris: +5% danni del party per il resto della spedizione, massimo +25%."},
 "kings_die":{"name":"The King's Die","icon":"👑","rarity":"legendary","desc":"Una volta per combattimento: trasforma un dado selezionato in 6."},
 "paradox":{"name":"Paradox","icon":"🌀","rarity":"legendary","desc":"Tre dadi assegnati con tre risultati diversi: +30% danni del party."},
 "unavoidable_fate":{"name":"Unavoidable Fate","icon":"☠️","rarity":"legendary","desc":"Tre 6 assegnati: vittoria immediata contro nemici normali ed elite. Mai contro i boss."},
 "pact_with_death":{"name":"Pact with Death","icon":"💀","rarity":"legendary","desc":"+60% danni · gli eroi iniziano ogni combattimento al 50% HP max."},
 "world_devourer":{"name":"World Devourer","icon":"🌍","rarity":"legendary","desc":"I nemici iniziano il combattimento con -25% HP massimi."},
 "blood_of_the_ancient_god":{"name":"Blood of the Ancient God","icon":"🩸","rarity":"legendary","desc":"Ogni round gli eroi perdono 3% HP max · danni del party +10% per round, massimo +50%."},
 "reality_fracture":{"name":"Reality Fracture","icon":"🪞","rarity":"legendary","desc":"Ogni combattimento inizia con un Tris già assegnato al party, senza dadi extra."},
 "last_wish":{"name":"The Last Wish","icon":"🌠","rarity":"legendary","desc":"Quando un eroe muore, gli altri due ottengono +50% danni e subiscono +30% danni fino a fine combattimento."}}
const PACTS={
 "carnage":{"name":"I · Patto della Carneficina","buff":"+40% danni di tutti gli eroi.","debuff":"Cure ricevute -50%.","desc":"Build aggressiva glass-cannon."},
 "immortal":{"name":"II · Patto dell'Immortale","buff":"+50% HP massimi di tutti gli eroi.","debuff":"Danni degli eroi -25%.","desc":"Difesa e sopravvivenza."},
 "gambler":{"name":"III · Patto del Giocatore","buff":"Dado 6: +50% danni aggiuntivi.","debuff":"Dadi 1, 2 e 3: -25% danni.","desc":"Dadi ad alto rischio."},
 "blood":{"name":"IV · Patto del Sangue","buff":"Sotto il 50% HP: +60% danni.","debuff":"Ogni combattimento inizia al massimo al 70% HP max.","desc":"Berserker a HP bassi."},
 "devourer":{"name":"V · Patto del Divoratore","buff":"Nemici: -30% HP massimi a inizio combattimento.","debuff":"Danni dei nemici +25%.","desc":"Eliminazione rapida, alto rischio."},
 "miser":{"name":"VI · Patto dell'Avaro","buff":"Oro e Schegge della spedizione +100%.","debuff":"Cure ricevute -40%.","desc":"Economia e farming."},
 "chaos":{"name":"VII · Patto del Caos","buff":"Tris: ulteriori +50% danni.","debuff":"Senza Tris: danni del party -20%.","desc":"Tris o niente."},
 "betrayal":{"name":"VIII · Patto del Tradimento","buff":"Se un eroe muore, gli altri due: +75% danni e +25% HP max fino a fine combattimento.","debuff":"HP massimi -15% a inizio di ogni combattimento.","desc":"Strategia del sacrificio."},
 "eclipse":{"name":"IX · Patto dell'Eclissi","buff":"Round pari: +35% danni degli eroi.","debuff":"Round dispari: -25% danni degli eroi.","desc":"Gestione dei round."},
 "apocalypse":{"name":"X · Patto dell'Apocalisse","buff":"+75% danni di tutti gli eroi.","debuff":"Danni dei nemici +50% e HP massimi nemici +25%.","desc":"Potenza estrema, pericolo estremo."}}

# --- Sistema dadi (28 dicembre 2026): Dado d'Avorio evolutivo (Comune, 5 stadi,
# potenziabile al Fabbro) + dadi unici Raro/Epico/Leggendario/Mitico ottenuti
# solo da boss/miniboss di dungeon, collezione permanente, 6 equipaggiati.
# Le facce restano le 8 del sistema attuale (Cura, Difendi, Salta, 2-6):
# ogni dado ha la sua distribuzione di 8 facce.
const IVORY_STAGES=[
 {"name":"Avorio grezzo","faces":["Cura","Difendi","Salta","2","3","4","5","6"],"cost_gold":0,"cost_shards":0,"tint":Color(.72,.70,.66)},
 {"name":"Avorio levigato","faces":["Cura","Difendi","Salta","3","3","4","5","6"],"cost_gold":400,"cost_shards":6,"tint":Color(.92,.90,.84)},
 {"name":"Avorio inciso","faces":["Cura","Difendi","Salta","3","4","4","5","6"],"cost_gold":1000,"cost_shards":14,"tint":Color(.80,.92,1.0)},
 {"name":"Avorio dorato","faces":["Cura","Difendi","3","3","4","5","6","6"],"cost_gold":2200,"cost_shards":28,"tint":Color(1.0,.84,.42)},
 {"name":"Avorio consacrato","faces":["Cura","Cura","Difendi","3","4","5","6","6"],"cost_gold":4500,"cost_shards":50,"tint":Color(1.15,1.05,.78)}]
const UNIQUE_DICE={
 "frost":{"name":"Dado del Gelo","rarity":"raro","faces":["Cura","Difendi","Salta","3","3","4","5","6"],"boss":"campanaro","boss_name":"Cavaliere Campanaro (boss finale Macroarea 1)","effect":"Con faccia 6, il primo nemico colpito viene Congelato: salta la prossima azione (boss/miniboss: -30% danni invece)."},
 "bell":{"name":"Dado della Campana","rarity":"raro","faces":["Cura","Difendi","Difendi","2","3","4","5","6"],"boss":"campanaro","boss_name":"Cavaliere Campanaro (boss finale Macroarea 1)","effect":"Se assegnato con faccia Difendi, tutto il party subisce -10% danni quel round."},
 "vampiric":{"name":"Dado Vampirico","rarity":"epico","faces":["Cura","Salta","2","3","4","5","6","6"],"boss":"sacerdotessa","boss_name":"Sacerdotessa (boss finale Macroarea 2)","effect":"L'eroe che lo usa cura il 20% dei danni reali inflitti (max 15% HP max per colpo). Niente faccia Difendi."},
 "tides":{"name":"Dado delle Maree","rarity":"epico","faces":["Cura","Cura","Difendi","Salta","3","4","5","6"],"boss":"sacerdotessa","boss_name":"Sacerdotessa (boss finale Macroarea 2)","effect":"Con faccia Cura, l'eroe che lo usa cura extra +10% HP max, oltre alla cura normale."},
 "guardian":{"name":"Dado del Guardiano","rarity":"leggendario","faces":["Cura","Difendi","Difendi","3","4","5","6","6"],"boss":"sacerdotessa","boss_name":"Sacerdotessa (boss finale Macroarea 2)","effect":"Se assegnato con faccia Difendi, riflette il 25% dei danni subiti all'attaccante."},
 "phoenix":{"name":"Dado della Fenice","rarity":"leggendario","faces":["Cura","Difendi","Salta","3","4","5","6","6"],"boss":"aurelian","boss_name":"Aurelian, il Papa (boss finale Macroarea 3)","effect":"Una volta per combattimento: se l'eroe a cui è assegnato dovrebbe morire, resta a 1 HP e cura 25% HP max."},
 "pact_die":{"name":"Dado del Patto","rarity":"mitico","faces":["Salta","Salta","2","3","5","6","6","6"],"boss":"aurelian","boss_name":"Aurelian, il Papa (boss finale Macroarea 3)","effect":"Faccia 6: +50% danni. Faccia Salta: l'eroe perde 10% HP max (minimo 1 HP). Niente Cura né Difendi."},
 "eternity":{"name":"Dado dell'Eternità","rarity":"mitico","faces":["Cura","Difendi","Salta","2","3","4","5","6"],"boss":"aurelian","boss_name":"Aurelian, il Papa (boss finale Macroarea 3)","effect":"Una volta per combattimento: selezionalo e scegli liberamente la sua faccia tra le 8."}}
const DICE_DROP_CHANCE={"campanaro":50,"sacerdotessa":45,"aurelian":60}
var dice_ids=[]; var phoenix_die_used=false; var eternity_used=false; var eternity_choosing=false; var last_die_drop_id=""
func ensure_dice():
 if not state.has("ivory_stage"): state["ivory_stage"]=1
 state["ivory_stage"]=clampi(int(state.ivory_stage),1,5)
 if not state.has("dice_collection") or not state.dice_collection is Array: state["dice_collection"]=[]
 state.dice_collection=state.dice_collection.filter(func(id): return UNIQUE_DICE.has(id))
 if not state.has("dice_drop_pity") or not state.dice_drop_pity is Dictionary: state["dice_drop_pity"]={}
 if not state.has("equipped_dice") or not state.equipped_dice is Array: state["equipped_dice"]=[]
 var eq=[]; var seen={}
 for id in state.equipped_dice:
  if id=="ivory": eq.append("ivory")
  elif UNIQUE_DICE.has(id) and state.dice_collection.has(id) and not seen.has(id): eq.append(id); seen[id]=true
 while eq.size()<6: eq.append("ivory")
 state["equipped_dice"]=eq.slice(0,6)
func ivory_stage(): ensure_dice(); return int(state.ivory_stage)
func die_faces(id):
 if id=="ivory": return IVORY_STAGES[ivory_stage()-1].faces
 return UNIQUE_DICE[id].faces if UNIQUE_DICE.has(id) else IVORY_STAGES[0].faces
func die_name(id):
 if id=="ivory": return "Dado d'Avorio · %s (stadio %d/5)"%[IVORY_STAGES[ivory_stage()-1].name,ivory_stage()]
 return UNIQUE_DICE[id].name if UNIQUE_DICE.has(id) else "Dado"
func die_rarity_label(id):
 if id=="ivory": return "COMUNE · Dado d'Avorio"
 return {"raro":"RARO · Dado Forgiato","epico":"EPICO · Dado Arcano","leggendario":"LEGGENDARIO · Dado Reliquia","mitico":"MITICO · Dado Ancestrale"}.get(UNIQUE_DICE[id].rarity,"") if UNIQUE_DICE.has(id) else ""
func die_rarity_color(id):
 if id=="ivory": return IVORY_STAGES[ivory_stage()-1].tint
 return {"raro":Color(.45,.75,1.1),"epico":Color(.75,.45,1.15),"leggendario":Color(1.1,.82,.30),"mitico":Color(1.15,.40,.85)}.get(UNIQUE_DICE[id].rarity,Color.WHITE) if UNIQUE_DICE.has(id) else Color.WHITE
func die_body_icon(id):
 # Sprite corpo dado (griglie Gemini fa79 + 887c): 5 stadi Avorio + 8 unici.
 if id=="ivory": return "die_body_ivory%d"%ivory_stage()
 return {"frost":"die_body_frost","bell":"die_body_bell","vampiric":"die_body_vampiric","tides":"die_body_tides","guardian":"die_body_guardian","phoenix":"die_body_phoenix","pact_die":"die_body_pact","eternity":"die_body_eternity"}.get(id,"die")
func die_faces_text(id): return " · ".join(die_faces(id))
func equipped_dice_text():
 ensure_dice(); var names=[]; var ivory_count=state.equipped_dice.count("ivory")
 if ivory_count>0: names.append("%s x%d"%[die_name("ivory"),ivory_count])
 for id in state.equipped_dice:
  if id!="ivory": names.append(UNIQUE_DICE[id].name)
 return ", ".join(names)
func assigned_die_id(hi):
 if hi>=0 and assigned.has(hi) and assigned[hi]<dice_ids.size(): return dice_ids[assigned[hi]]
 return ""
func roll_one_die(id):
 var faces=die_faces(id); var face=faces[randi()%faces.size()]
 if randf()<fortune_chance(): face="6"
 if has_relic("oracle_sphere") and face=="Salta": face="1"
 return face
func can_evolve_ivory():
 ensure_dice()
 if ivory_stage()>=5: return false
 var c=IVORY_STAGES[ivory_stage()]
 return state.gold>=c.cost_gold and state.shards>=c.cost_shards
func evolve_ivory():
 if not can_evolve_ivory(): return
 var c=IVORY_STAGES[ivory_stage()]; state.gold-=c.cost_gold; state.shards-=c.cost_shards
 state.ivory_stage=ivory_stage()+1; save_game(); play_sfx("heal"); show_dice_screen()
func toggle_equip_die(id):
 ensure_dice(); var eq=state.equipped_dice.duplicate()
 if id=="ivory":
  if eq.count("ivory")>=6: return
  for i in range(5,-1,-1):
   if eq[i]!="ivory": eq[i]="ivory"; break
 elif eq.has(id):
  eq[eq.find(id)]="ivory"
 elif state.dice_collection.has(id):
  var replaced=false
  for i in 6:
   if eq[i]=="ivory": eq[i]=id; replaced=true; break
  if not replaced: eq[5]=id
 else: return
 state["equipped_dice"]=eq; save_game(); play_sfx("click"); show_dice_screen()
func boss_drop_key():
 # Dadi unici SOLO dai boss finali delle macroaree di Lordran:
 # Cavaliere Campanaro (Macroarea 1), Sacerdotessa (Macroarea 2),
 # Aurelian, il Papa (Macroarea 3). Nessun altro boss/miniboss/elite droppa dadi.
 if combat_context=="castle" and castle_node=="boss": return "campanaro"
 if boss_index==0 and not (combat_context in ["cave","palude","world","world_event","river"]): return "campanaro"
 if boss_index==1 and not (combat_context in ["cave","palude","world","world_event","river"]): return "sacerdotessa"
 if boss_index==2 and not (combat_context in ["cave","palude","world","world_event","river"]): return "aurelian"
 return ""
func roll_unique_die_drop():
 # Solo boss finali di macroarea. Probabilita' + pity: +15% a ogni tentativo
 # fallito sullo stesso boss, fino al 100%: niente frustrazione infinita.
 last_die_drop_id=""
 var key=boss_drop_key()
 if key=="": return ""
 ensure_dice()
 var pool=[]
 for id in UNIQUE_DICE:
  if UNIQUE_DICE[id].boss==key and not state.dice_collection.has(id): pool.append(id)
 if pool.is_empty(): return "Dadi unici: collezione di questo boss già completa."
 var pity=int(state.dice_drop_pity.get(key,0)); var chance=mini(100,int(DICE_DROP_CHANCE[key])+pity*15)
 if randi()%100>=chance:
  state.dice_drop_pity[key]=pity+1
  return "Dado unico non ottenuto (probabilità %d%%, prossimo tentativo %d%%)." % [chance,mini(100,chance+15)]
 var weights={"raro":50,"epico":30,"leggendario":15,"mitico":5}; var total=0
 for id in pool: total+=weights[UNIQUE_DICE[id].rarity]
 var roll=randi()%total; var chosen=pool[0]
 for id in pool:
  roll-=weights[UNIQUE_DICE[id].rarity]
  if roll<0: chosen=id; break
 state.dice_collection.append(chosen); state.dice_drop_pity[key]=0; last_die_drop_id=chosen
 return "DADO UNICO OTTENUTO: %s (%s) — %s Equipaggialo dal Fabbro → Dadi."%[UNIQUE_DICE[chosen].name,die_rarity_label(chosen),UNIQUE_DICE[chosen].effect]
func show_dice_screen():
 # Menu dadi sistemato: 1) equipaggiati, 2) evoluzione Avorio, 3) collezione
 # ordinata per rarita' con carte leggibili e pulsante chiaro.
 screen="dice"; ensure_dice(); begin_overlay("res://assets/backgrounds/blacksmith_interior.jpg",.82); play_music("veyrath")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 overlay_label("DADI",Vector2(0,6),Vector2(vs.x,50),36)
 # 1) Equipaggiati: 6 slot
 var slot_w=minf(118,(vs.x-70)/6.0); var slots_x=(vs.x-(slot_w*6+50))/2
 overlay_label("Equipaggiati (6): tocca una carta sotto per cambiare",Vector2(20,56),Vector2(vs.x-40,32),19)
 var slot_h=72.0 if land else 92.0
 for i in 6:
  var id=state.equipped_dice[i]; var x=slots_x+i*(slot_w+10)
  var slot=Panel.new(); slot.position=Vector2(x,90); slot.size=Vector2(slot_w,slot_h); var ss=gold_panel(Color(.07,.07,.12,.96)); ss.border_color=die_rarity_color(id); ss.set_border_width_all(3); slot.add_theme_stylebox_override("panel",ss); overlay.add_child(slot)
  ui_icon(die_body_icon(id),Vector2(x+slot_w/2-24,94),Vector2(48,48))
  overlay_label("Avorio" if id=="ivory" else UNIQUE_DICE[id].name.replace("Dado ",""),Vector2(x+4,90+slot_h-30),Vector2(slot_w-8,28),14)
 # 2) Evoluzione Avorio compatta
 var stage=ivory_stage(); var iv=IVORY_STAGES[stage-1]
 var evo_y=90+slot_h+10
 var evo_panel=Panel.new(); evo_panel.position=Vector2(16,evo_y); evo_panel.size=Vector2(vs.x-32,84 if land else 96); evo_panel.add_theme_stylebox_override("panel",gold_panel(Color(.04,.04,.08,.96))); overlay.add_child(evo_panel)
 ui_icon(die_body_icon("ivory"),Vector2(28,evo_y+8),Vector2(68,68))
 var evo_text="Dado d'Avorio · stadio %d/5 %s\nFacce: %s"%[stage,iv.name,die_faces_text("ivory")]
 if stage<5:
  var nx=IVORY_STAGES[stage]
  evo_text+="\nProssimo: %s · %s · costo %d oro + %d Schegge (hai %d oro · %d Schegge)"%[nx.name," · ".join(nx.faces),nx.cost_gold,nx.cost_shards,state.gold,state.shards]
 else: evo_text+="\nStadio massimo: resta forte anche in endgame."
 overlay_label(evo_text,Vector2(108,evo_y+6),Vector2(vs.x-388,80),17,HORIZONTAL_ALIGNMENT_LEFT)
 var evo=overlay_button("Evolvi" if stage<5 else "Max",Vector2(vs.x-252,evo_y+14),Vector2(220,56),evolve_ivory,24); evo.disabled=not can_evolve_ivory()
 # 3) Collezione ordinata: Avorio, Rari, Epici, Leggendari, Mitici
 overlay_label("Collezione · dadi unici solo dai boss finali di macroarea",Vector2(20,evo_y+(92 if land else 104)),Vector2(vs.x-40,32),20)
 var ids=["ivory","frost","bell","vampiric","tides","guardian","phoenix","pact_die","eternity"]
 var cols=3 if land else 2; var rows=int(ceil(float(ids.size())/cols))
 var gy=evo_y+(126 if land else 140); var gh=vs.y-gy-84; var cw=(vs.x-32-(cols-1)*10)/cols; var ch=(gh-(rows-1)*10)/rows
 for i in ids.size():
  var id=ids[i]; var x=16+(i%cols)*(cw+10); var y=gy+(i/cols)*(ch+10)
  var owned=id=="ivory" or state.dice_collection.has(id); var equipped=state.equipped_dice.has(id); var count=state.equipped_dice.count(id)
  var card=Panel.new(); card.position=Vector2(x,y); card.size=Vector2(cw,ch); var cs=gold_panel(Color(.14,.11,.04,.97) if equipped else Color(.05,.05,.09,.96) if owned else Color(.035,.035,.045,.94)); cs.border_color=die_rarity_color(id); cs.set_border_width_all(4 if equipped else 2); card.add_theme_stylebox_override("panel",cs); overlay.add_child(card)
  ui_icon(die_body_icon(id),Vector2(x+8,y+6),Vector2(50,50),Color.WHITE if owned else Color(1,1,1,.35))
  overlay_label(die_name(id)+(" x%d"%count if id=="ivory" else ""),Vector2(x+64,y+4),Vector2(cw-72,36),17,HORIZONTAL_ALIGNMENT_LEFT)
  overlay_label(die_rarity_label(id)+(" · EQUIPAGGIATO ✓" if equipped else " · non posseduto" if not owned else ""),Vector2(x+64,y+38),Vector2(cw-72,26),14,HORIZONTAL_ALIGNMENT_LEFT)
  var faces=die_faces(id); var fw=minf(34,(cw-24)/8.0)
  for fi in faces.size(): ui_icon(face_icon_name(faces[fi]),Vector2(x+12+fi*fw,y+66),Vector2(fw-2,fw-2),Color.WHITE if owned else Color(1,1,1,.4))
  var body="Dado base evolutivo: tutti gli Avorio condividono lo stadio." if id=="ivory" else UNIQUE_DICE[id].effect if owned else "Solo da: %s (probabilità %d%%, +15%% a ogni tentativo fallito). %s"%[UNIQUE_DICE[id].boss_name,int(DICE_DROP_CHANCE[UNIQUE_DICE[id].boss]),UNIQUE_DICE[id].effect]
  overlay_label(body,Vector2(x+12,y+66+fw),Vector2(cw-24,maxf(24,ch-66-fw-54)),14,HORIZONTAL_ALIGNMENT_LEFT)
  var btn_text="Aggiungi Avorio" if id=="ivory" else "Disequipaggia" if equipped else "Equipaggia" if owned else "🔒 Non posseduto"
  var btn=overlay_button(btn_text,Vector2(x+12,y+ch-52),Vector2(cw-24,44),toggle_equip_die.bind(id),19)
  btn.disabled=not owned or (id=="ivory" and count>=6)
 overlay_button("← Fabbro",Vector2(vs.x/2-170,vs.y-74),Vector2(340,62),show_blacksmith,25)

# --- Rune Party: catalogo vecchio Salvatore (60: 30 Comuni, 20 Rare, 10 Epiche),
# adattato a effetti per tutto il party. 5 slot, equipaggiate al Portale.
# Drop solo dal Fiume della Vita (100 piani): Comune piani 3-45, Rara 48-75, Epica 78-100, prima volta nel ciclo.
const PARTY_RUNES=[
["marchio_cremisi","Marchio Cremisi","comune","dmg",.05,"Party: +5% danni."],
["zanna_predatore","Zanna del Predatore","comune","dmg_full",.08,"Party: +8% danni contro nemici sopra il 75% HP."],
["lama_insanguinata","Lama Insanguinata","comune","dmg_low30",.08,"Party: +8% danni contro nemici sotto il 30% HP."],
["ferocia","Ferocia","comune","first",.15,"Primo attacco del party in combattimento: +15% danni."],
["eco_guerra","Eco di Guerra","comune","kill_stack",.02,"Ogni nemico ucciso: +2% danni del party fino a fine combattimento, max +10%."],
["pietra_frantumante","Pietra Frantumante","comune","dmg_boss",.10,"Party: +10% danni contro elite, miniboss e boss."],
["vendetta","Vendetta","comune","dmg",.03,"Party: +3% danni."],
["sangue_bollente","Sangue Bollente","comune","round3",.10,"Ogni 3° round: +10% danni del party."],
["artiglio_oscuro","Artiglio Oscuro","comune","kill_stack",.03,"Ogni nemico ucciso: +3% danni del party fino a fine combattimento, max +15%."],
["berserker","Berserker","comune","selflow",.10,"Eroe sotto il 50% HP: +10% danni."],
["guardiano_runa","Guardiano","comune","incoming",.05,"Party: danni subiti -5%."],
["scudo_runico","Scudo Runico","comune","first_incoming",.20,"Primo round: danni subiti dal party -20%."],
["pelle_ferro","Pelle di Ferro","comune","incoming_boss",.05,"Contro elite, miniboss e boss: danni subiti -5%."],
["ultimo_respiro","Ultimo Respiro","comune","incoming_low",.15,"Eroe sotto il 25% HP: danni subiti -15%."],
["resistenza","Resistenza","comune","late_incoming",.05,"Dal round 4: danni subiti dal party -5%."],
["cenere_protettiva","Cenere Protettiva","comune","first_incoming",.10,"Primo round: danni subiti dal party -10%."],
["fortezza","Fortezza","comune","maxhp",.05,"Party: +5% HP massimi."],
["patto_sangue_runa","Patto di Sangue","comune","kill_heal",.01,"Quando un nemico muore, il party cura 1% HP max."],
["lacrima_vita","Lacrima di Vita","comune","heal",.05,"Cure ricevute dal party +5%."],
["benedizione_antica","Benedizione Antica","comune","start_heal",.03,"A inizio combattimento il party cura 3% HP max."],
["essenza_vitale","Essenza Vitale","comune","heal",.10,"Cure ricevute dal party +10% (Estus inclusa)."],
["fiore_rinascita","Fiore di Rinascita","comune","kill_heal",.02,"Quando un nemico muore, il party cura 2% HP max."],
["condivisione","Condivisione","comune","heal",.05,"Cure ricevute dal party +5%."],
["polvere_benedetta","Polvere Benedetta","comune","heal_low",.10,"Cure ricevute +10% quando il party è sotto il 50% HP medio."],
["occhio_fato","Occhio del Fato","comune","reroll",1,"Una volta per combattimento: pulsante Ritira per un dado selezionato."],
["sigillo_fortuna","Sigillo di Fortuna","comune","die6",.03,"Dado 6 assegnato: +3% danni."],
["concordia","Concordia","comune","tris",.05,"Tris: ulteriori +5% danni del party."],
["dado_benedetto","Dado Benedetto","comune","face2",1,"Una faccia 2 tirata diventa 3."],
["eco_sei","Eco del Sei","comune","die6",.10,"Dado 6 assegnato: +10% danni."],
["mano_destino","Mano del Destino","comune","skip3",1,"Una faccia Salta tirata diventa 3."],
["cuore_drago","Cuore di Drago","rara","dmg",.12,"Party: +12% danni."],
["condanna_eterna","Condanna Eterna","rara","dmg_low25",.20,"Party: +20% danni contro nemici sotto il 25% HP."],
["furia_cremisi","Furia Cremisi","rara","dmg",.05,"Party: +5% danni."],
["divoratore_anime","Divoratore di Anime","rara","kill_stack",.03,"Ogni nemico ucciso: +3% danni del party fino a fine combattimento, max +15%."],
["carneficina","Carneficina","rara","kill_stack",.05,"Ogni nemico ucciso: +5% danni del party fino a fine combattimento, max +20%."],
["sangue_titano","Sangue del Titano","rara","dmg_boss",.15,"Party: +15% danni contro miniboss e boss."],
["corazza_eterno","Corazza dell'Eterno","rara","incoming",.10,"Party: danni subiti -10%."],
["giuramento_immortale","Giuramento Immortale","rara","survive",1,"Una volta per combattimento, un eroe sopravvive a un colpo letale con 1 HP."],
["barriera_anime","Barriera delle Anime","rara","maxhp",.05,"Party: +5% HP massimi."],
["fortezza_sangue","Fortezza di Sangue","rara","incoming_low",.10,"Eroe sotto il 30% HP: danni subiti -10%."],
["patto_resurrezione","Patto di Resurrezione","rara","kill_heal",.03,"Quando un nemico muore, il party cura 3% HP max."],
["albero_vita","Albero della Vita","rara","heal",.15,"Cure ricevute dal party +15%."],
["martire","Martire","rara","heal",.05,"Cure ricevute dal party +5%."],
["anima_condivisa","Anima Condivisa","rara","heal",.05,"Cure ricevute dal party +5%."],
["ultima_speranza","Ultima Speranza","rara","start_heal",.05,"A inizio combattimento il party cura 5% HP max."],
["occhio_profeta","Occhio del Profeta","rara","reroll",2,"Due volte per combattimento: pulsante Ritira per un dado selezionato."],
["trinita_perfetta","Trinità Perfetta","rara","tris",.15,"Tris: ulteriori +15% danni del party (Tris base +10%, Tris di 6 +15%)."],
["sovrano_sei","Sovrano del Sei","rara","tris6",.25,"Tris di 6: ulteriori +25% danni del party."],
["mano_arcanista","Mano dell'Arcanista","rara","reroll",1,"Una volta per combattimento: pulsante Ritira per un dado selezionato."],
["destino_infranto","Destino Infranto","rara","skip3",1,"Una faccia Salta tirata diventa 3."],
["apocalisse_cremisi","Apocalisse Cremisi","epica","dmg",.25,"Party: +25% danni."],
["divoratore_dei","Divoratore di Dei","epica","kill_stack",.05,"Ogni nemico ucciso: +5% danni del party fino a fine combattimento, max +25%."],
["esecuzione_divina","Esecuzione Divina","epica","dmg_low15",.50,"Party: +50% danni contro nemici sotto il 15% HP (boss esclusi)."],
["patto_immortale_runa","Patto Immortale","epica","survive",1,"Una volta per combattimento, un eroe sopravvive a un colpo letale con 1 HP."],
["fortezza_antichi","Fortezza degli Antichi","epica","maxhp",.15,"Party: +15% HP massimi."],
["cuore_fenice_runa","Cuore di Fenice","epica","revive",.30,"Una volta per combattimento, il primo eroe che muore torna al 30% HP max."],
["occhio_onnipotente","Occhio Onnipotente","epica","reroll",3,"Tre volte per combattimento: pulsante Ritira per un dado selezionato."],
["trinita_dei","Trinità degli Dei","epica","tris",.25,"Tris: ulteriori +25% danni del party."],
["dominio_sei","Dominio del Sei","epica","tris6",.50,"Tris di 6: ulteriori +50% danni del party."],
["volonta_destino","Volontà del Destino","epica","face6",1,"Un dado numerico tirato diventa 6."]]
var rune_slot_selected=0; var rune_page=0; var rune_filter="tutte"; var draft_mode="expedition"; var expedition_start_macro=1; var rune_survive_used=false; var rune_revive_used=false
# River of Life (30 dicembre 2026, punto 15): discesa 100 piani, niente
# difficolta'/requisiti. Stato persistente in state: river_record,
# river_completions, river_cycle, river_cycle_cleared (piano max del ciclo),
# river_rune_claimed (piani runa gia' riscossi nel ciclo), river_run
# {active,floor,phase,last_cleared,last_loot,last_messages,estus,runes}.
var river_combat_floor=1; var river_combat_first=true; var river_preview=[]; var river_preview_floor=0; var river_relic_page=0; var river_relics_open=false; var river_relics_back=Callable()
func rune_by_id(id):
 for r in PARTY_RUNES:
  if r[0]==id: return r
 return []
func ensure_runes():
 if not state.has("rune_collection") or not state.rune_collection is Array: state["rune_collection"]=[]
 state.rune_collection=state.rune_collection.filter(func(id): return not rune_by_id(id).is_empty())
 if not state.has("equipped_runes") or not state.equipped_runes is Array: state["equipped_runes"]=[]
 var eq=[]; var seen={}
 for id in state.equipped_runes:
  if eq.size()>=5: break
  if id!="" and state.rune_collection.has(id) and not seen.has(id): eq.append(id); seen[id]=true
  else: eq.append("")
 while eq.size()<5: eq.append("")
 state["equipped_runes"]=eq
func equipped_rune_ids():
 ensure_runes(); return state.equipped_runes.filter(func(id): return id!="")
func has_rune(id): return equipped_rune_ids().has(id)
func rune_sum(code):
 var total=0.0
 for id in equipped_rune_ids():
  var r=rune_by_id(id)
  if r[3]==code: total+=float(r[4])
 return total
func rune_rarity_color(rarity):
 return Color(.72,.74,.80) if rarity=="comune" else Color(.40,.72,1.1) if rarity=="rara" else Color(.78,.42,1.15)
func rune_text():
 var names=[]
 for id in equipped_rune_ids(): names.append(rune_by_id(id)[1])
 return "Rune %d/5: %s"%[names.size(),", ".join(names) if names.size()>0 else "nessuna"]
func toggle_rune(id):
 ensure_runes()
 if not state.rune_collection.has(id): return
 var eq=state.equipped_runes.duplicate()
 if eq.has(id): eq[eq.find(id)]=""
 else: eq[clampi(rune_slot_selected,0,4)]=id
 state["equipped_runes"]=eq; sync_relic_maxhp(); save_game(); play_sfx("click"); show_runes()
var selected_pact=""; var pact_offers=[]; var betrayal_active=false; var betrayal_heroes=[]
var lodgings_filter="Tank"; var lodgings_selected="deathwing"; var lodgings_view="classes"
var relic_choices=[]; var relic_pending_continue=Callable(); var relic_replace_id=""
# Negozio Mercante: catalogo centralizzato (prezzi/effetti modificabili qui).
# Prima versione: 10 oggetti. Categorie speciali/rotazione predisposte ma non
# ancora in vendita. Il Mercante NON vende dadi unici, reliquie permanenti o
# potenziamenti del Fabbro. Negozio chiuso finche' non lo aiutiamo a New Tokyo.
const MERCHANT_CATEGORIES=[["pozioni","Pozioni e consumabili"],["strumenti","Strumenti da spedizione"],["tattici","Oggetti tattici"],["speciali","Oggetti speciali"]]
const MERCHANT_ITEMS=[
 {"id":"large_potion","name":"Pozione Grande","category":"pozioni","price":100,"desc":"Cura 50% HP all'eroe vivo con meno HP.","pitch":"Affare incredibile: meta' vita al prezzo di un funerale economico!"},
 {"id":"supreme_potion","name":"Pozione Suprema","category":"pozioni","price":180,"desc":"Cura 90% HP all'eroe vivo con meno HP.","pitch":"Quasi resurrezione. Il quasi e' gratis, il resto lo paghi tu."},
 {"id":"elixir","name":"Elisir","category":"pozioni","price":150,"desc":"Cura 35% HP all'eroe con meno HP, rimuove Veleno/Tossico dal party e in combattimento concede +1 Ritira.","pitch":"Cura, purifica e fa girare i dadi. Tre miracoli, un solo prezzo onestissimo."},
 {"id":"antidote","name":"Antidoto","category":"pozioni","price":50,"desc":"Rimuove Veleno/Tossico dal party e rende immuni al veleno per 3 round.","pitch":"Sa di palude e rimpianti, ma il veleno lo odia piu' di te."},
 {"id":"bomb","name":"Bomba","category":"pozioni","price":120,"desc":"75 danni a tutti i nemici (49 al Rospo Gigante per Corazza -35%).","pitch":"Diplomazia portatile. Non chiedere perche' ticchetta."},
 {"id":"return_bone","name":"Osso del Ritorno","category":"pozioni","price":250,"desc":"Abbandona subito la spedizione e torna a Veyrath assicurando oro e Schegge non assicurati.","pitch":"L'uscita di emergenza piu' elegante del continente. L'osso non morde."},
 {"id":"fractured_compass","name":"Bussola Fratturata","category":"strumenti","price":100,"desc":"Sulla mappa indica e seleziona la prossima destinazione non completata di Lordran.","pitch":"Punta sempre verso i guai. Tecnicamente e' precisissima."},
 {"id":"lockpick_kit","name":"Kit da Scasso","category":"strumenti","price":120,"desc":"Apre la cassa chiusa del Tesoro del Castello: +180 oro e +6 Schegge non assicurati extra.","pitch":"Le serrature lo temono. I proprietari delle casse, ancora di piu'."},
 {"id":"toxic_vial","name":"Fiala Tossica","category":"tattici","price":120,"desc":"Avvelena il nemico con piu' HP per 3 round: -4% HP max a round.","pitch":"Profumo di morte lenta. Da non usare come collirio."},
 {"id":"protective_seal","name":"Sigillo Protettivo","category":"tattici","price":130,"desc":"L'eroe con meno HP subisce -40% danni per 3 round.","pitch":"Un sigillo, tre round di dignita'. Poi tornano i lividi."}]
var merchant_category="pozioni"; var merchant_qty=1; var merchant_message=""; var item_panel_open=false; var item_panel_context="combat"; var map_item_message=""
var shield_rounds={}; var antidote_rounds=0; var item_used_round=-1; var extra_rerolls=0
var state={"gold":500,"shards":0,"potions":3,"large":1,"estus":0,"estus_max":0,"estus_unlocked":false,"rules_seen":false,"estus_shards":0,"estus_upgrades":0,"estus_shard_sources":{},"floor":0,"party":[],"expedition":false,"fight_alt":0,"revives":0,"city_stage":1,"account_level":1,"account_xp":0,"black_stars":0,"yellow_stars":0,"run_migration_v92":true,"ever_cleared":{},"continents_completed":{},"garron_met":false,"garron_first_dialogue_seen":false,"hammer_found":false,"garron_in_veyrath":false,"garron_veyrath_dialogue_seen":false,"merchant_in_veyrath":false,"vehra_portal_dialogue_seen":false,"vehra_river_dialogue_seen":false,"river_record":0,"river_completions":0,"river_cycle":1,"river_cycle_cleared":0,"river_rune_claimed":[],"river_run":{"active":false,"floor":1,"phase":"floor","last_cleared":0,"last_loot":[],"last_messages":[],"estus":0,"runes":[]},"items":{},"family_met":false,"teddy_asked":false,"teddy_found":false,"teddy_returned":false,"cave_room2_cleared":false,"cave_room3_cleared":false,"cave_room4_cleared":false,"cave_room5_cleared":false,"cave_room6_cleared":false,"cave_room7_cleared":false,"palude_cleared":false,"castello_cleared":false,"macro2_palude_cleared":false,"macro2_borgo_done":false,"macro2_citta_cleared":false,"castle2_floor_cleared":0,"macro2_cleared":false,"macro2_ponte_cleared":false,"church_floor_cleared":0,"macro3_floor_cleared":0,"macro3_cleared":false,"save_version":6,"ivory_stage":1,"dice_collection":[],"dice_drop_pity":{},"equipped_dice":["ivory","ivory","ivory","ivory","ivory","ivory"],"rune_collection":[],"equipped_runes":["","","","",""],"expedition_state":{"active":false,"relics":[],"unsecured_gold":0,"unsecured_shards":0}}
const LOCATIONS=[
 {"id":"outpost","name":"Avamposto della Gilda","type":"Insediamento","pos":Vector2(520,1085),"danger":1,"desc":"Portale, estrazione e servizi essenziali."},
 {"id":"fields","name":"Campi Abbandonati","type":"Territorio pericoloso","pos":Vector2(300,985),"danger":2,"desc":"Campi di cenere e pattuglie erranti."},
 {"id":"shrine","name":"Santuario del Fiume","type":"Luogo speciale","pos":Vector2(555,855),"danger":2,"desc":"Acque sacre e una chiave sommersa."},
 {"id":"ruins","name":"Rovine Ashen","type":"Rovine antiche","pos":Vector2(145,650),"danger":3,"desc":"Archivi bruciati della vecchia Gilda."},
 {"id":"hollowwood","name":"Hollowwood","type":"Territorio pericoloso","pos":Vector2(255,560),"danger":3,"desc":"Foresta morta, sentieri che si spostano."},
 {"id":"fortress","name":"Fortezza Spezzata","type":"Rovine antiche","pos":Vector2(575,505),"danger":4,"desc":"Mura contese da una fazione ostile."},
 {"id":"mine","name":"Miniera Profonda","type":"Dungeon maggiore","pos":Vector2(175,435),"danger":4,"desc":"Gallerie, loot e creature delle profondità."},
 {"id":"temple","name":"Tempio del Velo","type":"Luogo speciale","pos":Vector2(605,370),"danger":4,"desc":"Rituali e anomalie del Velo."},
 {"id":"depths","name":"Shattered Depths","type":"Dungeon maggiore","pos":Vector2(350,335),"danger":5,"desc":"Abisso fratturato sotto Lordran."},
 {"id":"boss","name":"Trono di Cenere","type":"Boss regionale","pos":Vector2(350,175),"danger":5,"desc":"Il Guardiano di Cenere attende."}]
const PATHS=[
 ["outpost","fields","open"],["outpost","shrine","open"],["fields","ruins","open"],["shrine","hollowwood","open"],
 ["ruins","fortress","open"],["hollowwood","fortress","open"],["ruins","mine","open"],["hollowwood","temple","open"],
 ["fortress","depths","blocked"],["mine","depths","open"],["temple","depths","open"],["depths","boss","open"],["fields","boss","hidden"]]
var world_restored=false; var draft_role=0; var combat_context="dungeon"; var current_location="outpost"; var selected_location="outpost"; var marker_pos=Vector2(520,1085); var travel_route=[]; var travel_index=0; var travel_event_done=false
var screen=""; var combat_round=1; var sfx_players=[]; var sfx_next=0; var sfx_streams={}; var fx_units={}; var pending_fx=[]; var village_prompt_suppress=""; var fade_rect:ColorRect; var intro_player:VideoStreamPlayer; var intro_skip:Button; var transitioning=false; var draft_choices=[]; var draft_saved_choices={}; var party=[]; var estus_menu_open=false; var estus_return=Callable(); var estus_message=""; var advance_confirm=Callable(); var advance_confirm_text=""; var advance_return=Callable(); var enemies=[]; var dice=[]; var assigned={}; var selected_die=-1; var log_lines=[]; var boss_index=-1; var combat_is_miniboss=false; var dante_devil=false; var dante_devil_used=false; var dante_devil_immune=0; var dante_devil_immune_used=false; var dante_devil_immune_round=-1; var swallowed_idx=-1; var swallowed_until_round=-1; var swallowed_pct=0; var swallow_action_round=-1; var spit_action_round=-1; var palude_attack_count=0; var resolving=false; var resolution_poses={}; var victory_active=false; var victory_loot=[]; var victory_icons=[]; var victory_continue=Callable(); var combat_first_attack_used=false; var combat_frost_used=false; var combat_amulet_used=false; var combat_loaded_used=0; var combat_phoenix_used=false; var last_debt_paid=0; var combat_kills=0; var resilience_stacks=0; var phoenix_tear_used={}; var immortal_used={}; var kings_used=false; var fate_bonus=0.0; var last_wish_active=false; var reality_pending=false
var estus_users={}; var estus_pick_user=false; var estus_pick_target=-1; var dice_panel_open=false; var boss_heals_used=0
# Kit reali DPS (Firma veri): stato combattimento
var dante_style=0; var dante_finale_used=false; var dante_attack_seq=0; var dante_devil_base_maxhp=0; var dante_devil_film=false; var malenia_parry_count=0; var malenia_next_bonus=0.0; var malenia_both100=false; var malenia_guardia=false; var malenia_ultima_used=false; var malenia_ultima_rounds=0; var malenia_ultima_trigger_round=-1; var malenia_guaranteed_dead=false; var arsene_shield_used=false; var arsene_revive_used=false; var julian_turn_damage=0; var altair_combo=0; var altair_invis_attacks=0; var altair_invis_expires=false; var malenia_counter=0; var malenia_counter_round=-1; var deathwing_fury=0.0; var wraith_second_life_used=false; var wraith_apotheosis_healed=false; var pharos_lunar=0; var pharos_bear_turns=0; var tribilion_orchestra=5.0; var vesper_pact_until=-1; var vesper_communion_healed=0; var tyrande_shield_until=-1
func apply_ui_theme():
 # Tema globale DICES: nero/blu notte + oro, coerente su ogni schermata.
 var th=Theme.new(); th.default_font_size=24
 var btn_n=panel_style(Color(.055,.055,.10,.94)); btn_n.border_color=Color(.55,.42,.20,.95); btn_n.set_border_width_all(2)
 var btn_h=panel_style(Color(.22,.16,.07,.98)); btn_h.border_color=Color(.95,.72,.30,1); btn_h.set_border_width_all(3)
 var btn_p=panel_style(Color(.38,.26,.08,.99)); btn_p.border_color=Color(1,.85,.40,1); btn_p.set_border_width_all(3); btn_p.shadow_offset=Vector2(0,1)
 var btn_d=panel_style(Color(.05,.05,.07,.60)); btn_d.border_color=Color(.30,.30,.36,.70); btn_d.set_border_width_all(1)
 th.set_stylebox("normal","Button",btn_n); th.set_stylebox("hover","Button",btn_h); th.set_stylebox("focus","Button",btn_h); th.set_stylebox("pressed","Button",btn_p); th.set_stylebox("disabled","Button",btn_d)
 th.set_color("font_color","Button",Color(.97,.94,.88)); th.set_color("font_hover_color","Button",Color(1,.90,.60)); th.set_color("font_pressed_color","Button",Color(1,.85,.45)); th.set_color("font_disabled_color","Button",Color(.55,.56,.62)); th.set_color("font_outline_color","Button",Color(0,0,0,.85)); th.set_constant("outline_size","Button",4)
 th.set_color("font_color","Label",Color(.95,.93,.89)); th.set_color("font_shadow_color","Label",Color.BLACK); th.set_constant("shadow_offset_x","Label",2); th.set_constant("shadow_offset_y","Label",2); th.set_color("font_outline_color","Label",Color(0,0,0,.65)); th.set_constant("outline_size","Label",3)
 th.set_stylebox("panel","Panel",gold_panel(Color(.03,.03,.06,.94)))
 var sb=panel_style(Color(.16,.12,.05,.95)); sb.border_color=Color(.78,.58,.22,.95); sb.set_border_width_all(1); sb.set_corner_radius_all(8)
 var sb_bg=panel_style(Color(.02,.02,.04,.70)); sb_bg.set_corner_radius_all(8); sb_bg.shadow_size=0
 th.set_stylebox("grabber","VScrollBar",sb); th.set_stylebox("grabber_highlight","VScrollBar",btn_h); th.set_stylebox("grabber_pressed","VScrollBar",btn_p); th.set_stylebox("scroll","VScrollBar",sb_bg)
 th.set_stylebox("grabber","HScrollBar",sb); th.set_stylebox("grabber_highlight","HScrollBar",btn_h); th.set_stylebox("grabber_pressed","HScrollBar",btn_p); th.set_stylebox("scroll","HScrollBar",sb_bg)
 theme=th
func _ready():
 apply_ui_theme(); randomize(); bg=TextureRect.new(); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; add_child(bg)
 shade=ColorRect.new(); shade.color=Color(0,0,0,.45); shade.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(shade)
 margin=MarginContainer.new(); margin.set_anchors_preset(Control.PRESET_FULL_RECT); margin.add_theme_constant_override("margin_left",24); margin.add_theme_constant_override("margin_right",24); margin.add_theme_constant_override("margin_top",24); margin.add_theme_constant_override("margin_bottom",24); add_child(margin)
 var root=VBoxContainer.new(); root.add_theme_constant_override("separation",14); margin.add_child(root)
 title=Label.new(); title.add_theme_font_size_override("font_size",42); title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_color_override("font_color",Color(1,.86,.52)); title.add_theme_color_override("font_outline_color",Color(0,0,0,.9)); title.add_theme_constant_override("outline_size",8); root.add_child(title)
 var scroll=ScrollContainer.new(); scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL; root.add_child(scroll)
 content=VBoxContainer.new(); content.size_flags_horizontal=Control.SIZE_EXPAND_FILL; content.add_theme_constant_override("separation",12); scroll.add_child(content)
 overlay=Control.new(); overlay.set_anchors_preset(Control.PRESET_FULL_RECT); overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(overlay)
 fade_rect=ColorRect.new(); fade_rect.color=Color(0,0,0,0); fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT); fade_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(fade_rect)
 music=AudioStreamPlayer.new(); music.playback_type=AudioServer.PLAYBACK_TYPE_STREAM; music.bus="Master"; music.volume_db=0; add_child(music); setup_sfx(); music.finished.connect(_on_music_finished); get_viewport().size_changed.connect(_on_resize); load_game(); ensure_world(); show_menu()
func _on_resize():
 if screen=="town": show_town()
 elif screen=="combat": show_combat()
 elif screen=="map": show_continent_map()
 elif screen=="map2": show_macro2_map()
 elif screen=="map3": show_macro3_map()
 elif screen=="aurelian_castle": show_aurelian_castle()
 elif screen=="church": show_church()
 elif screen=="village": show_village()
 elif screen=="village_interior": show_village_interior()
 elif screen=="cave": show_cave()
 elif screen=="castle": show_castle()
 elif screen=="castle2": show_castle2()
 elif screen=="castle_event": show_castle_event()
 elif screen=="vehra_portal_dialogue": show_vehra_portal_dialogue(vehra_portal_step)
 elif screen=="vehra_river_dialogue": show_vehra_river_dialogue(vehra_river_step)
 elif screen=="garron_first_dialogue": show_garron_welcome(garron_first_step)
 elif screen=="garron_hammer_dialogue": show_garron_hammer_dialogue(garron_hammer_step)
 elif screen=="garron_veyrath_dialogue": show_garron_veyrath_dialogue(garron_veyrath_step)
 elif screen=="family_dialogue": show_family_dialogue(family_dialogue_id,family_dialogue_step)
 elif screen=="portal": show_portal()
 elif screen=="portal_continents": show_portal_continents()
 elif screen=="lordran_start": show_lordran_start_choice()
 elif screen=="runes": show_runes()
 elif screen=="river": show_river()
 elif screen=="river_floor": show_river_floor()
 elif screen=="river_cleared": show_river_cleared()
 elif screen=="river_relics": show_river_relics(river_relics_back)
 elif screen=="river_finish": show_river_finish()
 elif screen=="river_defeat": show_river_defeat()
 elif screen in ["draft","draft_confirm"]: show_draft(false)
 elif screen=="pact": show_pacts()
 elif screen=="lodgings": show_heroes()
 elif screen=="talents": show_talent_tree()
 elif screen=="dice": show_dice_screen()
 elif screen=="merchant": show_merchant()
 elif screen=="intro": layout_intro()
 elif screen=="bob_welcome": show_bob_welcome(bob_welcome_step)
 elif screen=="guild": show_guild()
 elif screen=="guild_restore": show_guild_restore()
 elif screen=="restore_dialogue": show_restore_dialogue(restore_dialogue_id,restore_dialogue_step)
 elif screen=="relic": show_relic_choice()
func clear_screen(t,img):
 screen=""; overlay.visible=false; margin.visible=true; shade.color=Color(0,0,0,.45)
 title.text=t; title.add_theme_font_size_override("font_size",42 if t.length()<24 else 32)
 if img=="": bg.texture=null; shade.color=Color(.015,.015,.025,1)
 else: set_bg(img)
 for c in content.get_children(): c.queue_free()
func begin_overlay(img,shade_alpha):
 margin.visible=false; overlay.visible=true; shade.color=Color(0,0,0,shade_alpha)
 if img=="": bg.texture=null
 else: set_bg(img)
 for c in overlay.get_children(): c.queue_free()
func overlay_label(text,pos,size,font=28,align=HORIZONTAL_ALIGNMENT_CENTER):
 # Ordine importante: autowrap/font PRIMA di size, altrimenti la Label si
 # allarga alla larghezza del testo non wrappato e esce dal pannello (portrait).
 var l=Label.new(); l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; l.clip_text=true; l.horizontal_alignment=align; l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size",font); l.add_theme_color_override("font_color",Color(.96,.94,.90)); l.add_theme_color_override("font_shadow_color",Color.BLACK); l.add_theme_constant_override("shadow_offset_x",2); l.add_theme_constant_override("shadow_offset_y",2); l.add_theme_color_override("font_outline_color",Color(0,0,0,.70)); l.add_theme_constant_override("outline_size",3); l.text=text; l.custom_minimum_size=Vector2(size.x,0); overlay.add_child(l); l.position=pos; l.size=size; l.set_deferred("size",size); return l
func overlay_button(text,pos,size,fn,font=27):
 var b=Button.new(); b.text=text; b.position=pos; b.size=size; b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; b.clip_text=true; b.add_theme_font_size_override("font_size",font); b.add_theme_color_override("font_color",Color(.97,.94,.88)); b.add_theme_color_override("font_hover_color",Color(1,.90,.60)); b.add_theme_color_override("font_pressed_color",Color(1,.85,.45)); b.add_theme_color_override("font_disabled_color",Color(.55,.56,.62)); b.add_theme_color_override("font_outline_color",Color(0,0,0,.85)); b.add_theme_constant_override("outline_size",4); var normal=panel_style(Color(.055,.055,.10,.94)); normal.border_color=Color(.55,.42,.20,.95); normal.set_border_width_all(2); b.add_theme_stylebox_override("normal",normal); var hover=panel_style(Color(.22,.16,.07,.98)); hover.border_color=Color(.95,.72,.30,1); hover.set_border_width_all(3); b.add_theme_stylebox_override("hover",hover); b.add_theme_stylebox_override("focus",hover); var pressed=panel_style(Color(.38,.26,.08,.99)); pressed.border_color=Color(1,.85,.40,1); pressed.set_border_width_all(3); pressed.shadow_offset=Vector2(0,1); b.add_theme_stylebox_override("pressed",pressed); var dis=panel_style(Color(.05,.05,.07,.60)); dis.border_color=Color(.30,.30,.36,.70); dis.set_border_width_all(1); b.add_theme_stylebox_override("disabled",dis); b.pressed.connect(fn); overlay.add_child(b); return b
func ui_icon(name,pos,size,modulate=Color.WHITE):
 var path="res://assets/icons/%s.png"%name
 if not ResourceLoader.exists(path): return null
 var t=TextureRect.new(); t.texture=load(path); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.position=pos; t.size=size; t.mouse_filter=Control.MOUSE_FILTER_IGNORE; t.modulate=modulate; overlay.add_child(t); return t
func face_icon_name(face):
 return "heal" if face=="Cura" else "defend" if face=="Difendi" else "skip_turn" if face=="Salta" else "die_%s"%face if face in ["2","3","4","5","6"] else "die"
func set_bg(path):
 if bg_cache.has(path): bg.texture=bg_cache[path]
 elif ResourceLoader.exists(path): bg.texture=load(path); bg_cache[path]=bg.texture
# Precarica in background gli sfondi pesanti (interni edifici): al click sono gia' in cache,
# niente decode sincrono sul main thread che svuota il buffer audio e blocca la musica.
func preload_bgs(paths):
 for path in paths:
  if bg_cache.has(path) or bg_pending.has(path) or not ResourceLoader.exists(path): continue
  if ResourceLoader.load_threaded_request(path)==OK: bg_pending.append(path)
func _process(_delta):
 if bg_pending.is_empty(): return
 for path in bg_pending.duplicate():
  var status=ResourceLoader.load_threaded_get_status(path)
  if status==ResourceLoader.THREAD_LOAD_LOADED:
   bg_cache[path]=ResourceLoader.load_threaded_get(path); bg_pending.erase(path)
  elif status!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:
   bg_pending.erase(path)
func label(text,size=24):
 var l=Label.new(); l.text=text; l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_size_override("font_size",size); l.add_theme_color_override("font_color",Color(.95,.93,.89)); content.add_child(l); return l
func button(text,fn):
 var b=Button.new(); b.text=text; b.custom_minimum_size.y=68; b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; b.clip_text=true; b.add_theme_font_size_override("font_size",26); b.pressed.connect(fn); content.add_child(b); return b
func unlock_audio():
 AudioServer.set_bus_mute(0,false); AudioServer.set_bus_volume_db(0,0)
 if audio_unlocked and music.playing: return
 audio_unlocked=true; current_music=""; play_music(desired_music if desired_music!="" else "veyrath"); play_sfx("click")
func _input(event):
 if not audio_unlocked and ((event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)): unlock_audio()
func play_music(name):
 desired_music=name
 if not audio_unlocked: return
 if name=="veyrath": play_veyrath_playlist(); return
 if current_music=="veyrath" and music.playing: veyrath_pos=music.get_playback_position()
 if current_music==name and music.playing: return
 current_music=name; var path="res://assets/music/%s.mp3"%name
 if ResourceLoader.exists(path):
  var s=load(path)
  if s is AudioStreamMP3: s.loop=true
  music.stream=s; music.play()
func veyrath_tracks():
 var tracks=[]
 for t in VEYRATH_PLAYLIST:
  if ResourceLoader.exists("res://assets/music/%s.mp3"%t): tracks.append(t)
 return tracks
func play_veyrath_playlist():
 if current_music=="veyrath" and music.playing: return
 var tracks=veyrath_tracks()
 if tracks.is_empty(): # nessuna traccia hub presente: vecchia OST come ripiego, mai silenzio
  current_music="veyrath"; var old=load("res://assets/music/veyrath.mp3")
  if old is AudioStreamMP3: old.loop=true
  music.stream=old; music.play(); return
 current_music="veyrath"; veyrath_index=veyrath_index%tracks.size()
 var s=load("res://assets/music/%s.mp3"%tracks[veyrath_index])
 if s is AudioStreamMP3: s.loop=false # niente loop singolo: a fine traccia passa alla successiva
 music.stream=s; music.play(veyrath_pos)
func _on_music_finished():
 if current_music!="veyrath": return
 veyrath_index+=1; veyrath_pos=0.0; play_veyrath_playlist()
# --- Suoni procedurali (nessun file: onde generate a runtime) ed effetti di combattimento ---
func setup_sfx():
 for i in 10:
  var pl=AudioStreamPlayer.new(); pl.playback_type=AudioServer.PLAYBACK_TYPE_STREAM; pl.bus="Master"; pl.volume_db=-7; add_child(pl); sfx_players.append(pl)
 sfx_streams["hit"]=make_sfx(.18,170,.9,.65,-.35)
 sfx_streams["enemy_hit"]=make_sfx(.20,130,.9,.7,-.4)
 sfx_streams["heavy"]=make_sfx(.38,85,1.0,.75,-.45)
 sfx_streams["heal"]=make_sfx(.38,520,.5,0,.9)
 sfx_streams["defend"]=make_sfx(.24,880,.45,.18,-.3)
 sfx_streams["devour"]=make_sfx(.55,150,.95,.5,-.7)
 sfx_streams["dice"]=make_sfx(.07,1150,.35,.55,-.2)
 sfx_streams["click"]=make_sfx(.05,900,.3,.2,0)
 sfx_streams["win"]=make_sfx(.55,440,.55,0,1.1)
 sfx_streams["lose"]=make_sfx(.6,220,.6,.15,-.65)
func make_sfx(duration,freq,vol,noise_mix,slide):
 var rate=22050; var frames=int(rate*duration); var data=PackedByteArray(); data.resize(frames*2)
 var lp=0.0; var phase=0.0
 for i in frames:
  var frac=float(i)/frames; var env=pow(1.0-frac,1.6)
  phase+=TAU*freq*(1.0+slide*frac)/rate
  lp=lp*.72+randf_range(-1,1)*.28
  var v=clampf((sin(phase)*(1.0-noise_mix)+lp*noise_mix)*env*vol,-1,1)
  data.encode_s16(i*2,int(v*32767))
 var stream=AudioStreamWAV.new(); stream.format=AudioStreamWAV.FORMAT_16_BITS; stream.mix_rate=rate; stream.stereo=false; stream.data=data; return stream
func play_sfx(sfx_name):
 if not sfx_streams.has(sfx_name) or sfx_players.is_empty(): return
 var pl=sfx_players[sfx_next%sfx_players.size()]; sfx_next+=1
 pl.stream=sfx_streams[sfx_name]; pl.pitch_scale=randf_range(.94,1.06); pl.play()
func queue_fx(target,text,color,sound,attacker="",big=false,actor=""):
 pending_fx.append({"target":target,"text":text,"color":color,"sound":sound,"attacker":attacker,"big":big,"actor":actor})
func _set_hero_pose(idx,pose):
 var unit=fx_units.get("hero_%d"%idx)
 if unit==null or not is_instance_valid(unit) or not unit is TextureRect: return
 if idx<0 or idx>=party.size(): return
 var path=hero_combat_sprite(party[idx].id,idx,pose)
 if ResourceLoader.exists(path): unit.texture=load(path)
 unit.flip_h=hero_combat_flip(party[idx].id,idx,pose)
func enemy_pose_prefix(e):
 if e.get("palude2",false): return "palude2_monster"
 if e.get("sacerdotessa",false): return "sacerdotessa"
 if e.get("campanaro",false): return "campanaro"
 if e.get("aurelian",false): return "aurelian"
 return str(e.get("pose_prefix",""))
func _set_arsene_pose(pose):
 var unit=fx_units.get("arsene")
 if unit==null or not is_instance_valid(unit) or not unit is TextureRect: return
 var path="res://assets/heroes/arsene_%s.png"%pose
 if ResourceLoader.exists(path): unit.texture=load(path)
func _set_enemy_pose(idx,pose):
 var unit=fx_units.get("enemy_%d"%idx)
 if unit==null or not is_instance_valid(unit) or not unit is TextureRect: return
 if idx<0 or idx>=enemies.size(): return
 var prefix=enemy_pose_prefix(enemies[idx])
 if prefix=="": return
 # Nemici normali: idle = posa frontale webp (img), attacco/ferito = PNG pose.
 var path="res://assets/enemies/"+enemies[idx].img if pose=="idle" and enemies[idx].get("pose_prefix","")!="" else "res://assets/enemies/%s_%s.png"%[prefix,pose]
 if ResourceLoader.exists(path): unit.texture=load(path)
func _flash_unit(unit,color):
 if is_instance_valid(unit): unit.modulate=color
func play_pending_fx():
 if pending_fx.is_empty():
  resolving=false; resolution_poses={}; return
 var list=pending_fx.duplicate(); pending_fx=[]
 if resolving:
  var rt=create_tween(); rt.tween_interval(list.size()*.15+.75)
  rt.tween_callback(func(): resolving=false; resolution_poses={})
 for i in list.size():
  var fx=list[i]; var delay=i*.15
  if fx.sound!="":
   var st=create_tween(); st.tween_interval(delay); st.tween_callback(play_sfx.bind(fx.sound))
  var actor_key=fx.get("actor","")
  if actor_key=="" and fx.attacker.begins_with("hero"): actor_key=fx.attacker
  if resolving and actor_key.begins_with("hero_"):
   var aidx=int(actor_key.trim_prefix("hero_"))
   if resolution_poses.has(aidx) and resolution_poses[aidx]!="idle":
    var pt=create_tween(); pt.tween_interval(delay)
    pt.tween_callback(_set_hero_pose.bind(aidx,resolution_poses[aidx]))
    pt.tween_interval(.62); pt.tween_callback(_set_hero_pose.bind(aidx,"idle"))
  if fx.attacker.begins_with("enemy_"):
   var eidx=int(fx.attacker.trim_prefix("enemy_"))
   if eidx>=0 and eidx<enemies.size() and enemy_pose_prefix(enemies[eidx])!="":
    var et=create_tween(); et.tween_interval(delay)
    et.tween_callback(_set_enemy_pose.bind(eidx,"attack"))
    et.tween_interval(.62); et.tween_callback(_set_enemy_pose.bind(eidx,"idle"))
  if fx.attacker=="arsene":
   var at=create_tween(); at.tween_interval(delay)
   at.tween_callback(_set_arsene_pose.bind("attack"))
   at.tween_interval(.62); at.tween_callback(_set_arsene_pose.bind("idle"))
  if fx.target=="arsene":
   var ht2=create_tween(); ht2.tween_interval(delay)
   ht2.tween_callback(_set_arsene_pose.bind("hurt"))
   ht2.tween_interval(.5); ht2.tween_callback(_set_arsene_pose.bind("idle"))
  if fx.target.begins_with("enemy_") and fx.text.begins_with("-"):
   var tidx=int(fx.target.trim_prefix("enemy_"))
   if tidx>=0 and tidx<enemies.size() and enemy_pose_prefix(enemies[tidx])!="":
    var ht=create_tween(); ht.tween_interval(delay)
    ht.tween_callback(_set_enemy_pose.bind(tidx,"hurt"))
    ht.tween_interval(.5); ht.tween_callback(_set_enemy_pose.bind(tidx,"idle"))
  var unit=fx_units.get(fx.target)
  if unit==null or not is_instance_valid(unit): continue
  var base_pos=unit.get_meta("base_pos"); var base_mod=unit.get_meta("base_modulate")
  var tw=create_tween(); tw.bind_node(unit); tw.tween_interval(delay)
  tw.tween_callback(_flash_unit.bind(unit,fx.color))
  tw.tween_property(unit,"modulate",base_mod,.38)
  if fx.text.begins_with("-") or fx.big:
   var amp=15.0 if fx.big else 8.0
   var sh=create_tween(); sh.bind_node(unit); sh.tween_interval(delay)
   for off in [amp,-amp*.7,amp*.45,0.0]: sh.tween_property(unit,"position",base_pos+Vector2(off,0),.05)
  var atk=fx_units.get(fx.attacker) if fx.attacker!="" else null
  if atk!=null and is_instance_valid(atk) and atk!=unit:
   var apos=atk.get_meta("base_pos"); var dir=-1.0 if fx.attacker.begins_with("hero") or fx.attacker=="arsene" else 1.0
   var lt=create_tween(); lt.bind_node(atk); lt.tween_interval(delay)
   lt.tween_property(atk,"position",apos+Vector2(dir*26,0),.09); lt.tween_property(atk,"position",apos,.14)
  var l=Label.new(); l.text=fx.text; l.position=base_pos+Vector2(-30,unit.size.y*.14); l.size=Vector2(unit.size.x+60,56)
  l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size",44 if fx.big else 34)
  l.add_theme_color_override("font_color",fx.color); l.add_theme_color_override("font_outline_color",Color.BLACK); l.add_theme_constant_override("outline_size",10)
  l.modulate=Color(1,1,1,0); l.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(l)
  var nt=create_tween(); nt.bind_node(l); nt.tween_interval(delay)
  nt.tween_property(l,"modulate:a",1.0,.05)
  nt.parallel().tween_property(l,"position:y",l.position.y-78,.8)
  nt.tween_property(l,"modulate:a",0.0,.3); nt.tween_callback(l.queue_free)
func expedition_state():
 if not state.has("expedition_state") or not state.expedition_state is Dictionary: state["expedition_state"]={"active":false,"relics":[],"unsecured_gold":0,"unsecured_shards":0}
 for k in ["relics","hero_deaths","yellow_nodes"]: if not state.expedition_state.has(k) or not state.expedition_state[k] is Array: state.expedition_state[k]=[]
 if not state.expedition_state.has("hero_levels") or not state.expedition_state.hero_levels is Dictionary: state.expedition_state["hero_levels"]={}
 state.expedition_state.relics=state.expedition_state.relics.filter(func(id): return RELICS.has(id))
 for k in ["unsecured_gold","unsecured_shards","yellow_stars","attack_count","tris_count","gold_collected","debt_count","phoenix_used","divine_tris_bonus","servo_pct","arsene_absorbed_hp","arsene_absorbed_atk","nix_catalyst","nix_vials","nix_effects","wraith_ampolla","wraith_damage_pool"]: if not state.expedition_state.has(k): state.expedition_state[k]=0
 if not state.expedition_state.has("active"): state.expedition_state["active"]=state.get("expedition",false)
 if not state.expedition_state.has("arsene_hp"): state.expedition_state["arsene_hp"]=-1
 if not state.expedition_state.has("cassia_paradox_used"): state.expedition_state["cassia_paradox_used"]=false
 if not state.expedition_state.has("tyrande_mass_used"): state.expedition_state["tyrande_mass_used"]=false
 if not PACTS.has(state.expedition_state.get("pact","")) and state.expedition_state.get("pact","")!="none": state.expedition_state["pact"]="" # "none" e' una scelta valida e immutabile in run (fix v91)
 return state.expedition_state
# --- Run roguelike Lordran (Fase 1, 1 gennaio 2027) ---
# Livelli eroe e Stelle Gialle vivono SOLO nella spedizione
# (expedition_state.hero_levels / yellow_stars / yellow_nodes), azzerati a
# estrazione/sconfitta. In citta' eroe = Lv base 1. Nel River gli eroi
# partono al livello account (interpretazione Muse, da confermare).
func run_yellow(): return int(expedition_state().get("yellow_stars",0))
func in_river_context(): return combat_context=="river" or draft_mode=="river" or river_run_active()
func reset_run_nodes():
 # Nodi combattimento Lordran: si rigiocano a ogni spedizione. Restano
 # permanenti quest/sblocchi (Garron, famiglia, Estus, continenti, dadi,
 # rune, account, oro/Schegge permanenti, Stelle Nere ever_cleared).
 for r in range(2,8): state["cave_room%d_cleared"%r]=false
 state["palude_cleared"]=false; state["castello_cleared"]=false
 state["macro2_palude_cleared"]=false; state["macro2_citta_cleared"]=false
 state["macro2_cleared"]=false; state["macro2_ponte_cleared"]=false
 state["castle2_floor_cleared"]=0; state["church_floor_cleared"]=0
 state["macro3_floor_cleared"]=0; state["macro3_cleared"]=false
func clear_run_progression(es):
 es["hero_levels"]={}; es["yellow_stars"]=0; es["yellow_nodes"]=[]
 es["arsene_absorbed_hp"]=0.0; es["arsene_absorbed_atk"]=0.0; es["arsene_hp"]=-1; es["servo_pct"]=0; es["cassia_paradox_used"]=false; es["tyrande_mass_used"]=false; es["nix_catalyst"]=0; es["nix_vials"]=0; es["nix_effects"]=0; es["wraith_ampolla"]=0.0; es["wraith_damage_pool"]=0.0
func combat_node_key():
 match combat_context:
  "cave": return "cave_%d"%cave_room
  "palude": return "palude_1"
  "castle": return "castle_"+castle_node
  "macro2_castle": return "castle2_%d"%castle2_floor
  "macro2": return "church_%d"%church_floor if macro2_node=="cattedrale" else "macro2_"+macro2_node
  "macro3": return "giga_%d"%aurelian_floor
 return ""
func ever_cleared():
 if not state.has("ever_cleared") or not state.ever_cleared is Dictionary: state["ever_cleared"]={}
 return state.ever_cleared
# Reliquie temporanee (30 dicembre 2026): NON piu' nelle spedizioni Lordran
# ("non funzionano: rimuovile dalle spedizioni"). Catalogo RELICS ed effetti
# restano intatti per il River of Life (100 piani): li' combat_context=="river"
# e le reliquie tornano attive. In Lordran has_relic e' sempre falso, quindi
# nessun effetto (danni, cure, loot, HP max) anche con vecchi salvataggi.
func relics_active_here(): return combat_context=="river"
func has_relic(id): return relics_active_here() and expedition_state().relics.has(id)
func has_pact(id): return combat_context!="river" and expedition_state().get("pact","")==id # nel Fiume niente Patto col Diavolo
func pact_name(): return "Patto: "+PACTS[expedition_state().pact].name if PACTS.has(expedition_state().get("pact","")) else "Patto: nessuno"
func pact_text(): return "Patto: "+PACTS[expedition_state().pact].name+" ("+PACTS[expedition_state().pact].buff+" / "+PACTS[expedition_state().pact].debuff+")" if PACTS.has(expedition_state().get("pact","")) else "Patto: nessuno"
func has_tris():
 var counts={}
 for hi in assigned.keys():
  var f=dice[assigned[hi]]; counts[f]=counts.get(f,0)+1
  if counts[f]>=3: return true
 return false
func relic_text():
 # HUD spedizione: niente slot reliquie a Lordran (solo River).
 if not relics_active_here(): return "Reliquie: solo nel Fiume della Vita"
 var r=expedition_state().relics
 if r.is_empty(): return "Reliquie temporanee: nessuna"
 var names=[]
 for id in r: names.append(RELICS[id].name)
 return "Reliquie temporanee (%d): %s"%[r.size(),", ".join(names)]
func loot_text(): return "Non assicurato: %d oro · %d Schegge (estratto al Portale)%s"%[expedition_state().unsecured_gold,expedition_state().unsecured_shards,(" · "+wraith_text()) if wraith_in_party() else ""]
func add_loot(gold,shards,combat=false,boss=false,elite=false):
 if has_relic("greedy_goblet"): gold=int(ceil(gold*1.5))
 if has_pact("miser"): gold*=2; shards*=2
 if combat and has_relic("golden_pouch"): gold=int(ceil(gold*1.25))
 if elite and has_relic("pillagers_crown"): gold*=2
 if has_relic("seal_of_greed"): gold=int(ceil(gold*.8)); shards=int(ceil(shards*1.5))
 if elite and has_relic("treasure_chest"): gold=int(ceil(gold*1.2)); shards=int(ceil(shards*1.2))
 if has_relic("golden_bone"): shards=int(ceil(shards*1.5))
 if boss and has_relic("diamond"): shards=int(ceil(shards*1.25))
 if combat_context=="river":
  # Nel Fiume oro/Schegge sono subito permanenti: niente non-assicurato,
  # niente penalita' da spedizione. gold_collected alimenta Moneta Antica.
  state.gold+=gold; state.shards+=shards; expedition_state().gold_collected+=gold
 elif state.get("expedition",false) or expedition_state().active:
  expedition_state().unsecured_gold+=gold; expedition_state().unsecured_shards+=shards; expedition_state().gold_collected+=gold
 else: state.gold+=gold; state.shards+=shards
 return [gold,shards]
func spend_gold(amount):
 var es=expedition_state(); var total=state.gold+es.unsecured_gold
 if total<amount: return false
 var from_unsecured=min(amount,es.unsecured_gold); es.unsecured_gold-=from_unsecured; state.gold-=amount-from_unsecured; return true
func sync_relic_maxhp(remove_all=false):
 var pct=0.0
 if not remove_all:
  if has_relic("runestone"): pct+=.15
  if has_relic("horn"): pct+=.10
  if has_relic("martyrs_armor"): pct+=.25
  if has_relic("crystal_heart"): pct-=.15
  if has_relic("dragons_heart"): pct+=.20
  if has_pact("immortal"): pct+=.50
  if has_pact("betrayal"): pct-=.15
  if betrayal_active: pct+=.25
  pct+=rune_sum("maxhp")
 for h in party:
  var desired=int(round(hero_base_maxhp(h.id)*(pct+talent_sum(h.id,"maxhp")))); var applied=int(h.get("relic_maxhp_bonus",0)); var delta=desired-applied
  if delta!=0:
   h.maxhp=max(1,h.maxhp+delta)
   if delta>0 and h.hp>0: h.hp=min(h.maxhp,h.hp+delta)
   elif h.hp<=0: h.hp=0
   else: h.hp=min(h.hp,h.maxhp)
   h["relic_maxhp_bonus"]=desired
func apply_debt():
 var es=expedition_state(); last_debt_paid=0
 for i in int(es.get("debt_count",0)):
  var paid=int(es.unsecured_gold*.10); es.unsecured_gold-=paid; last_debt_paid+=paid
 es["debt_count"]=0
 return last_debt_paid
func extract_loot():
 var es=expedition_state(); apply_debt(); sync_relic_maxhp(true); var g=es.unsecured_gold; var sh=es.unsecured_shards
 state.gold+=g; state.shards+=sh; es.unsecured_gold=0; es.unsecured_shards=0; es.relics=[]; es["pact"]=""; es["castle"]={}; es["nix_catalyst"]=0; es["nix_vials"]=0; es["nix_effects"]=0; clear_run_progression(es); es.active=false; state.expedition=false; party=[]; betrayal_active=false; betrayal_heroes=[]
 return [g,sh]

var talent_selected_branch=0; var talent_selected_tier=0
# --- Progressione account: livello account max 70, 5 potenziamenti abilita' per eroe
# (requisiti account 10/20/30/40/50, costo 1 Stella Nera), livello eroe individuale
# potenziato SOLO in spedizione con Stelle Gialle (costo = livello attuale).
# I vecchi rami secondari restano solo come effetti gia' acquistati, nascosti in UI.
const ALFA_ACCOUNT_LEVELS=[10,20,30,40,50]
func ensure_progression():
 if not state.has("account_level"):
  var derived=1
  if state.has("heroes_progress") and state.heroes_progress is Dictionary:
   for hid in state.heroes_progress:
    var pr=state.heroes_progress[hid]
    if pr is Dictionary: derived=maxi(derived,int(pr.get("level",1)))
  state["account_level"]=derived
 state["account_level"]=clampi(int(state.account_level),1,70)
 if not state.has("account_xp"): state["account_xp"]=0
 state["account_xp"]=maxi(0,int(state.account_xp))
 if not state.has("black_stars"): state["black_stars"]=0
 if not state.has("yellow_stars"): state["yellow_stars"]=0
 state["black_stars"]=maxi(0,int(state.black_stars)); state["yellow_stars"]=maxi(0,int(state.yellow_stars)) # yellow_stars permanente: legacy pre-v92, migrato in oro al load
 ever_cleared()
func account_level(): ensure_progression(); return int(state.account_level)
# Bilanciamento Lordran (Salvatore 28 dic): Macro1 Lv1-4 (Palude1 Lv3, Campanaro Lv4),
# Macro2 Lv5-7 (Palude2 Lv6, Sacerdotessa Lv7), Macro3 Lv8-9 (Aurelian Lv9), Lordran max Lv10.
func account_xp_next(level): return 70+level*12
func gain_account_xp(amount,source=""):
 ensure_progression(); var msgs=[]
 if amount<=0 or int(state.account_level)>=70: return msgs
 state.account_xp=int(state.account_xp)+amount
 msgs.append("+%d XP account%s (Lv %d · %d/%d)"%[amount," · "+source if source!="" else "",int(state.account_level),int(state.account_xp),account_xp_next(int(state.account_level))])
 while int(state.account_level)<70 and (int(state.account_level)<10 or continent_completed("lordran")) and int(state.account_xp)>=account_xp_next(int(state.account_level)):
  state.account_xp=int(state.account_xp)-account_xp_next(int(state.account_level)); state.account_level=int(state.account_level)+1
  msgs.append("LIVELLO ACCOUNT %d!%s"%[int(state.account_level)," · nuovo potenziamento abilita' disponibile (costo 1 Stella Nera)" if int(state.account_level) in ALFA_ACCOUNT_LEVELS else ""])
 if int(state.account_level)>=70: state.account_xp=0
 return msgs
func alfa_owned_count(id):
 var n=0
 for t in 5: if has_talent_node(id,0,t): n+=1
 return n
func can_buy_alfa(id,tier):
 ensure_progression()
 return tier>=0 and tier<5 and not has_talent_node(id,0,tier) and (tier==0 or has_talent_node(id,0,tier-1)) and account_level()>=ALFA_ACCOUNT_LEVELS[tier] and int(state.black_stars)>=1
func buy_alfa(id,tier):
 if not can_buy_alfa(id,tier): return
 state.black_stars=int(state.black_stars)-1; hero_progress(id).talents.append("0-%d"%tier)
 sync_relic_maxhp(); save_game(); play_sfx("heal"); show_talent_tree()
func hero_level_cost(id): return hero_level(id) # salire costa Stelle Gialle pari al livello attuale
func can_level_hero(id):
 return expedition_active_now() and not in_river_context() and party_index(id)>=0 and hero_level(id)<70 and run_yellow()>=hero_level_cost(id)
func level_up_hero(id):
 if not can_level_hero(id): return
 var old_base=hero_base_maxhp(id); var es=expedition_state()
 es["yellow_stars"]=run_yellow()-hero_level_cost(id)
 es.hero_levels[id]=hero_level(id)+1
 var delta=hero_base_maxhp(id)-old_base
 for h in party:
  if h.id==id and delta>0: h.maxhp+=delta; h.hp=min(h.maxhp,h.hp+delta) if h.hp>0 else 0
 sync_relic_maxhp(); save_game(); play_sfx("heal")
func hero_progress(id):
 if not state.has("heroes_progress") or not state.heroes_progress is Dictionary: state["heroes_progress"]={}
 if not state.heroes_progress.has(id) or not state.heroes_progress[id] is Dictionary: state.heroes_progress[id]={"level":1,"xp":0,"talents":[]}
 var pr=state.heroes_progress[id]
 if not pr.has("level"): pr["level"]=1
 if not pr.has("xp"): pr["xp"]=0
 if not pr.has("talents") or not pr.talents is Array: pr["talents"]=[]
 ensure_progression(); pr.level=clampi(int(pr.level),1,70) # legacy: livello permanente pre-v92, migrato al load; pr.xp=maxi(0,int(pr.xp)) # xp eroe: campo legacy, non piu usato
 pr.talents=pr.talents.filter(func(t): return t is String)
 return pr
func hero_level(id):
 if in_river_context(): return account_level() # River: eroi al livello account
 if expedition_active_now(): return clampi(int(expedition_state().hero_levels.get(id,1)),1,70)
 return 1 # citta'/draft Lordran: si parte sempre Lv 1
func has_talent_node(id,b,t): return hero_progress(id).talents.has("%d-%d"%[b,t])
# --- Kit reali DPS + nodi Firma veri (Julian, Dante, Nix, Malenia) ---
func firma(id,tier): return has_talent_node(id,0,tier)
func party_index(id):
 for i in party.size():
  if party[i].id==id: return i
 return -1
# Kit Julian Leblanc (Salvatore 1 gennaio 2027, numeri approvati):
# Marchio debuff, Arsené quarta entita' con HP propri, assorbimento run.
func julian_party_member():
 var ji=party_index("julian")
 return party[ji] if ji>=0 else null
func arsene_base_maxhp():
 var j=julian_party_member()
 return maxi(1,int(round((j.maxhp if j!=null else hero_base_maxhp("julian"))*.60)))
func arsene_base_atk():
 return hero_atk("julian")*.50
func arsene_absorbed_hp(): return minf(float(expedition_state().get("arsene_absorbed_hp",0.0)),float(arsene_base_maxhp()))
func arsene_absorbed_atk(): return minf(float(expedition_state().get("arsene_absorbed_atk",0.0)),arsene_base_atk())
func arsene_maxhp(): return arsene_base_maxhp()+int(round(arsene_absorbed_hp()))
func arsene_atk(): return arsene_base_atk()+arsene_absorbed_atk()
func arsene_hp(): return int(expedition_state().get("arsene_hp",-1))
func ensure_arsene():
 if julian_party_member()==null: return
 if arsene_hp()<0: expedition_state()["arsene_hp"]=arsene_maxhp()
 elif arsene_hp()>arsene_maxhp(): expedition_state()["arsene_hp"]=arsene_maxhp()
func arsene_active():
 var j=julian_party_member()
 return j!=null and j.hp>0 and party_index("julian")!=swallowed_idx and arsene_hp()>0
func mark_damage_down_pct(): return 25 if firma("julian",2) else 15
func is_marked(e): return e!=null and int(e.status.get("mark",0))>0
func mark_stacks(e): return 1 if is_marked(e) else 0
func marked_mult(e): return 1.0
func apply_mark(e,announce=true):
 if e==null or e.hp<=0 or is_marked(e): return
 e.status["mark"]=1
 if not e.has("mark_base_maxhp"): e["mark_base_maxhp"]=e.maxhp; e["mark_base_atk"]=e.atk
 e.maxhp=maxi(1,int(floor(float(e.mark_base_maxhp)*(1.0-float(e.get("marcescenza_total",0.0)))*.90))); e.hp=mini(e.hp,e.maxhp)
 if announce: log_lines.append("Marchio su %s: HP massimi -10%% (%d), danni inflitti -%d%%"%[e.name,e.maxhp,mark_damage_down_pct()])
func setup_julian_combat():
 arsene_shield_used=false; arsene_revive_used=false; julian_turn_damage=0
 var j=julian_party_member()
 if j==null: return
 ensure_arsene()
 if j.hp<=0:
  log_lines.append("Julian è caduto: Arsené non combatte in questo scontro e niente Marchio a inizio combattimento")
  return
 var alive=alive_enemies()
 if alive.is_empty(): return
 if firma("julian",0):
  for e in alive: apply_mark(e,false)
  log_lines.append("Marchio Universale: tutti i nemici Marchiati (HP massimi -10%%, danni inflitti -%d%%); Scarica Abissale colpisce 3 nemici"%mark_damage_down_pct())
 else:
  apply_mark(alive[randi()%alive.size()])
 log_lines.append("Arsené in campo: HP %d/%d · ATK %s (base 60%% HP / 50%% ATK di Julian, assorbito run +%d HP / +%s ATK, tetto +100%% base)"%[arsene_hp(),arsene_maxhp(),str(snappedf(arsene_atk(),.1)),int(round(arsene_absorbed_hp())),str(snappedf(arsene_absorbed_atk(),.1))])
func absorb_marked(e):
 if not arsene_active() or e.get("arsene_absorbed",false): return
 e["arsene_absorbed"]=true
 var pct=.05 if firma("julian",3) else .03
 var es=expedition_state()
 var gain_hp=float(e.get("mark_base_maxhp",e.maxhp))*pct
 var gain_atk=float(e.get("mark_base_atk",e.atk))*pct
 var new_hp=minf(float(es.get("arsene_absorbed_hp",0.0))+gain_hp,float(arsene_base_maxhp()))
 var new_atk=minf(float(es.get("arsene_absorbed_atk",0.0))+gain_atk,arsene_base_atk())
 var real_hp=new_hp-float(es.get("arsene_absorbed_hp",0.0)); var real_atk=new_atk-float(es.get("arsene_absorbed_atk",0.0))
 es["arsene_absorbed_hp"]=new_hp; es["arsene_absorbed_atk"]=new_atk
 if real_hp>0: es["arsene_hp"]=mini(arsene_maxhp(),arsene_hp()+int(round(real_hp)))
 log_lines.append("Assorbimento Demoniaco: Arsené assorbe %d%% di %s (+%s HP max, +%s ATK; totale run +%d HP / +%s ATK, tetto +100%% base)%s"%[int(pct*100),e.name,str(snappedf(real_hp,.1)),str(snappedf(real_atk,.1)),int(round(new_hp)),str(snappedf(new_atk,.1))," — tetto raggiunto" if real_hp<gain_hp-.01 or real_atk<gain_atk-.01 else ""])
 queue_fx("arsene","ASSORBE +%d%%"%int(pct*100),Color(1.5,.7,2),"heal","",true)
func transfer_mark(dead):
 if firma("julian",0): return
 var alive=alive_enemies().filter(func(x): return x!=dead and not is_marked(x))
 if alive.is_empty(): return
 var target=alive[randi()%alive.size()]
 log_lines.append("Il Marchio si trasferisce da %s a %s"%[dead.name,target.name])
 apply_mark(target)
func damage_arsene(dmg,attacker=null,label=""):
 if dmg<=0 or arsene_hp()<=0: return 0
 var es=expedition_state(); es["arsene_hp"]=maxi(0,arsene_hp()-dmg)
 queue_fx("arsene","-%d%s"%[dmg," "+label if label!="" else ""],Color(2,.5,.6),"hurt","enemy_%d"%enemies.find(attacker) if attacker!=null else "",true)
 log_lines.append("Arsené subisce %d danni%s (HP %d/%d)"%[dmg," ("+label+")" if label!="" else "",arsene_hp(),arsene_maxhp()])
 if arsene_hp()<=0: log_lines.append("Arsené è caduto: fuori per questo scontro, niente assorbimenti successivi; le statistiche già assorbite restano per la run")
 return dmg
func arsene_after_combat():
 var j=julian_party_member()
 if j==null: return
 ensure_arsene()
 if j.hp>0 and arsene_hp()<=0:
  expedition_state()["arsene_hp"]=maxi(1,int(round(arsene_maxhp()*.10)))
  log_lines.append("Arsené rianimato dopo il combattimento al 10%% HP max (%d/%d): Julian è vivo"%[arsene_hp(),arsene_maxhp()])
 elif j.hp<=0 and arsene_hp()<=0:
  log_lines.append("Arsené resta caduto: Julian è morto, niente rianimazione post-combattimento")
func nix_duration(): return 3 if firma("nix",0) else 2
func nix_alive(): var ni=party_index("nix"); return ni>=0 and party[ni].hp>0 and ni!=swallowed_idx
func deathwing_fury_cap(): return .80 if firma("deathwing",0) else .50
func deathwing_fury_step(): return .08 if firma("deathwing",0) else .05
func cassia_slow_pct(e): return maxi(int(e.status.get("distortion_atk",0)),maxi(int(e.status.get("distortion_hit",0)),int(e.status.get("eternity_slow",0))))
func apply_distortion(e,pct,turns,kind):
 if e==null or e.hp<=0: return
 var key="distortion_atk" if kind=="atk" else "distortion_hit"; var tkey=key+"_turns"
 if pct>=int(e.status.get(key,0)): e.status[key]=pct; e.status[tkey]=turns
 else: e.status[tkey]=maxi(int(e.status.get(tkey,0)),turns)
 if kind=="hit": e.status["distortion_hit_applied_round"]=combat_round
 log_lines.append("Distorsione Temporale: %s infligge -%d%% danni per %d turn%s (prevale il valore maggiore, non si somma)"%[e.name,cassia_slow_pct(e),turns,"o" if turns==1 else "i"])
 queue_fx("enemy_%d"%enemies.find(e),"DISTORSIONE -%d%%"%cassia_slow_pct(e),Color(.65,.85,2),"defend","",true)
func malenia_threshold(): return 2 if firma("malenia",1) else 3
func apply_marcescenza(e,hi):
 if e==null or e.hp<=0: return
 if not e.has("marcescenza_base_maxhp"): e["marcescenza_base_maxhp"]=int(e.get("mark_base_maxhp",e.maxhp)); e["marcescenza_total"]=0.0
 var cap=.25 if is_boss_combat() or is_miniboss_combat() or e.get("palude",false) or e.get("palude2",false) or e.get("river_boss",false) or int(e.get("lives_total",1))>1 else .40
 var step=.08 if firma("malenia",2) else .05
 var old_total=float(e.get("marcescenza_total",0.0)); var new_total=minf(cap,old_total+step); e["marcescenza_total"]=new_total
 var base=float(e.marcescenza_base_maxhp); var mark_factor=.90 if is_marked(e) else 1.0
 e.maxhp=maxi(1,int(floor(base*(1.0-new_total)*mark_factor))); e.hp=mini(e.hp,e.maxhp)
 var pure_pct=.07 if firma("malenia",0) else .05; var pure=maxi(1,int(round(base*pure_pct)))
 e.hp-=pure; wraith_charge_damage(pure)
 queue_fx("enemy_%d"%enemies.find(e),"-%d MARCESCENZA"%pure,Color(2,.45,.75),"heavy","hero_%d"%hi,true)
 log_lines.append("Marcescenza Scarlatta su %s: danno puro %d (%d%% HP massimi base) e HP massimi ridotti del %d%% cumulativo (tetto %d%%, ora %d/%d)"%[e.name,pure,int(pure_pct*100),int(round(new_total*100)),int(cap*100),maxi(0,e.hp),e.maxhp])
 if e.hp<=0: on_enemy_killed(e,hi)
 elif firma("malenia",4):
  var extra=maxi(1,int(round(hero_atk("malenia")*marked_mult(e))))
  if e.get("palude",false): extra=max(1,int(extra*.65))
  e.hp-=extra; wraith_charge_damage(extra); queue_fx("enemy_%d"%enemies.find(e),"-%d DEA"%extra,Color(2,.6,.9),"heavy","hero_%d"%hi,true)
  log_lines.append("Dea della Marcescenza: attacco automatico extra su %s per %d danni (100%% ATK, non incrementa il contatore)"%[e.name,extra])
  if e.hp<=0: on_enemy_killed(e,hi)
# Kit Altair (Salvatore 1 gennaio 2027, numeri approvati): Combo/invisibilita'/critici.
func dante_style_pct(): return .05 if firma("dante",2) else .03
func altair_threshold(): return 9 if firma("altair",3) else 12
func altair_crit_mult(): return 2.5 if firma("altair",2) else 2.0
func altair_invisible(): return altair_invis_attacks>0 and party_index("altair")>=0 and party[party_index("altair")].hp>0
func altair_expire_invis(face):
 if altair_invis_expires and altair_invis_attacks>0 and face not in ["2","3","4","5","6","Difendi"]:
  altair_invis_attacks=0; altair_invis_expires=false
  log_lines.append("Altair: invisibilità scaduta (azione non numerica), torna visibile")
func nix_status_name(k): return "Fuoco" if k=="fire" else "Veleno" if k=="poison" else "Fulmine"
func wraith_in_party(): return party_index("wraith")>=0
func wraith_charge(): return clampf(float(expedition_state().get("wraith_ampolla",0.0)),0.0,100.0)
func wraith_thresholds(): return [20,40,60,85] if firma("wraith",2) else [25,50,75,95]
func wraith_ally_bonus():
 var wi=party_index("wraith")
 if wi<0 or party[wi].hp<=0 or wi==swallowed_idx: return 0.0
 var th=wraith_thresholds(); var c=wraith_charge()
 if c>=th[3]: return .20 if firma("wraith",4) else .15
 if c>=th[1]: return .10
 return 0.0
func wraith_text():
 var th=wraith_thresholds(); var c=wraith_charge()
 var active=[]
 if c>=th[0]: active.append("Risveglio +10% ATK Wraith")
 if c>=th[1]: active.append("Energia Necrotica alleati +%d%% danni"%int(round(wraith_ally_bonus()*100)))
 if c>=th[2]: active.append("Manifestazione -%d%% danni ricevuti Wraith"%(30 if firma("wraith",4) else 20))
 if c>=th[3]: active.append("Apoteosi")
 return "Ampolla %.0f/100 (+%.1f%% danni Wraith, tetto +30%%)%s · Seconda Vita %s"%[c,minf(30.0,c*.3),(" · "+(", ".join(active))) if active.size()>0 else "",("pronta (Ampolla >=%d%%)"%(10 if firma("wraith",3) else 15)) if not wraith_second_life_used and c>=(10 if firma("wraith",3) else 15) else "usata in questo fight" if wraith_second_life_used else "non pronta"]
func wraith_charge_damage(amount):
 vesper_communion(amount)
 if amount<=0 or not wraith_in_party() or enemies.is_empty(): return
 var es=expedition_state(); var before=wraith_charge(); var pool=float(es.get("wraith_damage_pool",0.0))+float(amount)
 var step=12.0 if firma("wraith",0) else 15.0; var gained=int(pool/step)
 if gained>0:
  pool-=gained*step; es["wraith_ampolla"]=minf(100.0,before+float(gained))
 es["wraith_damage_pool"]=pool
 var after=wraith_charge(); var th=wraith_thresholds()
 if after>before:
  for i in th.size():
   if before<th[i] and after>=th[i]:
    var names=["Risveglio: Wraith +10% ATK","Energia Necrotica: alleati +10% danni","Manifestazione: Wraith -%d%% danni ricevuti"%(30 if firma("wraith",4) else 20),"Apoteosi: alleati +%d%% danni"%(20 if firma("wraith",4) else 15)]
    log_lines.append("Ampolla delle Anime %d%% — %s (carica ora %.0f/100)"%[th[i],names[i],after])
    queue_fx("hero_%d"%party_index("wraith"),"AMPOLLA %d%%"%th[i],Color(.75,.9,2),"heal","",true)
    if i==3 and not wraith_apotheosis_healed:
     wraith_apotheosis_healed=true; var wi=party_index("wraith")
     if wi>=0 and party[wi].hp>0:
      var heal=int(round(party[wi].maxhp*(.40 if firma("wraith",4) else .25))); party[wi].hp=mini(party[wi].maxhp,party[wi].hp+heal)
      log_lines.append("Apoteosi: Wraith cura %d HP (%d%% HP massimi, 1 volta per combattimento)"%[heal,40 if firma("wraith",4) else 25])
func wraith_consume(amount,when):
 if not wraith_in_party(): return
 var es=expedition_state(); var before=wraith_charge(); es["wraith_ampolla"]=maxf(0.0,before-amount)
 if before>0: log_lines.append("Ampolla delle Anime consuma %d%% %s: %.0f/100"%[int(amount),when,wraith_charge()])
# Kit Support (Salvatore 1 gennaio 2027): Pharos/Tribilion/Tyrande/Vesper.
func pharos_threshold(): return 2 if firma("pharos",0) else 3
func pharos_alive(): var i=party_index("pharos"); return i>=0 and party[i].hp>0 and i!=swallowed_idx
func pharos_bear_active(): return pharos_bear_turns>0 and party_index("pharos")>=0
func tribilion_alive(): var i=party_index("tribilion"); return i>=0 and party[i].hp>0 and i!=swallowed_idx
func orchestra_bonus(): return tribilion_orchestra/100.0 if tribilion_alive() else 0.0
func orchestra_growth(): return 4.5 if firma("tribilion",1) else 3.5
func vesper_alive(): var i=party_index("vesper"); return i>=0 and party[i].hp>0 and i!=swallowed_idx
func vesper_pact_active(): return vesper_alive() and combat_round<vesper_pact_until
func tyrande_shield_active(): return combat_round<tyrande_shield_until
func support_defending(id):
 var i=party_index(id)
 return i>=0 and party[i].hp>0 and i!=swallowed_idx and assigned.has(i) and dice[assigned[i]]=="Difendi"
func effective_face(hi,face):
 if hi>=0 and hi<party.size() and party[hi].id=="pharos" and firma("pharos",4) and face in ["2","3","4","5","6"]:
  return str(mini(6,int(face)+1))
 return face
func apply_blood_mark(e,sovereign=true):
 if e==null or e.hp<=0: return
 var pct=20 if firma("vesper",0) else 15
 e.status["blood_mark"]=2; e.status["blood_mark_pct"]=pct
 queue_fx("enemy_%d"%enemies.find(e),"MARCHIO +%d%%"%pct,Color(2,.3,.45),"hit","hero_%d"%party_index("vesper"),true)
 log_lines.append("Marchio Ematico su %s: subisce +%d%% danni da tutti gli attacchi per 2 turni"%[e.name,pct])
 if sovereign and firma("vesper",4):
  var others=alive_enemies().filter(func(x): return x!=e)
  if not others.is_empty():
   log_lines.append("Sovranità Ematica: Marchio applica anche Catene Ematiche a un secondo nemico")
   apply_blood_chains(others[randi()%others.size()],false)
func apply_blood_chains(e,sovereign=true):
 if e==null or e.hp<=0: return
 var pct=30 if firma("vesper",3) else 25
 e.status["blood_chains"]=2; e.status["blood_chains_pct"]=pct
 queue_fx("enemy_%d"%enemies.find(e),"CATENE -%d%%"%pct,Color(1.6,.35,.8),"defend","hero_%d"%party_index("vesper"),true)
 log_lines.append("Catene Ematiche su %s: infligge -%d%% danni per 2 turni"%[e.name,pct])
 if sovereign and firma("vesper",4):
  var others=alive_enemies().filter(func(x): return x!=e)
  if not others.is_empty():
   log_lines.append("Sovranità Ematica: Catene applica anche Marchio Ematico a un secondo nemico")
   apply_blood_mark(others[randi()%others.size()],false)
func vesper_communion(amount):
 if amount<=0 or not vesper_alive() or enemies.is_empty(): return
 var target=-1; var lowest=2.0
 for i in party.size():
  if party[i].hp>0 and i!=swallowed_idx:
   var frac=float(party[i].hp)/maxf(1.0,float(party[i].maxhp))
   if frac<lowest: lowest=frac; target=i
 if target<0: return
 var cap=int(round(party[target].maxhp*(.15 if firma("vesper",1) else .10)))
 var heal=mini(mini(int(amount*.10),cap-vesper_communion_healed),party[target].maxhp-party[target].hp)
 if heal<=0: return
 vesper_communion_healed+=heal; party[target].hp+=heal
 queue_fx("hero_%d"%target,"+%d COMUNIONE"%heal,Color(2,.45,.6),"heal","hero_%d"%party_index("vesper"))
 log_lines.append("Comunione Cremisi: 10%% dei danni degli alleati cura %s di %d HP (tetto %d%% HP max a round, curati %d/%d)"%[HEROES[party[target].id].name,heal,15 if firma("vesper",1) else 10,vesper_communion_healed,cap])
func kit_text(h):
 match h.id:
  "julian": return "Scarica Abissale %d nemici · Marchio -10%% HP max / -%d%% danni · Arsené HP %d/%d ATK %s (assorbito +%d HP/+%s ATK)"%[3 if firma("julian",0) else 2,mark_damage_down_pct(),maxi(0,arsene_hp()),arsene_maxhp(),str(snappedf(arsene_atk(),.1)),int(round(arsene_absorbed_hp())),str(snappedf(arsene_absorbed_atk(),.1))]
  "altair": return "Combo %d/%d (+%d%% danni)%s"%[altair_combo,altair_threshold(),altair_combo*2,(" · INVISIBILE: %d attacchi critici x%s"%[altair_invis_attacks,str(altair_crit_mult()).replace(".",",")]) if altair_invis_attacks>0 else ""]
  "dante": return "Stile %d/10 (+%d%% danni) · prossimo attacco: %s%s"%[dante_style,int(round(dante_style*dante_style_pct()*100)),"SPADA 160%" if (dante_attack_seq+1)%3==0 else "pistole 100%"," · DEVIL TRIGGER" if dante_devil else ""]
  "nix": return "Supporto · Catalizzatore %d/5 · fiale %d round · Cura party 8%%+purifica"%[int(expedition_state().get("nix_catalyst",0)),nix_duration()]
  "malenia": return "Marcescenza %d/%d attacchi%s"%[malenia_counter,malenia_threshold()," · Difendi contrattacco %d%% ATK"%(100 if firma("malenia",3) else 50)]
  "deathwing": return "Furia +%d%% danni (tetto +%d%%)%s%s"%[int(round(deathwing_fury*100)),int(deathwing_fury_cap()*100)," · Istinto -%d%% subiti"%(35 if firma("deathwing",1) else 25) if h.hp<h.maxhp*.4 else ""," · Fame lifesteal %d%%"%(35 if firma("deathwing",2) else 25) if h.hp<h.maxhp*.2 else ""]
  "cassia": return "Distorsione · Paradosso %s (rianima party %d%%)"%["usato" if bool(expedition_state().get("cassia_paradox_used",false)) else "pronto",100 if firma("cassia",1) else 50]
  "wraith": return wraith_text()
  "pharos": return ("ORSO LUNARE %d turni · attacco %d%% puro%s · Cura self 15%% · Difendi -50%% self"%[pharos_bear_turns,210 if firma("pharos",1) else 180," +25% ATK" if firma("pharos",3) else ""]) if pharos_bear_active() else "Contatore Lunare %d/%d · alleati +%d%% danni · Cura party 10%%"%[pharos_lunar,pharos_threshold(),15 if firma("pharos",2) else 10]
  "tribilion": return "Orchestra +%s%% danni party (max +30%%, +%s%%/round) · attacco %d%%"%[str(snappedf(tribilion_orchestra,.5)).replace(".",","),str(orchestra_growth()).replace(".",","),150 if tribilion_orchestra>=30.0 and firma("tribilion",4) else 130 if firma("tribilion",0) else 120]
  "tyrande": return "Cura party %d%% rianima %d%% · Mass Resurrect %s%s"%[13 if firma("tyrande",0) else 10,65 if firma("tyrande",1) else 50,"usato" if bool(expedition_state().get("tyrande_mass_used",false)) else "pronto"," · protezione -20% subiti" if tyrande_shield_active() else ""]
  "vesper": return "Marchio +%d%% subiti · Comunione 10%% danni in cura · Patto %s · Cura self 25%%+Patto"%[20 if firma("vesper",0) else 15,"attivo +%d%% danni party"%(20 if firma("vesper",2) else 15) if vesper_pact_active() else "non attivo"]
 return ""
func enemy_status_text(e):
 var parts=[]
 if is_marked(e): parts.append("Marchio (-10%% HP max, -%d%% danni)"%mark_damage_down_pct())
 if e.status.get("fire",0)>0: parts.append("Fuoco %d (+%d%% subiti)"%[int(e.status.fire),8 if firma("nix",1) and party_index("nix")>=0 else 5])
 if e.status.get("poison",0)>0: parts.append("Veleno %d (-%d%% HP/round)"%[int(e.status.poison),4 if firma("nix",1) and party_index("nix")>=0 else 3])
 if e.status.get("lightning",0)>0: parts.append("Elettro %d (salta azione; miniboss/boss -30%% danni)"%int(e.status.lightning))
 if e.status.get("toxic",0)>0: parts.append("Tossico -5%%/round")
 if e.status.get("item_poison",0)>0: parts.append("Fiala Tossica %d (-4%%%% HP/round)"%int(e.status.item_poison))
 if e.status.get("frozen",0)>0: parts.append("Congelato")
 if cassia_slow_pct(e)>0: parts.append("Distorsione -%d%% danni"%cassia_slow_pct(e))
 if float(e.get("marcescenza_total",0.0))>0: parts.append("Marcescenza -%d%% HP max"%int(round(float(e.marcescenza_total)*100)))
 if int(e.status.get("blood_mark",0))>0: parts.append("Marchio Ematico +%d%% subiti (%d)"%[int(e.status.get("blood_mark_pct",15)),int(e.status.blood_mark)])
 if int(e.status.get("blood_chains",0))>0: parts.append("Catene Ematiche -%d%% danni (%d)"%[int(e.status.get("blood_chains_pct",25)),int(e.status.blood_chains)])
 return ("\n"+" · ".join(parts)) if parts.size()>0 else ""
func talent_sum(id,code):
 var total=0.0
 for key in hero_progress(id).talents:
  var parts=key.split("-")
  if parts.size()!=2: continue
  var b=int(parts[0]); var t=int(parts[1])
  if b!=0 or t<0 or t>4: continue # rami legacy 1-2 inerti: solo 5 potenziamenti Firma
  var node=TALENT_TREES[id].branches[b][1][t]
  if node[1]==code: total+=float(node[2])
 return total
func party_talent_sum(code):
 var total=0.0
 for h in party: total+=talent_sum(h.id,code)
 return total
func hero_base_maxhp(id): return int(round(HEROES[id].hp*(1.0+(hero_level(id)-1)*.03)))
func hero_atk(id): return HEROES[id].atk*(1.0+(hero_level(id)-1)*.025)
func evolution_text(id):
 var lv=hero_level(id)
 if lv>=70: return "Livello massimo (70), nessun bonus nascosto"
 if lv>=50: return "Potenziamenti abilita' completabili (account 50)"
 if lv>=40: return "Quarto potenziamento sbloccabile (account 40)"
 if lv>=30: return "Terzo potenziamento sbloccabile (account 30)"
 if lv>=20: return "Secondo potenziamento sbloccabile (account 20)"
 if lv>=10: return "Primo potenziamento sbloccabile (account 10)"
 return "Forma base"
func talent_desc(id,b,t):
 if b==0 and id in ["julian","altair","dante","nix","malenia","deathwing","cassia","wraith","pharos","tribilion","tyrande","vesper"]:
  var firma_desc={
   "julian":["Marchio Universale: a inizio combattimento il Marchio va su TUTTI i nemici (HP massimi -10%, danni inflitti -15%) e Scarica Abissale colpisce 3 nemici (100%/70%/70%) invece di 2.","Scudo (non-)umano: una volta per combattimento, quando un compagno (Julian incluso) sta per subire danni fatali, Arsené intercetta tutto il danno al suo posto e può morire.","Marchio della Condanna: i nemici Marchiati infliggono -25% danni invece di -15% (HP massimi sempre -10%).","Fame Demoniaca: Arsené assorbe il 5% delle statistiche totali dei nemici Marchiati uccisi invece del 3% (boss una volta sola, tetto +100% statistiche base).","Rianimazione Demoniaca: una volta per combattimento, la faccia Cura di Julian su se stesso (5% HP max) rianima anche Arsené al 30% HP max, oltre alla rianimazione post-combattimento al 10%."],
   "altair":["Esecuzione: l'attacco numerico di Altair elimina subito un nemico non boss sotto il 5% dei suoi HP massimi.","Assassino nell'Ombra: quando Altair uccide un nemico, diventa invisibile per il prossimo attacco (critico x2; scade se l'azione successiva non è numerica).","Colpo Letale: i critici da invisibile salgono da x2 a x2,5.","Fantasma: la soglia Combo per l'invisibilità automatica scende da 12 a 9 punti.","Morte Silenziosa: attaccando da invisibile, Altair esegue un secondo attacco automatico al 50% dei danni del primo, sullo stesso bersaglio o sul nemico con meno HP se è morto."],
   "dante":["Devil Trigger Potenziato: l'immunità del Devil Trigger dura 3 turni invece di 1.","Blood Devil: in Devil Trigger, Dante cura il 5% dei danni inflitti.","Style Master: ogni carica Stile vale +5% danni invece di +3% (max 10 cariche: +50%).","Unlimited Ammo: le pistole Corvo e Colomba infliggono +20% danni e danno +2 cariche Stile a attacco invece di +1.","Devil's Wrath: in Devil Trigger, l'attacco pesante di spada (160%) colpisce TUTTI i nemici invece di uno solo."],
   "nix":["Distillazione Prolungata: Fuoco, Veleno ed Elettro durano 3 turni invece di 2.","Concentrazione Alchemica: Fuoco fa subire +8% danni invece di +5%; Veleno toglie 4% HP massimi a turno invece di 3%.","Catalizzatore Instabile: ogni 2 effetti alchemici applicati, +1 carica extra al Catalizzatore.","Sovraccarico Elettrico: fiale 30% Fuoco, 30% Veleno, 30% Elettro, 10% Reazione Tripla.","Gran Finale: faccia 6 lancia 3 fiale invece di 2; esplosione Catalizzatore 180% ATK invece di 150% (+10% per effetto sul nemico)."],
   "malenia":["Marcescenza Profonda: danno puro della Marcescenza 7% HP massimi base invece di 5%.","Lama della Decadenza: Marcescenza ogni 2 attacchi a segno invece di ogni 3.","Fiore della Marcescenza: degradazione HP massimi 8% per applicazione invece di 5% (tetto 25% miniboss/boss, 40% normali).","Contrattacco Completo: Difendi riduce i danni ricevuti del 50% e contrattacca al 100% ATK (1 volta per round).","Dea della Marcescenza: a ogni applicazione, attacco automatico extra al 100% ATK sullo stesso bersaglio, senza incrementare il contatore."],
   "deathwing":["Sangue Bollente: Furia +8% danni per attacco invece di +5%, tetto +80% invece di +50%.","Pelle di Drago: Istinto di Sopravvivenza sotto 40% HP riduce i danni ricevuti del 35% invece di 25%.","Sete Insaziabile: Fame di Sangue sotto 20% HP lifesteal 35% invece di 25%.","Berserker: sotto 20% HP, +25% danni inflitti.","Apocalisse Draconica: sotto 10% HP, attacchi a danno finale doppio."],
   "wraith":["Ampolla Capiente: Ampolla +1% ogni 12 danni inflitti dal party invece di ogni 15.","Consumo Lento: Ampolla consuma 1% a round e 2% tra un combattimento e l'altro invece di 2% e 5%.","Soglie Anticipate: soglie Ampolla 20/40/60/85% invece di 25/50/75/95%.","Seconda Vita Rinnovata: Seconda Vita richiede Ampolla almeno 10% invece di 15% e rianima al 60% HP massimi invece di 40%.","Apoteosi Suprema: Apoteosi alleati +20% danni invece di +15%, cura Wraith 40% HP massimi invece di 25%; Manifestazione -30% danni ricevuti invece di -20%."],
   "pharos":["Luna Crescente: soglia Contatore Lunare 2 risultati 6 del party invece di 3 per trasformarsi in Orso.","Artigli Lunari: attacco Orso 210% ATK danno puro invece di 180%.","Benedizione della Luna: in forma druida gli alleati infliggono +15% danni invece di +10%.","Istinto Predatorio: in forma Orso Pharos ha +25% ATK.","Intuizione Lunare: i risultati numerici di Pharos aumentano di +1, massimo 6 (un 5 diventa 6 e alimenta il Contatore Lunare)."],
   "tribilion":["Voce Potenziata: Nota Stonata 130% ATK invece di 120%.","Crescendo: Orchestra cresce +4,5% a round invece di +3,5% (massimo sempre +30%).","Bis Straordinario: ogni 6 di un alleato dà 2 round extra di crescita Orchestra invece di 1.","Armonia Protettiva: Difendi mitiga il 15% dei danni del party invece del 10% (e cura Tribilion 5% HP max).","Gran Finale: con Orchestra al massimo +30%, Nota Stonata infligge 150% ATK."],
   "tyrande":["Luce Benedetta: Cura party 13% HP massimi invece di 10%.","Mani della Dea: alleati rianimati con Cura tornano al 65% HP massimi invece di 50%.","Protezione Divina: Difendi mitiga il 15% dei danni del party invece del 10%.","Grazia Celestiale: la Cura di Tyrande rimuove anche Veleno e Veleno Pesante dagli alleati.","Resurrezione Suprema: dopo Mass Resurrect il party subisce -20% danni per 2 turni."],
   "vesper":["Sangue Corrotto: Marchio Ematico fa subire +20% danni invece di +15% per 2 turni.","Trasfusione Superiore: tetto Comunione Cremisi 15% HP massimi del bersaglio a round invece di 10%.","Patto Sanguinario: Patto Cremisi party +20% danni invece di +15% per 2 turni.","Legame Mortale: Catene Ematiche -30% danni inflitti invece di -25% per 2 turni.","Sovranità Ematica: applicando Marchio o Catene, l'altra abilità va automaticamente a un secondo nemico casuale vivente, senza catene infinite."],
   "cassia":["Tempo Dilatato: Distorsione da attacco Cassia -20% danni nemico per 2 turni invece di -15%.","Paradosso: al wipe il party rianima al 100% HP massimi invece di 50% (1 volta per spedizione/discesa).","Secondi Rubati: +40% danni Cassia contro nemici già rallentati invece di +25%.","Regressione Perfetta: Difendi riduce i danni ricevuti del 75% invece di 50%, proteggendo il party.","Eternità: dopo Paradosso Temporale, tutti i nemici infliggono -30% danni per 2 turni."]}
  return firma_desc[id][t]
 var node=TALENT_TREES[id].branches[b][1][t]; var code=node[1]; var v=float(node[2]); var pct=int(round(v*100)); var nm=HEROES[id].name
 match code:
  "dmg": return "+%d%% danni di %s."%[pct,nm]
  "dmg_low": return "+%d%% danni di %s contro nemici sotto il 50%% HP."%[pct,nm]
  "dmg_exec": return "+%d%% danni di %s contro nemici sotto il 25%% HP."%[pct,nm]
  "dmg_full": return "+%d%% danni di %s contro nemici a HP pieni."%[pct,nm]
  "dmg_boss": return "+%d%% danni di %s contro boss e miniboss."%[pct,nm]
  "dmg_early": return "+%d%% danni di %s nei primi 2 round."%[pct,nm]
  "dmg_late": return "+%d%% danni di %s dal round 4."%[pct,nm]
  "dmg_die6": return "+%d%% danni di %s con dado 6."%[pct,nm]
  "dmg_die5": return "+%d%% danni di %s con dado 5 o 6."%[pct,nm]
  "dmg_dielow": return "+%d%% danni di %s con dado 2 o 3."%[pct,nm]
  "dmg_selflow": return "Sotto il 50%% HP: +%d%% danni di %s."%[pct,nm]
  "tris": return "Tris del party: ulteriori +%d%% danni."%pct
  "heal": return "Cure del party +%d%% finché %s è in party."%[pct,nm]
  "incoming": return "Danni subiti da %s -%d%%."%[nm,pct]
  "incoming_low": return "Sotto il 50%% HP: danni subiti da %s -%d%%."%[nm,pct]
  "incoming_party": return "Danni subiti dal party -%d%% finché %s è in party."%[pct,nm]
  "maxhp": return "HP massimi di %s +%d%%."%[nm,pct]
  "kill_heal": return "Quando %s uccide un nemico: cura %d%% HP max."%[nm,pct]
  "regen": return "Ogni round il party cura %s%% HP max."%str(v*100)
  "lifesteal": return "%s ha %d%% lifesteal sui danni reali inflitti."%[nm,pct]
  "poison_start": return "I nemici iniziano avvelenati per %d round (-3%% HP max/round)."%int(v)
  "enemy_down": return "Danni dei nemici -%d%% finché %s è in party."%[pct,nm]
  "dodge": return "%s: %d%% probabilità di schivare gli attacchi nemici."%[nm,pct]
  "reflect": return "%s riflette il %d%% dei danni subiti all'attaccante."%[nm,pct]
  "start_heal": return "A inizio combattimento il party cura %d%% HP max."%pct
 return node[0]
func show_talent_tree():
 # Solo i 5 potenziamenti che modificano le abilita' principali. Nessun altro albero in UI.
 screen="talents"; var id=lodgings_selected; var hero=HEROES[id]; ensure_progression()
 begin_overlay("",1.0); play_music("veyrath")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 var bgc=ColorRect.new(); bgc.color=Color(.012,.016,.035,1); bgc.size=vs; bgc.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(bgc)
 var role_col=lodgings_role_color(hero.role)
 lodgings_panel(Vector2(12,10),Vector2(vs.x-24,104),role_col)
 lodgings_label("%s · POTENZIAMENTI ABILITÀ"%hero.name.to_upper(),Vector2(28,16),Vector2(vs.x-220,40),29,HORIZONTAL_ALIGNMENT_LEFT,Color(1,.88,.58))
 ui_icon("yellow_star",Vector2(28,58),Vector2(38,38)); ui_icon("black_star",Vector2(70,58),Vector2(38,38))
 lodgings_label("Gialle in spedizione %d · Nere %d · Eroe Lv base 1 (sale in run) · Account Lv %d/70 · Potenziamenti %d/5"%[run_yellow(),int(state.black_stars),account_level(),alfa_owned_count(id)],Vector2(114,60),Vector2(vs.x-300,42),18)
 overlay_button("← Alloggi",Vector2(vs.x-178,28),Vector2(152,56),show_heroes,23)
 var detail_h=210.0 if not land else 180.0
 var list_y=126.0; var list_h=vs.y-list_y-detail_h-24; var gap=10.0; var card_h=(list_h-gap*4)/5.0
 var nodes=TALENT_TREES[id].branches[0][1]
 for tier in 5:
  var y=list_y+tier*(card_h+gap); var owned=has_talent_node(id,0,tier); var can=can_buy_alfa(id,tier); var req=ALFA_ACCOUNT_LEVELS[tier]
  var mark="✓" if owned else "★" if can else "🔒"
  var btn=overlay_button("%s  %d. %s · Account Lv %d · costo 1 Stella Nera"%[mark,tier+1,nodes[tier][0],req],Vector2(24,y),Vector2(vs.x-48,card_h),func(): talent_selected_branch=0; talent_selected_tier=tier; play_sfx("click"); show_talent_tree(),21)
  btn.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  var st=gold_panel(Color(.42,.28,.04,.98) if owned else Color(.05,.25,.28,.97) if can else Color(.045,.05,.085,.97))
  st.border_color=Color(1,.92,.45) if tier==talent_selected_tier else role_col if can or owned else Color(.38,.38,.46)
  if tier==talent_selected_tier: st.set_border_width_all(5)
  btn.add_theme_stylebox_override("normal",st)
  btn.add_theme_color_override("font_color",Color(1,.92,.65) if owned else Color(.80,1,.95) if can else Color(.78,.80,.88))
  ui_icon("black_star",Vector2(vs.x-82,y+card_h/2-23),Vector2(46,46),Color.WHITE if can or owned else Color(1,1,1,.45))
 var t=clampi(talent_selected_tier,0,4); var owned=has_talent_node(id,0,t); var can=can_buy_alfa(id,t); var py=vs.y-detail_h-8
 lodgings_panel(Vector2(12,py),Vector2(vs.x-24,detail_h),Color(1,.78,.28) if owned else role_col)
 lodgings_label("%d. %s · richiede Account Lv %d · costo 1 Stella Nera%s"%[t+1,nodes[t][0],ALFA_ACCOUNT_LEVELS[t]," · SBLOCCATO ✓" if owned else ""],Vector2(28,py+10),Vector2(vs.x-56,36),22,HORIZONTAL_ALIGNMENT_LEFT,Color(1,.90,.62))
 var why=""
 if not owned and t>0 and not has_talent_node(id,0,t-1): why=" Prima sblocca il potenziamento precedente."
 elif not owned and account_level()<ALFA_ACCOUNT_LEVELS[t]: why=" Livello account insufficiente (%d/%d)." % [account_level(),ALFA_ACCOUNT_LEVELS[t]]
 elif not owned and int(state.black_stars)<1: why=" Serve 1 Stella Nera (miniboss +1, boss +2)."
 lodgings_label(talent_desc(id,0,t)+why,Vector2(28,py+50),Vector2(vs.x-56,64),19)
 var buy=overlay_button("Sblocca · 1 Stella Nera" if can else "Non disponibile",Vector2(24,vs.y-68),Vector2(vs.x-48,54),func(): buy_alfa(id,t),23); buy.disabled=not can; ui_icon("black_star",Vector2(36,vs.y-64),Vector2(46,46),Color.WHITE if can else Color(1,1,1,.4))
func heal_mult():
 var m=1.0
 if has_relic("greedy_goblet"): m*=.8
 if has_relic("mushroom_shrine"): m*=1.3
 if has_relic("broken_sword"): m*=.9
 if has_relic("root"): m*=1.15
 if has_relic("crystal_heart"): m*=1.5
 if has_pact("carnage"): m*=.50
 if has_pact("miser"): m*=.60
 m*=1.0+party_talent_sum("heal")+rune_sum("heal")
 if party.size()>0:
  var hpct=0.0; var living=0
  for h in party:
   if h.hp>0: hpct+=float(h.hp)/maxf(1.0,float(h.maxhp)); living+=1
  if living>0 and hpct/living<.5: m*=1.0+rune_sum("heal_low")
 return m
func is_boss_combat(): return boss_index>=0 or combat_context=="palude" or (combat_context=="river" and river_combat_floor%10==0)
func is_elite_combat(): return (combat_context=="castle" and castle_node=="elite") or (combat_context=="macro2" and (macro2_node=="ponte" or (macro2_node=="cattedrale" and church_floor in [5,10]))) or (combat_context=="macro2_castle" and castle2_floor==7) or (combat_context=="macro3" and aurelian_floor in [5,10,15])
func is_miniboss_combat(): return (combat_is_miniboss and not is_boss_combat()) or (combat_context=="cave" and cave_room==7) or enemies.any(func(e): return e.get("palude2",false))
func is_special_combat(): return is_boss_combat() or is_miniboss_combat() or is_elite_combat()
func kit_face_mult(id):
 match id:
  "altair": return 1.10
  "tribilion": return 1.50 if firma("tribilion",4) else 1.30 if firma("tribilion",0) else 1.20
  "pharos": return (2.10 if firma("pharos",1) else 1.80)*(1.25 if firma("pharos",3) else 1.0)
 return 1.0
func hero_damage_mult(face,hi=-1,target=null,action_mult=1.0):
 var m=action_mult
 if has_relic("glass_heart"): m+=.25
 if has_relic("blood_contract"): m+=.20
 if has_relic("broken_hourglass") and combat_round%3==0: m+=.20
 if has_relic("cursed_dice") and face=="6": m+=.25
 if has_relic("broken_sword"): m+=.15
 if has_relic("axe"): m+=.10
 if has_relic("crimson_eye") and face=="6": m+=.15
 if has_relic("volcano") and combat_round%4==0: m+=.40
 if has_relic("aim") and face=="5": m+=.15
 if has_relic("oracle_sphere") and face=="1": m+=.10
 if has_relic("horn"): m-=.05
 if has_relic("eclipse"): m+=.20
 if has_relic("ancient_coin"): m+=min(.10,int(expedition_state().gold_collected/100)*.02)
 if has_relic("gravestone"): m+=expedition_state().hero_deaths.size()*.20
 if has_relic("cube"):
  var distinct={}
  for k in assigned.keys(): distinct[dice[assigned[k]]]=true
  m+=distinct.size()*.05
 if has_relic("black_feather"):
  var living=party.filter(func(h): return h.hp>0)
  if living.size()>0 and living.all(func(h): return h.hp<h.maxhp*.5): m+=.20
 if has_relic("serpent"): m+=alive_enemies().filter(func(e): return e.status.get("poison",0)>0).size()*.10
 if has_relic("bat") and combat_context in ["cave","palude","castle"]: m+=.20
 if hi>=0 and hi<party.size() and has_relic("dragon_blood") and party[hi].hp<party[hi].maxhp*.25: m+=.30
 if hi>=0 and hi<party.size() and has_relic("berserkers_blood") and party[hi].hp<party[hi].maxhp*.4: m+=.20
 if has_relic("crimson_fury"): m+=combat_kills*.05
 if has_relic("predators_claw") and combat_round<=2: m+=.20
 if has_relic("martyrs_armor"): m-=.10
 if has_relic("pact_of_resilience"): m+=min(.25,resilience_stacks*.05)
 if has_relic("cursed_die_epic") and face in ["1","2","3"]: m+=.20
 if has_relic("dragons_heart"): m+=.40
 if has_relic("tyrants_crown"): m+=.35
 if has_relic("black_sun"): m+=min(.30,(combat_round-1)*.05)
 if has_relic("apocalypse_blade"): m+=.50 if is_boss_combat() else .20
 if has_relic("divine_tris"): m+=expedition_state().divine_tris_bonus/100.0
 if has_relic("pact_with_death"): m+=.60
 if has_relic("blood_of_the_ancient_god"): m+=min(.50,combat_round*.10)
 if has_relic("last_wish") and last_wish_active: m+=.50
 if has_pact("carnage"): m+=.40
 if has_pact("immortal"): m-=.25
 if has_pact("gambler") and face=="6": m+=.50
 if has_pact("gambler") and face in ["1","2","3"]: m-=.25
 if has_pact("blood") and hi>=0 and hi<party.size() and party[hi].hp<party[hi].maxhp*.5: m+=.60
 if has_pact("chaos") and not has_tris(): m-=.20
 if has_pact("betrayal") and betrayal_active and betrayal_heroes.has(hi): m+=.75
 if has_pact("eclipse"): m+=.35 if combat_round%2==0 else -.25
 if has_pact("apocalypse"): m+=.75
 if hi>=0 and assigned_die_id(hi)=="pact_die" and face=="6": m+=.50
 if has_relic("primordial_die") and face=="6":
  if has_relic("cursed_dice"): m+=.25
  if has_relic("crimson_eye"): m+=.15
 if hi>=0 and hi<party.size():
  var tid=party[hi].id
  m+=talent_sum(tid,"dmg")
  if combat_round<=2: m+=talent_sum(tid,"dmg_early")
  if combat_round>=4: m+=talent_sum(tid,"dmg_late")
  if face=="6": m+=talent_sum(tid,"dmg_die6")
  if face in ["5","6"]: m+=talent_sum(tid,"dmg_die5")
  if face in ["2","3"]: m+=talent_sum(tid,"dmg_dielow")
  if party[hi].hp<party[hi].maxhp*.5: m+=talent_sum(tid,"dmg_selflow")
  if tid=="dante": m+=dante_style*dante_style_pct()
  if pharos_alive() and not pharos_bear_active() and tid!="pharos": m+=.15 if firma("pharos",2) else .10
  m+=orchestra_bonus()
  if vesper_pact_active(): m+=.20 if firma("vesper",2) else .15
  if tid=="deathwing": m+=deathwing_fury+(.25 if firma("deathwing",3) and party[hi].hp<party[hi].maxhp*.2 else 0.0)
  if wraith_in_party():
   if tid=="wraith": m+=minf(.30,wraith_charge()*.003)+(.10 if wraith_charge()>=wraith_thresholds()[0] else 0.0)
   else: m+=wraith_ally_bonus()
  if target!=null:
   if target.hp<target.maxhp*.5: m+=talent_sum(tid,"dmg_low")
   if target.hp<target.maxhp*.25: m+=talent_sum(tid,"dmg_exec")
   if target.hp>=target.maxhp: m+=talent_sum(tid,"dmg_full")
   if is_boss_combat() or combat_is_miniboss: m+=talent_sum(tid,"dmg_boss")
 m+=rune_sum("dmg")
 if combat_round%3==0: m+=rune_sum("round3")
 if face=="6": m+=rune_sum("die6")
 if hi>=0 and hi<party.size() and party[hi].hp<party[hi].maxhp*.5: m+=rune_sum("selflow")
 m+=minf(.25,combat_kills*rune_sum("kill_stack"))
 if not combat_first_attack_used: m+=rune_sum("first")
 if is_special_combat(): m+=rune_sum("dmg_boss")
 if target!=null:
  if target.hp>target.maxhp*.75: m+=rune_sum("dmg_full")
  if target.hp<target.maxhp*.30: m+=rune_sum("dmg_low30")
  if target.hp<target.maxhp*.25: m+=rune_sum("dmg_low25")
  if target.hp<target.maxhp*.15 and not is_boss_combat(): m+=rune_sum("dmg_low15")
 if target!=null:
  if has_relic("executioners_blade") and target.hp<target.maxhp*.25: m+=.25
  if target.status.get("poison",0)>0 and has_relic("infernal_mark"): m+=.20
  if has_relic("crimson_dagger") and target.hp<target.maxhp*.5: m+=.10
  if has_relic("fang") and target.hp>=target.maxhp: m+=.15
  if has_relic("skull") and is_boss_combat(): m+=.20
 return maxf(.1,m)
func incoming_mult(hi=-1):
 var m=1.0
 if has_relic("glass_heart"): m*=1.15
 if has_relic("iron_key"): m*=.85
 if has_relic("cathedral_bell"): m*=.90
 if has_relic("ancient_shield"): m*=.90
 if has_relic("shell") and combat_round==1: m*=.80
 if has_relic("spectral_veil") and combat_round==2: m*=.75
 if has_relic("tyrants_crown"): m*=1.20
 if has_relic("fortress_of_the_gods"): m*=.75
 if has_relic("last_wish") and last_wish_active: m*=1.30
 m*=1.0-minf(.35,party_talent_sum("incoming_party"))
 m*=1.0-minf(.40,rune_sum("incoming"))
 if combat_round==1: m*=1.0-minf(.40,rune_sum("first_incoming"))
 if combat_round>=4: m*=1.0-minf(.30,rune_sum("late_incoming"))
 if is_special_combat(): m*=1.0-minf(.30,rune_sum("incoming_boss"))
 for bhi in assigned.keys():
  if assigned_die_id(bhi)=="bell" and dice[assigned[bhi]]=="Difendi": m*=.90; break
 if support_defending("tribilion"): m*=.85 if firma("tribilion",3) else .90
 if support_defending("tyrande"): m*=.85 if firma("tyrande",2) else .90
 if support_defending("vesper"): m*=.90
 if support_defending("pharos") and not pharos_bear_active() and hi!=party_index("pharos"): m*=.85
 if tyrande_shield_active(): m*=.80
 if hi>=0 and hi<party.size():
  m*=1.0-minf(.40,talent_sum(party[hi].id,"incoming"))
  if party[hi].hp<party[hi].maxhp*.5: m*=1.0-minf(.40,talent_sum(party[hi].id,"incoming_low"))
  if has_relic("wall") and party[hi].hp<party[hi].maxhp*.3: m*=.75
  if party[hi].hp<party[hi].maxhp*.3: m*=1.0-minf(.30,rune_sum("incoming_low"))
  if party[hi].id=="deathwing" and party[hi].hp<party[hi].maxhp*.4: m*=.65 if firma("deathwing",1) else .75
  if party[hi].id=="wraith" and wraith_charge()>=wraith_thresholds()[2]: m*=.70 if firma("wraith",4) else .80
  if has_relic("balance") and assigned.has(hi) and dice[assigned[hi]] in ["2","4","6"]: m*=.90
  if int(shield_rounds.get(hi,0))>0: m*=.60
 return m
func enemy_damage_factor(e):
 var m=1.0-minf(.30,party_talent_sum("enemy_down"))
 if is_marked(e): m*=1.0-mark_damage_down_pct()/100.0
 if cassia_slow_pct(e)>0: m*=1.0-cassia_slow_pct(e)/100.0
 if int(e.status.get("blood_chains",0))>0: m*=1.0-int(e.status.get("blood_chains_pct",25))/100.0
 var lf=float(e.get("lightning_factor",1.0)); e["lightning_factor"]=1.0; m*=lf
 if has_relic("chains_of_hell"): m*=.80
 if has_pact("devourer"): m*=1.25
 if has_pact("apocalypse"): m*=1.50
 if has_relic("black_ice") and e.status.get("poison",0)>0: m*=.85
 if has_relic("frost_crystal") and not combat_frost_used: m*=.70; combat_frost_used=true; log_lines.append("Cristallo di Gelo: primo attacco nemico -30% danni")
 return m
func on_enemy_killed(e,killer=-1):
 if e.hp<=0 and int(e.get("revives_left",0))>0:
  var was_marked=is_marked(e)
  e["revives_left"]=int(e.revives_left)-1
  var bar_base=int(e.get("marcescenza_base_maxhp",e.get("mark_base_maxhp",e.maxhp)))
  e.maxhp=maxi(1,int(floor(float(bar_base)*(1.0-float(e.get("marcescenza_total",0.0)))))); e.hp=e.maxhp; e.status={}; e["kill_healed"]=false; e["lightning_factor"]=1.0
  if was_marked: apply_mark(e,false)
  var bar=int(e.get("lives_total",1))-int(e.revives_left)
  queue_fx("enemy_%d"%enemies.find(e),"RINASCE! BARRA %d/%d"%[bar,int(e.lives_total)],Color(2,1.2,.35),"heal","",true)
  log_lines.append("%s RINASCE a HP pieni: barra vita %d/%d%s."%[e.name,bar,int(e.lives_total),"" if int(e.revives_left)==0 else " (rinascerà ancora %d volt%s)"%[int(e.revives_left),"a" if int(e.revives_left)==1 else "e"]])
  return
 if e.get("kill_healed",false): return
 e["kill_healed"]=true; var pct=0.0
 if has_relic("vampiric_crown"): pct+=.05
 pct+=rune_sum("kill_heal")
 if pct>0: heal_party(pct); log_lines.append("Reliquie: uccisione cura party %d%% HP max"%int(pct*100))
 combat_kills+=1
 if is_marked(e) and party_index("julian")>=0:
  absorb_marked(e)
  transfer_mark(e)
 if has_relic("crimson_fury"): log_lines.append("Crimson Fury: +%d%% danni fino a fine combattimento"%(combat_kills*5))
 if killer>=0 and killer<party.size() and party[killer].id=="altair" and party[killer].hp>0 and firma("altair",1):
  if altair_invis_attacks<1: altair_invis_attacks=1; altair_invis_expires=true
  log_lines.append("Assassino nell'Ombra: Altair uccide e sparisce (invisibile per il prossimo attacco critico x%s)"%str(altair_crit_mult()).replace(".",","))
 if killer>=0 and killer<party.size() and party[killer].hp>0 and talent_sum(party[killer].id,"kill_heal")>0:
  var kh=talent_sum(party[killer].id,"kill_heal"); party[killer].hp=min(party[killer].maxhp,party[killer].hp+int(party[killer].maxhp*kh*heal_mult())); log_lines.append("Talento: %s cura %d%% HP max per l'uccisione"%[HEROES[party[killer].id].name,int(kh*100)])
 if has_relic("soul_devourer") and killer>=0 and killer<party.size() and party[killer].hp>0:
  party[killer].hp=min(party[killer].maxhp,party[killer].hp+int(party[killer].maxhp*.10*heal_mult())); log_lines.append("Soul Devourer: %s cura 10%% HP max"%HEROES[party[killer].id].name)
 if has_relic("eye_of_the_abyss"):
  for other in alive_enemies():
   if other!=e:
    var admg=max(1,int(other.maxhp*.05)); other.hp-=admg; queue_fx("enemy_%d"%enemies.find(other),"-%d abisso"%admg,Color(1.4,.5,2),"hit")
    if other.hp<=0: on_enemy_killed(other,killer)
  log_lines.append("Eye of the Abyss: nemici restanti -5% HP max")
func on_hero_death(hi):
 var h=party[hi]; var es=expedition_state()
 if not es.hero_deaths.has(h.id): es.hero_deaths.append(h.id)
 if has_relic("rib_cage"):
  for i in party.size():
   if i!=hi and party[i].hp>0: party[i].hp=min(party[i].maxhp,party[i].hp+int(party[i].maxhp*.20*heal_mult()))
  log_lines.append("Gabbia Toracica: sopravvissuti curano 20% HP max")
 if has_relic("gravestone"): log_lines.append("Lapide: +20%% danni per %s caduto (totale +%d%%)"%[HEROES[h.id].name,es.hero_deaths.size()*20])
 if has_pact("betrayal") and not betrayal_active:
  betrayal_active=true; betrayal_heroes=[]
  for i in party.size():
   if i!=hi and party[i].hp>0: betrayal_heroes.append(i)
  sync_relic_maxhp(); log_lines.append("Patto del Tradimento: sopravvissuti +75% danni e +25% HP max fino a fine combattimento")
 if has_relic("last_wish"): last_wish_active=true; log_lines.append("The Last Wish: sopravvissuti +50% danni, danni subiti +30%")
func damage_hero(hi,dmg,attacker=null,enemy_attack=false):
 var h=party[hi]
 if dmg<=0 or h.hp<=0: return 0
 var dodge_chance=(.15 if has_relic("wing") else 0.0)+talent_sum(h.id,"dodge")
 if enemy_attack and dodge_chance>0 and randf()<dodge_chance:
  queue_fx("hero_%d"%hi,"SCHIVATO",Color(.7,1.6,2),"defend","enemy_%d"%enemies.find(attacker) if attacker!=null else ""); log_lines.append("Schivata: %s evita l'attacco"%HEROES[h.id].name); return 0
 var was_alive=h.hp>0
 var personal_save_ready=(h.id=="wraith" and not wraith_second_life_used and wraith_charge()>=(10 if firma("wraith",3) else 15)) or (h.id=="dante" and not dante_devil_used and is_boss_combat())
 if firma("julian",1) and not arsene_shield_used and arsene_active() and h.hp-dmg<=0 and not personal_save_ready:
  arsene_shield_used=true
  log_lines.append("Scudo (non-)umano: Arsené intercetta il colpo fatale destinato a %s (1 volta per combattimento)"%HEROES[h.id].name)
  queue_fx("hero_%d"%hi,"ARSENÉ INTERCETTA!",Color(2,.55,.75),"defend","enemy_%d"%enemies.find(attacker) if attacker!=null else "",true)
  damage_arsene(dmg,attacker,"Scudo (non-)umano")
  return 0
 if h.id=="wraith" and not wraith_second_life_used and wraith_charge()>=(10 if firma("wraith",3) else 15) and h.hp-dmg<=0:
  wraith_second_life_used=true; var revive_pct=.60 if firma("wraith",3) else .40; h.hp=maxi(1,int(round(h.maxhp*revive_pct)))
  queue_fx("hero_%d"%hi,"SECONDA VITA %d%%"%int(revive_pct*100),Color(.75,.9,2),"heal","",true)
  log_lines.append("Seconda Vita: Wraith rianima al %d%% HP massimi (Ampolla %.0f/100, non azzerata; 1 volta per combattimento)"%[int(revive_pct*100),wraith_charge()])
  return dmg
 if assigned_die_id(hi)=="phoenix" and not phoenix_die_used and h.hp-dmg<=0:
  phoenix_die_used=true; h.hp=max(1,int(h.maxhp*.25)); queue_fx("hero_%d"%hi,"FENICE · 25% HP",Color(2,1.1,.35),"heal","",true); log_lines.append("Dado della Fenice: %s resta a 1 HP e cura 25%% HP max (una volta per combattimento)"%HEROES[h.id].name); return dmg
 if rune_sum("revive")>0 and not rune_revive_used and h.hp-dmg<=0:
  rune_revive_used=true; h.hp=max(1,int(h.maxhp*rune_sum("revive"))); queue_fx("hero_%d"%hi,"CUORE DI FENICE",Color(2,1.1,.35),"heal","",true); log_lines.append("Runa Cuore di Fenice: %s torna al %d%% HP max (una volta per combattimento)"%[HEROES[h.id].name,int(rune_sum("revive")*100)])
 elif rune_sum("survive")>0 and not rune_survive_used and h.hp-dmg<=0:
  rune_survive_used=true; var dealt_rune=max(0,h.hp-1); h.hp=1; queue_fx("hero_%d"%hi,"RUNA · 1 HP",Color(1.4,1.2,2),"defend","",true); log_lines.append("Runa di sopravvivenza: %s resta a 1 HP (una volta per combattimento)"%HEROES[h.id].name); dmg=dealt_rune
 elif has_relic("immortal_heart") and not immortal_used.get(hi,false) and h.hp-dmg<=0:
  immortal_used[hi]=true; h.hp=max(1,int(h.maxhp*.25)); queue_fx("hero_%d"%hi,"IMMORTAL · 25% HP",Color(2,1.2,.35),"heal","",true); log_lines.append("Immortal Heart: %s resta al 25%% HP max"%HEROES[h.id].name)
 elif has_relic("amulet") and not combat_amulet_used and h.hp-dmg<=0:
  combat_amulet_used=true; var dealt=max(0,h.hp-1); h.hp=1; queue_fx("hero_%d"%hi,"AMULETO · 1 HP",Color(2,1.7,.5),"defend","",true); log_lines.append("Amuleto: %s sopravvive con 1 HP"%HEROES[h.id].name); dmg=dealt
 else: h.hp-=dmg
 if dmg>0 and has_relic("pact_of_resilience"): resilience_stacks=min(5,resilience_stacks+1)
 if h.hp>0 and h.hp<h.maxhp*.2 and has_relic("phoenix_tear") and not phoenix_tear_used.get(hi,false):
  phoenix_tear_used[hi]=true; h.hp=min(h.maxhp,h.hp+int(h.maxhp*.15*heal_mult())); queue_fx("hero_%d"%hi,"PHOENIX TEAR +15%",Color(2,1.2,.35),"heal","",true); log_lines.append("Phoenix Tear: %s cura 15%% HP max"%HEROES[h.id].name)
 var reflect_pct=(.10 if has_relic("mirror") else 0.0)+talent_sum(h.id,"reflect")
 if attacker!=null and reflect_pct>0 and dmg>0:
  var reflected=max(1,int(dmg*reflect_pct)); attacker.hp-=reflected; wraith_charge_damage(reflected); queue_fx("enemy_%d"%enemies.find(attacker),"-%d specchio"%reflected,Color(1.5,1.5,2),"hit"); log_lines.append("Riflesso: %d danni a %s"%[reflected,attacker.name])
  if attacker.hp<=0: on_enemy_killed(attacker)
 if was_alive and h.hp<=0: on_hero_death(hi)
 return dmg
func apply_enemy_hit(hi,dmg,attacker,tank_absorb=false):
 var target=party[hi]
 if target.id=="altair" and altair_invisible() and not tank_absorb:
  queue_fx("hero_%d"%hi,"INVISIBILE · A VUOTO",Color(.65,.85,2),"defend","enemy_%d"%enemies.find(attacker) if attacker!=null else "")
  log_lines.append("Altair è invisibile: l'attacco diretto di %s va a vuoto, 0 danni"%(attacker.name if attacker!=null else "nemico"))
  return 0
 if tank_absorb:
  dmg=int(dmg*(.25 if target.id=="cassia" and firma("cassia",3) else .50 if target.id=="cassia" else .75))
 elif target.get("defend",false):
  var factor=.5
  if target.id=="julian" and arsene_active(): factor=0.0
  elif target.id=="nix": factor=.60
  elif target.id=="malenia": factor=.50 if firma("malenia",3) else 1.0
  elif target.id=="cassia": factor=.25 if firma("cassia",3) else .50
  elif target.id=="pharos" and pharos_bear_active(): factor=.50
  if target.id=="julian" and arsene_active():
   var arsene_dmg=int(dmg*incoming_mult(hi))
   log_lines.append("Julian Difendi: Arsené prende il 100%% dei danni diretti al posto di Julian, Julian subisce 0")
   damage_arsene(arsene_dmg,attacker,"Difendi di Julian")
  dmg=int(dmg*factor)
  if target.id=="nix" and attacker!=null and attacker.hp>0:
   log_lines.append("Nix Difendi: subisce il 60%% dei danni; %s viene sempre avvelenato"%attacker.name)
   apply_nix_effect(attacker,"poison","Difendi di Nix")
   if attacker.hp<=0:
    log_lines.append("Catalizzatore uccide %s prima del colpo: attacco annullato, Nix subisce 0 danni"%attacker.name)
    return 0
 if is_dante_devil(target.id) and dante_devil_immune>0:
  dmg=0; log_lines.append("Dante Devil Trigger è immune")
 dmg=int(dmg*incoming_mult(hi)); var dealt=damage_hero(hi,dmg,attacker,true)
 if target.id=="julian" and target.get("defend",false) and arsene_active(): queue_fx("arsene","ASSORBE 100%",Color(2,.55,.6),"defend","enemy_%d"%enemies.find(attacker) if attacker!=null else "")
 queue_fx("hero_%d"%hi,"-%d"%dealt,Color(2,.5,.4),"heavy" if attacker!=null and attacker.get("palude",false) else "enemy_hit","enemy_%d"%enemies.find(attacker) if attacker!=null else "",attacker!=null and attacker.get("palude",false))
 maybe_trigger_devil(target)
 if target.id=="cassia" and attacker!=null and attacker.hp>0 and dealt>0: apply_distortion(attacker,10,1,"hit")
 # Contrattacco Malenia: 1/round, primo attaccante, non incrementa contatore.
 if target.id=="malenia" and target.get("defend",false) and attacker!=null and attacker.hp>0 and malenia_counter_round!=combat_round:
  malenia_counter_round=combat_round
  var counter=maxi(1,int(round(hero_atk("malenia")*(1.0 if firma("malenia",3) else .50)*marked_mult(attacker))))
  if attacker.get("palude",false): counter=max(1,int(counter*.65))
  attacker.hp-=counter; wraith_charge_damage(counter)
  queue_fx("enemy_%d"%enemies.find(attacker),"-%d CONTRATTACCO"%counter,Color(2,.75,.9),"hit","hero_%d"%hi)
  log_lines.append("Contrattacco %s di Malenia: %d danni a %s (%d%% ATK, 1 volta per round, contatore Marcescenza invariato %d/%d)"%["Completo" if firma("malenia",3) else "Incompleto",counter,attacker.name,100 if firma("malenia",3) else 50,malenia_counter,malenia_threshold()])
  if attacker.hp<=0: on_enemy_killed(attacker,hi)
 if assigned_die_id(hi)=="guardian" and target.get("defend",false) and attacker!=null and attacker.hp>0 and dealt>0:
  var grefl=max(1,int(dealt*.25)); attacker.hp-=grefl; wraith_charge_damage(grefl); queue_fx("enemy_%d"%enemies.find(attacker),"-%d GUARDIANO"%grefl,Color(1.6,1.4,.6),"hit","hero_%d"%hi); log_lines.append("Dado del Guardiano: riflette %d danni a %s"%[grefl,attacker.name])
  if attacker.hp<=0: on_enemy_killed(attacker,hi)
 return dealt
func boss_revives(e):
 # Barre vita (Salvatore 29 dicembre): Campanaro rinasce 1 volta (2 barre),
 # Sacerdotessa 2 volte (3 barre), Aurelian 3 volte (4 barre).
 # Barre per boss 8-12 round (29 dicembre, simulazione): 2x280 / 3x200 / 4x165 HP, ATK 34/29/38.
 if e.get("campanaro",false): return 1
 if e.get("sacerdotessa",false): return 2
 if e.get("aurelian",false): return 3
 if e.get("river_boss",false): return maxi(0,int(e.get("river_boss_bars",1))-1) # Eco Boss River: 1 barra piani 10-30, 2 barre 40-70, 3 barre 80-100
 return 0
func start_combat_relics():
 state.revives=0 # fix v91: rianimazioni Supporto max 3 per combattimento, reset a ogni fight (River incluso)
 estus_menu_open=false; advance_confirm_text=""
 for h in party: h["poison_rounds"]=0; h["heavy_poison_rounds"]=0
 for e in enemies:
  if e.get("sacerdotessa",false):
   log_lines.append("%s: Veleno Pesante — ogni suo colpo avvelena l'eroe colpito: -7%% HP max a round per 3 round (minimo 1 HP; Antidoto/Elisir lo rimuovono)."%e.name)
  if e.get("palude2",false):
   e["heavy_spit_cooldown"]=0
   log_lines.append("%s combatte in solitaria: inghiotte 1 eroe a caso per 3 turni (turni 1-3, poi ogni 6 turni), lo sputa a inizio turno 4 facendogli perdere il 40%% degli HP massimi; in più Sputo Velenoso con ricarica 5 round (1 eroe Veleno Pesante -7%% HP max a round per 3 round, gli altri Veleno normale -3%% HP max a round per 3 round; minimo 1 HP), Morso 33 negli altri turni. Antidoto/Elisir rimuovono entrambi i veleni."%e.name)
  var revives=boss_revives(e)
  if revives>0:
   e["revives_left"]=revives; e["lives_total"]=revives+1
   log_lines.append("%s ha %d barre vita: quando muore rinasce a HP pieni (%d rinascit%s). I danni in eccesso non passano alla barra successiva."%[e.name,revives+1,revives,"a" if revives==1 else "e"])
 combat_first_attack_used=false; combat_frost_used=false; combat_amulet_used=false; combat_loaded_used=0; combat_phoenix_used=false; combat_kills=0; resilience_stacks=0; phoenix_tear_used={}; immortal_used={}; kings_used=false; fate_bonus=0.0; last_wish_active=false; reality_pending=has_relic("reality_fracture")
 boss_heals_used=0; shield_rounds={}; antidote_rounds=0; item_used_round=-1; extra_rerolls=0; item_panel_open=false; phoenix_die_used=false; rune_survive_used=false; rune_revive_used=false; eternity_used=false; eternity_choosing=false; ensure_dice(); log_lines.append("Dadi equipaggiati: "+equipped_dice_text()); log_lines.append(rune_text())
 altair_combo=0; altair_invis_attacks=0; altair_invis_expires=false
 dante_style=0; dante_finale_used=false; dante_attack_seq=0; dante_devil_film=false; malenia_counter=0; malenia_counter_round=-1; deathwing_fury=0.0; wraith_second_life_used=false; wraith_apotheosis_healed=false; pharos_lunar=0; pharos_bear_turns=0; tribilion_orchestra=5.0; vesper_pact_until=-1; vesper_communion_healed=0; tyrande_shield_until=-1
 setup_julian_combat()
 for h in party:
  if h.id in ["julian","altair","dante","nix","malenia","deathwing","cassia","wraith","pharos","tribilion","tyrande","vesper"]: log_lines.append("%s: %s"%[HEROES[h.id].name,kit_text(h)])
 if betrayal_active: betrayal_active=false; betrayal_heroes=[]; sync_relic_maxhp()
 if combat_context!="river" and PACTS.has(expedition_state().get("pact","")): log_lines.append(pact_text())
 if has_relic("eclipse"):
  for e in enemies: e.maxhp=int(ceil(e.maxhp*1.10)); e.hp=int(ceil(e.hp*1.10))
  log_lines.append("Eclissi: eroi +20% danni · nemici +10% HP massimi")
 if has_relic("world_devourer"):
  for e in enemies: e.maxhp=max(1,int(ceil(e.maxhp*.75))); e.hp=min(e.hp,e.maxhp)
  log_lines.append("World Devourer: nemici -25% HP massimi")
 if has_relic("spiderweb"):
  var web_pct=.90
  for e in enemies: e.hp=max(1,int(ceil(e.hp*web_pct)))
  log_lines.append("Nemici iniziano con -%d%% HP"%int((1.0-web_pct)*100))
 if has_relic("broken_clock"): log_lines.append("Orologio Rotto: i nemici saltano il primo round")
 if has_relic("pact_with_death"):
  for h in party: if h.hp>0: h.hp=max(1,int(h.maxhp*.50))
  log_lines.append("Pact with Death: eroi al 50% HP max · +60% danni")
 if has_relic("blood_contract"):
  var cost=.05
  for h in party: if h.hp>0: h.hp=max(1,h.hp-int(h.maxhp*cost))
  log_lines.append("Patto oscuro: party -%d%% HP max a inizio combattimento"%int(cost*100))
 if has_pact("blood"):
  for h in party: if h.hp>0: h.hp=min(h.hp,max(1,int(h.maxhp*.70)))
  log_lines.append("Patto del Sangue: eroi al massimo al 70% HP max · sotto 50% HP +60% danni")
 if has_pact("devourer"):
  for e in enemies: e.maxhp=max(1,int(ceil(e.maxhp*.70))); e.hp=min(e.hp,e.maxhp)
  log_lines.append("Patto del Divoratore: nemici -30% HP massimi · danni nemici +25%")
 if has_pact("apocalypse"):
  for e in enemies: e.maxhp=int(ceil(e.maxhp*1.25)); e.hp=int(ceil(e.hp*1.25))
  log_lines.append("Patto dell'Apocalisse: eroi +75% danni · nemici +50% danni e +25% HP massimi")
 if has_relic("poison_vial"):
  for e in enemies: e.status["poison"]=max(2,e.status.get("poison",0))
  log_lines.append("Fiala Velenosa: nemici avvelenati 2 round (-3% HP max/round)")
 if has_relic("toxic_mist"):
  for e in enemies: e.status["toxic"]=99
  log_lines.append("Toxic Mist: nemici avvelenati, -5% HP max/round")
 if has_relic("blood_of_the_ancient_god"):
  for h in party: if h.hp>0: h.hp=max(1,h.hp-int(h.maxhp*.03))
  log_lines.append("Blood of the Ancient God: party -3% HP max · +10% danni questo round")
 if party_talent_sum("poison_start")>0:
  for e in enemies: e.status["poison"]=maxi(int(party_talent_sum("poison_start")),e.status.get("poison",0))
  log_lines.append("Talenti: nemici avvelenati %d round (-3%% HP max/round)"%int(party_talent_sum("poison_start")))
 if rune_sum("start_heal")>0:
  heal_party(rune_sum("start_heal")); log_lines.append("Rune: party cura %d%% HP max a inizio combattimento"%int(rune_sum("start_heal")*100))
 if party_talent_sum("start_heal")>0:
  heal_party(party_talent_sum("start_heal")); log_lines.append("Talenti: party cura %d%% HP max a inizio combattimento"%int(party_talent_sum("start_heal")*100))
func relic_rarity(id): return RELICS[id].get("rarity","base")
func relic_rarity_label(id):
 var r=relic_rarity(id)
 return "Reliquia temporanea EPICA" if r=="epic" else "Reliquia temporanea LEGGENDARIA" if r=="legendary" else "Reliquia temporanea BASE"
func relic_rarity_color(id):
 var r=relic_rarity(id)
 return Color(.62,.25,.95,.98) if r=="epic" else Color(.95,.72,.16,.98) if r=="legendary" else Color(.78,.58,.22,.95)
func add_relic_icon(id,pos,size):
 var path="res://assets/relics/%s.png"%id
 if ResourceLoader.exists(path):
  var img=TextureRect.new(); img.texture=load(path); img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; img.position=pos; img.size=size; img.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(img)
 else:
  var l=overlay_label(RELICS[id].get("icon","◆"),pos,size,minf(120,size.y*.72))
  l.add_theme_color_override("font_color",relic_rarity_color(id))
func offer_relic(then,rarity="base"):
 # Fuori dal River nessuna offerta: si prosegue subito. Nel River usa river_offer_relic.
 if not relics_active_here(): then.call(); return
 var pool=[]
 for id in RELICS:
  if relic_rarity(id)==rarity and not has_relic(id) and not (id=="debt" and expedition_state().debt_count>0): pool.append(id)
 if pool.is_empty(): then.call(); return
 pool.shuffle(); relic_choices=pool.slice(0,min(3,pool.size())); relic_pending_continue=then; relic_replace_id=""; show_relic_choice()
func show_relic_choice():
 screen="relic"; begin_overlay(combat_bg(),.72); var vs=get_viewport_rect().size; var land=vs.x>vs.y
 overlay_label(("Piano %d completato: scegli 1 reliquia temporanea"%river_run().last_cleared) if combat_context=="river" else "Scegli una reliquia temporanea",Vector2(0,12),Vector2(vs.x,54),36)
 overlay_label(("Reliquie temporanee raccolte: %d (illimitate, attive solo nel Fiume, perse a fine discesa)"%expedition_state().relics.size()) if combat_context=="river" else relic_text()+" · "+loot_text(),Vector2(20,68),Vector2(vs.x-40,64),20)
 var cw=minf(360,(vs.x-64)/3.0); var ch=minf(vs.y-300,520.0); var x0=(vs.x-(cw*3+32))/2; var y0=142.0
 for i in relic_choices.size():
  var id=relic_choices[i]; var x=x0+i*(cw+16)
  var panel=Panel.new(); panel.position=Vector2(x,y0); panel.size=Vector2(cw,ch); var ps=gold_panel(Color(.04,.035,.07,.96)); ps.border_color=relic_rarity_color(id); ps.set_border_width_all(4); panel.add_theme_stylebox_override("panel",ps); overlay.add_child(panel)
  add_relic_icon(id,Vector2(x+18,y0+14),Vector2(cw-36,ch*.42))
  overlay_label(relic_rarity_label(id),Vector2(x+10,y0+ch*.44),Vector2(cw-20,34),18)
  overlay_label(RELICS[id].name,Vector2(x+10,y0+ch*.52),Vector2(cw-20,58),25)
  overlay_label(RELICS[id].desc,Vector2(x+16,y0+ch*.52+60),Vector2(cw-32,ch*.30),20)
  overlay_button("Prendi",Vector2(x+18,y0+ch-74),Vector2(cw-36,58),choose_relic.bind(id),24)
 overlay_button("Salta reliquia (nessuna)",Vector2(vs.x/2-180,y0+ch+18),Vector2(360,62),skip_relic,24)
func skip_relic():
 var then=relic_pending_continue; relic_choices=[]
 if combat_context=="river" and river_run_active(): river_run().last_messages.append("Reliquia saltata: nessuna presa a questo piano.")
 then.call()
func on_relic_acquired(id):
 if id=="debt":
  var es=expedition_state(); es.debt_count+=1; es.unsecured_gold+=200; es.gold_collected+=200
 sync_relic_maxhp()
func choose_relic(id):
 var es=expedition_state()
 # Nel River le reliquie temporanee sono illimitate (30 dicembre 2026):
 # nessuno slot 3/3, nessuna sostituzione. A Lordran non si arriva qui.
 if not es.relics.has(id): es.relics.append(id)
 on_relic_acquired(id)
 if combat_context=="river" and river_run_active(): river_run().last_messages.append("Reliquia presa: %s (%s) — %s Totale reliquie: %d."%[RELICS[id].name,relic_rarity_label(id),RELICS[id].desc,es.relics.size()])
 save_game(); var then=relic_pending_continue; relic_choices=[]; then.call()
func save_game():
 state["party"]=party
 if state.has("world") and state.world is Dictionary: state.world["current"]=current_location
 var f=FileAccess.open("user://dices_save.json",FileAccess.WRITE); f.store_string(JSON.stringify(state)); has_save=true
func normalize_numbers(v):
 # JSON carica TUTTI i numeri come float: senza questa conversione, dopo un
 # reload operazioni come state.fight_alt%2 esplodono (float % int) e i
 # combattimenti non partono. I float non integrali (es. servo_pct) restano.
 if v is Dictionary:
  for k in v: v[k]=normalize_numbers(v[k])
  return v
 if v is Array:
  for i in v.size(): v[i]=normalize_numbers(v[i])
  return v
 if v is float and v==floor(v) and absf(v)<9007199254740992.0: return int(v)
 return v
func migrate_run_progression():
 # Migrazione v92 (Fase 1 run roguelike): livelli eroe permanenti e Stelle
 # Gialle permanenti non esistono piu'. Conversione dichiarata: ogni Stella
 # Gialla posseduta e ogni livello eroe sopra 1 gia' pagato = 50 oro
 # permanente. Talenti/potenziamenti Stelle Nere restano. Se una spedizione
 # Lordran e' in corso, i livelli del party e le Gialle in tasca diventano
 # livelli/Stelle della run in corso (niente perdita a meta' run) e i nodi
 # gia' liberati risultano gia' riscossi per le Gialle.
 if bool(state.get("run_migration_v92",false)): return
 var es=expedition_state(); var in_run=expedition_active_now() and party.size()==3 and not river_run_active()
 var banked=int(state.get("yellow_stars",0)); var spent=0; var party_ids=[]
 for h in party: party_ids.append(h.get("id",""))
 if state.has("heroes_progress") and state.heroes_progress is Dictionary:
  for hid in state.heroes_progress:
   var pr=state.heroes_progress[hid]
   if pr is Dictionary:
    var lv=maxi(1,int(pr.get("level",1)))
    if in_run and party_ids.has(hid): es.hero_levels[hid]=lv
    else: spent+=lv-1
    pr["level"]=1
 if in_run:
  es["yellow_stars"]=banked; banked=0
  var nodes=[]
  for r in range(2,8):
   if state.get("cave_room%d_cleared"%r,false): nodes.append("cave_%d"%r)
  if state.get("palude_cleared",false): nodes.append("palude_1")
  if es.has("castle") and es.castle is Dictionary and es.castle.has("done"):
   for nid in es.castle.done: nodes.append("castle_"+str(nid))
  if state.get("macro2_palude_cleared",false): nodes.append("macro2_palude_verde")
  if state.get("macro2_ponte_cleared",false): nodes.append("macro2_ponte")
  for f in range(1,int(state.get("castle2_floor_cleared",0))+1): nodes.append("castle2_%d"%f)
  for f in range(1,int(state.get("church_floor_cleared",0))+1): nodes.append("church_%d"%f)
  for f in range(1,int(state.get("macro3_floor_cleared",0))+1): nodes.append("giga_%d"%f)
  es["yellow_nodes"]=nodes
 var total=banked+spent
 if total>0:
  state.gold=int(state.gold)+total*50
  state["migration_notice"]="Aggiornamento run roguelike: livelli eroe e Stelle Gialle ora vivono solo in spedizione (tasto Party). Le tue %d Stelle Gialle/livelli permanenti sono stati convertiti in %d oro permanente (50 oro l'uno). Potenziamenti Stelle Nere intatti."%[total,total*50]
 state["yellow_stars"]=0; state["run_migration_v92"]=true
func seed_ever_cleared():
 # Stelle Nere solo prima vittoria assoluta: semina ever_cleared dalle flag
 # esistenti (vecchi save) prima che i nodi si resettino a ogni run.
 var ev=ever_cleared()
 if state.get("cave_room7_cleared",false): ev["cave_7"]=true
 if state.get("palude_cleared",false): ev["palude_1"]=true
 if state.get("castello_cleared",false): ev["castle_boss"]=true
 if state.get("macro2_palude_cleared",false): ev["macro2_palude_verde"]=true
 if state.get("church_floor_cleared",0)>=15 or state.get("macro2_cleared",false): ev["church_15"]=true
 if state.get("macro3_floor_cleared",0)>=20 or state.get("macro3_cleared",false): ev["giga_20"]=true
func load_game():
 if FileAccess.file_exists("user://dices_save.json"):
  has_save=true
  var d=JSON.parse_string(FileAccess.get_file_as_string("user://dices_save.json"))
  if d is Dictionary:
   state.merge(normalize_numbers(d),true); party=state.get("party",[]); ensure_progression()
   # Kratos rimosso dal roster (28 dicembre 2026, "per adesso"): se un vecchio
   # salvataggio lo ha in party, viene sostituito dal primo Tank libero,
   # mantenendo la frazione di HP. Progresso in heroes_progress conservato.
   for h in party:
    if not HEROES.has(h.get("id","")):
     var frac=float(h.get("hp",1))/maxf(1.0,float(h.get("maxhp",1)))
     for tid in ["deathwing","cassia","wraith"]:
      if not party.any(func(x): return x.get("id","")==tid): h["id"]=tid; break
     h["maxhp"]=hero_base_maxhp(h.id); h["hp"]=clampi(int(round(h.maxhp*frac)),1,h.maxhp); h["relic_maxhp_bonus"]=0
   ensure_dice(); ensure_runes(); ensure_inventory(); expedition_state(); ensure_river(); seed_ever_cleared(); migrate_run_progression()
   # Vecchi salvataggi: reliquie temporanee di una spedizione Lordran in corso
   # vengono rimosse (niente effetti, niente slot); sync_relic_maxhp qui sotto
   # ricalcola gli HP max senza il loro bonus. Patti/rune/talenti restano.
   # ECCEZIONE River: se una discesa e' attiva, reliquie/party/HP restano e
   # la discesa si riprende dal Portale (piano/fase salvati in river_run).
   if river_run_active() and party.size()==3: combat_context="river"
   elif river_run_active(): river_run()["active"]=false; state.expedition_state["relics"]=[]
   elif combat_context!="river": state.expedition_state["relics"]=[]
   sync_relic_maxhp(); state["save_version"]=6
func show_menu():
 screen=""; begin_overlay("",.98); play_music("veyrath")
 var vs=get_viewport_rect().size
 var logo=TextureRect.new(); logo.texture=load("res://assets/ui/dices_logo.png"); logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 var lw=minf(650,vs.x*.92); var lh=lw*.64; logo.position=Vector2((vs.x-lw)/2,40); logo.size=Vector2(lw,lh); overlay.add_child(logo)
 var subtitle=overlay_label("A serious world.. full of unserious people..",Vector2(16,48+lh),Vector2(vs.x-32,44),25)
 subtitle.add_theme_color_override("font_color",Color(1,.86,.55))
 var bw=minf(420,vs.x*.72); var bx=(vs.x-bw)/2; var by=104+lh
 var menu_frame=Panel.new(); menu_frame.position=Vector2(bx-28,by-26); menu_frame.size=Vector2(bw+56,minf(548,maxf(120,vs.y-by+14))); menu_frame.mouse_filter=Control.MOUSE_FILTER_IGNORE; menu_frame.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.05,.72))); overlay.add_child(menu_frame)
 overlay_button("Nuova partita",Vector2(bx,by),Vector2(bw,86),new_game,32)
 var cont=overlay_button("Continua",Vector2(bx,by+115),Vector2(bw,86),show_town,32); cont.disabled=not has_save
 overlay_button("Esci",Vector2(bx,by+230),Vector2(bw,86),func(): get_tree().quit(),32)
 # Reminder audio: deve restare e funzionare, senza audio si perde molto.
 var audio_btn=overlay_button("Audio attivo ✓ · suona" if audio_unlocked and music.playing else "Attiva audio",Vector2(bx,by+345),Vector2(bw,86),func(): pass,32)
 audio_btn.pressed.connect(func(): unlock_audio(); audio_btn.text="Audio attivo ✓ · suona" if music.playing else "Attiva audio")
 overlay_label("Consigliato: senza audio ti perdi molto.",Vector2(bx-40,by+440),Vector2(bw+80,44),22)
func new_game():
 state={"gold":500,"shards":0,"potions":3,"large":1,"estus":0,"estus_max":0,"estus_unlocked":false,"rules_seen":false,"estus_shards":0,"estus_upgrades":0,"estus_shard_sources":{},"floor":0,"party":[],"expedition":false,"fight_alt":0,"revives":0,"city_stage":1,"account_level":1,"account_xp":0,"black_stars":0,"yellow_stars":0,"run_migration_v92":true,"ever_cleared":{},"continents_completed":{},"garron_met":false,"garron_first_dialogue_seen":false,"hammer_found":false,"garron_in_veyrath":false,"garron_veyrath_dialogue_seen":false,"merchant_in_veyrath":false,"vehra_portal_dialogue_seen":false,"vehra_river_dialogue_seen":false,"river_record":0,"river_completions":0,"river_cycle":1,"river_cycle_cleared":0,"river_rune_claimed":[],"river_run":{"active":false,"floor":1,"phase":"floor","last_cleared":0,"last_loot":[],"last_messages":[],"estus":0,"runes":[]},"items":{},"family_met":false,"teddy_asked":false,"teddy_found":false,"teddy_returned":false,"cave_room2_cleared":false,"cave_room3_cleared":false,"cave_room4_cleared":false,"cave_room5_cleared":false,"cave_room6_cleared":false,"cave_room7_cleared":false,"palude_cleared":false,"castello_cleared":false,"macro2_palude_cleared":false,"macro2_borgo_done":false,"macro2_citta_cleared":false,"castle2_floor_cleared":0,"macro2_cleared":false,"macro2_ponte_cleared":false,"church_floor_cleared":0,"macro3_floor_cleared":0,"macro3_cleared":false,"save_version":6,"ivory_stage":1,"dice_collection":[],"dice_drop_pity":{},"equipped_dice":["ivory","ivory","ivory","ivory","ivory","ivory"],"rune_collection":[],"equipped_runes":["","","","",""],"expedition_state":{"active":false,"relics":[],"unsecured_gold":0,"unsecured_shards":0}}; party=[]; world_restored=false; current_location="outpost"; selected_location="outpost"; ensure_world(); save_game(); show_intro()
func show_intro():
 screen="intro"; begin_overlay("",1.0); music.stop(); current_music=""
 var stream=load("res://assets/video/intro_new_game.ogv")
 if stream==null: show_bob_welcome(0); return
 intro_player=VideoStreamPlayer.new(); intro_player.stream=stream; intro_player.expand=true; intro_player.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(intro_player)
 intro_player.finished.connect(end_intro)
 intro_skip=overlay_button("Salta >>",Vector2.ZERO,Vector2(190,72),end_intro,28)
 layout_intro(); intro_player.play()
func layout_intro():
 if intro_player==null or not is_instance_valid(intro_player): return
 var vs=get_viewport_rect().size; var vw=vs.x; var vh=vw*9.0/16.0
 if vh>vs.y: vh=vs.y; vw=vh*16.0/9.0
 intro_player.position=Vector2((vs.x-vw)/2,(vs.y-vh)/2); intro_player.size=Vector2(vw,vh)
 if intro_skip!=null and is_instance_valid(intro_skip): intro_skip.position=Vector2(vs.x-214,vs.y-96)
func end_intro():
 if screen!="intro": return
 if intro_player!=null and is_instance_valid(intro_player): intro_player.stop()
 intro_player=null; intro_skip=null; show_bob_welcome(0)
const BOB_WELCOME=[
 "S-salve, avventu... hic... avventuriero! Scusa, mi si è spostato il pavimento. Sei a Veyrath, una città di merda... hic... volevo dire la miglior città del continente! Ed è anche l'unica, quindi tecnicamente ho pure ragione, e se qualcuno ti dice il contrario... burp... probabilmente gli devo dei soldi.",
 "Quel portale lì ti darà la possibilità di esplorare gli altri continenti, ma occhio: nessun altro è gioioso come il nostro, sono tutti esauriti. Gente che urla, gente che brucia roba, e manco una taverna decente dove farti fare credito dopo la quarta... hic... settima caraffa.",
 "Comunque, da sindaco ti do il benvenuto ufficiale: non rompere il portale, non guardare troppo negli occhi le pozzanghere e se vedi Nonna Vhera dille che non le ho mai chiesto di sposarmi... hic... almeno non da sobrio. E adesso scusami che la panca mi sta chiamando per nome."]
func show_bob_welcome(step):
 bob_welcome_step=clampi(step,0,2); screen="bob_welcome"; begin_overlay(city_bg(),.28); play_music("veyrath")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 # Bob grande davanti a Veyrath, dialogo in basso senza coprirlo del tutto.
 var bh=vs.y*(.72 if land else .62); var bw2=bh*.52
 var bob=TextureRect.new(); bob.texture=load("res://assets/npc/bob_mayor_drunk.png"); bob.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bob.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; bob.mouse_filter=Control.MOUSE_FILTER_IGNORE
 bob.position=Vector2((vs.x-bw2)/2,8); bob.size=Vector2(bw2,bh); overlay.add_child(bob)
 var pw=minf(920,vs.x-32); var ph=minf(390 if land else 470,vs.y*.44); var px=(vs.x-pw)/2; var py=vs.y-ph-18
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.96))); overlay.add_child(panel)
 overlay_label("Bob, il sindaco",Vector2(px+28,py+14),Vector2(pw-56,52),32,HORIZONTAL_ALIGNMENT_LEFT)
 var body=overlay_label(BOB_WELCOME[bob_welcome_step],Vector2(px+28,py+72),Vector2(pw-56,ph-168),25 if land else 26,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var last=bob_welcome_step>=2
 var next_fn=show_town if last else func(): show_bob_welcome(bob_welcome_step+1)
 overlay_button("Concludi dialogo" if last else "Continua",Vector2(px+28,py+ph-88),Vector2(pw-56,68),next_fn,27)
func city_stage():
 var v=int(state.get("city_stage",state.get("city_level",state.get("restoration",1))))
 return clampi(v,1,7)
func city_bg(): return "res://assets/backgrounds/veyrath_stage%d.jpg"%city_stage()
func city_hotspot(name,img_rect,norm,fn,pill_font=15,pill_h=30):
 # Area cliccabile grande quanto l'edificio, ma INVISIBILE: si vede solo una
 # piccola etichetta sul palazzo, niente scatoloni scuri sopra la città.
 var rect=Rect2(img_rect.position+Vector2(norm.position.x*img_rect.size.x,norm.position.y*img_rect.size.y),Vector2(norm.size.x*img_rect.size.x,norm.size.y*img_rect.size.y))
 var b=Button.new(); b.text=""; b.position=rect.position; b.size=rect.size
 var hn=panel_style(Color(0,0,0,0)); hn.shadow_size=0; hn.set_border_width_all(0); b.add_theme_stylebox_override("normal",hn)
 var hh=panel_style(Color(1,.75,.25,.16)); hh.shadow_size=0; hh.border_color=Color(1,.85,.40,.80); hh.set_border_width_all(2); b.add_theme_stylebox_override("hover",hh); b.add_theme_stylebox_override("focus",hh)
 var hp=panel_style(Color(1,.75,.25,.30)); hp.shadow_size=0; hp.border_color=Color(1,.85,.40,.95); hp.set_border_width_all(2); b.add_theme_stylebox_override("pressed",hp)
 b.tooltip_text=name; b.pressed.connect(fn); overlay.add_child(b)
 # Etichetta PICCOLA e leggibile sul palazzo (Salvatore: "troppo grosse,
 # non si capisce un cazzo"): font 15, pillola bassa, sempre dentro lo schermo.
 var vs=get_viewport_rect().size
 var pw=clampf(name.length()*(pill_font*.62)+26,76,170); var pill=Label.new(); pill.text=name; pill.position=Vector2(clampf(rect.position.x+rect.size.x/2-pw/2,4,vs.x-pw-4),clampf(rect.position.y+rect.size.y/2-pill_h/2,4,vs.y-pill_h-4)); pill.size=Vector2(pw,pill_h); pill.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; pill.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; pill.clip_text=true; pill.mouse_filter=Control.MOUSE_FILTER_IGNORE; pill.add_theme_font_size_override("font_size",pill_font); pill.add_theme_color_override("font_color",Color(1,.94,.78)); pill.add_theme_color_override("font_outline_color",Color(0,0,0,.95)); pill.add_theme_constant_override("outline_size",4)
 var ps=panel_style(Color(0,0,0,.66)); ps.set_corner_radius_all(int(pill_h/2)); ps.shadow_size=4; ps.border_color=Color(.85,.66,.28,.9); ps.set_border_width_all(1); pill.add_theme_stylebox_override("normal",ps); overlay.add_child(pill)
 return b
func expedition_macro(): return clampi(int(expedition_state().get("macro",1)),1,3)
func resume_expedition():
 # Fix v91: resume torna alla mappa Lordran reale della spedizione attiva,
 # mai nel dungeon legacy 50 piani. Patto gia' scelto (anche "none") resta.
 if not expedition_active_now(): show_town(); return
 if party.size()!=3: show_town(); return
 if expedition_state().get("pact","")=="": show_pacts(); return
 combat_context="world"; expedition_start_macro=expedition_macro()
 if expedition_start_macro==3: macro3_confirm=false; show_macro3_map()
 elif expedition_start_macro==2: macro2_confirm=false; show_macro2_map()
 else: show_continent_map()
func show_expedition_active_block():
 # Fix v91: niente ridraft silenzioso con spedizione attiva (perdeva oro/
 # Schegge non assicurati). Blocco esplicito, scelta piu' sicura.
 screen="expedition_active"; begin_overlay("res://assets/backgrounds/portal_continents.jpg",.70); play_music("portal")
 var vs=get_viewport_rect().size; var bw=minf(680,vs.x-48); var bx=(vs.x-bw)/2
 overlay_label("SPEDIZIONE GIA' ATTIVA",Vector2(16,60),Vector2(vs.x-32,56),36)
 overlay_label("Hai una spedizione Lordran in corso (Macroarea %d) con %d oro e %d Schegge non assicurati.\nNon puoi iniziare un nuovo draft: perderesti party, patto e bottino non assicurato.\nRiprendi la spedizione, oppure torna a Veyrath ed estrai dal Portale di Lordran per assicurare il bottino."%[expedition_macro(),int(expedition_state().unsecured_gold),int(expedition_state().unsecured_shards)],Vector2(bx,140),Vector2(bw,220),24)
 overlay_button("Riprendi spedizione · Macroarea %d"%expedition_macro(),Vector2(bx,vs.y-220),Vector2(bw,68),resume_expedition,26)
 overlay_button("← Portale",Vector2(bx,vs.y-132),Vector2(bw,62),show_portal_continents,25)
func show_town():
 if state.get("expedition",false) and party.size()==3 and expedition_state().get("pact","")=="": show_pacts(); return
 screen="town"; play_music("veyrath"); ensure_estus()
 if state.get("estus_unlocked",false) and not expedition_active_now() and not river_run_active(): state.estus=state.estus_max # fix v91: niente ricarica gratis a meta' run
 preload_bgs(["res://assets/backgrounds/blacksmith_interior.jpg","res://assets/backgrounds/alloggi_interior.jpg","res://assets/backgrounds/guild_hall_interior.jpg","res://assets/backgrounds/storage_interior.jpg","res://assets/backgrounds/merchant_interior.jpg","res://assets/backgrounds/portal_continents.jpg","res://assets/backgrounds/draft_portal.jpg","res://assets/backgrounds/river_of_life.jpg","res://assets/backgrounds/river_of_life_combat.jpg","res://assets/backgrounds/cave_combat_topdown.jpg","res://assets/backgrounds/castle_combat_topdown.jpg","res://assets/backgrounds/palude_combat_topdown.jpg","res://assets/backgrounds/bridge_combat_topdown.jpg","res://assets/backgrounds/lordran_macro3.jpg"])
 var vs=get_viewport_rect().size; var land=vs.x>=vs.y
 # Veyrath a TUTTO SCHERMO (30 dicembre 2026), niente bande vuote.
 # Immagine citta' 16:9. Landscape (es. 1280x720): cover esatto, riempie
 # tutto, hotspots sulle posizioni reali. Portrait (es. 720x1280): un cover
 # vero mostrerebbe solo la fascia centrale x 34%-66% dell'immagine e
 # taglierebbe fuori Fabbro/Alloggi/Magazzino/Portale/Mercante, quindi
 # l'immagine intera sta a tutta larghezza al centro e lo spazio sopra/sotto
 # e' riempito dalla stessa citta' in cover scurita (estensione sfondo),
 # non da bande nere vuote.
 begin_overlay(city_bg(),.10 if land else .42)
 var img_rect:Rect2
 if land:
  var sc=maxf(vs.x/16.0,vs.y/9.0); var drawn=Vector2(16,9)*sc
  img_rect=Rect2((vs-drawn)/2,drawn)
 else:
  var iw=vs.x; var ih=iw*9.0/16.0
  img_rect=Rect2(Vector2(0,118+maxf(0,(vs.y-118-58-ih)/2)),Vector2(iw,ih))
  var city=TextureRect.new(); city.texture=load(city_bg()); city.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; city.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; city.position=img_rect.position; city.size=img_rect.size; city.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(city)
  var frame=Panel.new(); frame.position=img_rect.position-Vector2(0,3); frame.size=img_rect.size+Vector2(0,6); frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
  var fs=panel_style(Color(0,0,0,0)); fs.shadow_size=0; fs.border_color=Color(.85,.66,.28,.85); fs.set_border_width_all(3); frame.add_theme_stylebox_override("panel",fs); overlay.add_child(frame)
 city_hotspot("Fabbro",img_rect,Rect2(0,.27,.175,.55),show_blacksmith)
 city_hotspot("Alloggi",img_rect,Rect2(.155,.16,.165,.47),enter_lodgings)
 city_hotspot("Guild Hall",img_rect,Rect2(.315,.09,.365,.60),show_guild)
 city_hotspot("Magazzino",img_rect,Rect2(.675,.16,.15,.25),show_storage)
 city_hotspot("Portale",img_rect,Rect2(.705,.40,.12,.31),show_portal)
 city_hotspot("Mercante",img_rect,Rect2(.82,.39,.18,.47),show_merchant)
 var top=Panel.new(); top.position=Vector2.ZERO; top.size=Vector2(vs.x,112); top.mouse_filter=Control.MOUSE_FILTER_IGNORE; top.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(top)
 overlay_label("VEYRATH · Stadio %d"%city_stage(),Vector2(24,6),Vector2(vs.x-370,50),34,HORIZONTAL_ALIGNMENT_LEFT)
 ensure_progression(); ensure_estus(); overlay_label("Account Lv %d/70 · Oro %d · Schegge %d · %s\n%s · %s"%[account_level(),state.gold,state.shards,("Estus %d/%d (cura 75%%, 1 eroe)"%[state.estus,state.estus_max]) if state.get("estus_unlocked",false) else "Estus: non ancora ottenuta",pact_name(),loot_text()],Vector2(24,54),Vector2(vs.x-190,52),17,HORIZONTAL_ALIGNMENT_LEFT)
 ui_icon("yellow_star",Vector2(vs.x-342,10),Vector2(42,42)); overlay_label("%d"%run_yellow(),Vector2(vs.x-296,14),Vector2(52,38),24,HORIZONTAL_ALIGNMENT_LEFT)
 ui_icon("black_star",Vector2(vs.x-242,10),Vector2(42,42)); overlay_label("%d"%int(state.black_stars),Vector2(vs.x-196,14),Vector2(44,38),24,HORIZONTAL_ALIGNMENT_LEFT)
 overlay_button("Menu",Vector2(vs.x-150,22),Vector2(126,68),show_menu,24)
 if state.expedition: overlay_button("Riprendi spedizione · Macroarea %d"%expedition_macro(),Vector2((vs.x-480)/2,120),Vector2(480,60),resume_expedition,24)
 var hint=Panel.new(); hint.position=Vector2(0,vs.y-50); hint.size=Vector2(vs.x,50); hint.mouse_filter=Control.MOUSE_FILTER_IGNORE; hint.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.55))); overlay.add_child(hint)
 overlay_label("Tocca un edificio · dentro trovi gli NPC di Veyrath",Vector2(0,vs.y-46),Vector2(vs.x,42),21)
func building_screen(name,desc,interior=""):
 # Interno dedicato se disponibile; altrimenti placeholder scuro, mai la città dietro.
 if interior!="" and ResourceLoader.exists(interior): begin_overlay(interior,.22)
 else: begin_overlay("",.97)
 play_music("veyrath")
 var vs=get_viewport_rect().size; var pw=minf(760,vs.x-48); var px=(vs.x-pw)/2; var py=maxf(36,vs.y*.52); var ph=minf(520,vs.y-py-28)
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.add_theme_stylebox_override("panel",panel_style(Color(.03,.03,.06,.90))); overlay.add_child(panel)
 overlay_label(name,Vector2(px+24,py+14),Vector2(pw-48,64),40)
 overlay_label(desc,Vector2(px+34,py+84),Vector2(pw-68,150),25)
 return Rect2(px,py,pw,ph)
func building_button(text,rect,slot,fn):
 var bw=minf(500,rect.size.x-72); var b=overlay_button(text,Vector2(rect.position.x+(rect.size.x-bw)/2,rect.position.y+rect.size.y-216+slot*94),Vector2(bw,80),fn,27); return b
func building_back(rect):
 building_button("Indietro",rect,1,show_town)
# NPC di Veyrath: nome/ruolo del Mercante provvisori, in attesa di nome e
# sprite definitivi di Salvatore. Bob, Vehra e Garron sono canonici.
# Il custode del Magazzino e' stato ELIMINATO (30 dicembre 2026): nel
# Magazzino non c'e' nessun NPC, solo le funzioni di deposito.
const VEYRATH_NPCS={
 "bob":{"name":"Bob, il sindaco","sprite":"res://assets/npc/bob_mayor_drunk.png","lines":[
  "Benvenuti a Veyrath. Sono Bob, il sindaco: tengo insieme la città, i registri e, nei giorni buoni, anche le mie ginocchia.",
  "Il mondo è spezzato in otto continenti, ma tranquilli: per ogni continente ho preparato un modulo. Ne mancano solo sette firme.",
  "Se tornate da una spedizione con oro e Schegge, passate dal Portale e mettete tutto al sicuro. Gli eroi morti non compilano ricevute."]},
 # Vehra sta al Portale (spostata dagli Alloggi, 28 dicembre 2026) e spiega
 # rune e Fiume della Vita. Alla prima interazione col Portale parte il suo
 # dialogo canonico completo (VEHRA_PORTAL_FIRST_DIALOGUE, testo esatto di
 # Salvatore); le battute qui sotto sono solo per le chiacchierate successive.
 "vehra":{"name":"Vehra, la più anziana di Veyrath","sprite":"res://assets/npc/vehra_front.png","lines":[
  "Sono Vehra, la più anziana di Veyrath e la moglie di Bob. Ora sto al Portale: da qui cambi continente, vai al Fiume della Vita oppure equipaggi le rune del party.",
  "Le rune potenziano tutto il party, non un solo eroe. Hai 5 slot: in Equipaggia rune tocchi uno slot, poi una runa posseduta. La collezione è di 60 rune: 30 Comuni, 20 Rare e 10 Epiche. Quelle equipaggiate restano attive in combattimento.",
  "Le rune si ottengono solo al Fiume della Vita: 100 piani da scendere, accessibile da subito. Drafti Tank, DPS e Supporto come in spedizione, ma senza Patto col Diavolo, e combatti contro eroi bluastri: sono echi, non i veri eroi.",
  "A fine piano prendi una reliquia temporanea, e puoi averne quante ne vuoi: durano solo nella discesa. Ogni 3 piani droppa una runa. Se perdi, le rune già tue restano tue.",
  "Consiglio da vecchia: prima equipaggia le rune migliori che hai, poi scendi. E se Bob ti chiede dove sono, digli che il Portale non si guarda da solo."]},
 # Garron: alla prima interazione al Fabbro parte il dialogo canonico
 # completo (GARRON_VEYRATH_DIALOGUE, testo esatto di Salvatore); le battute
 # qui sotto sono solo frasi esatte di quel dialogo, per le chiacchierate dopo.
 "garron":{"name":"Garron Ironhand","sprite":"res://assets/npc/garron_ironhand_front.png","lines":[
  "Vuoi potenziare qualcosa o no. Perché io ho lavoro da fare.",
  "Prossimo cliente. O prossima domanda. Scegli tu. Ma scegli in fretta. Il lavoro non aspetta.",
  "Non ho tempo per pensarci. Lavoro."]},
 "mercante":{"name":"Il Mercante","sprite":"","lines":[
  "Pozione Grande: cura il 50% degli HP. Costa 100 oro, ma morire costa molto di più. Ho fatto i conti, e i conti tornano sempre a mio favore.",
  "Non vendo dadi. L'ultima volta un dado ha deciso di vendere me.",
  "Comprate prima di partire. Le pozioni lasciate qui non curano nessuno, anche se ci provano con grande impegno.",
   "Niente dadi unici e niente reliquie permanenti: quelli li strappate ai boss. Io vendo solo modi onesti per non morire. Quasi onesti."]}}
func npc_sprite(path,pos,sz):
 var t=TextureRect.new(); t.texture=load(path); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.position=pos; t.size=sz; t.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(t); return t
func show_veyrath_npc(id,back_fn):
 if id=="garron" and not state.get("garron_veyrath_dialogue_seen",false): show_garron_veyrath_dialogue(0); return
 var npc=VEYRATH_NPCS[id]
 var counts=state.get("npc_talk_counts",{})
 if not counts is Dictionary: counts={}
 var n=int(counts.get(id,0)); counts[id]=n+1; state["npc_talk_counts"]=counts; save_game()
 garron_dialog(npc.name,npc.lines[n%npc.lines.size()],"Indietro",back_fn,npc.sprite)
func npc_talk_button(id,rect,back_fn):
 var npc=VEYRATH_NPCS[id]
 overlay_button("Parla con %s"%npc.name,Vector2(rect.end.x-360,rect.position.y-84),Vector2(360,68),func(): show_veyrath_npc(id,back_fn),24)
const BOB_SAVE_LINES=[
 "Salvato! Ho annotato tutto con scappellamento a destra sul retro della bolletta del gas, come se fosse antani.",
 "Partita al sicuro: ho legato il tuo destino a due bit prematurati con tarapia tapioco, sperando che il criceto nel server non muoia proprio adesso.",
 "Registrato, caro mio! Ai miei tempi si salvava incidendo il codice fiscale sul prosciutto e girando la chiavetta verso la brematurata.",
 "Tutto scritto nel registro parrocchiale della Gilda, con doppia firma del sindaco e sbiriguda a sinistra per sicurezza.",
 "Salvato! Se salta la corrente non è colpa mia, è la supercazzola del portale che ha deciso di andare in pensione anticipata.",
 "Ho memorizzato anche quanti peli hai nel naso, prematurati in formato triangolare come faceva mio cugino in segheria.",
 "Ecco fatto, progresso congelato nel brodo di gallina: se muori tra tre secondi almeno non devi rifare la fila alle poste.",
 "Salvato con successo, o forse ho appena cancellato il catasto di Veyrath; nel dubbio premi di nuovo con lo scappellamento a sinistra.",
 "Tutto archiviato sotto la voce «Gaviscon e altre disgrazie», con timbro a secco del maresciallo e tapioco in sospeso.",
 "Vai tranquillo, figliolo: ho messo i tuoi ricordi nel cassetto delle posate, proprio tra il cavatappi rotto e l'antani della domenica."]
func guild_save():
 save_game(); guild_message=BOB_SAVE_LINES[randi()%BOB_SAVE_LINES.size()]; show_guild()
# Restauro Veyrath: niente pagamento. Ogni grado 2-7 si sblocca completando
# il continente indicato (regola di Salvatore, 28 dicembre 2026).
const RESTORE_GRADES=[
 {"stage":2,"continent":"lordran","name":"Lordran"},
 {"stage":3,"continent":"new_tokyo","name":"New Tokyo"},
 {"stage":4,"continent":"lumiere","name":"Lumière"},
 {"stage":5,"continent":"continent_5","name":"Continente 5"},
 {"stage":6,"continent":"infernum","name":"Infernum"},
 {"stage":7,"continent":"final_continent","name":"Continente finale"}]
func continent_completed(id):
 var done=state.get("continents_completed",{})
 if done is Dictionary and bool(done.get(id,false)): return true
 return bool(state.get(id+"_completed",false))
# New Tokyo si sblocca uccidendo Aurelian, il Papa (boss finale di Lordran,
# regola di Salvatore, 28 dicembre 2026). Il contenuto del continente
# verra' costruito dopo: per ora lo sblocco e' visibile al Portale.
func new_tokyo_unlocked():
 return continent_completed("lordran") or bool(state.get("macro3_cleared",false))
func show_new_tokyo():
 screen="new_tokyo"; clear_screen("III · NEW TOKYO","res://assets/backgrounds/portal_continents.jpg"); play_music("portal")
 label("New Tokyo è sbloccata: Aurelian, il Papa è stato sconfitto e Lordran è completata.\n\nIl continente è in arrivo: mappa, POI e boss li costruiamo adesso. Qui troveremo anche il Mercante da aiutare, che poi si sposterà a Veyrath.")
 button("← Portale",show_portal_continents)
# Estus (regole Salvatore 28 dicembre 2026): cura 75%, ricarica solo a Veyrath.
# Upgrade gratuito dal Fabbro: costa solo 1 Scheggia di Estus, trovata uccidendo
# il boss finale di un continente; massimo 1 upgrade per continente completato.
func ensure_estus():
 # Estus NON si ha dall'inizio: e' un regalo di Garron il fabbro (consegna del
 # martello). Vecchi save con Garron gia' a Veyrath: considerata gia' ricevuta.
 if not state.has("estus_unlocked"): state["estus_unlocked"]=state.get("garron_in_veyrath",false)
 if not state.has("estus_shards"): state["estus_shards"]=0
 if not state.has("estus_upgrades"): state["estus_upgrades"]=maxi(0,int(state.get("estus_max",0))-3)
 if not state.has("estus_shard_sources") or not (state.estus_shard_sources is Dictionary): state["estus_shard_sources"]={}
 if state.get("estus_unlocked",false):
  state["estus_max"]=maxi(3,int(state.get("estus_max",3)))
  if int(state.estus_upgrades)==0 and int(state.estus_max)>3: state["estus_upgrades"]=int(state.estus_max)-3
 else:
  state["estus_max"]=0; state["estus"]=0
 state["estus_shards"]=maxi(0,int(state.estus_shards)); state["estus_upgrades"]=clampi(int(state.estus_upgrades),0,6)
 state["estus"]=clampi(int(state.get("estus",state.estus_max)),0,int(state.estus_max))
func estus_unlocked(): ensure_estus(); return state.get("estus_unlocked",false)
func grant_estus_gift():
 ensure_estus()
 if state.get("estus_unlocked",false): return false
 state["estus_unlocked"]=true; state["estus_max"]=3; state["estus"]=3; return true
func continents_completed_count():
 var n=0
 for g in RESTORE_GRADES: if continent_completed(g.continent): n+=1
 return n
func can_upgrade_estus():
 ensure_estus()
 return state.get("estus_unlocked",false) and int(state.estus_shards)>=1 and int(state.estus_upgrades)<continents_completed_count()
func grant_estus_shard(source_id):
 ensure_estus()
 if bool(state.estus_shard_sources.get(source_id,false)): return ""
 state.estus_shard_sources[source_id]=true; state.estus_shards=int(state.estus_shards)+1
 return "Scheggia di Estus ottenuta! Portala al Fabbro di Veyrath: potenziamento Estus gratuito (+1 carica, massimo 1 per continente completato). Schegge di Estus: %d"%int(state.estus_shards)
func guild_restore():
 show_guild_restore()
func apply_restore(grade):
 var stage=int(grade.stage)
 if stage!=city_stage()+1 or not continent_completed(grade.continent): return
 state["city_stage"]=stage; save_game()
 if stage==2:
  # Dialogo canonico di Salvatore dopo il restauro legato a Lordran.
  # La descrizione scherzosa dell'upgrade non aggiunge elementi reali alla scena.
  show_restore_dialogue("lordran",0); return
 if stage==3:
  # Dialogo canonico di Salvatore dopo il restauro legato a New Tokyo.
  # La descrizione scherzosa dell'upgrade non aggiunge elementi reali alla scena.
  show_restore_dialogue("new_tokyo",0); return
 if stage==4:
  # Dialogo canonico di Salvatore dopo il restauro legato a Lumière.
  # La descrizione scherzosa dell'upgrade non aggiunge elementi reali alla scena.
  show_restore_dialogue("lumiere",0); return
 guild_message="Fatto! Veyrath è salita allo stadio %d su 7. Ho già firmato tre permessi, perso due timbri e brindato una volta sola. Per ora."%stage
 show_guild()
const RESTORE_LORDRAN_DIALOGUE=[
 {"speaker":"Bob","text":"Ah, sei tornato. Hai ucciso il Papa-Re. Ottimo. Ho preparato un modulo per la sua anima. L'hai portata? No? Pazienza, la fattura te la mando lo stesso. In triplice copia.","button":"Chi era il Papa-Re?"},
 {"speaker":"Bob","text":"Un grande uomo. Un uomo di fede. Un uomo che vendeva indulgenze a prezzo fisso, con tre fasce di reddito. Io ero il suo contabile. Tecnicamente sono il contabile di un'anima dannata. Il che mi rende... un commercialista con esperienza.","button":"Continua"},
 {"speaker":"Vehra","text":"Papa-Re! L'ho conosciuto. No, l'ha conosciuto mio cugino. No, mio cugino sono io. Comunque aveva un cappello. Un cappello enorme. E il cappello gli parlava.","button":"Continua"},
 {"speaker":"Bob","text":"Vhera, il cappello non gli parlava.","button":"Continua"},
 {"speaker":"Vehra","text":"Il cappello gli parlava. E lui rispondeva. Una volta ho sentito il cappello dire: 'Distruggi tutto'. E il Papa ha detto: 'Subito, cappello'. E poi ha bruciato un villaggio. Ma era un villaggio brutto. Quindi nessuno si è lamentato.","button":"Continua"},
 {"speaker":"Bob","text":"Vhera. Il Papa-Re aveva un accordo commerciale con entità che non definirei... comuni. Il cappello, tecnicamente, era un dispositivo di comunicazione. Ecco. L'ho detto. Adesso ho bisogno di firmare qualcosa per dimenticarlo.","button":"Con chi aveva un accordo?"},
 {"speaker":"Bob","text":"Con qualcuno che aveva bisogno di un cappello. Non lo so, non era nella mia giurisdizione. Io tenevo i conti. I conti erano in ordine. Il resto... era sopra il mio livello di competenza.","button":"Concludi dialogo"}]
const RESTORE_NEW_TOKYO_DIALOGUE=[
 {"speaker":"Bob","text":"Ah, sei tornato. Hai spento... come si chiamava. La corporazione. Quella con il logo. Il logo con il... vabbè, l'hai spenta. Ottimo. Ho un modulo per le corporazioni estinte. È nuovo. L'ho inventato stamattina.","button":"Cosa voleva la corporazione?"},
 {"speaker":"Bob","text":"Voleva capire la Frattura. Voleva capire i portali. Voleva capire perché il mondo è a pezzi e come rimetterlo insieme. In teoria per salvarlo. In pratica per venderlo a rate.","button":"Continua"},
 {"speaker":"Vehra","text":"Troppe luci. Troppe. Mi fanno male gli occhi. E anche il fegato. Le luci fanno male al fegato, lo dico sempre. Nessuno mi crede.","button":"Continua"},
 {"speaker":"Bob","text":"Vhera, le luci non fanno male al fegato.","button":"Continua"},
 {"speaker":"Vehra","text":"Le luci di Tokyo sì. Una volta ho visto una luce. Mi ha detto di bere. Io ho bevuto. Poi ho visto un'altra luce. Mi ha detto di bere ancora. Poi sono finita in un posto con tante luci e tante persone che ballavano. Non ricordo altro.","button":"Continua"},
 {"speaker":"Bob","text":"Vhera, quella era una festa.","button":"Continua"},
 {"speaker":"Vehra","text":"Era Tokyo. O una festa. O una festa a Tokyo. Comunque il capo della corporazione aveva un occhio solo. E l'altro occhio era un neon. E il neon diceva 'compra'. E io ho comprato. Non ricordo cosa. Ma ho comprato.","button":"Continua"},
 {"speaker":"Bob","text":"La corporazione studiava la Frattura. Aveva trovato un modo per aprire i portali senza chiave. Il che è tecnicamente possibile. Tecnicamente pericoloso. Tecnicamente... ecco perché il mondo è a pezzi. Qualcuno ha aperto un portale e non l'ha chiuso.","button":"Chi ha aperto il portale?"},
 {"speaker":"Bob","text":"Non lo so. Ma il cappello del Papa-Re lo sapeva. E il capo della corporazione lo sapeva. E io ho un modulo per le cose che non so. Lo compilo. È catartico.","button":"Concludi dialogo"}]
const RESTORE_LUMIERE_DIALOGUE=[
 {"speaker":"Bob","text":"Ah, sei tornato. Hai... come si dice... hai tagliato la testa al problema. Ottimo. Ho un modulo per le teste tagliate. È in francese. Non lo capisco. Ma ce l'ho.","button":"Cosa è successo a Lumière?"},
 {"speaker":"Bob","text":"Rivoluzione. Aristocratici contro popolo. Popolo contro aristocratici. Aristocratici contro aristocratici. Popolo contro popolo. Un gran casino. Ma il vero affare era sotto. Gli aristocratici sapevano qualcosa. Qualcosa di grosso. E hanno provato a fermarlo con... con una ghigliottina.","button":"Continua"},
 {"speaker":"Vehra","text":"Ah, la mia vecchia amica! No, non era mia amica. Era mia zia. No, mia zia era la ghigliottina. O era la fornaia? Comunque tagliava bene. Tagliava tutto bene. Teste, pane, formaggio. Una volta ha tagliato un uomo. L'uomo era mio marito. O era il mio pane. Non ricordo.","button":"Continua"},
 {"speaker":"Bob","text":"Vhera, la ghigliottina non tagliava il pane.","button":"Continua"},
 {"speaker":"Vehra","text":"La ghigliottina tagliava tutto. E poi gli aristocratici dicevano: 'Tagliamo le teste per salvarlo'. 'Lui' chi? Boh. Ma lo dicevano. E ridevano. E bevevano. E poi tagliavano.","button":"Continua"},
 {"speaker":"Bob","text":"Gli aristocratici di Lumière avevano scoperto un rituale. Un rituale per... sigillare qualcosa. Qualcuno. Non so chi. Ma il rituale richiedeva sangue nobile. Ecco perché tagliavano le teste. Non era una rivoluzione. Era una... una pratica burocratica. Con il sangue. Io ho un modulo per i rituali di sangue. È in tre lingue. Tutte morte.","button":"Cosa sigillavano?"},
 {"speaker":"Bob","text":"Qualcosa che era già sigillato. Il rituale ha funzionato. In parte. Ha sigillato la cosa sbagliata. O ha aperto la cosa giusta. Non lo so. Ho un modulo per le cose sbagliate. E uno per le cose giuste. E uno per le cose che non so. Li compilo tutti. È il mio lavoro.","button":"Concludi dialogo"}]
func show_restore_dialogue(id,step):
 restore_dialogue_id=id
 var dialogue=RESTORE_LUMIERE_DIALOGUE if id=="lumiere" else (RESTORE_NEW_TOKYO_DIALOGUE if id=="new_tokyo" else RESTORE_LORDRAN_DIALOGUE)
 restore_dialogue_step=clampi(step,0,dialogue.size()-1); screen="restore_dialogue"; begin_overlay("res://assets/backgrounds/guild_hall_interior.jpg",.28); play_music("veyrath")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 var line=dialogue[restore_dialogue_step]
 # Bob davanti agli interni della Guild Hall; Vehra arriva di lato dalla sua prima battuta.
 var bh=vs.y*(.68 if land else .58); var bw2=bh*.50
 if restore_dialogue_step<2:
  npc_sprite("res://assets/npc/bob_mayor_drunk.png",Vector2((vs.x-bw2)/2,4),Vector2(bw2,bh))
 else:
  var gap=minf(70,vs.x*.06); var pair_w=bw2*2+gap; var start_x=(vs.x-pair_w)/2
  npc_sprite("res://assets/npc/bob_mayor_drunk.png",Vector2(start_x,4),Vector2(bw2,bh))
  npc_sprite("res://assets/npc/vehra_front.png",Vector2(start_x+bw2+gap,4),Vector2(bw2,bh))
 var pw=minf(920,vs.x-32); var ph=minf(390 if land else 470,vs.y*.46); var px=(vs.x-pw)/2; var py=vs.y-ph-18
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.96))); overlay.add_child(panel)
 overlay_label(line.speaker,Vector2(px+28,py+14),Vector2(pw-56,52),32,HORIZONTAL_ALIGNMENT_LEFT)
 var body=overlay_label(line.text,Vector2(px+28,py+72),Vector2(pw-56,ph-168),24 if land else 25,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var last=restore_dialogue_step>=dialogue.size()-1
 var next_fn=func():
  if last:
   state["restore_"+restore_dialogue_id+"_dialogue_seen"]=true; guild_message=""; save_game(); show_guild()
  else: show_restore_dialogue(restore_dialogue_id,restore_dialogue_step+1)
 overlay_button(line.button,Vector2(px+28,py+ph-88),Vector2(pw-56,68),next_fn,27)
func show_guild_restore():
 screen="guild_restore"; begin_overlay("res://assets/backgrounds/guild_hall_interior.jpg",.35); play_music("veyrath")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 var pw=minf(860,vs.x-32); var ph=minf(vs.y-32,760 if land else 900); var px=(vs.x-pw)/2; var py=(vs.y-ph)/2
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.96))); overlay.add_child(panel)
 overlay_label("Restaura Veyrath · stadio attuale %d/7"%city_stage(),Vector2(px+28,py+14),Vector2(pw-56,52),30,HORIZONTAL_ALIGNMENT_LEFT)
 overlay_label("Il restauro non si paga: ogni grado si sblocca completando il continente indicato.",Vector2(px+28,py+68),Vector2(pw-56,58),22,HORIZONTAL_ALIGNMENT_LEFT)
 var top=py+132; var avail=ph-132-92; var rh=avail/6.0
 for i in RESTORE_GRADES.size():
  var grade=RESTORE_GRADES[i]; var stage=int(grade.stage); var y=top+i*rh
  var status=""; var enabled=false
  if city_stage()>=stage: status="✓ Completato"
  elif stage>city_stage()+1: status="🔒 Prima raggiungi il grado %d"%(stage-1)
  elif continent_completed(grade.continent): status="Sbloccato — tocca per restaurare"; enabled=true
  else: status="🔒 Completa %s"%grade.name
  var b=overlay_button("Grado %d · %s\n%s"%[stage,grade.name,status],Vector2(px+28,y+4),Vector2(pw-56,rh-8),func(): apply_restore(grade),24)
  b.disabled=not enabled
 overlay_button("Indietro",Vector2(px+28,py+ph-80),Vector2(pw-56,64),show_guild,25)
func show_guild():
 if city_stage()>=2 and not bool(state.get("restore_lordran_dialogue_seen",false)):
  show_restore_dialogue("lordran",0); return
 if city_stage()>=3 and not bool(state.get("restore_new_tokyo_dialogue_seen",false)):
  show_restore_dialogue("new_tokyo",0); return
 if city_stage()>=4 and not bool(state.get("restore_lumiere_dialogue_seen",false)):
  show_restore_dialogue("lumiere",0); return
 screen="guild"; begin_overlay("res://assets/backgrounds/guild_hall_interior.jpg",.22); play_music("veyrath")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 # Bob grande davanti agli interni della Guild Hall, pannello in basso.
 var bh=vs.y*(.56 if land else .56); var bw2=bh*.52
 npc_sprite("res://assets/npc/bob_mayor_drunk.png",Vector2((vs.x-bw2)/2,4),Vector2(bw2,bh))
 var pw=minf(920,vs.x-32); var ph=minf(500 if land else 520,vs.y*(.58 if land else .48)); var px=(vs.x-pw)/2; var py=vs.y-ph-16
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.94))); overlay.add_child(panel)
 overlay_label("Guild Hall · Veyrath stadio %d/7"%city_stage(),Vector2(px+28,py+12),Vector2(pw-56,50),31,HORIZONTAL_ALIGNMENT_LEFT)
 var msg=guild_message if guild_message!="" else "Bob, il sindaco, ti guarda da sopra la bottiglia. Puoi restaurare Veyrath oppure salvare la partita: in entrambi i casi firmerà qualcosa, probabilmente nel posto sbagliato."
 var body=overlay_label(msg,Vector2(px+28,py+66),Vector2(pw-56,ph-262),24 if land else 25,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var bw3=(pw-72)/2
 var restore_btn=overlay_button("Restaura Veyrath",Vector2(px+28,py+ph-184),Vector2(bw3,76),guild_restore,26)
 overlay_button("Salva partita",Vector2(px+44+bw3,py+ph-184),Vector2(bw3,76),guild_save,26)
 overlay_button("Indietro",Vector2(px+28,py+ph-92),Vector2(pw-56,68),func(): guild_message=""; show_town(),25)
func garron_sprite(pos,sz):
 var t=TextureRect.new(); t.texture=load("res://assets/npc/garron_ironhand_front.png"); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.position=pos; t.size=sz; t.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(t); return t
func garron_dialog(title_text,body,btn_text,fn,sprite="res://assets/npc/garron_ironhand_front.png",item_icon=""):
 var vs=get_viewport_rect().size
 var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(dim)
 var dw=minf(860,vs.x-32); var dh=minf(600,vs.y-64); var dp=Vector2((vs.x-dw)/2,(vs.y-dh)/2)
 var dlg=Panel.new(); dlg.position=dp; dlg.size=Vector2(dw,dh); dlg.mouse_filter=Control.MOUSE_FILTER_STOP; dlg.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.97))); overlay.add_child(dlg)
 var sw=dw*.30 if sprite!="" else 0.0; var tx=dp.x+sw+36; var tw=dw-sw-64
 if sprite!="":
  var st=TextureRect.new(); st.texture=load(sprite); st.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; st.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; st.position=dp+Vector2(16,24); st.size=Vector2(sw,dh-120); st.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(st)
 overlay_label(title_text,Vector2(tx,dp.y+20),Vector2(tw-84,60),32,HORIZONTAL_ALIGNMENT_LEFT)
 if item_icon!="": ui_icon(item_icon,dp+Vector2(dw-96,14),Vector2(80,80))
 overlay_label(body,Vector2(tx,dp.y+88),Vector2(tw,dh-208),24,HORIZONTAL_ALIGNMENT_LEFT)
 overlay_button(btn_text,Vector2(tx,dp.y+dh-104),Vector2(tw,72),fn,27)
func npc_choice_dialog(title_text,body,has_item,yes_fn,sprite="res://assets/npc/garron_ironhand_front.png",item_icon=""):
 var vs=get_viewport_rect().size
 var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(dim)
 var dw=minf(860,vs.x-32); var dh=minf(560,vs.y-64); var dp=Vector2((vs.x-dw)/2,(vs.y-dh)/2)
 var dlg=Panel.new(); dlg.position=dp; dlg.size=Vector2(dw,dh); dlg.mouse_filter=Control.MOUSE_FILTER_STOP; dlg.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.97))); overlay.add_child(dlg)
 var sw=dw*.30; var tx=dp.x+sw+36; var tw=dw-sw-64
 var st=TextureRect.new(); st.texture=load(sprite); st.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; st.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; st.position=dp+Vector2(16,24); st.size=Vector2(sw,dh-120); st.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(st)
 overlay_label(title_text,Vector2(tx,dp.y+20),Vector2(tw-84,60),32,HORIZONTAL_ALIGNMENT_LEFT)
 if item_icon!="": ui_icon(item_icon,dp+Vector2(dw-96,14),Vector2(80,80),Color.WHITE if has_item else Color(1,1,1,.4))
 overlay_label(body,Vector2(tx,dp.y+88),Vector2(tw,dh-208),26,HORIZONTAL_ALIGNMENT_LEFT)
 var bw=(tw-16)/2
 var yes=overlay_button("Sì" if has_item else "Sì\n(oggetto non disponibile)",Vector2(tx,dp.y+dh-104),Vector2(bw,72),yes_fn,22 if not has_item else 27)
 yes.disabled=not has_item
 overlay_button("No",Vector2(tx+bw+16,dp.y+dh-104),Vector2(bw,72),show_village,27)
# Dialogo Garron primo incontro (Salvatore 29 dicembre 2026), accorciato
# del ~25% il 30 dicembre 2026 su sua delega ("decide Muse cosa tenere").
# Pagine, domande-pulsante e informazioni essenziali invariati.
const GARRON_FIRST_DIALOGUE=[
 {"text":"[NARRAZIONE]\nVillaggio di Lordran. Davanti a una fucina spenta e devastata: mattoni rotti, incudine capovolta, carbone sparso. Garron Ironhand guarda il disastro, pipa spenta in bocca, grembiule nero pulito in contrasto con la cenere. Non si volta subito quando ti avvicini.]","button":"Continua"},
 {"text":"GARRON:\n\"Non ho niente da vendere. La bottega è chiusa. Come vedi.\"\n\n[Pausa. Si volta lentamente: occhi di chi non dorme da giorni.]\n\n\"Garron Ironhand, fabbro di questo villaggio. O lo ero, fino a tre giorni fa.\"","button":"Continua"},
 {"text":"[Indica la forgia con un cenno del capo; la mano resta sulla cintura.]\n\n\"Questa era la mia forgia. L'ho costruita quarant'anni fa, mattone per mattone: condotto del soffio, rivestimento, incudine, tutto. Ci ho forgiato le armi di tre generazioni: cavalieri, contadini, guardie. Tutti.\"","button":"Continua"},
 {"text":"[Toglie la pipa, la guarda, la rimette in bocca senza accenderla.]\n\n\"Tre giorni fa i cavalieri del Castello sono venuti a 'ispezionare'. Non so cosa cercassero. Hanno preso il mio martello dall'incudine e distrutto la forgia. A calci. Metodicamente, come un lavoro.\"","button":"Continua"},
 {"text":"[Pausa più lunga. Il vento muove la cenere.]\n\n\"Poi sono andati nella Caverna, con il mio martello, e ci sono ancora. Non so perché: so che è là dentro, loro sono là dentro, e io sono qui, senza niente.\"","button":"Continua"},
 {"text":"[Guarda il giocatore, voce piatta, senza autocommiserazione.]\n\n\"Non ti chiedo niente: ti spiego perché non posso aiutarti. Cerchi un'arma? Vai al Castello: hanno armi e il mio martello, ma non danno niente a nessuno. Prendono: è quello che fanno.\"","button":"Perché non vai tu nella Caverna?"},
 {"text":"GARRON:\n\"Perché sono un fabbro, non un guerriero. Niente armatura, niente spada, nemmeno il martello, per difendermi. E nella Caverna ci sono le creature, e le creature non ragionano: i cavalieri hanno un motivo, per quanto idiota; le creature uccidono perché esistono.\"","button":"Cosa farai adesso?"},
 {"text":"GARRON:\n\"Me ne vado. Senza forgia non sono un fabbro: sono un uomo con un grembiule, e in un villaggio di contadini è un peso.\"\n\n[Pausa.]\n\n\"A Veyrath la Gilda cerca un fabbro vero, non un ciarlatano. Ho quarant'anni di lavoro: posso potenziare fiale e dadi. Non è una scelta, è l'unica cosa che mi resta. Non so nemmeno come sia, Veyrath.\"","button":"Continua"},
 {"text":"[Si sistema il grembiule.]\n\n\"Se trovi il mio martello nella Caverna, portamelo: non è una richiesta, è un favore. Ti darò quello che posso: una fiala di Estus. Funziona, ed è l'unica cosa di valore che mi resta. Riportamelo, ed è tua.\"","button":"Continua"},
 {"text":"[Si volta di nuovo verso la forgia.]\n\n\"Se non lo trovi, pazienza: me ne vado lo stesso. Ma con il martello è meglio. Per tutti.\"\n\n[Non aggiunge altro: resta a guardare la forgia.]","button":"Concludi dialogo"}]
func show_garron_welcome(step=0):
 garron_first_step=clampi(step,0,GARRON_FIRST_DIALOGUE.size()-1); screen="garron_first_dialogue"; begin_overlay("res://assets/backgrounds/village_blacksmith_interior.jpg",.30); play_music("lordran")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 # Garron grande davanti alla forgia del Villaggio, pannello dialogo in basso.
 var bh=vs.y*(.58 if land else .50); var bw2=bh*.66
 npc_sprite("res://assets/npc/garron_ironhand_front.png",Vector2((vs.x-bw2)/2,4),Vector2(bw2,bh))
 var pw=minf(920,vs.x-32); var ph=minf(520 if land else 600,vs.y*(.64 if land else .50)); var px=(vs.x-pw)/2; var py=vs.y-ph-18
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.96))); overlay.add_child(panel)
 overlay_label("Garron Ironhand",Vector2(px+28,py+14),Vector2(pw-140,52),32,HORIZONTAL_ALIGNMENT_LEFT)
 ui_icon("hammer",Vector2(px+pw-96,py+10),Vector2(72,72),Color.WHITE if state.get("hammer_found",false) else Color(1,1,1,.4))
 var line=GARRON_FIRST_DIALOGUE[garron_first_step]
 var body=overlay_label(line.text,Vector2(px+28,py+72),Vector2(pw-56,ph-168),23 if land else 24,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var last=garron_first_step>=GARRON_FIRST_DIALOGUE.size()-1
 var next_fn=func():
  if last:
   state.garron_met=true; state["garron_first_dialogue_seen"]=true; save_game(); show_village()
  else: show_garron_welcome(garron_first_step+1)
 overlay_button(line.button,Vector2(px+28,py+ph-88),Vector2(pw-56,68),next_fn,27)
# Consegna martello (Salvatore 29 dicembre 2026) accorciata del ~25% il
# 30 dicembre su sua delega; ricompensa Estus +25 XP invariata.
# Dialogo Garron a Veyrath: testo ESATTO; pagine "gabbia di matti" sostituite
# il 30 dicembre 2026 con la versione tagliata da Salvatore (15 -> 13 pagine;
# "Sei. Io." segue "Tre" di proposito, non rinumerare).
# A Veyrath le tre domande del giocatore sono i pulsanti delle risposte.
# Discrepanza nota, NON risolta qui: nei dialoghi Garron dice che se ne va
# anche senza martello, ma la meccanica lo sposta a Veyrath (e regala
# l'Estus) solo alla consegna del martello. Decisione di Salvatore.
const GARRON_HAMMER_DIALOGUE=[
 {"text":"[NARRAZIONE]\nGarron vede il martello. Non dice niente, non si muove: lo guarda per cinque secondi buoni. Poi lo prende, lo soppesa, lo pulisce col panno alla cintura e lo guarda di nuovo.]","button":"Continua"},
 {"text":"GARRON:\n\"Questo è il mio martello.\"\n\n[Pausa. Lo rigira, trova il graffio sul manico.]\n\n\"L'ho fatto io da giovane, per sbaglio, con un chiodo. Avevo vent'anni: ho imparato, ma il graffio è rimasto. È la prova che è mio, che è sempre stato mio.\"","button":"Continua"},
 {"text":"[Alza lo sguardo: non sorride, ma qualcosa si allenta.]\n\n\"Grazie.\"\n\n[Pausa. Poi riprende, tono pratico.]\n\n\"Come promesso: l'Estus.\"","button":"Continua"},
 {"text":"[Porge la fiala con entrambe le mani.]\n\n\"Una fiala: cura le ferite. Non so come funzioni, nessuno lo sa, ma funziona. Era l'unica cosa di valore che avevo; ora è tua. Non è un regalo, è un pagamento: un favore si paga.\"","button":"Continua"},
 {"text":"[Si guarda intorno.]\n\n\"Me ne vado oggi stesso, ho già preparato le cose. Ho poco: martello, grembiule, pochi attrezzi. Il resto l'hanno distrutto loro.\"","button":"Continua"},
 {"text":"[Guarda il giocatore dritto negli occhi.]\n\n\"Veyrath, la Gilda: cercano un fabbro, e io sono un fabbro, il migliore di questo villaggio. Che non ha più bisogno di me: non ha più una forgia.\"","button":"Continua"},
 {"text":"[Pausa.]\n\n\"Se passi da Veyrath, cercami: avrò aperto bottega. Non so dove o come, ma l'avrò aperta: è quello che faccio.\"","button":"Continua"},
 {"text":"[Si sistema il martello alla cintura, lento e deliberato.]\n\n\"Grazie: per il martello, e per essere entrato nella Caverna. Non voglio sapere cosa ci hai trovato: ci sei entrato e ne sei uscito col mio martello. Basta.\"","button":"Continua"},
 {"text":"[Si incammina verso l'uscita del villaggio, senza voltarsi indietro.]","button":"Concludi · Estus 3 cariche: cura 75% di 1 eroe, anche rianimando · +25 XP"}]
const GARRON_VEYRATH_DIALOGUE=[
 {"text":"[NARRAZIONE]\nVeyrath. La bottega del Fabbro è aperta. Garron è al lavoro. Il martello è al suo posto. L'incudine è pulita. Ogni cosa è al suo posto. La forgia qui è nuova, o quasi. Garron l'ha rimessa in piedi da solo. Lavora senza sosta. Non alza lo sguardo quando il giocatore entra.]","button":"Continua"},
 {"text":"GARRON:\n\"Un momento.\"\n\n[Continua a lavorare. Colpi ritmici. Poi si ferma. Posa il martello. Si pulisce le mani sul grembiule. Si volta.]\n\n\"Ah. Sei tu. Bene. La bottega è aperta. Il martello è qui. L'incudine è qui. Io sono qui. Tutto è dove deve essere. È una sensazione strana. Non ci sono abituato.\"","button":"Continua"},
 {"text":"[Pausa. Si avvicina al banco di lavoro.]\n\n\"Posso potenziarti l'Estus. Posso potenziarti i dadi. Non chiedermi come si potenzia un dado. Non lo so. So che funziona. Lo faccio. Funziona. È il mio mestiere. Non discuto il mestiere. Lo pratico.\"","button":"Come funziona il Fabbro?"},
 {"text":"GARRON:\n\"Mi porti l'Estus, io lo potenzio. Mi porti i dadi, io li potenzio. Mi porti i materiali, io li uso. È un rapporto semplice. Di lavoro. Come dovrebbe essere. Non serve altro.\"","button":"Cosa pensi di Veyrath?"},
 {"text":"GARRON:\n\"Non ho tempo per pensarci. Lavoro.\"\n\n[Pausa. Poi, più lentamente, come se stesse scegliendo le parole:]\n\n\"Ma se proprio vuoi saperlo. Te lo dico. Una volta. Poi non me lo chiedere più.\"","button":"Continua"},
 {"text":"[Pausa. Posa il martello sull'incudine. Si asciuga le mani. Guarda il giocatore.]\n\n\"Veyrath è una gabbia di matti. Non è un'offesa. È una descrizione. Ho visto cose, qui, che non augurerei a nessuno. Te ne racconto alcune. Perché tu possa capire dove sei finito.\"","button":"Continua"},
 {"text":"[Alza un dito. Gesto lento, senza teatralità.]\n\n\"Uno. Il sindaco. Bob. Beve. Non beve come beve un uomo. Beve come beve un mondo. L'ho visto firmare un modulo con una tazza in mano. Il modulo era bagnato. La firma era illeggibile. Lui ha detto che andava bene. Non andava bene. Ho controllato. Non andava bene. Non ho detto niente. Non è compito mio.\"","button":"Continua"},
 {"text":"[Secondo dito.]\n\n\"Due. Sua moglie. Vhera. La vecchia. Non ricordo cosa fa. Non ricordo cosa dice. Non ricordo nemmeno perché continui a girare per Veyrath. L'ultima volta che è entrata qui mi ha chiesto se fossi sposato. Ho detto di no. Mi ha chiesto perché. Ho detto che lavoravo. Mi ha risposto che anche suo marito lavorava. Non sapevo cosa rispondere. Non volevo saperlo.\"","button":"Continua"},
 {"text":"[Terzo dito.]\n\n\"Tre. Il portale. Nessuno sa esattamente dove porti. Nessuno sa cosa ci sia dall'altra parte. Eppure continuano a entrarci. Ho chiesto a uno cosa avesse trovato. Mi ha risposto che aveva visto cose indicibili. Gli ho chiesto di descriverle. Ha detto che non poteva. Gli ho chiesto se almeno avesse recuperato qualcosa. Mi ha mostrato una patata. Una patata. Ha rischiato la vita per una patata. Non l'ho comprata.\"","button":"Continua"},
 {"text":"[Abbassa la mano. Pausa.]\n\n\"Sei. Io. Sono l'unico qui che non ha bisogno di uno psicologo. E questo, in un posto come questo, è una malattia. Perché se sei l'unico sano in una gabbia di matti, il problema non sono i matti. Il problema sei tu. Che ci sei rimasto. O che ci sei finito. Non sono rimasto. Sono finito. C'è una differenza. Ricordatelo.\"","button":"Continua"},
 {"text":"[Pausa. Prende il martello. Torna all'incudine.]\n\n\"Ho detto tutto. Non aggiungo altro. Vuoi potenziare qualcosa o no. Perché io ho lavoro da fare.\"","button":"Perché sei rimasto?"},
 {"text":"GARRON:\n\"Non sono rimasto. Sono finito. I cavalieri mi hanno rotto la forgia a Lordran. Mi hanno lasciato senza niente. Sono venuto qui perché non avevo alternative. E perché qualcuno deve pur fare le cose serie, in questo posto. Se crolla Veyrath, crolla tutto il resto. E io non voglio che crolli niente. Ho una dignità. Poca. Ma ce l'ho. E ho un martello. Che è più di quanto abbiano i cavalieri.\"","button":"Continua"},
 {"text":"[Pausa. Colpisce l'incudine. Il suono riempie la bottega. Poi si ferma.]\n\n\"Prossimo cliente. O prossima domanda. Scegli tu. Ma scegli in fretta. Il lavoro non aspetta.\"","button":"Concludi dialogo"}]
func garron_paged_dialogue(page_text,bg,music_name,btn_text,next_fn,btn_font=27,btn_h=68):
 begin_overlay(bg,.30); play_music(music_name)
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 # Garron grande, pannello dialogo in basso: stesso stile del primo incontro.
 var bh=vs.y*(.58 if land else .50); var bw2=bh*.66
 npc_sprite("res://assets/npc/garron_ironhand_front.png",Vector2((vs.x-bw2)/2,4),Vector2(bw2,bh))
 var pw=minf(920,vs.x-32); var ph=minf(520 if land else 600,vs.y*(.64 if land else .50)); var px=(vs.x-pw)/2; var py=vs.y-ph-18
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.96))); overlay.add_child(panel)
 overlay_label("Garron Ironhand",Vector2(px+28,py+14),Vector2(pw-140,52),32,HORIZONTAL_ALIGNMENT_LEFT)
 ui_icon("hammer",Vector2(px+pw-96,py+10),Vector2(72,72))
 var body=overlay_label(page_text,Vector2(px+28,py+72),Vector2(pw-56,ph-100-btn_h),23 if land else 24,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 overlay_button(btn_text,Vector2(px+28,py+ph-btn_h-18),Vector2(pw-56,btn_h),next_fn,btn_font)
func show_garron_hammer_dialogue(step=0):
 if state.get("garron_in_veyrath",false): show_village(); return
 garron_hammer_step=clampi(step,0,GARRON_HAMMER_DIALOGUE.size()-1); screen="garron_hammer_dialogue"
 var page=GARRON_HAMMER_DIALOGUE[garron_hammer_step]
 var last=garron_hammer_step>=GARRON_HAMMER_DIALOGUE.size()-1
 var next_fn=func():
  if last:
   if not state.get("garron_in_veyrath",false):
    grant_estus_gift(); state.garron_in_veyrath=true; gain_account_xp(25,"quest: martello di Garron"); save_game()
   show_village()
  else: show_garron_hammer_dialogue(garron_hammer_step+1)
 garron_paged_dialogue(page.text,"res://assets/backgrounds/village_blacksmith_interior.jpg","lordran",page.button,next_fn,22 if last else 27,96 if last else 68)
func show_garron_veyrath_dialogue(step=0):
 garron_veyrath_step=clampi(step,0,GARRON_VEYRATH_DIALOGUE.size()-1); screen="garron_veyrath_dialogue"
 var page=GARRON_VEYRATH_DIALOGUE[garron_veyrath_step]
 var last=garron_veyrath_step>=GARRON_VEYRATH_DIALOGUE.size()-1
 var next_fn=func():
  if last:
   state["garron_veyrath_dialogue_seen"]=true; save_game(); show_blacksmith()
  else: show_garron_veyrath_dialogue(garron_veyrath_step+1)
 garron_paged_dialogue(page.text,"res://assets/backgrounds/blacksmith_interior.jpg","veyrath",page.button,next_fn)
func show_garron_talk():
 npc_choice_dialog("Garron Ironhand","Allora? Hai trovato il mio martello?",state.get("hammer_found",false) and not state.get("garron_in_veyrath",false),func(): show_garron_hammer_dialogue(0),"res://assets/npc/garron_ironhand_front.png","hammer")
# Dialoghi famiglia/bambina (JSON di Salvatore, 29 dicembre 2026),
# accorciati del ~25% il 30 dicembre 2026 su sua delega. Tono SERIO ed
# esplicito mantenuto ("voglio questo peso"); scelte, azioni, flag e
# ricompensa +15 XP invariati.
const FAMILY_DIALOGUES={
 "madre_first_meeting":{"lines":[{"speaker":"Madre","text":"Benvenuto. Perdonate la casa: non ci è rimasto quasi nulla."}, {"speaker":"Madre","text":"Mio marito è stato ucciso dai cavalieri del Papa, poco fa, non molto tempo fa. Da allora siamo rimasti solo noi tre."}, {"speaker":"Madre","text":"Mio figlio è muto da quel giorno. Non per paura, per scelta: le parole non servono, ha deciso. Forse ha ragione."}, {"speaker":"Madre","text":"Non so perché siete qui. Cercate qualcosa? Non c'è. Informazioni, posso darvele. Niente di valore: solo loro, e non si toccano."}],
  "choices":[{"text":"Cosa è successo esattamente?","next":"madre_what_happened"},{"text":"Posso parlare con la bambina?","next":"madre_allow_daughter"},{"text":"Non vi disturbo oltre.","next":"END"}]},
 "madre_what_happened":{"lines":[{"speaker":"Madre","text":"I cavalieri sono passati per il villaggio: cercavano qualcosa. Hanno preso mio marito: doveva 'rispondere'. Lui non sapeva niente, era un contadino."}, {"speaker":"Madre","text":"Non l'ho più rivisto. Mi hanno detto che è morto, non dove, non come. Non me l'hanno lasciato seppellire: nessuna tomba, niente."}, {"speaker":"Madre","text":"Se avete altro da chiedere, chiedete. Ma non a lei, non alla bambina. Non oggi."}],
  "next":"madre_first_meeting"},
 "madre_allow_daughter":{"lines":[{"speaker":"Madre","text":"Parlate piano e ascoltatela. Se vi chiede qualcosa, non promettete se non potete mantenere: qui le promesse non si mantengono più."}],
  "next":"bambina_first_meeting"},
 "bambina_first_meeting":{"lines":[{"speaker":"Bambina","text":"I cavalieri sono passati da poco: hanno ucciso papà e mi hanno rubato l'orso di pezza."}, {"speaker":"Bambina","text":"Se lo trovate, riportatemelo. Un mostro enorme nella Palude ha inghiottito le cose dei cavalieri: l'orso era tra quelle, credo."}, {"speaker":"Bambina","text":"Era l'unica cosa che mi faceva dormire tranquilla. Senza, la notte non chiudo gli occhi: quando li chiudo vedo delle cose."}, {"speaker":"Bambina","text":"Per favore, riportatemelo. Non ho altro da chiedervi né da dare in cambio, ma vi sarò grata. Per sempre."}],
  "choices":[{"text":"Lo troverò.","next":"accept_quest"},{"text":"Non prometto niente.","next":"no_promise"}]},
 "accept_quest":{"lines":[{"speaker":"Bambina","text":"Grazie. Non dimenticherò: non dimentico mai."}],"action":"start_quest_bear","next":"END"},
 "no_promise":{"lines":[{"speaker":"Bambina","text":"Va bene. Grazie lo stesso: è più di quanto facciano gli altri."}],"next":"END"},
 "bambina_return_empty":{"lines":[{"speaker":"Bambina","text":"Allora? Hai trovato il mio orsacchiotto?"}, {"speaker":"Bambina","text":"Non importa: ci avete provato. È più di quanto abbiano fatto gli altri."}],
  "next":"END"},
 "bambina_delivery":{"lines":[{"speaker":"Bambina","text":"Il mio orsetto... grazie. Grazie davvero."}, {"speaker":"Bambina","text":"Uno dei cavalieri me l'aveva preso, prima di portarmelo via. Prima di andarsene."}, {"speaker":"Bambina","text":"Mi ha fatto del male, come fanno solo i cattivi. Mi ha toccata dove non si tocca. L'ho detto solo a mamma: a papà non ho fatto in tempo."}, {"speaker":"Bambina","text":"Da allora vedo la sua faccia quando chiudo gli occhi, e anche da sveglia. La vedo sempre. Ma ora ho il mio orso: quando lo stringo, la faccia si allontana un po'. Non sparisce, ma si allontana."}, {"speaker":"Bambina","text":"Ora potrò stringerlo di nuovo. E forse stanotte riuscirò a dormire. Forse."}, {"speaker":"Madre","text":"Grazie. Non so cos'altro dirvi. Grazie."}, {"speaker":"Madre","text":"Se passate di nuovo da qui, la porta è aperta. Non abbiamo molto, ma è aperta."}],
  "action":"complete_quest_bear","next":"END"},
 "madre_post_quest":{"lines":[{"speaker":"Madre","text":"Sta dormendo: è la prima volta da settimane. Per l'orso, per voi, o perché qualcuno ha fatto qualcosa di buono: non so. Dorme, basta."}, {"speaker":"Madre","text":"I cavalieri torneranno, lo so, non so quando. Prendono sempre: è quello che fanno. E io non potrò fermarli, non ho niente per fermarli."}, {"speaker":"Madre","text":"Ma voi sì, voi avete qualcosa. Non so cosa, non so chi siete, ma vi ho visto tornare dalla Palude con l'orso di mia figlia. Mi basta per credervi."}, {"speaker":"Madre","text":"Se torneranno e sarete qui, non vi chiedo di combattere. Ma forse non torneranno, o andrà diversamente. Siete qui: per oggi basta."}],
  "next":"END"}}
func family_dialogue_end(id):
 village_prompt_suppress="casa"
 if id in ["accept_quest","no_promise"]:
  state.family_met=true; state.teddy_asked=true; save_game(); show_village_interior()
 elif id=="bambina_delivery":
  if not state.get("teddy_returned",false):
   state.teddy_returned=true; gain_account_xp(15,"miniquest: orsetto di pezza")
  save_game(); show_village()
 elif id=="madre_first_meeting":
  # "Non vi disturbo oltre": la famiglia è incontrata, la bambina resta da sentire.
  state.family_met=true; save_game(); show_village_interior()
 else: show_village_interior()
func show_family_dialogue(id,step=0):
 if not FAMILY_DIALOGUES.has(id): show_village_interior(); return
 family_dialogue_id=id; var entry=FAMILY_DIALOGUES[id]
 family_dialogue_step=clampi(step,0,entry.lines.size()-1); screen="family_dialogue"
 begin_overlay("res://assets/backgrounds/village_house_interior.jpg",.30); play_music("lordran")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 var line=entry.lines[family_dialogue_step]
 var sprite="res://assets/npc/poor_girl.png" if line.speaker=="Bambina" else "res://assets/npc/poor_family.png"
 var bh=vs.y*(.58 if land else .50); var bw2=bh*.72
 npc_sprite(sprite,Vector2((vs.x-bw2)/2,4),Vector2(bw2,bh))
 var choices=entry.get("choices",[])
 var last=family_dialogue_step>=entry.lines.size()-1
 var nbtn=choices.size() if last and not choices.is_empty() else 1
 var pw=minf(920,vs.x-32); var ph=minf((430+nbtn*76) if land else (470+nbtn*76),vs.y*(.72 if land else .58)); var px=(vs.x-pw)/2; var py=vs.y-ph-18
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.96))); overlay.add_child(panel)
 overlay_label(line.speaker,Vector2(px+28,py+14),Vector2(pw-140,52),32,HORIZONTAL_ALIGNMENT_LEFT)
 ui_icon("teddy_bear",Vector2(px+pw-96,py+10),Vector2(72,72),Color.WHITE if state.get("teddy_found",false) or state.get("teddy_returned",false) else Color(1,1,1,.4))
 var body=overlay_label(line.text,Vector2(px+28,py+72),Vector2(pw-56,ph-92-nbtn*76),23 if land else 24,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var by=py+ph-16-nbtn*76
 if last and not choices.is_empty():
  for i in choices.size():
   var ch=choices[i]; var nxt=str(ch.next)
   overlay_button(ch.text,Vector2(px+28,by+i*76),Vector2(pw-56,68),func():
    if nxt=="END": family_dialogue_end(id)
    else: show_family_dialogue(nxt,0),25)
 else:
  var btn="Continua"
  if last: btn="Concludi dialogo · +15 XP" if id=="bambina_delivery" else "Concludi dialogo"
  overlay_button(btn,Vector2(px+28,by),Vector2(pw-56,68),func():
   if not last: show_family_dialogue(id,family_dialogue_step+1)
   elif str(entry.get("next","END"))=="END": family_dialogue_end(id)
   elif id=="madre_what_happened": show_family_dialogue("madre_first_meeting",FAMILY_DIALOGUES.madre_first_meeting.lines.size()-1)
   else: show_family_dialogue(str(entry.next),0),27)
func show_family_welcome(): show_family_dialogue("madre_first_meeting",0)
func show_girl_teddy(): show_family_dialogue("bambina_first_meeting",0)
func show_family_talk():
 if state.get("teddy_returned",false): show_family_dialogue("madre_post_quest",0)
 elif not state.get("family_met",false): show_family_welcome()
 elif not state.get("teddy_asked",false): show_girl_teddy()
 elif state.get("teddy_found",false):
  npc_choice_dialog("Bambina","Allora? Hai trovato il mio orsacchiotto?",true,func(): show_family_dialogue("bambina_delivery",0),"res://assets/npc/poor_girl.png","teddy_bear")
 else: show_family_dialogue("bambina_return_empty",0)
func show_blacksmith():
 if not state.get("garron_in_veyrath",false):
  var r=building_screen("Fabbro","Il fabbro non è disponibile: non c'è nessun fabbro a Veyrath.\n\nGarron Ironhand si trova nel villaggio di Lordran: i cavalieri del Castello gli hanno preso il martello e lo hanno portato nella Caverna. Aiutalo e si sposterà qui.","res://assets/backgrounds/blacksmith_interior.jpg")
  ui_icon("hammer",Vector2(r.position.x+r.size.x-96,r.position.y+14),Vector2(80,80),Color(1,1,1,.45))
  var b=building_button("Fabbro non disponibile",r,0,func(): pass); b.disabled=true; building_back(r); return
 ensure_estus(); ensure_dice(); var r=building_screen("Fabbro","Garron Ironhand è arrivato a Veyrath.\nEstus (regalo di Garron): cura 75%% di 1 eroe, anche rianimando; chi la usa non usa un dado quel round. Ricarica solo a Veyrath. Cariche %d/%d · Schegge di Estus %d · Upgrade %d · Continenti completati %d.\nDadi: %s.\nCollezione dadi unici: %d/%d (solo da boss)." % [state.estus,state.estus_max,int(state.estus_shards),int(state.estus_upgrades),continents_completed_count(),equipped_dice_text(),state.dice_collection.size(),UNIQUE_DICE.size()],"res://assets/backgrounds/blacksmith_interior.jpg")
 garron_sprite(Vector2(r.position.x+18,r.position.y-330),Vector2(220,330)); ui_icon("hammer",Vector2(r.position.x+r.size.x-96,r.position.y+14),Vector2(80,80))
 npc_talk_button("garron",r,show_blacksmith)
 var bw2=minf(520,r.size.x-72); var bx2=r.position.x+(r.size.x-bw2)/2; var by2=r.position.y+r.size.y-292
 var b=overlay_button("Potenzia Estus: +1 carica (gratis, 1 Scheggia di Estus)",Vector2(bx2,by2),Vector2(bw2,72),upgrade_estus,24); b.disabled=not can_upgrade_estus()
 overlay_button("Dadi: evoluzione Avorio, collezione, equipaggia 6",Vector2(bx2,by2+84),Vector2(bw2,72),show_dice_screen,24)
 overlay_button("Indietro",Vector2(bx2,by2+168),Vector2(bw2,72),show_town,25)
func merchant_item(id):
 for item in MERCHANT_ITEMS:
  if item.id==id: return item
 return {}
func ensure_inventory():
 if not state.has("items") or not state.items is Dictionary: state["items"]={}
 if not state.items.has("large_potion"): state.items["large_potion"]=int(state.get("large",1))
 for item in MERCHANT_ITEMS:
  state.items[item.id]=clampi(int(state.items.get(item.id,0)),0,99)
 state["large"]=int(state.items.large_potion)
 return state.items
func item_count(id):
 ensure_inventory(); return int(state.items.get(id,0))
func add_item(id,amount=1):
 ensure_inventory(); var before=int(state.items.get(id,0)); state.items[id]=clampi(before+amount,0,99); state["large"]=int(state.items.large_potion); return int(state.items[id])-before
func consume_item(id):
 if item_count(id)<=0: return false
 state.items[id]=int(state.items[id])-1; state["large"]=int(state.items.large_potion); return true
func inventory_text():
 ensure_inventory(); var parts=[]
 for item in MERCHANT_ITEMS: parts.append("%s x%d"%[item.name,int(state.items[item.id])])
 parts.append("Pozione Cura x%d"%int(state.potions))
 return " · ".join(parts)
func buy_merchant_item(id):
 if not state.get("merchant_in_veyrath",false): return
 var item=merchant_item(id)
 if item.is_empty(): return
 var space=99-item_count(id); var qty=mini(merchant_qty,space); var cost=int(item.price)*qty
 if qty<=0: merchant_message="Inventario pieno: massimo 99 %s. Nemmeno io riesco a venderti il centesimo."%item.name
 elif state.gold<cost: merchant_message="Oro insufficiente: servono %d oro per %d x %s. Accetto anche complimenti, ma valgono zero."%[cost,qty,item.name]
 else:
  state.gold-=cost; add_item(id,qty); merchant_message="Venduti %d x %s per %d oro. Affare incredibile, parola di mercante quasi onesto."%[qty,item.name,cost]; play_sfx("click")
 save_game(); show_merchant()
func show_merchant():
 # Come Garron: il Mercante non e' disponibile finche' non lo troviamo e lo
 # aiutiamo a New Tokyo (regola di Salvatore, 28 dicembre 2026). Per adesso
 # il negozio di Veyrath e' chiuso e non vende nulla, anche se il catalogo
 # dei 10 oggetti e' gia' implementato qui sotto.
 if not state.get("merchant_in_veyrath",false):
  screen="merchant"
  var r=building_screen("Mercante","Il Mercante non è disponibile: a Veyrath non c'è nessun mercante.\n\nLo troveremo a New Tokyo e dovremo aiutarlo, come abbiamo fatto con Garron. Solo allora si sposterà qui e aprirà il negozio.","res://assets/backgrounds/merchant_interior.jpg")
  var b=building_button("Mercante non disponibile",r,0,func(): pass); b.disabled=true; building_back(r); return
 ensure_inventory(); screen="merchant"; begin_overlay("res://assets/backgrounds/merchant_interior.jpg",.58); play_music("veyrath")
 var vs=get_viewport_rect().size; var pw=minf(860,vs.x-32); var px=(vs.x-pw)/2; var py=24.0; var ph=vs.y-48
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.add_theme_stylebox_override("panel",panel_style(Color(.03,.025,.05,.94))); overlay.add_child(panel)
 overlay_label("Mercante · consumabili, strumenti e oggetti tattici",Vector2(px+24,py+12),Vector2(pw-48,52),34)
 overlay_label("Oro %d · stack massimo 99 · quantità selezionata x%d\n%s"%[state.gold,merchant_qty,merchant_message if merchant_message!="" else "«Tutto indispensabile, tutto in offerta, tutto quasi legale.»"],Vector2(px+28,py+66),Vector2(pw-56,76),21)
 var tab_y=py+146; var tab_w=(pw-72)/4.0
 for i in MERCHANT_CATEGORIES.size():
  var cat=MERCHANT_CATEGORIES[i][0]
  var tb=overlay_button(MERCHANT_CATEGORIES[i][1],Vector2(px+24+i*(tab_w+8),tab_y),Vector2(tab_w,62),func(): merchant_category=cat; show_merchant(),19)
  if cat==merchant_category: tb.add_theme_stylebox_override("normal",gold_panel(Color(.38,.25,.07,.98)))
 var qty_y=tab_y+72; overlay_label("Quantità:",Vector2(px+24,qty_y),Vector2(130,48),22,HORIZONTAL_ALIGNMENT_LEFT)
 for i in [1,5,10].size():
  var q=[1,5,10][i]
  var qb=overlay_button("x%d"%q,Vector2(px+160+i*92,qty_y),Vector2(82,48),func(): merchant_qty=q; show_merchant(),22)
  if q==merchant_qty: qb.add_theme_stylebox_override("normal",gold_panel(Color(.38,.25,.07,.98)))
 var talk=overlay_button("Parla con Il Mercante",Vector2(px+pw-330,qty_y),Vector2(306,48),func(): show_veyrath_npc("mercante",show_merchant),21)
 var list_y=qty_y+60; var list_h=ph-(list_y-py)-92
 if merchant_category=="speciali":
  overlay_label("Oggetti speciali a rotazione: in arrivo quando il Mercante sarà attivo.\n\nQui non troverai mai dadi unici, reliquie permanenti o potenziamenti del Fabbro: quelli appartengono ad altri sistemi.",Vector2(px+40,list_y+30),Vector2(pw-80,180),25)
 else:
  var items=MERCHANT_ITEMS.filter(func(item): return item.category==merchant_category)
  var cols=2 if vs.x>vs.y and items.size()>3 else 1
  var rows=int(ceil(float(items.size())/cols)); var row_h=minf(118.0,list_h/maxf(1.0,float(rows))); var col_w=(pw-48-(cols-1)*16)/cols
  for i in items.size():
   var item=items[i]; var owned=item_count(item.id); var qty=mini(merchant_qty,99-owned); var cost=int(item.price)*maxi(qty,1)
   var text="%s · %d oro · hai %d/99\n%s\n«%s»"%[item.name,int(item.price),owned,item.desc,item.pitch]
   var b=overlay_button(text,Vector2(px+24+(i%cols)*(col_w+16),list_y+int(i/cols)*row_h),Vector2(col_w,row_h-8),func(): buy_merchant_item(item.id),19 if cols==2 else 20)
   b.alignment=HORIZONTAL_ALIGNMENT_LEFT; b.disabled=owned>=99 or state.gold<int(item.price)*mini(merchant_qty,99-owned)
   if owned<99 and state.gold>=cost: b.add_theme_stylebox_override("normal",panel_style(Color(.07,.10,.06,.94)))
 overlay_button("Indietro",Vector2(px+pw/2-170,py+ph-76),Vector2(340,62),show_town,26)
func lowest_hp_hero():
 var best=-1
 for i in party.size():
  if party[i].hp>0 and i!=swallowed_idx:
   if best<0 or float(party[i].hp)/maxf(1.0,float(party[i].maxhp))<float(party[best].hp)/maxf(1.0,float(party[best].maxhp)): best=i
 return best
func heal_one_item(pct):
 var hi=lowest_hp_hero()
 if hi<0: return -1
 var amount=mini(party[hi].maxhp-party[hi].hp,int(party[hi].maxhp*pct*heal_mult())); party[hi].hp+=amount
 queue_fx("hero_%d"%hi,"+%d"%amount,Color(.45,2,.45),"heal"); return hi
func cleanse_party_poison():
 for i in party.size():
  if i==swallowed_idx: continue # inghiottito: non bersagliabile, veleni in pausa
  party[i]["poison_rounds"]=0; party[i]["toxic_rounds"]=0; party[i]["heavy_poison_rounds"]=0
func use_item(id,context="combat"):
 var item=merchant_item(id)
 if item.is_empty() or item_count(id)<=0: return false
 if context=="combat" and item_used_round==combat_round:
  log_lines.append("Oggetti: massimo 1 per round."); return false
 var ok=true; var msg=""
 if id=="large_potion" or id=="supreme_potion":
  var pct=.50 if id=="large_potion" else .90; var hi=heal_one_item(pct); ok=hi>=0
  if ok: msg="%s: %s cura %d%% HP max."%[item.name,HEROES[party[hi].id].name,int(pct*100)]
 elif id=="elixir":
  var hi=heal_one_item(.35); ok=hi>=0; cleanse_party_poison(); antidote_rounds=maxi(antidote_rounds,3)
  if context=="combat": extra_rerolls+=1
  if ok: msg="Elisir: %s cura 35%% HP max, party purificato da Veleno/Tossico e immune 3 round%s."%[HEROES[party[hi].id].name,"; +1 Ritira in questo combattimento" if context=="combat" else ""]
 elif id=="antidote":
  cleanse_party_poison(); antidote_rounds=maxi(antidote_rounds,3); msg="Antidoto: Veleno/Tossico rimossi dal party; immunità al veleno 3 round."
 elif id=="bomb":
  ok=context=="combat" and alive_enemies().size()>0
  if ok:
   for e in alive_enemies():
    var dmg=49 if e.get("palude",false) else 75; e.hp-=dmg; wraith_charge_damage(dmg); queue_fx("enemy_%d"%enemies.find(e),"-%d BOMBA"%dmg,Color(2,.65,.25),"heavy")
    if e.hp<=0: on_enemy_killed(e)
   msg="Bomba: 75 danni a tutti i nemici (49 al Rospo Gigante per Corazza -35%)."
 elif id=="return_bone":
  ok=context!="river" and (expedition_state().active or state.get("expedition",false))
  if ok:
   consume_item(id); item_panel_open=false; var got=extract_loot(); state.floor=0; save_game(); show_town(); return true
 elif id=="fractured_compass":
  ok=context in ["map","map2","map3"]
  if ok:
   if context=="map2": selected_macro2_poi="citta" if not state.get("macro2_citta_cleared",false) else "cattedrale"
   selected_poi="caverna" if not state.get("cave_room7_cleared",false) else "palude" if not state.get("palude_cleared",false) else "castello" if not state.get("castello_cleared",false) else "villaggio"
   map_item_message="Bussola Fratturata: prossima destinazione indicata sulla mappa."
 elif id=="lockpick_kit":
  ok=false; msg="Kit da Scasso: usalo sulla cassa chiusa del Tesoro del Castello."
 elif id=="toxic_vial":
  ok=context=="combat" and alive_enemies().size()>0
  if ok:
   var target=alive_enemies()[0]
   for e in alive_enemies(): if e.hp>target.hp: target=e
   target.status["item_poison"]=3; queue_fx("enemy_%d"%enemies.find(target),"VELENO 3",Color(1.3,.5,2),"hit")
   msg="Fiala Tossica: %s avvelenato 3 round (-4%% HP max/round)."%target.name
 elif id=="protective_seal":
  var hi=lowest_hp_hero(); ok=hi>=0
  if ok: shield_rounds[hi]=3; msg="Sigillo Protettivo: %s subisce -40%% danni per 3 round."%HEROES[party[hi].id].name
 if not ok:
  if context=="combat": log_lines.append(msg if msg!="" else "%s non utilizzabile ora."%item.name)
  elif context in ["map","map2","map3"]: map_item_message=msg if msg!="" else "%s non utilizzabile qui."%item.name
  return false
 consume_item(id); save_game(); play_sfx("click")
 if context=="combat":
  item_used_round=combat_round; log_lines.append(msg)
  if alive_enemies().is_empty() and enemies.size()>0: item_panel_open=false; combat_won(); return true
  show_combat()
 elif context=="map": item_panel_open=false; show_continent_map()
 elif context=="map2": item_panel_open=false; show_macro2_map()
 elif context=="map3": item_panel_open=false; show_macro3_map()
 elif context=="castle": item_panel_open=false; show_castle()
 else: show_dungeon()
 return true
func show_item_panel(context):
 item_panel_context=context
 var vs=get_viewport_rect().size; var pw=minf(760,vs.x-32); var px=(vs.x-pw)/2; var py=maxf(70,vs.y*.12); var ph=minf(760,vs.y-py-32)
 var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.58))); overlay.add_child(dim)
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.025,.05,.97))); overlay.add_child(panel)
 overlay_label("Oggetti · massimo 1 per round in combattimento" if context=="combat" else "Oggetti",Vector2(px+24,py+12),Vector2(pw-48,50),29)
 var ids=["large_potion","supreme_potion","elixir","antidote","bomb","return_bone","toxic_vial","protective_seal"] if context=="combat" else ["large_potion","supreme_potion","elixir","antidote","return_bone","fractured_compass","lockpick_kit"]
 var cols=2; var rows=int(ceil(float(ids.size())/cols)); var bw=(pw-72)/2.0; var bh=minf(112.0,(ph-150)/maxf(1.0,float(rows)))
 for i in ids.size():
  var item=merchant_item(ids[i]); var owned=item_count(ids[i])
  var b=overlay_button("%s x%d\n%s"%[item.name,owned,item.desc],Vector2(px+24+(i%cols)*(bw+24),py+72+int(i/cols)*bh),Vector2(bw,bh-10),func(): use_item(item.id,context),19)
  b.alignment=HORIZONTAL_ALIGNMENT_LEFT; b.disabled=owned<=0 or (context=="combat" and item_used_round==combat_round) or (ids[i]=="lockpick_kit") or (ids[i]=="return_bone" and combat_context=="river") or (ids[i]=="fractured_compass" and not (context in ["map","map2","map3"]))
 overlay_button("Chiudi",Vector2(px+pw/2-150,py+ph-72),Vector2(300,58),func(): close_item_panel(context),25)
func close_item_panel(context):
 item_panel_open=false
 if context=="combat": show_combat()
 elif context=="map": show_continent_map()
 elif context=="map2": show_macro2_map()
 elif context=="map3": show_macro3_map()
 else: show_castle()
func show_storage():
 var r=building_screen("Magazzino","Deposito sicuro della città, separato dalla borsa di spedizione. Qui non c'è nessuno: solo le tue cose, al sicuro.\n\nInventario consumabili (max 99 per oggetto):\n"+inventory_text(),"res://assets/backgrounds/storage_interior.jpg")
 building_back(r)
const TALENT_TREES={
 "julian":{"branches":[["Firma — Marchio",[["Marchio Universale","firma",0],["Scudo (non-)umano","firma",0],["Marchio della Condanna","firma",0],["Fame Demoniaca","firma",0],["Rianimazione Demoniaca","firma",0]]],["Difesa — Arsené",[["Arsené Legato","maxhp",0.08],["Arsené Evoluto","incoming",0.08],["Assorbimento Spettrale","incoming_low",0.15],["Eredità","regen",0.01],["Arsené Sovrano","incoming_party",0.08]]],["Maestria — Ombre",[["Ombre Precoci","dmg_early",0.1],["Ombre Affamate","lifesteal",0.06],["Patto Oscuro","dmg_selflow",0.15],["Legione Minore","tris",0.08],["Apoteosi Minore","dmg_die6",0.2]]]]},
 "altair":{"branches":[["Firma — Combo e Ombra",[["Esecuzione","firma",0],["Assassino nell'Ombra","firma",0],["Colpo Letale","firma",0],["Fantasma","firma",0],["Morte Silenziosa","firma",0]]],["Difesa — Ombra",[["Senso Allenato","dodge",0.06],["Riflesso","incoming",0.08],["Passo Leggero","incoming_low",0.15],["Velo del Corvo","regen",0.01],["Intoccabile","dodge",0.1]]],["Maestria — Assassinio",[["Colpo Basso","dmg_low",0.1],["Colpo Doppio","dmg_full",0.12],["Assassinio","dmg_exec",0.18],["Lama Opportunista","kill_heal",0.06],["Esecuzione Silenziosa","dmg_boss",0.15]]]]},
 "dante":{"branches":[["Firma — Devil Trigger",[["Devil Trigger Potenziato","firma",0],["Blood Devil","firma",0],["Style Master","firma",0],["Unlimited Ammo","firma",0],["Devil's Wrath","firma",0]]],["Difesa — Devil Trigger",[["Sangue Demoniaco","maxhp",0.08],["Pelle Demoniaca","incoming",0.08],["Devil Prolungato","incoming_low",0.15],["Rigenerazione","regen",0.01],["Ultimo in Piedi","dodge",0.08]]],["Maestria — Arsenal",[["Corvo e Colomba","dmg_early",0.1],["Cacciatore di Boss","dmg_boss",0.15],["Arsenal Pesante","dmg_low",0.1],["Colpo di Grazia","dmg_exec",0.18],["Devil Arsenal","dmg_die5",0.12]]]]},
 "nix":{"branches":[["Firma — Reazioni Alchemiche",[["Distillazione Prolungata","firma",0],["Concentrazione Alchemica","firma",0],["Catalizzatore Instabile","firma",0],["Sovraccarico Elettrico","firma",0],["Gran Finale","firma",0]]],["Difesa — Antidoti",[["Antidoto","incoming",0.08],["Filtro Alchemico","heal",0.1],["Siero Rigenerante","regen",0.01],["Scudo Chimico","incoming_party",0.06],["Immunità","incoming_low",0.15]]],["Maestria — Catalizzatore",[["Catalizzatore Carico","dmg_late",0.12],["Esplosione a Catena","tris",0.08],["Reagenti Instabili","dmg",0.08],["Catalizzatore Evoluto","dmg_boss",0.15],["Alchimia Perfetta","dmg_exec",0.18]]]]},
 "malenia":{"branches":[["Firma — Marcescenza Scarlatta",[["Marcescenza Profonda","firma",0],["Lama della Decadenza","firma",0],["Fiore della Marcescenza","firma",0],["Contrattacco Completo","firma",0],["Dea della Marcescenza","firma",0]]],["Difesa — Lama",[["Postura Evoluta","incoming_party",0.08],["Postura Stretta","incoming_low",0.15],["Postura Salda","maxhp",0.08],["Muro di Lame","incoming",0.1],["Postura Assoluta","incoming_party",0.1]]],["Maestria — Marcescenza",[["Lama Finale","dmg_selflow",0.15],["Lama Spezzata","dmg",0.08],["Immortale","kill_heal",0.08],["Ultimo Respiro","dmg_exec",0.18],["Fioritura","dmg_boss",0.15]]]]},
 "deathwing":{"branches":[["Firma — Furia Sanguinaria",[["Sangue Bollente","firma",0],["Pelle di Drago","firma",0],["Sete Insaziabile","firma",0],["Berserker","firma",0],["Apocalisse Draconica","firma",0]]],["Difesa — Pelle Corazzata",[["Pelle Corazzata","incoming",0.08],["Tank Evoluto","incoming_party",0.08],["Massa Inarrestabile","maxhp",0.1],["Furia Difensiva","incoming_low",0.15],["Muro Vivente","incoming_party",0.1]]],["Maestria — Sete",[["Sete","lifesteal",0.06],["Uccisione","kill_heal",0.08],["Sete Profonda","lifesteal",0.08],["Predatore","dmg_low",0.1],["Divoratore","dmg_exec",0.18]]]]},
 "cassia":{"branches":[["Firma — Distorsione Temporale",[["Tempo Dilatato","firma",0],["Paradosso","firma",0],["Secondi Rubati","firma",0],["Regressione Perfetta","firma",0],["Eternità","firma",0]]],["Difesa — Tempo",[["Velo Cronale","incoming_party",0.06],["Velo Lungo","incoming",0.1],["Velo Cronale","dodge",0.08],["Velo di Massa","enemy_down",0.08],["Difesa Cronale","incoming_low",0.15]]],["Maestria — Paradosso",[["Secondo Tempo","heal",0.1],["Secondo Respiro","regen",0.01],["Turno Rubato","dmg_early",0.12],["Destino Riscritto","kill_heal",0.08],["Cronostasi","dmg",0.1]]]]},
 "wraith":{"branches":[["Firma — Ampolla delle Anime",[["Ampolla Capiente","firma",0],["Consumo Lento","firma",0],["Soglie Anticipate","firma",0],["Seconda Vita Rinnovata","firma",0],["Apoteosi Suprema","firma",0]]],["Difesa — Velo",[["Velo","incoming",0.08],["Forma Caduta","incoming_low",0.15],["Seconda Vita","kill_heal",0.08],["Spettro Intangibile","dodge",0.1],["Velo Assoluto","incoming_party",0.08]]],["Maestria — Apoteosi",[["Decadimento Lento","regen",0.01],["Soglia Abbassata","dmg_early",0.1],["Apoteosi","dmg_die6",0.18],["Eco Spettrale","reflect",0.15],["Mietitore","dmg_exec",0.2]]]]},
 "pharos":{"branches":[["Firma — Luna",[["Luna Crescente","firma",0],["Artigli Lunari","firma",0],["Benedizione della Luna","firma",0],["Istinto Predatorio","firma",0],["Intuizione Lunare","firma",0]]],["Difesa — Elfo",[["Elfo Guaritore","heal",0.1],["Corteccia","incoming",0.08],["Radici Protettive","incoming_party",0.06],["Rigenerazione Naturale","regen",0.015],["Guardiano della Foresta","incoming_low",0.15]]],["Maestria — Druido",[["Druido","heal",0.12],["Cuore Lunare","dmg",0.06],["Revive Naturale","kill_heal",0.06],["Sinergia Selvaggia","tris",0.08],["Cuore della Foresta","start_heal",0.1]]]]},
 "tribilion":{"branches":[["Firma — Orchestra",[["Voce Potenziata","firma",0],["Crescendo","firma",0],["Bis Straordinario","firma",0],["Armonia Protettiva","firma",0],["Gran Finale","firma",0]]],["Difesa — Coro",[["Coro","heal",0.1],["Difendi Armonico","incoming_party",0.08],["Melodia Curativa","regen",0.01],["Scudo Sonoro","incoming",0.1],["Coro Celeste","start_heal",0.08]]],["Maestria — Bis",[["Bis","dmg_die5",0.1],["Encore","kill_heal",0.06],["Ritmo Incalzante","dmg_early",0.1],["Cap Spedizione","dmg_low",0.1],["Gran Finale","dmg_exec",0.18]]]]},
 "tyrande":{"branches":[["Firma — Luce",[["Luce Benedetta","firma",0],["Mani della Dea","firma",0],["Protezione Divina","firma",0],["Grazia Celestiale","firma",0],["Resurrezione Suprema","firma",0]]],["Difesa — Benedizione",[["Benedizione","incoming_party",0.08],["Scudo di Elune","incoming",0.1],["Grazia","dodge",0.08],["Benedizione Maggiore","incoming_party",0.1],["Aegis Lunare","incoming_low",0.15]]],["Maestria — Resurrezione",[["Revive","kill_heal",0.06],["Ordine Anti-Morte","start_heal",0.08],["Mass Resurrect","heal",0.12],["Luce Purificatrice","dmg_boss",0.12],["Resurrezione Perfetta","tris",0.08]]]]},
 "vesper":{"branches":[["Firma — Sangue",[["Sangue Corrotto","firma",0],["Trasfusione Superiore","firma",0],["Patto Sanguinario","firma",0],["Legame Mortale","firma",0],["Sovranità Ematica","firma",0]]],["Difesa — Catene",[["Catene","enemy_down",0.06],["Catene Pesanti","enemy_down",0.08],["Velo di Sangue","incoming",0.08],["Catene Difensive","incoming_party",0.06],["Catene Supreme","incoming_low",0.15]]],["Maestria — Communion",[["Communion","heal",0.1],["Scarlet Judgment","tris",0.08],["Communion Profonda","regen",0.01],["Giudizio Cremisi","dmg_exec",0.18],["Comunione Cremisi","kill_heal",0.08]]]]},
}
const HERO_DETAILS={
 "julian":{"class":"Warlock","attack":"Scarica Abissale: 2 nemici, 100% sul primo e 70% sul secondo (3 nemici 100%/70%/70% con Marchio Universale). Arsené colpisce poi il Marchiato con ATK proprio (base 50% ATK Julian + assorbito run) × faccia numerica di Julian / 4.","defend":"Arsené prende il 100% dei danni diretti al posto di Julian (Julian subisce 0); senza Arsené, Difendi standard DPS: Julian subisce il 50%.","heal":"Cura se stesso del 5% degli HP massimi.","ability":"Marchio a inizio combattimento su 1 nemico casuale: HP massimi -10% e danni inflitti -15%; alla morte si trasferisce. Arsené è una quarta entità con HP propri (base 60% HP / 50% ATK di Julian) e assorbe il 3% delle statistiche dei Marchiati uccisi per tutta la run (tetto +100% base)."},
 "altair":{"class":"Rogue","attack":"Lame Gemelle: 1 solo nemico al 110% dei danni base. Combo +2% danni per punto (max 12 punti, +24%).","defend":"Diventa invisibile: attacchi diretti nemici a vuoto; il prossimo attacco numerico è critico x2, poi torna visibile. Se l'azione dopo non è numerica, l'invisibilità scade.","heal":"Cura se stesso del 5% degli HP massimi.","ability":"Combo: faccia numerica accumula punti pari al valore; a 12 punti invisibile per 2 attacchi critici x2 e Combo azzerata. Solo bersaglio singolo."},
 "dante":{"class":"Cacciatore di Demoni","attack":"Corvo e Colomba: 1 nemico al 100%. Ogni terzo attacco numerico: spada pesante 160% su 1 nemico. Niente secondo bersaglio.","defend":"Subisce il 50% dei danni e guadagna +1 carica Stile.","heal":"Cura se stesso del 5% degli HP massimi.","ability":"Stile: +3% danni per carica, max 10 (+30%), non si perde subendo danni. Devil Trigger solo boss, niente miniboss sotto il 50% HP, 1/fight: cura 30% HP max, +50% ATK, +30% HP max, immune 1 turno."},
 "nix":{"class":"Alchemist · Support offensivo/Debuffer","attack":"1 bersaglio al 100% ATK + fiala casuale: 33% Fuoco (+5% danni subiti, 2 turni), 33% Veleno (-3% HP massimi a turno, 2 turni), 33% Elettro (salta azione; miniboss/boss -30% danni quel turno), 1% Reazione Tripla. Faccia 6: 2 fiale.","defend":"Subisce il 60% dei danni; chi la attacca viene sempre avvelenato (Veleno standard).","heal":"Elisir Purificante: cura tutto il party dell'8% HP massimi, rimuove Veleno e Veleno Pesante, rianima un compagno al 50% HP (max 3 rianimazioni per combattimento).","ability":"Reazioni Alchemiche: ogni attacco numerico alleato a segno (inclusa Nix e Arsené, una volta per attacco, non per bersaglio) ha 20% di applicare un effetto casuale. Catalizzatore: +1 carica per effetto applicato da qualsiasi fonte; ogni 5 esplode su tutti i nemici per 150% ATK di Nix, +10% per effetto sul nemico. Cariche persistono in spedizione/discesa."},
 "malenia":{"class":"Cavaliere · Duellante","attack":"1 bersaglio al 100% ATK. Ogni 3 attacchi a segno applica Marcescenza Scarlatta e azzera il contatore.","defend":"Contrattacco Incompleto: nessuna mitigazione (subisce il 100%), risponde al primo attaccante al 50% ATK, 1 volta per round; il contrattacco non incrementa il contatore.","heal":"Cura se stessa del 5% degli HP massimi.","ability":"Marcescenza Scarlatta: danno puro immediato 5% HP massimi base del nemico e HP massimi ridotti del 5% cumulativo fino a fine combattimento (tetto degradazione 25% miniboss/boss, 40% nemici normali; sulle barre vita la riduzione vale sulla barra corrente e il tetto resta conteggiato)."},
 "deathwing":{"class":"Barbaro · Tank offensivo/Berserker","attack":"1 bersaglio al 100% ATK. Furia Sanguinaria: ogni attacco numerico +5% danni cumulativi nel combattimento (tetto +50%) e sacrificio 3% HP massimi, che può ucciderlo.","defend":"Furia del Drago: attira tutti i danni del party, attenuati del 25% (subisce il 75%).","heal":"Cura se stesso del 5% degli HP massimi.","ability":"Istinto di Sopravvivenza sotto 40% HP: danni ricevuti -25%. Fame di Sangue sotto 20% HP: lifesteal 25% del danno effettivamente inflitto. Le due passive si sommano."},
 "cassia":{"class":"Chronomancer · Tank controllo temporale","attack":"1 bersaglio al 100% ATK e Distorsione Temporale: nemico colpito infligge -15% danni per 2 turni. Secondi Rubati: +25% danni contro nemici già rallentati prima dell'attacco.","defend":"Regressione Temporale: attira tutti i danni del party e li riduce del 50% (subisce il 50%, danno mitigato annullato).","heal":"Cura se stessa del 5% degli HP massimi.","ability":"Distorsione anche quando viene attaccata: attaccante -10% danni per 1 turno; i due rallentamenti non si sommano, prevale il maggiore. Paradosso Temporale: 1 volta per spedizione/discesa, al wipe tutto il party rianima al 50% HP massimi, anche se Cassia è morta o ultima a cadere."},
 "wraith":{"class":"Entità Spettrale · Tank che scala","attack":"1 bersaglio al 100% ATK +0,3% danni per punto Ampolla (tetto +30% a 100).","defend":"Assorbe tutti i danni del party, attenuati del 25% (subisce il 75%).","heal":"Cura se stesso del 5% degli HP massimi.","ability":"Ampolla delle Anime 0-100 in spedizione/discesa: +1% ogni 15 danni inflitti dal party in combattimento, consuma 2% a round e 5% tra un fight e l'altro. Soglie 25% Wraith +10% ATK, 50% alleati +10% danni, 75% Wraith -20% danni ricevuti, 95% alleati +15% danni e Wraith cura 25% HP max 1/fight. Seconda Vita: Ampolla almeno 15%, rianima al 40% HP 1/fight senza azzerare l'Ampolla."},
 "pharos":{"class":"Druido della Luna","attack":"Druido: 1 bersaglio 100%. Orso Lunare: 1 bersaglio 180% ATK danno puro (210% Artigli, +25% ATK Istinto).","defend":"Druido: alleati -15% danni subiti quel round. Orso: Pharos subisce il 50% dei danni.","heal":"Druido: party 10% HP max, rianima 50% (max 3/fight). Orso: solo Pharos 15%, niente rianimazioni.","ability":"Contatore Lunare: ogni 6 assegnato dal party +1; a 3 (2 Luna Crescente) Orso automatico 3 turni, contatore azzerato. Druido vivo: alleati +10% danni (+15% Benedizione). Intuizione: risultati numerici Pharos +1 max 6."},
 "tribilion":{"class":"Bardo","attack":"Nota Stonata: 1 bersaglio 120% ATK (130% Voce, 150% Gran Finale a Orchestra +30%), più bonus Orchestra.","defend":"Party -10% danni subiti quel round (-15% Armonia) e Tribilion cura se stesso 5% HP max.","heal":"Party 10% HP max, rianima 50% (max 3/fight).","ability":"Orchestra Continua: party +5% danni a inizio fight, +3,5%/round (+4,5% Crescendo), max +30%. Bis: ogni 6 alleato +1 round crescita (2 Bis Straordinario). Se Tribilion muore, Orchestra spenta."},
 "tyrande":{"class":"Sacerdotessa","attack":"Luce Lunare: 1 bersaglio 100% ATK.","defend":"Party -10% danni subiti quel round (-15% Protezione Divina).","heal":"Party 10% HP max (13% Luce Benedetta), rianima 50% (65% Mani della Dea), max 3/fight. Grazia: purifica Veleno/Veleno Pesante.","ability":"Mass Resurrect: wipe totale party 100% HP max, 1/spedizione o discesa, anche se Tyrande è caduta. Cassia priorità assoluta, Paradosso non lo consuma. Suprema: dopo, party -20% danni subiti 2 turni."},
 "vesper":{"class":"Bloodweaver","attack":"Marchio Ematico: 1 bersaglio 100% ATK, marchiato subisce +15% danni 2 turni (+20% Sangue Corrotto), anche boss.","defend":"Party -10% danni subiti quel round + Catene Ematiche al nemico con ATK più alto: -25% danni inflitti 2 turni (-30% Legame).","heal":"Eccezione Supporto: solo Vesper 25% HP max, niente party/rianimazioni + Patto Cremisi party +15% danni 2 turni (+20% Patto Sanguinario).","ability":"Comunione Cremisi: 10% dei danni effettivi degli alleati cura l'alleato con %HP più bassa, max 10% HP max/round (15% Trasfusione). Sovranità: Marchio/Catene applica l'altra a un secondo nemico casuale."}}

# Scheda personaggio esaustiva (Alloggi, 28 dicembre 2026): presentazione
# breve + spiegazione lunga di ogni faccia e dell'abilita' unica, cosi' chi
# apre il gioco la prima volta capisce cosa fa ogni eroe. I numeri delle
# facce sono calcolati in show_hero_sheet con HP/ATK attuali dell'eroe.
# Icone abilita' uniche: assets/icons/ability_<id>.png (griglia Gemini
# 28 dicembre 2026, 12 eroi). Manca ancora Vesper: la scheda usa per lei
# lo sprite frontale come fallback finche' non arriva la sua icona.
const HERO_SHEETS={
 "julian":{"brief":"Warlock DPS Debuffer/Evoker: Marchia un nemico indebolendolo, mentre Arsené, il suo servo demoniaco, combatte come quarta entità e cresce assorbendo i Marchiati uccisi.","ability_name":"Scarica Abissale, Marchio e Arsené","ability_long":"Scarica Abissale colpisce 2 nemici (100% sul primo, 70% sul secondo; 3 nemici con Marchio Universale). A inizio combattimento Julian applica il Marchio a un nemico casuale: HP massimi -10% (HP correnti ridotti subito) e danni inflitti -15% (-25% con Marchio della Condanna); quando il Marchiato muore, il Marchio si trasferisce a un altro nemico vivo. Arsené è una quarta entità con barra HP propria: base 60% degli HP massimi e 50% dell'ATK di Julian. Quando Julian attacca con un dado numerico, Arsené colpisce il nemico Marchiato per il 50% dei danni inflitti da Julian quel turno; con Cura/Difendi/Salta non attacca. Ogni nemico Marchiato ucciso mentre Arsené è vivo gli fa assorbire il 3% delle sue statistiche totali (5% con Fame Demoniaca; boss una volta sola, non per barra vita), permanente per tutta la run fino a +100% delle statistiche base. Se Arsené muore resta fuori per lo scontro e non assorbe più, ma l'assorbito resta; a fine combattimento, se Julian è vivo, rianima al 10% HP massimi. Difendi: Arsené prende il 100% dei danni diretti al posto di Julian (Julian subisce 0); senza Arsené, Julian subisce il 50%. Cura: 5% solo su Julian.","tips":"Punti forti: debuff costante, un quarto combattente e crescita nella run. Punti deboli: se Arsené cade perdi attacco e assorbimento per lo scontro. Dagli facce numeriche per far attaccare Arsené e proteggi Julian: se cade lui, Arsené smette di combattere."},
 "altair":{"brief":"Hybrid Assassin a bersaglio singolo: accumula Combo con le facce numeriche, sparisce e colpisce con critici x2.","ability_name":"Lame Gemelle, Combo e Invisibilità","ability_long":"Lame Gemelle: l'attacco numerico colpisce 1 solo nemico al 110% dei danni base, niente secondo bersaglio. Combo: ogni faccia numerica accumula punti pari al valore (max 12), ogni punto vale +2% danni sugli attacchi successivi (max +24%); la Combo vive solo nel combattimento. A 12 punti Altair diventa invisibile per 2 attacchi critici x2 e la Combo si azzera. Da invisibile non può essere bersagliato da attacchi diretti (le aree possono colpirlo). Difendi: invisibile subito, attacchi diretti a vuoto; il prossimo attacco numerico è critico x2 e poi torna visibile, se l'azione successiva non è numerica l'invisibilità scade. Cura: 5% HP massimi su se stesso.","tips":"Punti forti: critici x2 e intoccabile da invisibile. Punti deboli: bersaglio singolo, fragile, Combo da costruire. Dagli facce numeriche alte per arrivare presto a 12, o Difendi per sparire subito."},
 "dante":{"brief":"Combo pistole/spada: due colpi di Corvo e Colomba, poi la spada pesante. Contro i boss, il Devil Trigger.","ability_name":"Stile, Spada e Devil Trigger","ability_long":"Attacco numerico: pistole Corvo e Colomba su 1 nemico al 100%; ogni terzo attacco numerico è la spada pesante al 160% su 1 nemico. La sequenza resta nel combattimento, Cura e Difendi non la azzerano. Ogni attacco numerico a segno dà +1 carica Stile: +3% danni per carica, max 10 cariche (+30%); subire danni non fa perdere Stile, a fine combattimento si azzera. Difendi: subisce il 50% dei danni e +1 Stile. Cura: 5% HP massimi. Devil Trigger: solo contro boss, niente miniboss, automatico 1 volta per combattimento sotto il 50% HP: cura 30% HP massimi, +50% ATK e +30% HP massimi per il resto del combattimento, immune 1 turno, forma demoniaca e OST Devil.","tips":"Punti forti: spada 160% ogni tre attacchi e seconda fase contro i boss. Punti deboli: bersaglio singolo, Devil solo contro boss, niente miniboss. Dagli facce numeriche per far girare sequenza e Stile."},
 "nix":{"brief":"Alchemist Support offensivo/Debuffer: non potenzia il party, indebolisce i nemici con Fuoco, Veleno ed Elettro e fa esplodere il Catalizzatore.","ability_name":"Reazioni Alchemiche e Catalizzatore","ability_long":"Attacco numerico: 1 bersaglio al 100% ATK più una fiala casuale (2 con faccia 6): 33% Fuoco (danni subiti +5% per 2 turni), 33% Veleno (-3% HP massimi a turno per 2 turni), 33% Elettro (il nemico salta la prossima azione; miniboss/boss infliggono -30% danni quel turno), 1% Reazione Tripla con tutti e tre. Gli effetti coesistono. Passiva: ogni attacco numerico alleato a segno, inclusa Nix e Arsené, una volta per attacco e non per bersaglio, ha 20% di applicare un effetto casuale al nemico colpito. Catalizzatore: ogni effetto applicato da qualsiasi fonte dà 1 carica; ogni 5 cariche esplode su tutti i nemici per 150% ATK di Nix, +10% per ogni effetto presente sul singolo nemico; le cariche persistono per tutta la spedizione o discesa. Difendi: subisce il 60% dei danni e avvelena sempre chi la attacca. Cura Elisir Purificante: party +8% HP massimi, rimuove Veleno e Veleno Pesante, rianima un compagno al 50% HP, massimo 3 rianimazioni per combattimento.","tips":"Punti forti: debuff costanti, purificazione e esplosioni frequenti col party che attacca. Punti deboli: cura 8% invece di 10% e fiale casuali. Tienila viva: senza Nix niente Reazioni né Catalizzatore."},
 "malenia":{"brief":"Cavaliere DPS Duellante da logoramento: più colpisce lo stesso nemico, più la Marcescenza Scarlatta lo consuma.","ability_name":"Lama di Miquella e Marcescenza Scarlatta","ability_long":"Attacco numerico: 1 bersaglio al 100% ATK, contatore personale +1 a ogni attacco a segno. Ogni 3 attacchi applica Marcescenza Scarlatta al bersaglio e azzera il contatore: danno puro immediato pari al 5% degli HP massimi base del nemico e HP massimi ridotti permanentemente del 5% fino a fine combattimento. La degradazione è cumulativa con tetto totale 25% su miniboss/boss e 40% su nemici normali; sulle barre vita la riduzione si applica alla barra corrente, alla rinascita la nuova barra nasce già ridotta e il tetto resta conteggiato. Difendi Contrattacco Incompleto: nessuna mitigazione, subisce il 100% dei danni e risponde al primo attaccante del round al 50% ATK, 1 volta per round; il contrattacco non incrementa il contatore. Cura: 5% HP massimi su se stessa.","tips":"Punti forti: scioglie boss e nemici coriacei nei combattimenti lunghi. Punti deboli: bersaglio singolo e Difendi senza mitigazione finché non sblocchi Contrattacco Completo. Concentrala su un bersaglio per far salire la Marcescenza."},
 "deathwing":{"brief":"Barbaro Tank Berserker: sacrifica HP a ogni attacco per colpire sempre più forte, e vicino alla morte diventa resistente e si ricarica colpendo.","ability_name":"Furia Sanguinaria, Istinto e Fame di Sangue","ability_long":"Attacco numerico: 1 bersaglio al 100% ATK. Furia Sanguinaria: ogni attacco numerico aggiunge +5% danni cumulativi per il combattimento, tetto +50%, e costa il 3% degli HP massimi come sacrificio volontario, che può ucciderlo; il bonus non si azzera subendo danni. Istinto di Sopravvivenza: sotto il 40% HP danni ricevuti -25%. Fame di Sangue: sotto il 20% HP lifesteal 25% del danno effettivamente inflitto; le due passive si sommano. Difendi Furia del Drago: attira tutti i danni del party attenuati del 25%, subisce il 75%. Cura: 5% HP massimi su se stesso.","tips":"Punti forti: HP altissimi, danni crescenti e altalena sotto soglia con lifesteal. Punti deboli: si ferisce attaccando e può uccidersi da solo. Decidi tu se curarlo o lasciarlo sanguinare per tenere Istinto e Fame attivi."},
 "cassia":{"brief":"Chronomancer Tank di controllo: rallenta i nemici, punisce chi è già rallentato e una volta per run riavvolge un wipe intero.","ability_name":"Distorsione, Secondi Rubati e Paradosso Temporale","ability_long":"Attacco numerico: 1 bersaglio al 100% ATK e Distorsione Temporale, il nemico colpito infligge -15% danni per 2 turni. Quando Cassia viene attaccata, l'attaccante viene rallentato del 10% per 1 turno; i due effetti non si sommano, prevale il valore maggiore. Secondi Rubati: +25% danni di Cassia contro nemici già rallentati prima del suo attacco. Difendi Regressione Temporale: attira tutti i danni del party e li riduce del 50%, subisce il 50% e il danno mitigato è annullato. Cura: 5% HP massimi su se stessa. Paradosso Temporale: una volta per spedizione o discesa River, quando tutto il party muore rianima tutti al 50% HP massimi, anche se Cassia è già morta o è l'ultima a cadere.","tips":"Punti forti: riduce i danni nemici, Difendi da Tank vero e assicurazione anti-wipe. Punti deboli: ATK basso. Attaccala o falla attaccare per rallentare, poi colpiscili con Secondi Rubati."},
 "wraith":{"brief":"Entità Spettrale Tank che si carica con i danni inflitti dal party: più la run avanza in combattimento, più l'Ampolla potenzia lui e gli alleati.","ability_name":"Ampolla delle Anime e Seconda Vita","ability_long":"Ampolla delle Anime 0-100, risorsa di spedizione/discesa: guadagna 1% ogni 15 danni inflitti da chiunque del party in combattimento (Arsené incluso), persiste tra un fight e l'altro, consuma 2% a round di combattimento e 5% tra un combattimento e l'altro. Attacco numerico singolo al 100% ATK con +0,3% danni per punto carica, tetto +30% a carica 100. Soglie attive solo sopra soglia: 25% Risveglio Wraith +10% ATK; 50% Energia Necrotica alleati +10% danni; 75% Manifestazione Wraith -20% danni ricevuti; 95% Apoteosi alleati +15% danni (sostituisce il +10%) e Wraith cura 25% HP massimi una volta per combattimento al raggiungimento. Seconda Vita: se Wraith cade con Ampolla almeno 15%, rianima al 40% HP massimi una volta per combattimento e l'Ampolla non si azzera. Difendi: attira i danni del party attenuati del 25%. Cura: 5% HP massimi su se stesso.","tips":"Punti forti: scala in run e nei fight lunghi, buffa gli alleati e ha una seconda vita. Punti deboli: a carica bassa è un Tank normale e l'Ampolla si consuma col tempo. Non sprecare round: carica in fretta."},
 "pharos":{"brief":"Druido della Luna: buffa gli alleati da druido, poi i 6 del party lo trasformano in Orso Lunare devastante per 3 turni.","ability_name":"Contatore Lunare e Orso Lunare","ability_long":"Ogni dado numerico 6 assegnato da qualsiasi eroe del party carica il Contatore Lunare di 1: a 3 (2 con Luna Crescente) Pharos si trasforma automaticamente in Orso per 3 turni e il contatore si azzera. Da druido gli alleati infliggono +10% danni (+15% Benedizione della Luna), attacca al 100%, Difendi dà agli alleati -15% danni subiti quel round, Cura party 10% e rianima al 50% (max 3/fight). Da Orso attacca al 180% ATK danno puro (210% Artigli Lunari, +25% ATK Istinto Predatorio), Cura solo se stesso 15%, Difendi subisce il 50% dei danni. Intuizione Lunare: risultati numerici di Pharos +1, massimo 6.","tips":"Punti forti: buff party costante e finestra Orso enorme. Punti deboli: da Orso niente cure party/rianimazioni. Assegna i 6 per farlo trasformare al momento giusto."},
 "tribilion":{"brief":"Bardo da combattimenti lunghi: Orchestra Continua potenzia tutto il party round dopo round, mentre lui cura.","ability_name":"Orchestra Continua e Bis","ability_long":"Orchestra parte da +5% danni per tutto il party (Tribilion incluso), cresce +3,5% a round completato (+4,5% Crescendo), massimo +30%: se Tribilion muore si spegne subito. Bis: ogni risultato 6 di un alleato aggiunge un round di crescita (2 con Bis Straordinario). Nota Stonata 120% ATK (130% Voce Potenziata, 150% Gran Finale a Orchestra piena), più bonus Orchestra. Difendi: party -10% danni subiti (-15% Armonia Protettiva) e Tribilion si cura 5%. Cura party 10%, rianima 50% (max 3/fight).","tips":"Punti forti: miglior buff di gruppo nei boss lunghi. Punti deboli: Orchestra lenta a partire. Tienilo vivo: se cade, il buff sparisce."},
 "tyrande":{"brief":"Sacerdotessa healer pura: cure di gruppo più forti del roster e Mass Resurrect contro il wipe totale.","ability_name":"Mass Resurrect","ability_long":"Cura party 10% HP max (13% Luce Benedetta), rianima al 50% (65% Mani della Dea), max 3 rianimazioni/fight; Grazia Celestiale purifica anche Veleno e Veleno Pesante. Difendi: party -10% danni subiti quel round (-15% Protezione Divina). Mass Resurrect: solo wipe totale, party 100% HP max, 1 volta per spedizione/discesa, anche se Tyrande è già caduta; se muore solo lei non si consuma. Con Cassia in party il Paradosso Temporale ha priorità assoluta e non consuma Mass Resurrect. Resurrezione Suprema: dopo Mass Resurrect party -20% danni subiti per 2 turni.","tips":"Punti forti: cure costanti e assicurazione anti-wipe migliore. Punti deboli: danni bassi, nessun buff offensivo."},
 "vesper":{"brief":"Bloodweaver aggressivo: non cura il party con la faccia Cura, trasforma i danni degli alleati in cure e amplifica il party col sangue.","ability_name":"Marchio, Comunione, Patto e Catene","ability_long":"Attacco 100% ATK + Marchio Ematico: bersaglio subisce +15% danni per 2 turni (+20% Sangue Corrotto), anche boss. Comunione Cremisi: 10% dei danni effettivi degli alleati cura l'alleato con %HP più bassa, max 10% HP max a round (15% Trasfusione Superiore). Faccia Cura: solo Vesper 25% HP max, niente party/rianimazioni, più Patto Cremisi party +15% danni 2 turni (+20% Patto Sanguinario). Difendi: party -10% danni subiti quel round più Catene Ematiche al nemico con ATK più alto, -25% danni inflitti 2 turni (-30% Legame Mortale). Sovranità Ematica: Marchio o Catene applica anche l'altra abilità a un secondo nemico casuale.","tips":"Punti forti: party che si cura attaccando, perfetto con DPS forti. Punti deboli: nessuna cura party diretta né rianimazioni; se Vesper cade, Comunione e Patto si spengono."}}

func lodgings_role_color(role):
 return Color(.35,.62,1) if role=="Tank" else Color(1,.42,.30) if role=="DPS" else Color(.38,.92,.55)
func lodgings_panel(pos,size,border):
 var panel=Panel.new(); panel.position=pos; panel.size=size; panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var style=gold_panel(Color(.075,.07,.105,.94)); style.border_color=border; style.set_border_width_all(3); panel.add_theme_stylebox_override("panel",style); overlay.add_child(panel); return panel
func lodgings_label(text,pos,size,font=20,align=HORIZONTAL_ALIGNMENT_LEFT,color=Color.WHITE):
 var l=overlay_label(text,pos,size,font,align); l.vertical_alignment=VERTICAL_ALIGNMENT_TOP; l.add_theme_color_override("font_color",color); return l
func lodgings_party_member(id):
 for h in party:
  if h.id==id: return h
 return {}
func enter_lodgings():
 lodgings_view="classes"; show_heroes()
func lodgings_class_title(role):
 return "Potenzia i Tank" if role=="Tank" else "Potenzia i DPS" if role=="DPS" else "Potenzia i Supporti"
func lodgings_class_desc(role):
 return "Assorbono i danni e proteggono tutto il party." if role=="Tank" else "Infliggono i danni principali e chiudono i combattimenti." if role=="DPS" else "Curano, rianimano e potenziano i compagni."
func lodgings_hero_ids(role):
 var ids=[]
 for id in HEROES:
  if HEROES[id].role==role: ids.append(id)
 return ids
func lodgings_header(vs,land,subtitle,back_text,back_fn):
 lodgings_panel(Vector2(14,12),Vector2(vs.x-28,96),Color(.78,.58,.22,.95))
 var title_w=maxf(240.0,vs.x-240.0)
 lodgings_label("ALLOGGI DI VEYRATH",Vector2(34,18),Vector2(title_w,44),31 if land else 24,HORIZONTAL_ALIGNMENT_LEFT,Color(1,.88,.58))
 lodgings_label(subtitle,Vector2(36,62),Vector2(title_w,36),18,HORIZONTAL_ALIGNMENT_LEFT,Color(.90,.90,.94))
 # Vehra non è più negli Alloggi: dal 28 dicembre 2026 sta al Portale.
 overlay_button(back_text,Vector2(vs.x-180,28),Vector2(164,60),back_fn,22)
func show_heroes():
 screen="lodgings"; begin_overlay("res://assets/backgrounds/alloggi_interior.jpg",.66); play_music("veyrath")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 if lodgings_view=="classes": show_lodgings_classes(vs,land)
 elif lodgings_view=="sheet": show_hero_sheet(vs,land)
 else: show_lodgings_heroes(vs,land)
func show_lodgings_classes(vs,land):
 lodgings_header(vs,land,"Scegli chi potenziare","← Veyrath",show_town)
 var roles=["Tank","DPS","Supporto"]; var gap=14.0
 var area=Rect2(14,124,vs.x-28,vs.y-152)
 var cw=(area.size.x-gap*2)/3.0 if land else area.size.x
 var ch=area.size.y if land else (area.size.y-gap*2)/3.0
 for i in roles.size():
  var role=roles[i]; var ids=lodgings_hero_ids(role); var col=lodgings_role_color(role)
  var pos=area.position+(Vector2(i*(cw+gap),0) if land else Vector2(0,i*(ch+gap)))
  var panel=lodgings_panel(pos,Vector2(cw,ch),col)
  var style=panel.get_theme_stylebox("panel").duplicate(); style.set_border_width_all(4); panel.add_theme_stylebox_override("panel",style)
  var pad=22.0; var inner_w=cw-pad*2
  lodgings_label(lodgings_class_title(role),pos+Vector2(pad,16),Vector2(inner_w-52,48),32,HORIZONTAL_ALIGNMENT_LEFT,Color(1,.92,.72))
  lodgings_label("›",pos+Vector2(cw-58,10),Vector2(40,56),42,HORIZONTAL_ALIGNMENT_CENTER,col)
  lodgings_label("%d eroi · %s"%[ids.size(),lodgings_class_desc(role)],pos+Vector2(pad,66),Vector2(inner_w,58),19,HORIZONTAL_ALIGNMENT_LEFT,Color(.90,.90,.94))
  ensure_progression(); var names=[]
  for id in ids: names.append("%s · potenziamenti %d/5"%[HEROES[id].name,alfa_owned_count(id)])
  var badge="Account Lv %d/70 · Stelle Nere %d · Gialle: solo in spedizione (tasto Party)"%[account_level(),int(state.black_stars)]
  ui_icon("yellow_star",pos+Vector2(pad,118),Vector2(34,34)); ui_icon("black_star",pos+Vector2(pad+38,118),Vector2(34,34))
  lodgings_label(badge,pos+Vector2(pad+78,124),Vector2(inner_w-78,34),19,HORIZONTAL_ALIGNMENT_LEFT,Color(1,.82,.38))
  lodgings_label(" · ".join(names),pos+Vector2(pad,158),Vector2(inner_w,58),18,HORIZONTAL_ALIGNMENT_LEFT,Color(.84,.86,.92))
  # Ritagli degli eroi della classe lungo il fondo della scheda.
  var strip_h=minf(240.0,maxf(104.0,ch-250.0)); var strip_y=pos.y+ch-strip_h-14.0; var sw=inner_w/float(ids.size())
  sprite_backdrop(Vector2(pos.x+pad-6,strip_y-4),Vector2(inner_w+12,strip_h+8))
  for j in ids.size():
   hero_front_sprite(ids[j],Vector2(pos.x+pad+j*sw,strip_y),Vector2(sw,strip_h))
  var hit=Button.new(); hit.position=pos; hit.size=Vector2(cw,ch); hit.focus_mode=Control.FOCUS_ALL; hit.tooltip_text=lodgings_class_title(role)
  hit.add_theme_stylebox_override("normal",panel_style(Color(0,0,0,0))); hit.add_theme_stylebox_override("hover",panel_style(Color(col.r,col.g,col.b,.14))); hit.add_theme_stylebox_override("pressed",panel_style(Color(col.r,col.g,col.b,.26))); hit.add_theme_stylebox_override("focus",panel_style(Color(1,.85,.4,.18)))
  var role_copy=role
  hit.pressed.connect(func(): lodgings_filter=role_copy; lodgings_view="heroes"; lodgings_selected=lodgings_hero_ids(role_copy)[0]; play_sfx("click"); show_heroes())
  overlay.add_child(hit)
func show_lodgings_heroes(vs,land):
 if not ["Tank","DPS","Supporto"].has(lodgings_filter): lodgings_filter="Tank"
 var ids=lodgings_hero_ids(lodgings_filter)
 if not ids.has(lodgings_selected): lodgings_selected=ids[0]
 lodgings_header(vs,land,"%s · %d eroi"%[lodgings_class_title(lodgings_filter),ids.size()],"← Classi",func(): lodgings_view="classes"; play_sfx("click"); show_heroes())
 # Le stesse tre classi restano a portata di tocco per cambiare schermata.
 var roles=["Tank","DPS","Supporto"]; var tw=(vs.x-28-20)/3.0
 for i in roles.size():
  var role=roles[i]; var role_copy=role
  var b=overlay_button(lodgings_class_title(role),Vector2(14+i*(tw+10),118),Vector2(tw,54),func(): lodgings_filter=role_copy; lodgings_selected=lodgings_hero_ids(role_copy)[0]; play_sfx("click"); show_heroes(),22)
  if lodgings_filter==role:
   var st=gold_panel(Color(.34,.24,.07,.98)); st.border_color=lodgings_role_color(role); st.set_border_width_all(3); b.add_theme_stylebox_override("normal",st)
   b.add_theme_color_override("font_color",Color(1,.92,.72))
 var body_y=184.0; var body_h=vs.y-body_y-16.0
 var detail_rect:Rect2; var grid_rect:Rect2
 if land:
  grid_rect=Rect2(14,body_y,vs.x*.40,body_h)
  detail_rect=Rect2(24+vs.x*.40,body_y,vs.x-38-vs.x*.40,body_h)
 else:
  var detail_h=clampf(body_h*.46,400.0,500.0)
  detail_rect=Rect2(14,body_y,vs.x-28,detail_h)
  grid_rect=Rect2(14,body_y+detail_h+12,vs.x-28,body_h-detail_h-12)
 show_lodgings_detail(detail_rect,land)
 var cols=2; var rows=int(ceil(float(ids.size())/cols)); var gap=10.0
 var cw=(grid_rect.size.x-gap*(cols-1))/cols; var ch=(grid_rect.size.y-gap*(rows-1))/rows
 for i in ids.size():
  var id=ids[i]; var hero=HEROES[id]; var col=i%cols; var row=i/cols
  var pos=grid_rect.position+Vector2(col*(cw+gap),row*(ch+gap)); var selected=id==lodgings_selected
  var panel=lodgings_panel(pos,Vector2(cw,ch),Color(1,.78,.28) if selected else lodgings_role_color(hero.role))
  if selected:
   var style=panel.get_theme_stylebox("panel").duplicate(); style.set_border_width_all(5); panel.add_theme_stylebox_override("panel",style)
  var member=lodgings_party_member(id)
  sprite_backdrop(pos+Vector2(2,2),Vector2(cw*.40+4,ch-4))
  hero_front_sprite(id,pos+Vector2(4,4),Vector2(cw*.40,ch-8))
  var tx=pos.x+cw*.425; var tw2=cw*.56
  lodgings_label(hero.name,Vector2(tx,pos.y+8),Vector2(tw2,34),21,HORIZONTAL_ALIGNMENT_LEFT,Color(1,.92,.72))
  lodgings_label(HERO_DETAILS[id].class+" · Lv base 1",Vector2(tx,pos.y+42),Vector2(tw2,28),16,HORIZONTAL_ALIGNMENT_LEFT,lodgings_role_color(hero.role))
  var hp_text="HP %d/%d"%[maxi(0,int(member.hp)),int(member.maxhp)] if not member.is_empty() else "HP %d"%hero_base_maxhp(id)
  lodgings_label("%s · ATK %d"%[hp_text,int(round(hero_atk(id)))],Vector2(tx,pos.y+70),Vector2(tw2,28),16)
  var foot="IN PARTY · Potenziamenti %d/5"%alfa_owned_count(id) if not member.is_empty() else "Potenziamenti %d/5"%alfa_owned_count(id)
  lodgings_label(foot,Vector2(tx,pos.y+ch-32),Vector2(tw2,28),15,HORIZONTAL_ALIGNMENT_LEFT,Color(.45,1,.55) if not member.is_empty() else Color(1,.82,.38))
  var hit=Button.new(); hit.position=pos; hit.size=Vector2(cw,ch); hit.focus_mode=Control.FOCUS_ALL; hit.tooltip_text=hero.name
  hit.add_theme_stylebox_override("normal",panel_style(Color(0,0,0,0))); hit.add_theme_stylebox_override("hover",panel_style(Color(1,.78,.28,.14))); hit.add_theme_stylebox_override("pressed",panel_style(Color(1,.78,.28,.26))); hit.add_theme_stylebox_override("focus",panel_style(Color(1,.85,.4,.18)))
  var hero_id=id; hit.pressed.connect(func(): lodgings_selected=hero_id; lodgings_view="sheet"; play_sfx("click"); show_heroes()); overlay.add_child(hit)
func lodgings_ability_block(title,text,pos,size,color):
 lodgings_label(title,pos,Vector2(size.x,26),16,HORIZONTAL_ALIGNMENT_LEFT,color)
 lodgings_label(text,pos+Vector2(0,26),Vector2(size.x,size.y-26),15,HORIZONTAL_ALIGNMENT_LEFT,Color(.93,.93,.96))
func show_lodgings_detail(rect,land):
 var id=lodgings_selected; var hero=HEROES[id]; var detail=HERO_DETAILS[id]; var member=lodgings_party_member(id); var pr=hero_progress(id)
 var panel=lodgings_panel(rect.position,rect.size,lodgings_role_color(hero.role))
 var style=panel.get_theme_stylebox("panel").duplicate(); style.set_border_width_all(4); panel.add_theme_stylebox_override("panel",style)
 var pad=18.0
 var head_h=182.0
 sprite_backdrop(rect.position+Vector2(pad-4,6),Vector2(174,head_h-8))
 hero_front_sprite(id,rect.position+Vector2(pad,8),Vector2(166,head_h-14))
 var x=rect.position.x+pad+180; var w=rect.size.x-pad*2-180
 lodgings_label(hero.name,Vector2(x,rect.position.y+12),Vector2(w-132,42),32,HORIZONTAL_ALIGNMENT_LEFT,Color(1,.90,.62))
 overlay_button("Scheda ›",Vector2(rect.position.x+rect.size.x-140,rect.position.y+12),Vector2(122,48),func(): lodgings_view="sheet"; play_sfx("click"); show_heroes(),21)
 lodgings_label("%s · %s"%[hero.role,detail.class],Vector2(x,rect.position.y+54),Vector2(w,30),20,HORIZONTAL_ALIGNMENT_LEFT,lodgings_role_color(hero.role))
 var hp_text="HP %d/%d"%[maxi(0,int(member.hp)),int(member.maxhp)] if not member.is_empty() else "HP %d"%hero_base_maxhp(id)
 lodgings_label("%s    ATK %d%s"%[hp_text,int(round(hero_atk(id))),"    IN PARTY" if not member.is_empty() else ""],Vector2(x,rect.position.y+86),Vector2(w,30),20,HORIZONTAL_ALIGNMENT_LEFT,Color(.45,1,.55) if not member.is_empty() else Color.WHITE)
 ensure_progression()
 ui_icon("yellow_star",Vector2(x,rect.position.y+112),Vector2(32,32)); ui_icon("black_star",Vector2(x+36,rect.position.y+112),Vector2(32,32))
 lodgings_label("Lv base 1 · in spedizione sale con le Stelle Gialle · Account %d/70 · Nere %d"%[account_level(),int(state.black_stars)],Vector2(x+72,rect.position.y+116),Vector2(w-72,30),17,HORIZONTAL_ALIGNMENT_LEFT,Color(.84,.86,.92))
 # Quattro blocchi separati e leggibili invece di un unico muro di testo.
 var blocks_y=rect.position.y+head_h+8; var blocks_h=rect.size.y-head_h-150
 var col_w=(rect.size.x-pad*2-24)/3.0; var row_h=(blocks_h-12)/2.0
 lodgings_ability_block("ATTACCO",detail.attack,Vector2(rect.position.x+pad,blocks_y),Vector2(col_w,row_h),Color(1,.62,.48))
 lodgings_ability_block("DIFENDI",detail.defend,Vector2(rect.position.x+pad+col_w+12,blocks_y),Vector2(col_w,row_h),Color(.55,.74,1))
 lodgings_ability_block("CURA",detail.heal,Vector2(rect.position.x+pad+(col_w+12)*2,blocks_y),Vector2(col_w,row_h),Color(.48,.95,.60))
 var has_ability_icon=ResourceLoader.exists("res://assets/icons/ability_%s.png"%id)
 lodgings_ability_block("ABILITÀ",detail.ability,Vector2(rect.position.x+pad,blocks_y+row_h+12),Vector2(rect.size.x-pad*2-(84 if has_ability_icon else 0),row_h),Color(1,.84,.42))
 if has_ability_icon: ui_icon("ability_%s"%id,Vector2(rect.position.x+rect.size.x-pad-76,blocks_y+row_h+16),Vector2(76,76))
 lodgings_talent_button(rect)

func sheet_label(parent,text,font=20,color=Color(.93,.93,.96)):
 var l=Label.new(); l.text=text; l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal=Control.SIZE_EXPAND_FILL; l.mouse_filter=Control.MOUSE_FILTER_IGNORE
 l.add_theme_font_size_override("font_size",font); l.add_theme_color_override("font_color",color)
 l.add_theme_color_override("font_shadow_color",Color.BLACK); l.add_theme_constant_override("shadow_offset_x",1); l.add_theme_constant_override("shadow_offset_y",1)
 parent.add_child(l); return l
func sheet_card(parent,title,color):
 var panel=PanelContainer.new(); panel.size_flags_horizontal=Control.SIZE_EXPAND_FILL; panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var style=gold_panel(Color(.075,.07,.105,.94)); style.border_color=color; style.set_border_width_all(3)
 style.content_margin_left=18; style.content_margin_right=18; style.content_margin_top=14; style.content_margin_bottom=14
 panel.add_theme_stylebox_override("panel",style); parent.add_child(panel)
 var box=VBoxContainer.new(); box.add_theme_constant_override("separation",8); box.mouse_filter=Control.MOUSE_FILTER_IGNORE; panel.add_child(box)
 sheet_label(box,title,24,color)
 return box
func sheet_icon_row(parent,icon,text,font=20):
 var row=HBoxContainer.new(); row.add_theme_constant_override("separation",14); row.mouse_filter=Control.MOUSE_FILTER_IGNORE; parent.add_child(row)
 var path="res://assets/icons/%s.png"%icon
 if ResourceLoader.exists(path):
  var t=TextureRect.new(); t.texture=load(path); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
  t.custom_minimum_size=Vector2(56,56); t.mouse_filter=Control.MOUSE_FILTER_IGNORE; row.add_child(t)
 sheet_label(row,text,font)
 return row
func show_hero_sheet(vs,land):
 screen="lodgings"; begin_overlay("res://assets/backgrounds/alloggi_interior.jpg",.72); play_music("veyrath")
 ensure_progression()
 var id=lodgings_selected; var hero=HEROES[id]; var detail=HERO_DETAILS[id]; var sheet=HERO_SHEETS[id]
 var member=lodgings_party_member(id); var pr=hero_progress(id); var role_col=lodgings_role_color(hero.role)
 # Layout responsive (30 dicembre 2026): telefono portrait = testata alta
 # con sprite grande a sinistra e info a destra; PC landscape = colonna
 # sprite a tutta altezza a sinistra, scheda scorrevole a destra. Lo sprite
 # e' ritagliato sulla porzione occupata: riempie il suo spazio.
 var scroll_rect:Rect2; var footer_x=18.0; var footer_w=vs.x-36
 if land:
  var head_w=minf(440.0,vs.x*.36)
  lodgings_panel(Vector2(14,12),Vector2(head_w,vs.y-24),role_col)
  var spr_h=vs.y*.56
  sprite_backdrop(Vector2(24,22),Vector2(head_w-20,spr_h+12))
  hero_front_sprite(id,Vector2(28,26),Vector2(head_w-28,spr_h))
  var hy=44+spr_h
  lodgings_label(hero.name,Vector2(30,hy),Vector2(head_w-32,48),36,HORIZONTAL_ALIGNMENT_LEFT,Color(1,.90,.62))
  lodgings_label("Scheda personaggio · %s · %s"%[hero.role,detail.class],Vector2(30,hy+50),Vector2(head_w-32,34),20,HORIZONTAL_ALIGNMENT_LEFT,role_col)
  var hp_text="HP %d/%d"%[maxi(0,int(member.hp)),int(member.maxhp)] if not member.is_empty() else "HP massimi %d"%hero_base_maxhp(id)
  lodgings_label("%s · ATK %d · Lv base 1 · Account %d/70%s"%[hp_text,int(round(hero_atk(id))),account_level()," · IN PARTY" if not member.is_empty() else ""],Vector2(30,hy+86),Vector2(head_w-32,58),19,HORIZONTAL_ALIGNMENT_LEFT,Color(.45,1,.55) if not member.is_empty() else Color.WHITE)
  var hbw=(head_w-44)/2
  overlay_button("← Eroi",Vector2(28,vs.y-92),Vector2(hbw,60),func(): lodgings_view="heroes"; play_sfx("click"); show_heroes(),22)
  overlay_button("← Classi",Vector2(36+hbw,vs.y-92),Vector2(hbw,60),func(): lodgings_view="classes"; play_sfx("click"); show_heroes(),20)
  scroll_rect=Rect2(head_w+28,12,vs.x-head_w-42,vs.y-112)
  footer_x=head_w+28; footer_w=vs.x-head_w-42
 else:
  var head_h=clampf(vs.y*.30,300.0,410.0)
  lodgings_panel(Vector2(14,12),Vector2(vs.x-28,head_h),role_col)
  var spr_w=minf(vs.x*.46,340.0)
  sprite_backdrop(Vector2(20,18),Vector2(spr_w+10,head_h-24))
  hero_front_sprite(id,Vector2(24,22),Vector2(spr_w,head_h-32))
  var hx=spr_w+46.0; var hw=vs.x-hx-30
  lodgings_label(hero.name,Vector2(hx,26),Vector2(hw,52),38,HORIZONTAL_ALIGNMENT_LEFT,Color(1,.90,.62))
  lodgings_label("Scheda personaggio\n%s · %s"%[hero.role,detail.class],Vector2(hx,84),Vector2(hw,64),21,HORIZONTAL_ALIGNMENT_LEFT,role_col)
  var hp_text="HP %d/%d"%[maxi(0,int(member.hp)),int(member.maxhp)] if not member.is_empty() else "HP massimi %d"%hero_base_maxhp(id)
  lodgings_label("%s\nATK %d · Lv base 1\nAccount %d/70%s"%[hp_text,int(round(hero_atk(id))),account_level(),"\nIN PARTY" if not member.is_empty() else ""],Vector2(hx,154),Vector2(hw,96),20,HORIZONTAL_ALIGNMENT_LEFT,Color(.45,1,.55) if not member.is_empty() else Color.WHITE)
  var hbw=(hw-12)/2
  overlay_button("← Eroi",Vector2(hx,head_h-76),Vector2(hbw,58),func(): lodgings_view="heroes"; play_sfx("click"); show_heroes(),21)
  overlay_button("← Classi",Vector2(hx+hbw+12,head_h-76),Vector2(hbw,58),func(): lodgings_view="classes"; play_sfx("click"); show_heroes(),19)
  scroll_rect=Rect2(14,head_h+24,vs.x-28,vs.y-head_h-124)
 # Corpo scorrevole: presentazione breve, poi spiegazione lunga.
 var scroll=ScrollContainer.new(); scroll.position=scroll_rect.position; scroll.size=scroll_rect.size
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; scroll.mouse_filter=Control.MOUSE_FILTER_STOP
 overlay.add_child(scroll)
 var body=VBoxContainer.new(); body.add_theme_constant_override("separation",12); body.mouse_filter=Control.MOUSE_FILTER_IGNORE
 body.custom_minimum_size=Vector2(scroll_rect.size.x-24,0); body.size_flags_horizontal=Control.SIZE_EXPAND_FILL; scroll.add_child(body)
 var brief=sheet_card(body,"IN BREVE",Color(1,.88,.58))
 sheet_label(brief,sheet.brief,21)
 sheet_label(brief,"Ruolo %s: %s"%( [hero.role,lodgings_class_desc(hero.role)]),19,Color(.84,.86,.92))
 var how=sheet_card(body,"COME SI GIOCA UN EROE",Color(.85,.85,.95))
 sheet_label(how,"Ogni round tiri i 6 dadi equipaggiati e ne assegni 1 a ciascuno dei 3 eroi del party (Tank, DPS, Supporto); gli altri 3 vengono scartati. La faccia assegnata decide cosa fa %s quel round: faccia numerica = attacco, Cura = cura, Difendi = difesa, Salta = nessuna azione. Se tutti e tre gli eroi ricevono la stessa faccia è un Tris: +10%% danni del party quel round (+15%% con Tris di 6)."%hero.name,20)
 # Facce numeriche con numeri reali calcolati sull'ATK attuale.
 var atk=hero_atk(id); var two=id=="julian"
 var faces=sheet_card(body,"FACCE NUMERICHE — ATTACCO",Color(1,.62,.48))
 sheet_label(faces,detail.attack,20)
 var kit_mult=kit_face_mult(id)
 var kit_note=" Moltiplicatore kit incluso: %d%%."%int(round(kit_mult*100)) if kit_mult!=1.0 else ""
 if id=="dante": kit_note=" Pistole 100%% (120%% Unlimited Ammo), spada ogni terzo attacco 160%%, più Stile +3%%/carica (+5%% Style Master, max 10)."
 if id=="pharos": kit_note=" In forma druida 100%%; numeri sotto = Orso %d%%%s."%[210 if firma("pharos",1) else 180," +25% ATK Istinto" if firma("pharos",3) else ""]
 if id=="tribilion" and firma("tribilion",4): kit_note=" Numeri sotto = Gran Finale 150%% a Orchestra +30%%; prima %d%%."%(130 if firma("tribilion",0) else 120)
 if id=="julian": kit_note=" Arsené colpisce poi il Marchiato con ATK proprio (base 50%% ATK Julian + assorbito run) × faccia / 4."
 if id=="deathwing": kit_note=" Più Furia cumulativa +5%%/attacco (tetto +50%%; +8%%/tetto +80%% Sangue Bollente)."
 if id=="cassia": kit_note=" Più Secondi Rubati +25%% contro già rallentati (+40%% upgrade)."
 if id=="wraith": kit_note=" Più +0,3%% danni per punto Ampolla (tetto +30%%) e +10%% ATK sopra soglia Risveglio."
 sheet_label(faces,"Formula: danni = ATK × faccia / 4 × moltiplicatore kit (ATK attuale %d), prima di Tris, rune e patti.%s L'ATK cresce del 2,5%% a ogni livello dell'eroe."%[int(round(atk)),kit_note],19,Color(.84,.86,.92))
 for face in [2,3,4,5,6]:
  var dmg=int(atk*face/4.0*kit_mult)
  var txt="Faccia %d: circa %d danni"%[face,dmg]
  if two: txt+=" al primo bersaglio e %d al secondo (70%%); contro un nemico solo, %d danni pieni. Arsené poi circa %d danni al Marchiato (ATK Arsené %s × faccia / 4)"%[int(atk*face/4.0*.7),dmg,int(arsene_atk()*face/4.0),str(snappedf(arsene_atk(),.1))]
  elif id=="dante": txt+=" con pistole; spada pesante circa %d danni, prima dello Stile"%int(atk*face/4.0*1.60)
  elif id=="pharos": txt+=" in forma Orso; in forma druida circa %d danni"%int(atk*face/4.0)
  else: txt+=" al bersaglio"
  if face==6: txt+=". È la faccia più forte: cercala per i colpi decisivi e per il Tris di 6 (+15%% danni del party)"
  sheet_icon_row(faces,"die_%d"%face,txt+".",20)
 # Cura / Difendi / Salta.
 var heal=sheet_card(body,"FACCIA CURA",Color(.48,.95,.60))
 sheet_icon_row(heal,"heal",detail.heal,20)
 var heal_pct=25 if id=="vesper" else 8 if id=="nix" else 13 if id=="tyrande" and firma("tyrande",0) else 10 if hero.role=="Supporto" else 5
 sheet_label(heal,"Con gli HP massimi attuali (%d) sono circa %d HP%s. Le cure non superano mai gli HP massimi e sono modificate da rune e patti."%[hero_base_maxhp(id),int(hero_base_maxhp(id)*heal_pct/100.0)," a ogni eroe del party" if hero.role=="Supporto" and id!="vesper" else ""],19,Color(.84,.86,.92))
 if hero.role=="Supporto" and id!="vesper":
  sheet_label(heal,"Se un compagno è caduto, la Cura di un Supporto lo rianima al %d%% HP (massimo 3 rianimazioni per combattimento)."% (65 if id=="tyrande" and firma("tyrande",1) else 50),19,Color(.84,.86,.92))
 var defend=sheet_card(body,"FACCIA DIFENDI",Color(.55,.74,1))
 sheet_icon_row(defend,"defend",detail.defend,20)
 if hero.role=="Tank":
  var tank_subisce=25 if id=="cassia" and firma("cassia",3) else 50 if id=="cassia" else 75
  sheet_label(defend,"Esempio: se i nemici infliggono 100 danni al party, %s li assorbe tutti e ne subisce %d; gli alleati non subiscono nulla."%[hero.name,tank_subisce],19,Color(.84,.86,.92))
 var skip=sheet_card(body,"FACCIA SALTA",Color(.80,.80,.88))
 sheet_icon_row(skip,"skip_turn","%s salta il turno: non attacca, non cura e non si difende quel round. Assegnala a chi ha meno bisogno di agire, oppure usala per completare un Tris: tre Salta assegnate danno comunque il Tris (+10%% danni del party)." % hero.name,20)
 # Abilita' unica: icona dedicata ability_<id>.png (fallback sprite
 # frontale per Vesper, icona non ancora fornita) + spiegazione lunga.
 var ability=sheet_card(body,"ABILITÀ UNICA — %s"%sheet.ability_name.to_upper(),Color(1,.84,.42))
 var arow=HBoxContainer.new(); arow.add_theme_constant_override("separation",14); arow.mouse_filter=Control.MOUSE_FILTER_IGNORE; ability.add_child(arow)
 var ability_icon_path="res://assets/icons/ability_%s.png"%id
 var aicon=TextureRect.new(); aicon.texture=load(ability_icon_path if ResourceLoader.exists(ability_icon_path) else "res://assets/heroes/%s_front.webp"%id); aicon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; aicon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 aicon.custom_minimum_size=Vector2(92,92); aicon.mouse_filter=Control.MOUSE_FILTER_IGNORE
 if not ResourceLoader.exists(ability_icon_path): aicon.modulate=SPRITE_BRIGHT
 arow.add_child(aicon)
 sheet_label(arow,sheet.ability_long,20)
 sheet_label(ability,detail.ability,19,Color(.84,.86,.92))
 var tips=sheet_card(body,"CONSIGLI",Color(.85,.85,.95))
 sheet_label(tips,sheet.tips,20)
 # Potenziamenti abilita' (5) con requisiti e stato.
 var ups=sheet_card(body,"POTENZIAMENTI ABILITÀ %d/5"%alfa_owned_count(id),Color(1,.82,.38))
 sheet_label(ups,"Cinque potenziamenti permanenti che modificano le abilità di %s. Ognuno costa 1 Stella Nera (miniboss +1, boss +2) e richiede il livello account indicato, in ordine."%hero.name,19,Color(.84,.86,.92))
 var nodes=TALENT_TREES[id].branches[0][1]
 for tier in 5:
  var owned=has_talent_node(id,0,tier)
  sheet_icon_row(ups,"black_star","%s %d. %s · Account Lv %d · 1 Stella Nera — %s"%["✓" if owned else "🔒",tier+1,nodes[tier][0],ALFA_ACCOUNT_LEVELS[tier],talent_desc(id,0,tier)],19)
 var prog=sheet_card(body,"PROGRESSIONE",Color(.85,.85,.95))
 sheet_label(prog,"In spedizione Lordran %s parte da Lv 1 e sale con le Stelle Gialle della run: tasto Party sulle mappe e nelle aree sicure. Drop: 2 Stelle Gialle per nodo vinto la prima volta nella run, +1 contro elite/miniboss/boss. Salire costa Stelle pari al livello attuale (Lv1→2 costa 1, Lv2→3 costa 2, Lv3→4 costa 3). Ogni livello: +3%% HP massimi e +2,5%% ATK. Fine spedizione o sconfitta: livelli e Stelle Gialle si azzerano. Nel Fiume della Vita gli eroi sono al livello account (%d/70). Stelle Nere permanenti: %d."%[hero.name,account_level(),int(state.black_stars)],20)
 if str(state.get("migration_notice",""))!="": sheet_label(prog,str(state.migration_notice),19,Color(1,.82,.38))
 # Footer fisso: livello + potenziamenti, come nella scheda Alloggi.
 var bw=(footer_w-12)/2.0
 var lvl=overlay_button("Livello: solo in spedizione\n(tasto Party · Stelle Gialle)",Vector2(footer_x,vs.y-86),Vector2(bw,64),func(): pass,18); lvl.disabled=true; lvl.alignment=HORIZONTAL_ALIGNMENT_RIGHT
 ui_icon("yellow_star",Vector2(footer_x+8,vs.y-80),Vector2(52,52),Color(1,1,1,.4))
 var up=overlay_button("Potenziamenti abilità %d/5 · Nere %d"%[alfa_owned_count(id),int(state.black_stars)],Vector2(footer_x+bw+12,vs.y-86),Vector2(bw,64),func(): talent_selected_branch=0; talent_selected_tier=mini(alfa_owned_count(id),4); show_talent_tree(),20)
 up.alignment=HORIZONTAL_ALIGNMENT_RIGHT; ui_icon("black_star",Vector2(footer_x+bw+20,vs.y-80),Vector2(52,52))

func lodgings_talent_button(rect):
 var id=lodgings_selected; ensure_progression()
 var bw=(rect.size.x-48)/2.0
 var lvl=overlay_button("Livello: solo in spedizione (Party)",Vector2(rect.position.x+18,rect.position.y+rect.size.y-126),Vector2(bw,52),func(): pass,17); lvl.disabled=true; lvl.alignment=HORIZONTAL_ALIGNMENT_RIGHT
 ui_icon("yellow_star",Vector2(rect.position.x+24,rect.position.y+rect.size.y-122),Vector2(44,44),Color(1,1,1,.4))
 var b=overlay_button("Potenziamenti abilità %d/5 · Nere %d"%[alfa_owned_count(id),int(state.black_stars)],Vector2(rect.position.x+30+bw,rect.position.y+rect.size.y-126),Vector2(bw,52),func(): talent_selected_branch=0; talent_selected_tier=mini(alfa_owned_count(id),4); show_talent_tree(),19)
 b.alignment=HORIZONTAL_ALIGNMENT_RIGHT; ui_icon("black_star",Vector2(rect.position.x+36+bw,rect.position.y+rect.size.y-122),Vector2(44,44))
 lodgings_label("In spedizione: 2 Stelle Gialle a nodo (+1 elite/miniboss/boss), salire costa il livello attuale · 1 Stella Nera = 1 potenziamento (account 10/20/30/40/50)",Vector2(rect.position.x+18,rect.position.y+rect.size.y-66),Vector2(rect.size.x-36,52),16,HORIZONTAL_ALIGNMENT_CENTER,Color(.84,.86,.92))
 return b
func continent_hotspot(name,img_rect,norm,fn,locked=false):
 var b=city_hotspot(name,img_rect,norm,fn,19,44)
 b.add_theme_font_size_override("font_size",26)
 b.add_theme_stylebox_override("normal",panel_style(Color(0,0,0,.30 if not locked else .55)))
 if locked:
  b.disabled=true; b.add_theme_color_override("font_disabled_color",Color(.75,.75,.8))
 return b
func show_portal_continents():
 screen="portal_continents"; begin_overlay("",.98); play_music("portal")
 var vs=get_viewport_rect().size
 overlay_label("PORTALE",Vector2(0,18),Vector2(vs.x,64),44)
 overlay_label("Tocca un continente",Vector2(0,82),Vector2(vs.x,42),24)
 var iw=minf(vs.x-32,(vs.y-330)*16.0/9.0); var ih=iw*9.0/16.0
 var img_rect=Rect2(Vector2((vs.x-iw)/2,132+maxf(0,(vs.y-330-ih)/2)),Vector2(iw,ih))
 var map=TextureRect.new(); map.texture=load("res://assets/backgrounds/portal_continents.jpg"); map.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; map.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; map.position=img_rect.position; map.size=img_rect.size; overlay.add_child(map)
 continent_hotspot("I · VEYRATH\nCittà hub",img_rect,Rect2(.045,.035,.415,.47),show_town)
 continent_hotspot("II · LORDRAN",img_rect,Rect2(.525,.015,.44,.47),show_lordran_start_choice)
 continent_hotspot("IV · LUMIÈRE\n🔒 Bloccata",img_rect,Rect2(.04,.50,.435,.47),func(): pass,true)
 if new_tokyo_unlocked(): continent_hotspot("III · NEW TOKYO\nSbloccata ✓",img_rect,Rect2(.515,.47,.455,.50),show_new_tokyo)
 else: continent_hotspot("III · NEW TOKYO\n🔒 Sconfiggi Aurelian",img_rect,Rect2(.515,.47,.455,.50),func(): pass,true)
 var hemisphere=overlay_button("Spostati al secondo emisfero (coming soon)",Vector2(maxf(16,(vs.x-760)/2),vs.y-178),Vector2(minf(vs.x-32,760),82),func(): pass,30)
 hemisphere.disabled=true; hemisphere.add_theme_color_override("font_disabled_color",Color(.78,.78,.84)); hemisphere.add_theme_stylebox_override("disabled",panel_style(Color(0,0,0,.62)))
 overlay_button("← Portale",Vector2((vs.x-260)/2,vs.y-82),Vector2(260,62),show_portal,25)

# Dialogo canonico di Salvatore (28 dicembre 2026): Vehra alla prima
# interazione col Portale. Testo ESATTO, didascalie incluse; le pagine
# raggruppano didascalia + battuta seguente senza cambiare una parola.
# La grafia "Vhera" nel testo è quella del dialogo e non va corretta.
# 30 dicembre 2026: la parte sul Fiume della Vita e' stata SEPARATA in
# VEHRA_RIVER_FIRST_DIALOGUE (parte solo al primo ingresso nel River).
# Qui restano Portale, continenti e rune (5 slot); dalla pagina di chiusura
# e' stata tolta solo la frase sugli eroi blu.
const VEHRA_PORTAL_FIRST_DIALOGUE=[
 "[Veyrath, davanti al Portale. Vhera è lì, seduta su una cassa di legno, con la scopa in mano. Il Portale pulsa lentamente alle sue spalle. Fuffi, il gatto invisibile, dorme accanto a lei.]\n\nVHERA:\nAh. Sei tu. Chi sei? No, aspetta. Non importa. Siediti. No, non sederti. Anzi, siediti. Facciamo che sei seduto.",
 "[Indica il Portale con la scopa.]\n\nQuesto è il Portale. Si chiama Portale perché... perché è un portale. Non mi pagano abbastanza per spiegare meglio. Io sono Vhera. Sono la più vecchia di Veyrath. Non chiedermi quanto vecchia, perché non lo so nemmeno io. E il mio Bob... no, non è \"il mio Bob\". È Bob. Il sindaco. Che è anche mio marito. Purtroppo.",
 "[Pausa. Si corregge.]\n\nMi ha chiesto di sposarlo. O di pagargli da bere. Non ricordo. Forse entrambe. Comunque: è mio marito. Ecco. L'ho detto. Adesso mi sento meglio. Un po' peggio. Comunque.",
 "[Si raddrizza, tono da \"professoressa\".]\n\nEcco come funziona, perché Bob è ubriaco. O è inutile. Spesso entrambe le cose. Il Portale ti porta negli altri continenti. Ma non tutti. Per ora c'è Lordran. Quello con le cattedrali. Quello con i cavalieri. Quello che... vabbè, ci siamo capiti. Gli altri sono bloccati. O in arrivo. \"In arrivo\" è la parola che usano quelli che non lo sanno.",
 "[Indica il Portale.]\n\nPoi ci sono le rune. Cinque slot. Cinque. Come le dita. No, quelle sono dieci. Cinque. Come... cinque. Vabbè, cinque.\n\nLe rune le metti qui. Negli slot. E non potenziano te. Potenziano tutto il party. Tutto. Anche quello che non ti piace. Anche quello che vorresti lasciare a casa. Tutto.",
 "Le puoi cambiare prima di partire. Le puoi togliere. Le puoi rimettere. Non si perdono. Non si perdono mai. Come mio marito. No, aspetta, quello si perde. Ogni volta. Torna sempre. Ma si perde. Vabbè, le rune non si perdono. Quelle sì.",
 "[Si appoggia alla scopa. Sorriso sdentato.]\n\nComunque. Io sono l'unica persona seria qui. L'unica che spiega le cose. Bob beve. I cavalieri sono tanti. I francesi tagliano teste. E io sono qui. A spiegare. A spiegare a te. Che sei... chi sei?",
 "[Pausa. Si volta verso il Portale.]\n\nMa dai. Entra. Vai a Lordran. Fai qualcosa. Io ti aspetto qui. Con la scopa. E con Fuffi. Che dorme. Ma c'è."]
func show_vehra_portal_dialogue(step):
 vehra_portal_step=clampi(step,0,VEHRA_PORTAL_FIRST_DIALOGUE.size()-1); screen="vehra_portal_dialogue"; begin_overlay("res://assets/backgrounds/portal_continents.jpg",.42); play_music("portal")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 # Vehra grande davanti al Portale, pannello dialogo in basso.
 var bh=vs.y*(.58 if land else .50); var bw2=bh*.64
 npc_sprite("res://assets/npc/vehra_front.png",Vector2((vs.x-bw2)/2,4),Vector2(bw2,bh))
 var pw=minf(920,vs.x-32); var ph=minf(520 if land else 600,vs.y*(.64 if land else .50)); var px=(vs.x-pw)/2; var py=vs.y-ph-18
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.96))); overlay.add_child(panel)
 overlay_label("Vehra, la più anziana di Veyrath",Vector2(px+28,py+14),Vector2(pw-56,52),32,HORIZONTAL_ALIGNMENT_LEFT)
 var body=overlay_label(VEHRA_PORTAL_FIRST_DIALOGUE[vehra_portal_step],Vector2(px+28,py+72),Vector2(pw-56,ph-168),23 if land else 24,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var last=vehra_portal_step>=VEHRA_PORTAL_FIRST_DIALOGUE.size()-1
 var next_fn=func():
  if last:
   state["vehra_portal_dialogue_seen"]=true; save_game(); show_portal()
  else: show_vehra_portal_dialogue(vehra_portal_step+1)
 overlay_button("Concludi dialogo" if last else "Continua",Vector2(px+28,py+ph-88),Vector2(pw-56,68),next_fn,27)
# Dialogo Vehra sul Fiume della Vita (separato dal Portale, 30 dicembre
# 2026): parte SOLO al primo ingresso nel River (flag
# vehra_river_dialogue_seen), agganciato in testa a show_river() cosi' il
# River a 100 piani lo eredita senza modifiche.
# Testo: pagine di Salvatore ancora vere (intro Fiume, echi bluastri,
# chiusura) + pagine riscritte da Muse per le regole nuove (100 piani,
# accessibile subito, reliquia temporanea a fine piano senza limite,
# runa ogni 3 piani). RIMOSSE le pagine non piu' vere: mini-boss, 3
# difficolta', requisiti Account Lv 15/35/65, nemici Lv 20/40/70,
# "non entrare sotto-livello".
const VEHRA_RIVER_FIRST_DIALOGUE=[
 "[Si sporge in avanti, quasi cospiratoria.]\n\nPoi c'è il Fiume della Vita. Si chiama Fiume della Vita perché... boh. Non lo so. Nessuno lo sa. Ma è un posto. È un posto speciale. Lo raggiungi da qui, dal Portale. È separato dai continenti. Non è un continente. È un fiume. Della vita. O della morte. Il nome non è chiarissimo. Ma è un posto. C'è.",
 "Al Fiume combatti contro eroi a caso. E sono... come dire... versioni bluastre. Echi. Echi di eroi normali. Ma blu. Come i miei nipoti quando faceva freddo. Ma più organizzati.",
 "[Alza un dito.]\n\nSi scende. Cento piani. Cento. Non dieci. Non cinquanta. Cento. E puoi entrarci da subito: niente requisiti, niente \"torna quando sei più forte\". Se vuoi morire al piano uno, è un tuo diritto. Io non giudico. Giudico un po'.",
 "[Alza due dita.]\n\nA fine piano prendi una reliquia temporanea. Una a piano. E non c'è un limite: quante ne vuoi, tante ne tieni. Durano solo qui dentro, nella discesa. Fuori dal Fiume non esistono. Come le promesse di Bob.",
 "[Alza tre dita, poi guarda la mano, poi la abbassa.]\n\nOgni tre piani, una runa. Tre piani, una runa. Quelle invece te le porti a casa: le metti nei cinque slot del party, al Portale. Cinque. Come... cinque. Sì.",
 "[Agita la scopa.]\n\nDrafti Tank, DPS e Supporto, come in spedizione. Ma niente Patto col Diavolo: qui il Diavolo non c'entra, c'entrano gli echi blu. E se perdi, non perdi le rune che hai già. Quello è importante. Fattene una ragione. Le rune restano. Il resto... il resto è negoziabile.",
 "[Si appoggia alla scopa. Sorriso sdentato.]\n\nScendi fin dove arrivi. Piano dopo piano. E quando torni su, io sono qui. Con la scopa. E con Fuffi. Che dorme. Ma c'è."]
func show_vehra_river_dialogue(step):
 vehra_river_step=clampi(step,0,VEHRA_RIVER_FIRST_DIALOGUE.size()-1); screen="vehra_river_dialogue"; begin_overlay("res://assets/backgrounds/river_of_life.jpg",.42); play_music("portal")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 var bh=vs.y*(.58 if land else .50); var bw2=bh*.64
 npc_sprite("res://assets/npc/vehra_front.png",Vector2((vs.x-bw2)/2,4),Vector2(bw2,bh))
 var pw=minf(920,vs.x-32); var ph=minf(520 if land else 600,vs.y*(.64 if land else .50)); var px=(vs.x-pw)/2; var py=vs.y-ph-18
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.96))); overlay.add_child(panel)
 overlay_label("Vehra, la più anziana di Veyrath",Vector2(px+28,py+14),Vector2(pw-56,52),32,HORIZONTAL_ALIGNMENT_LEFT)
 var body=overlay_label(VEHRA_RIVER_FIRST_DIALOGUE[vehra_river_step],Vector2(px+28,py+72),Vector2(pw-56,ph-168),23 if land else 24,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var last=vehra_river_step>=VEHRA_RIVER_FIRST_DIALOGUE.size()-1
 var next_fn=func():
  if last:
   state["vehra_river_dialogue_seen"]=true; save_game(); show_river()
  else: show_vehra_river_dialogue(vehra_river_step+1)
 overlay_button("Concludi dialogo" if last else "Continua",Vector2(px+28,py+ph-88),Vector2(pw-56,68),next_fn,27)
func show_portal():
 # Prima interazione col Portale: dialogo completo di Vehra, una volta sola.
 # Il flag si segna solo a dialogo concluso: se chiudi a metà, riparte.
 if not bool(state.get("vehra_portal_dialogue_seen",false)):
  show_vehra_portal_dialogue(0); return
 screen="portal"; ensure_runes(); begin_overlay("res://assets/backgrounds/portal_continents.jpg",.72); play_music("portal")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 overlay_label("PORTALE",Vector2(0,24),Vector2(vs.x,64),46)
 overlay_label("Account Lv %d/70 · %s · Collezione rune %d/60"%[account_level(),rune_text(),state.rune_collection.size()],Vector2(96,92),Vector2(vs.x-192,64),20)
 # Vehra al Portale: spiega rune, Fiume della Vita e le tre scelte.
 npc_sprite("res://assets/npc/vehra_front.png",Vector2(14,10),Vector2(76,124))
 var bw=minf(680,vs.x-48); var bx=(vs.x-bw)/2; var bh=96.0 if land else 120.0; var gap=20.0; var by=maxf(172,(vs.y-(bh*3+gap*2+92))/2)
 overlay_button("Cambia continente\nLordran e gli altri continenti",Vector2(bx,by),Vector2(bw,bh),show_portal_continents,30)
 overlay_button("Vai al Fiume della Vita\n100 piani · reliquie temporanee · runa ogni 3 piani",Vector2(bx,by+bh+gap),Vector2(bw,bh),show_river,30)
 overlay_button("Equipaggia rune\n5 slot party · possedute %d/60"%state.rune_collection.size(),Vector2(bx,by+2*(bh+gap)),Vector2(bw,bh),show_runes,30)
 var row_y=by+3*bh+2*gap+18; var half_w=minf(330.0,(bw-16)/2)
 overlay_button("Parla con Vehra",Vector2(vs.x/2-half_w-8,row_y),Vector2(half_w,62),func(): show_veyrath_npc("vehra",show_portal),24)
 overlay_button("← Veyrath",Vector2(vs.x/2+8,row_y),Vector2(half_w,62),show_town,25)
func show_runes():
 screen="runes"; ensure_runes(); begin_overlay("res://assets/backgrounds/portal_continents.jpg",.88); play_music("portal")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 overlay_label("RUNE DEL PARTY · 5 SLOT",Vector2(0,8),Vector2(vs.x,48),34 if land else 30)
 overlay_label("Tocca uno slot, poi una runa posseduta. Le rune si ottengono solo al Fiume della Vita. Collezione %d/60 (30 Comuni · 20 Rare · 10 Epiche)"%state.rune_collection.size(),Vector2(20,56),Vector2(vs.x-40,52),18)
 var slot_w=(vs.x-56)/5.0
 for i in 5:
  var id=state.equipped_runes[i]; var r=rune_by_id(id)
  var txt="SLOT %d\n%s"%[i+1,r[1] if not r.is_empty() else "— vuoto —"]
  var b=overlay_button(txt,Vector2(16+i*(slot_w+6),112),Vector2(slot_w,76),func(): rune_slot_selected=i; play_sfx("click"); show_runes(),17)
  var st=gold_panel(Color(.20,.14,.04,.98) if i==rune_slot_selected else Color(.05,.05,.09,.96))
  if not r.is_empty(): st.border_color=rune_rarity_color(r[2])
  if i==rune_slot_selected: st.set_border_width_all(5)
  b.add_theme_stylebox_override("normal",st); b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 var filters=[["tutte","Tutte"],["comune","Comuni"],["rara","Rare"],["epica","Epiche"]]
 var fw=(vs.x-50)/4.0
 for i in filters.size():
  var fb=overlay_button(filters[i][1],Vector2(16+i*(fw+6),198),Vector2(fw,50),func(): rune_filter=filters[i][0]; rune_page=0; show_runes(),20)
  if rune_filter==filters[i][0]: fb.add_theme_stylebox_override("normal",gold_panel(Color(.25,.17,.04,.98)))
 var pool=[]
 for r in PARTY_RUNES:
  if rune_filter=="tutte" or r[2]==rune_filter: pool.append(r)
 var per_page=12; var pages=maxi(1,int(ceil(float(pool.size())/per_page))); rune_page=clampi(rune_page,0,pages-1)
 var cols=3 if land else 2; var rows=int(ceil(float(per_page)/cols))
 var gy=258.0; var gh=vs.y-gy-84; var cw=(vs.x-32-(cols-1)*10)/cols; var ch=(gh-(rows-1)*10)/rows
 for j in per_page:
  var idx=rune_page*per_page+j
  if idx>=pool.size(): break
  var r=pool[idx]; var owned=state.rune_collection.has(r[0]); var equipped=state.equipped_runes.has(r[0])
  var x=16+(j%cols)*(cw+10); var y=gy+(j/cols)*(ch+10)
  var btn=overlay_button("%s%s · %s\n%s%s"%["✓ " if equipped else "",r[1],r[2].to_upper(),r[5],"" if owned else "\nNon posseduta: si trova nel Fiume della Vita"],Vector2(x,y),Vector2(cw,ch),toggle_rune.bind(r[0]),16 if land else 15)
  btn.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; btn.alignment=HORIZONTAL_ALIGNMENT_LEFT; btn.disabled=not owned
  var st=gold_panel(Color(.18,.12,.04,.98) if equipped else Color(.05,.05,.09,.96) if owned else Color(.035,.035,.05,.92))
  st.border_color=rune_rarity_color(r[2]); st.set_border_width_all(4 if equipped else 2); btn.add_theme_stylebox_override("normal",st)
  btn.add_theme_color_override("font_color",Color(1,.95,.85) if owned else Color(.58,.60,.68))
 var nav_y=vs.y-72; var prev=overlay_button("← Pagina",Vector2(16,nav_y),Vector2(180,58),func(): rune_page=maxi(0,rune_page-1); show_runes(),20); prev.disabled=rune_page<=0
 overlay_label("Pagina %d/%d"%[rune_page+1,pages],Vector2(206,nav_y+8),Vector2(vs.x-412,42),20)
 var nxt=overlay_button("Pagina →",Vector2(vs.x-196,nav_y),Vector2(180,58),func(): rune_page=mini(pages-1,rune_page+1); show_runes(),20); nxt.disabled=rune_page>=pages-1
 overlay_button("← Portale",Vector2(vs.x/2-130,nav_y),Vector2(260,58),show_portal,22)
# --- RIVER OF LIFE: discesa 100 piani (Salvatore, 30 dicembre 2026) ---
# Regole (numeri espliciti anche in gioco, schermata ingresso/piano):
# - Accessibile subito dal Portale, niente requisiti/difficolta'/Patto.
#   Draft Tank/DPS/Supporto a ogni nuova discesa, si parte dal piano 1.
# - Nemici: Echi bluastri degli eroi. Piano 1: 1 Eco; 2-5: 2 Echi (piano 2:
#   2, vedi river_make_enemies); 6-99: 3 Echi (1 Tank, 1 DPS, 1 Supporto);
#   ogni 10 piani: 1 Eco Boss solo, barre vita 1 (piani 10-30), 2 (40-70),
#   3 (80-100). Livello Eco = 1+round((piano-1)*0.7): piano1 Lv1, 25 Lv18,
#   50 Lv35, 75 Lv53, 100 Lv70. HP/ATK da stats base eroe con scaling eroe
#   (+3% HP/+2,5% ATK per livello) x moltiplicatori di fascia (river_band),
#   Eco Boss HP/barra x4,5 (1 barra) x2,8 (2) x2,2 (3), ATK x1,25.
# - Fine piano: scelta 1 reliquia temporanea su 3, illimitate, attive solo
#   nel Fiume, perse a fine discesa. Rarita' delle 3 scelte: boss (10..100)
#   3 Leggendarie; piani 1-29: 3 Base; 30-59: 2 Base+1 Epica; 60-89:
#   1 Base+2 Epiche; 91-99: 3 Epiche. Niente doppioni nella discesa; se una
#   rarita' e' esaurita si scende di rarita'. 5 reliquie legate a
#   spedizione/viaggio/elite/buio non vengono offerte (Debito, Bussola,
#   Pipistrello, Pillager's Crown, Scrigno del Tesoro): sarebbero morte qui.
# - Runa permanente ogni 3 piani (3,6,...,99) + Epica al 100, SOLO la prima
#   volta che quel piano viene completato nel ciclo: Comune piani 3-45 (15),
#   Rara 48-75 (10), Epica 78-99 (8) + 100 (1) = 34 rune a discesa completa.
#   Completato il piano 100 il ciclo si rinnova (piani runa e ricompense
#   prima-volta azzerati): la collezione 60 (30C/20R/10E) si chiude in 2
#   discese complete. Rarita' gia' completa: sostituto oro/Schegge esplicito.
# - Ricompense prima volta nel ciclo: oro 10+piano, Schegge solo boss
#   1+piano/20, XP account 2+piano/4, Stella Gialla ai piani multipli di 5,
#   +1 Gialla e +1 Nera ai boss (piano 100: +2 Nere, premio +1000 oro e
#   +20 Schegge inclusi). Piano gia' completato nel ciclo: oro 25%, niente
#   Schegge/XP/Stelle/runa (reliquia si'). Oro/Schegge subito permanenti.
# - HP: fine piano cura 15% HP max agli eroi vivi (morti restano morti);
#   boss sconfitto = checkpoint: cura piena + rianima tutti (tranne Malenia
#   morta da Ultima Lama). Estus NON si ricarica nel Fiume (solo Veyrath) e
#   le cariche della discesa sono fotografate a inizio run: passare da
#   Veyrath a meta' discesa non le ricarica. Rune equipaggiate idem.
# - Uscita volontaria/sconfitta: discesa finita, reliquie perse; oro,
#   Schegge, XP, Stelle e rune gia' ottenuti restano. Nessuna penalita' da
#   spedizione Lordran. La discesa attiva e' salvata (piano, fase, party,
#   HP, reliquie): chiudendo il gioco si riprende da dove si era. Niente
#   ripartenza da checkpoint: le reliquie accumulate devono restare coerenti
#   con la difficolta' dei piani alti, quindi una discesa nuova riparte da 1.
# - Con una spedizione Lordran attiva non si scende (e viceversa): i due
#   sistemi condividono party/reliquie temporanee e non devono distruggersi.
func ensure_river():
 if not state.has("river_record"): state["river_record"]=0
 if not state.has("river_completions"): state["river_completions"]=0
 if not state.has("river_cycle"): state["river_cycle"]=1
 if not state.has("river_cycle_cleared"): state["river_cycle_cleared"]=0
 if not state.has("river_rune_claimed") or not state.river_rune_claimed is Array: state["river_rune_claimed"]=[]
 state["river_record"]=clampi(int(state.river_record),0,100); state["river_completions"]=maxi(0,int(state.river_completions))
 state["river_cycle"]=maxi(1,int(state.river_cycle)); state["river_cycle_cleared"]=clampi(int(state.river_cycle_cleared),0,100)
 state.river_rune_claimed=state.river_rune_claimed.filter(func(f): return int(f)>=3 and int(f)<=100)
 if not state.has("river_run") or not state.river_run is Dictionary: state["river_run"]={}
 var run=state.river_run
 if not run.has("active"): run["active"]=false
 if not run.has("floor"): run["floor"]=1
 if not run.has("phase"): run["phase"]="floor"
 if not run.has("last_cleared"): run["last_cleared"]=0
 if not run.has("last_loot") or not run.last_loot is Array: run["last_loot"]=[]
 if not run.has("last_messages") or not run.last_messages is Array: run["last_messages"]=[]
 if not run.has("estus"): run["estus"]=0
 if not run.has("runes") or not run.runes is Array: run["runes"]=[]
 run["floor"]=clampi(int(run.floor),1,100); run["last_cleared"]=clampi(int(run.last_cleared),0,100)
 return run
func river_run(): return ensure_river()
func river_run_active(): return bool(ensure_river().get("active",false))
func expedition_active_now(): return bool(state.get("expedition",false)) or bool(expedition_state().get("active",false))
func river_echo_level(f): return 1+int(round((f-1)*0.7))
func river_band(f):
 # [moltiplicatore HP, moltiplicatore ATK] per fascia di piano.
 if f<=10: return [0.80,0.60]
 if f<=25: return [0.85,0.85]
 if f<=50: return [0.85,1.00]
 if f<=75: return [0.95,1.15]
 return [1.30,1.20]
func river_first_time(f): ensure_river(); return f>int(state.river_cycle_cleared)
func river_floor_rewards(f,first):
 # [oro, Schegge, XP account] base, prima dei modificatori reliquia.
 if not first: return [maxi(1,int((10+f)/4)),0,0]
 var gold=10+f+(1000 if f==100 else 0)
 var shards=(1+int(f/20)) if f%10==0 else 0
 if f==100: shards+=20
 return [gold,shards,2+int(f/4)]
func river_rune_rarity(f):
 if f==100: return "epica"
 if f%3!=0: return ""
 if f<=45: return "comune"
 if f<=75: return "rara"
 return "epica"
func river_next_rune_floor(f):
 for n in range(f,101):
  if river_rune_rarity(n)!="": return n
 return 0
func river_relic_rarities(f):
 if f%10==0: return ["legendary","legendary","legendary"]
 if f<=29: return ["base","base","base"]
 if f<=59: return ["base","base","epic"]
 if f<=89: return ["base","epic","epic"]
 return ["epic","epic","epic"]
func river_rarity_text(r): return "BASE" if r=="base" else "EPICA" if r=="epic" else "LEGGENDARIA"
func river_make_enemies(f):
 var lvl=river_echo_level(f); var band=river_band(f); var out=[]
 if f%10==0:
  var ids=HEROES.keys(); var id=ids[randi()%ids.size()]; var base=HEROES[id]
  var bars=1 if f<=30 else 2 if f<=70 else 3
  var per=4.5 if bars==1 else 2.8 if bars==2 else 2.2
  var hp=int(round(base.hp*(1.0+(lvl-1)*.03)*band[0]*per)); var atk=int(round(base.atk*(1.0+(lvl-1)*.025)*band[1]*1.25))
  out.append({"name":"Eco Boss di %s · Lv %d"%[base.name,lvl],"hp":hp,"maxhp":hp,"atk":atk,"img":"","hero_id":id,"river":true,"river_boss":true,"river_boss_bars":bars,"status":{},"flip":false})
  return out
 var roles=["Tank","DPS","Supporto"] if f>=6 else (["Tank","DPS"] if f>=3 else ["DPS"] if f==1 else ["Tank","Supporto"])
 for role in roles:
  var pool=[]
  for id in HEROES:
   if HEROES[id].role==role: pool.append(id)
  var id=pool[randi()%pool.size()]; var base=HEROES[id]
  var hp=int(round(base.hp*(1.0+(lvl-1)*.03)*band[0])); var atk=int(round(base.atk*(1.0+(lvl-1)*.025)*band[1]))
  out.append({"name":"Eco di %s · Lv %d"%[base.name,lvl],"hp":hp,"maxhp":hp,"atk":atk,"img":"","hero_id":id,"river":true,"status":{},"flip":false})
 return out
func river_rules_text():
 return "100 piani, accessibile subito, niente Patto. Draft Tank/DPS/Supporto, si parte dal piano 1 con gli eroi al livello account. Le Stelle Gialle del Fiume si convertono in oro permanente (50 l'una): si spendono solo in spedizione Lordran.\nNemici: Echi bluastri (piano 1: 1 Eco · 2-5: 2 · 6-99: 3, Tank+DPS+Supporto · ogni 10: Eco Boss solo, barre vita 1/2/3). Livello Eco: piano 1 Lv 1 · 25 Lv 18 · 50 Lv 35 · 75 Lv 53 · 100 Lv 70.\nFine piano: scegli 1 reliquia temporanea su 3 (illimitate, solo nel Fiume, perse a fine discesa). Boss: scelte Leggendarie.\nRuna permanente ogni 3 piani, solo prima volta nel ciclo: Comune piani 3-45 · Rara 48-75 · Epica 78-100. Piano 100 completato = ciclo rinnovato.\nFine piano cura 15% HP max ai vivi; boss sconfitto = checkpoint cura piena + rianima tutti. Estus non si ricarica nel Fiume.\nUscita/sconfitta: reliquie perse, ma oro/Schegge/XP/Stelle/rune gia' presi restano. La discesa attiva si salva: puoi chiudere e riprendere."
func show_river():
 # Primo ingresso nel River: dialogo Vehra dedicato (flag separato dal Portale).
 if not bool(state.get("vehra_river_dialogue_seen",false)):
  show_vehra_river_dialogue(0); return
 ensure_river(); ensure_runes(); screen="river"; begin_overlay("res://assets/backgrounds/river_of_life.jpg",.58); play_music("portal")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y; var run=river_run(); var active=river_run_active()
 overlay_label("FIUME DELLA VITA · 100 PIANI",Vector2(0,14),Vector2(vs.x,54),40 if land else 36)
 overlay_label("Record: piano %d/100 · Discese completate: %d · Ciclo %d (piano max ciclo %d) · Rune %d/60 · Account Lv %d/70"%[int(state.river_record),int(state.river_completions),int(state.river_cycle),int(state.river_cycle_cleared),state.rune_collection.size(),account_level()],Vector2(20,68),Vector2(vs.x-40,40),19)
 var pw=minf(980,vs.x-36); var px=(vs.x-pw)/2; var rules_h=vs.y*(.38 if land else .40); var ry=112.0
 var panel=Panel.new(); panel.position=Vector2(px,ry); panel.size=Vector2(pw,rules_h); panel.mouse_filter=Control.MOUSE_FILTER_IGNORE; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.05,.09,.92))); overlay.add_child(panel)
 var rules=overlay_label(river_rules_text(),Vector2(px+22,ry+12),Vector2(pw-44,rules_h-24),15 if land else 18,HORIZONTAL_ALIGNMENT_LEFT); rules.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var bw=minf(760,vs.x-48); var bx=(vs.x-bw)/2; var bh=64.0 if land else 78.0; var gap=12.0
 var by=ry+rules_h+16
 if active:
  var phase_text="piano %d da affrontare"%int(run.floor) if run.phase=="floor" else "reliquia del piano %d da scegliere"%int(run.last_cleared) if run.phase=="relic" else "piano %d completato, prossimo piano %d"%[int(run.last_cleared),int(run.floor)] if run.phase=="cleared" else "piano 100 completato"
  overlay_button("Riprendi la discesa · %s\nParty: %s · Reliquie temporanee: %d"%[phase_text,party_text(),expedition_state().relics.size()],Vector2(bx,by),Vector2(bw,bh+18),resume_river_run,23)
  var half=(bw-12)/2
  overlay_button("Visualizza reliquie temporanee (%d)"%expedition_state().relics.size(),Vector2(bx,by+bh+30),Vector2(half,bh),func(): river_relic_page=0; show_river_relics(show_river),21)
  overlay_button("Abbandona la discesa\n(reliquie perse, bottino resta)",Vector2(bx+half+12,by+bh+30),Vector2(half,bh),func(): ask_advance("Abbandonare la discesa al piano %d?\nLe %d reliquie temporanee vanno perse. Oro, Schegge, XP, Stelle e rune gia' ottenuti restano."%[int(run.floor),expedition_state().relics.size()],func(): end_river_run(); show_river(),show_river),21)
 else:
  var blocked=expedition_active_now()
  var b=overlay_button(("Spedizione Lordran attiva: estrai o concludi quella prima di scendere" if blocked else "Scendi dal piano 1 · Draft Tank/DPS/Supporto\n(niente Patto · reliquie temporanee illimitate)"),Vector2(bx,by),Vector2(bw,bh+18),start_river_draft,23)
  b.disabled=blocked
  overlay_button("Visualizza reliquie temporanee (0: nessuna discesa attiva)",Vector2(bx,by+bh+30),Vector2(bw,bh),func(): river_relic_page=0; show_river_relics(show_river),21)
 overlay_button("← Portale",Vector2((vs.x-300)/2,by+2*bh+42),Vector2(300,58),show_portal,24)
 draw_advance_confirm()
func start_river_draft():
 if expedition_active_now() or river_run_active(): show_river(); return
 draft_mode="river"; combat_context="river"; start_draft()
func start_river_run():
 # Conferma draft River: nuova discesa dal piano 1, contatori reliquia azzerati.
 draft_mode="expedition"; combat_context="river"; state.revives=0; ensure_river(); ensure_estus(); ensure_runes()
 var es=expedition_state(); es.relics=[]; es["pact"]=""; es.hero_deaths=[]; es["attack_count"]=0; es["tris_count"]=0; es["gold_collected"]=0; es["debt_count"]=0; es["divine_tris_bonus"]=0; es["nix_catalyst"]=0; es["nix_vials"]=0; es["nix_effects"]=0; clear_run_progression(es)
 for h in party: h.hp=h.maxhp
 sync_relic_maxhp()
 for h in party: h.hp=h.maxhp
 state["river_run"]={"active":true,"floor":1,"phase":"floor","last_cleared":0,"last_loot":[],"last_messages":[],"estus":int(state.estus),"runes":state.equipped_runes.duplicate()}
 river_preview=[]; river_preview_floor=0; save_game(); show_river_floor()
func resume_river_run():
 if not river_run_active(): show_river(); return
 if party.size()!=3:
  river_run()["active"]=false; expedition_state().relics=[]; save_game(); show_river(); return
 combat_context="river"; draft_mode="expedition"; ensure_estus(); ensure_runes()
 # Fotografia di inizio discesa: Estus e rune equipaggiate non cambiano
 # passando da Veyrath/Portale a meta' discesa.
 state.estus=clampi(int(river_run().get("estus",state.estus)),0,int(state.estus_max))
 if river_run().runes.size()==5:
  var eq=[]
  for id in river_run().runes: eq.append(id if id!="" and state.rune_collection.has(id) else "")
  state["equipped_runes"]=eq
 sync_relic_maxhp(); save_game()
 var phase=river_run().phase
 if phase=="relic": river_after_victory()
 elif phase=="cleared": show_river_cleared()
 elif phase=="finish": show_river_finish()
 else: show_river_floor()
func end_river_run():
 var run=river_run(); run["active"]=false; run["phase"]="floor"
 var es=expedition_state(); es.relics=[]; es["pact"]=""; es.hero_deaths=[]; es["divine_tris_bonus"]=0; es["tris_count"]=0; es["attack_count"]=0; es["gold_collected"]=0; es["nix_catalyst"]=0; es["nix_vials"]=0; es["nix_effects"]=0; clear_run_progression(es)
 sync_relic_maxhp(true); party=[]; river_preview=[]; river_preview_floor=0; river_relics_open=false; combat_context="world"; save_game()
func show_river_floor():
 if not river_run_active(): show_river(); return
 combat_context="river"; screen="river_floor"; begin_overlay("res://assets/backgrounds/river_of_life.jpg",.50); play_music("portal")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y; var run=river_run(); var f=clampi(int(run.floor),1,100); run["floor"]=f; run["phase"]="floor"
 if river_preview_floor!=f or river_preview.is_empty(): river_preview=river_make_enemies(f); river_preview_floor=f
 var boss=f%10==0; var first=river_first_time(f); var rew=river_floor_rewards(f,first)
 overlay_label(("PIANO %d/100 · ECO BOSS"%f) if boss else "PIANO %d/100"%f,Vector2(0,12),Vector2(vs.x,52),38 if land else 34)
 overlay_label("Party: %s · Reliquie temporanee: %d · Record piano %d · Ciclo %d%s"%[party_text(),expedition_state().relics.size(),int(state.river_record),int(state.river_cycle),(" · "+wraith_text()) if wraith_in_party() else ""],Vector2(16,64),Vector2(vs.x-32,54),18)
 # Anteprima nemici esatta: sprite bluastri, HP/ATK veri del combattimento.
 var n=river_preview.size(); var ew=minf((vs.x-60)/maxf(1.0,float(n)),300.0); var eh=minf(vs.y*(.24 if land else .30),ew*1.4); var ey=104.0 if land else 112.0
 for i in n:
  var e=river_preview[i]; var ex=(vs.x-ew*n)/2+i*ew
  sprite_backdrop(Vector2(ex+8,ey),Vector2(ew-16,eh))
  var t=hero_front_sprite(e.hero_id,Vector2(ex+14,ey+6),Vector2(ew-28,eh-12)); t.modulate=Color(.55,.78,1.30,1)
  var bars=int(e.get("river_boss_bars",1))
  overlay_label("%s\n%s · HP %d%s · ATK %d"%[e.name,HEROES[e.hero_id].role,int(e.maxhp),(" x %d barre vita"%bars) if bars>1 else "",int(e.atk)],Vector2(ex+4,ey+eh+6),Vector2(ew-8,64),19)
 var rune_r=river_rune_rarity(f); var rune_claimed=state.river_rune_claimed.has(f)
 var rune_text="Runa %s a fine piano (prima volta nel ciclo)"%rune_r.to_upper() if rune_r!="" and not rune_claimed else "Runa piano %d gia' riscossa in questo ciclo: nessuna runa"%f if rune_r!="" else "Prossima runa: piano %d (%s)"%[river_next_rune_floor(f),river_rune_rarity(river_next_rune_floor(f)).to_upper()]
 var rar=river_relic_rarities(f)
 var info="Vittoria: +%d oro · +%d Schegge · +%d XP account%s%s\nFine piano: 1 reliquia su 3 (%s/%s/%s), illimitate. %s.\nDopo: %s. Estus non si ricarica nel Fiume."%[rew[0],rew[1],rew[2]," (prima volta nel ciclo)" if first else " (gia' completato nel ciclo: oro 25%, niente Schegge/XP/Stelle)"," · premio 100 incluso" if f==100 and first else "",river_rarity_text(rar[0]),river_rarity_text(rar[1]),river_rarity_text(rar[2]),rune_text,"checkpoint cura piena + rianima tutti" if boss else "cura 15% HP max ai vivi"]
 var iy=ey+eh+66; var pw=minf(980,vs.x-36); var px=(vs.x-pw)/2; var ih=maxf(84.0,vs.y-238-iy-12)
 var panel=Panel.new(); panel.position=Vector2(px,iy); panel.size=Vector2(pw,ih); panel.mouse_filter=Control.MOUSE_FILTER_IGNORE; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.05,.09,.92))); overlay.add_child(panel)
 var info_l=overlay_label(info,Vector2(px+20,iy+10),Vector2(pw-40,ih-20),16 if land else 18,HORIZONTAL_ALIGNMENT_LEFT); info_l.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var bw=minf(760,vs.x-48); var bx=(vs.x-bw)/2; var by=vs.y-238; var half=(bw-12)/2
 overlay_button(("Affronta l'Eco Boss · piano %d"%f) if boss else "Combatti · piano %d"%f,Vector2(bx,by),Vector2(bw,68),start_river_combat,27)
 overlay_button("Visualizza reliquie temporanee (%d)"%expedition_state().relics.size(),Vector2(bx,by+80),Vector2(half,64),func(): river_relic_page=0; show_river_relics(show_river_floor),20)
 estus_button(Vector2(bx+half+12,by+80),Vector2(half,64),show_river_floor,20)
 overlay_button("Esci dalla discesa (reliquie perse, bottino resta)",Vector2(bx,by+152),Vector2(bw,54),func(): ask_advance("Uscire dalla discesa al piano %d?\nLe %d reliquie temporanee vanno perse. Oro, Schegge, XP, Stelle e rune gia' ottenuti restano. Per riprendere da qui invece chiudi il gioco: la discesa e' salvata."%[f,expedition_state().relics.size()],func(): end_river_run(); show_portal(),show_river_floor),19)
 save_game()
 draw_advance_confirm()
 if estus_menu_open: show_estus_menu()
func start_river_combat():
 if not river_run_active(): show_river(); return
 combat_context="river"; var f=clampi(int(river_run().floor),1,100)
 river_combat_floor=f; river_combat_first=river_first_time(f)
 if river_preview_floor!=f or river_preview.is_empty(): river_preview=river_make_enemies(f); river_preview_floor=f
 enemies=[]
 for e in river_preview: enemies.append(e.duplicate(true))
 combat_round=1; victory_active=false; victory_loot=[]; boss_index=-1; combat_is_miniboss=f%10==0; reset_devil(); sync_relic_maxhp()
 var names=[]
 for e in enemies: names.append("%s (HP %d%s, ATK %d)"%[e.name,int(e.maxhp),(" x %d barre"%int(e.get("river_boss_bars",1))) if int(e.get("river_boss_bars",1))>1 else "",int(e.atk)])
 log_lines=["Fiume della Vita · Piano %d/100%s: %s. Reliquie temporanee attive: %d. Niente Patto."%[f," · ECO BOSS (checkpoint a fine piano: cura piena + rianima tutti)" if f%10==0 else "",", ".join(names),expedition_state().relics.size()]]
 play_music("boss2" if f%10==0 else "fight1" if f%2==1 else "fight2"); start_combat_relics(); roll_dice(); show_combat()
func roll_river_rune(f):
 ensure_runes(); ensure_river(); var rarity=river_rune_rarity(f)
 if rarity=="": return ""
 if state.river_rune_claimed.has(f): return "Runa piano %d gia' riscossa in questo ciclo: nessuna runa (le rune si rinnovano completando il piano 100)."%f
 state.river_rune_claimed.append(f)
 var pool=[]
 for r in PARTY_RUNES:
  if r[2]==rarity and not state.rune_collection.has(r[0]): pool.append(r)
 if pool.is_empty():
  var sub=[300,3] if rarity=="comune" else [600,6] if rarity=="rara" else [1200,12]
  var extra=add_loot(sub[0],sub[1])
  return "Rune %s gia' tutte possedute: ricompensa sostitutiva +%d oro · +%d Schegge (permanenti)."%[rarity.to_upper(),extra[0],extra[1]]
 var chosen=pool[randi()%pool.size()]; state.rune_collection.append(chosen[0])
 return "RUNA OTTENUTA: %s (%s) — %s Equipaggiala al Portale → Equipaggia rune (vale dalla prossima discesa/spedizione)."%[chosen[1],chosen[2].to_upper(),chosen[5]]
func river_offer_relic(then):
 var f=int(river_run().last_cleared); var rarities=river_relic_rarities(f)
 var excluded=["debt","compass","bat","pillagers_crown","treasure_chest"]
 var choices=[]
 for rarity in rarities:
  var pool=[]
  for id in RELICS:
   if relic_rarity(id)==rarity and not has_relic(id) and not choices.has(id) and not excluded.has(id): pool.append(id)
  if pool.is_empty():
   for fallback in ["legendary","epic","base"]:
    for id in RELICS:
     if relic_rarity(id)==fallback and not has_relic(id) and not choices.has(id) and not excluded.has(id): pool.append(id)
    if not pool.is_empty(): break
  if not pool.is_empty(): choices.append(pool[randi()%pool.size()])
 if choices.is_empty():
  state.gold+=200; river_run().last_messages.append("Tutte le reliquie temporanee gia' raccolte in questa discesa: ricompensa sostitutiva +200 oro permanente.")
  save_game(); then.call(); return
 relic_choices=choices; relic_pending_continue=then; relic_replace_id=""; show_relic_choice()
func river_after_victory():
 if not river_run_active(): show_river(); return
 river_offer_relic(river_relic_done)
func river_relic_done():
 var run=river_run(); var f=int(run.last_cleared)
 if f>=100:
  run["phase"]="finish"; save_game(); show_river_finish()
 else:
  run["floor"]=f+1; run["phase"]="cleared"; river_preview=[]; river_preview_floor=0; save_game(); show_river_cleared()
func show_river_cleared():
 if not river_run_active(): show_river(); return
 combat_context="river"; screen="river_cleared"; begin_overlay("res://assets/backgrounds/river_of_life.jpg",.55); play_music("portal")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y; var run=river_run(); var f=int(run.last_cleared); var next_f=clampi(int(run.floor),1,100)
 overlay_label("PIANO %d COMPLETATO"%f,Vector2(0,14),Vector2(vs.x,52),38 if land else 34)
 overlay_label("Party: %s · Reliquie temporanee: %d · Record piano %d"%[party_text(),expedition_state().relics.size(),int(state.river_record)],Vector2(16,66),Vector2(vs.x-32,40),18)
 var pw=minf(980,vs.x-36); var px=(vs.x-pw)/2; var py=114.0; var ph=maxf(180.0,vs.y-py-250)
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_IGNORE; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.05,.09,.92))); overlay.add_child(panel)
 var lines=[]
 for m in run.last_loot: lines.append(str(m))
 for m in run.last_messages: lines.append(str(m))
 var body=overlay_label("\n".join(lines),Vector2(px+20,py+12),Vector2(pw-40,ph-24),18,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var bw=minf(760,vs.x-48); var bx=(vs.x-bw)/2; var by=vs.y-224; var half=(bw-12)/2
 overlay_button("Scendi al piano %d/100"%next_f,Vector2(bx,by),Vector2(bw,68),show_river_floor,27)
 overlay_button("Visualizza reliquie temporanee (%d)"%expedition_state().relics.size(),Vector2(bx,by+80),Vector2(half,64),func(): river_relic_page=0; show_river_relics(show_river_cleared),20)
 estus_button(Vector2(bx+half+12,by+80),Vector2(half,64),show_river_cleared,20)
 overlay_button("Esci dalla discesa (reliquie perse, bottino resta)",Vector2(bx,by+152),Vector2(bw,54),func(): ask_advance("Uscire dalla discesa dopo il piano %d?\nLe %d reliquie temporanee vanno perse. Oro, Schegge, XP, Stelle e rune gia' ottenuti restano."%[f,expedition_state().relics.size()],func(): end_river_run(); show_portal(),show_river_cleared),19)
 draw_advance_confirm()
 if estus_menu_open: show_estus_menu()
func show_river_finish():
 ensure_river(); screen="river_finish"; combat_context="river"; begin_overlay("res://assets/backgrounds/river_of_life.jpg",.45); play_music("portal")
 var run=river_run()
 if river_run_active() and not bool(run.get("finish_applied",false)):
  run["finish_applied"]=true; state.river_record=100; state.river_completions=int(state.river_completions)+1
  state.river_cycle=int(state.river_cycle)+1; state.river_cycle_cleared=0; state.river_rune_claimed=[]; save_game()
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 overlay_label("PIANO 100 COMPLETATO · FIUME CONQUISTATO",Vector2(0,16),Vector2(vs.x,56),36 if land else 30)
 overlay_label("Discese completate: %d · Record: piano 100/100 · Rune %d/60 · Reliquie raccolte in questa discesa: %d"%[int(state.river_completions),state.rune_collection.size(),expedition_state().relics.size()],Vector2(16,74),Vector2(vs.x-32,44),19)
 var pw=minf(980,vs.x-36); var px=(vs.x-pw)/2; var py=126.0; var ph=maxf(180.0,vs.y-py-210)
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_IGNORE; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.05,.09,.92))); overlay.add_child(panel)
 var lines=[]
 for m in run.last_loot: lines.append(str(m))
 for m in run.last_messages: lines.append(str(m))
 lines.append("Il Fiume si rinnova: ciclo %d iniziato. Piani runa e ricompense prima-volta azzerati: una nuova discesa completa puo' dare altre 34 rune (collezione 60 si chiude in 2 discese complete)."%int(state.river_cycle))
 lines.append("Le reliquie temporanee si dissolvono uscendo dal Fiume, come sempre.")
 var body=overlay_label("\n".join(lines),Vector2(px+20,py+12),Vector2(pw-40,ph-24),18,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var bw=minf(760,vs.x-48); var bx=(vs.x-bw)/2; var by=vs.y-186; var half=(bw-12)/2
 overlay_button("Visualizza reliquie temporanee (%d)"%expedition_state().relics.size(),Vector2(bx,by),Vector2(bw,62),func(): river_relic_page=0; show_river_relics(show_river_finish),21)
 overlay_button("Nuova discesa (ciclo %d)"%int(state.river_cycle),Vector2(bx,by+74),Vector2(half,64),func(): end_river_run(); show_river(),22)
 overlay_button("Portale",Vector2(bx+half+12,by+74),Vector2(half,64),func(): end_river_run(); show_portal(),24)
func show_river_defeat():
 ensure_river(); screen="river_defeat"; begin_overlay("res://assets/backgrounds/river_of_life.jpg",.55); play_music("portal")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y; var run=river_run()
 overlay_label("SCONFITTA AL FIUME DELLA VITA",Vector2(0,18),Vector2(vs.x,56),36 if land else 30)
 var pw=minf(900,vs.x-36); var px=(vs.x-pw)/2; var py=96.0; var ph=maxf(200.0,vs.y-py-220)
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_IGNORE; panel.add_theme_stylebox_override("panel",gold_panel(Color(.05,.03,.07,.94))); overlay.add_child(panel)
 var txt="Gli Echi bluastri ti respingono al piano %d/100.\n\nDiscesa finita: le %d reliquie temporanee sono perse.\nRestano tuoi: oro, Schegge, XP account, Stelle e rune gia' ottenuti in questa e nelle altre discese (nessuna penalita' da spedizione Lordran).\nRecord: piano %d/100 · Ciclo %d, piano max del ciclo %d · Rune %d/60.\nLe cariche Estus spese restano spese: si ricaricano solo a Veyrath.\nLa prossima discesa riparte dal piano 1 con un nuovo draft."%[int(run.get("defeat_floor",river_combat_floor)),int(run.get("defeat_relics",0)),int(state.river_record),int(state.river_cycle),int(state.river_cycle_cleared),state.rune_collection.size()]
 var body=overlay_label(txt,Vector2(px+22,py+16),Vector2(pw-44,ph-32),20,HORIZONTAL_ALIGNMENT_LEFT); body.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var bw=minf(760,vs.x-48); var bx=(vs.x-bw)/2; var by=vs.y-196; var half=(bw-12)/2
 overlay_button("Nuova discesa dal piano 1",Vector2(bx,by),Vector2(bw,68),show_river,25)
 overlay_button("Portale",Vector2(bx+half+12,by+80),Vector2(half,62),show_portal,24)
 overlay_button("Veyrath (Estus ricaricata)",Vector2(bx,by+80),Vector2(half,62),show_town,22)
func draw_river_relics_panel(redraw_fn,close_fn):
 # Elenco reliquie temporanee con effetti espliciti e conteggio, paginato.
 var vs=get_viewport_rect().size; var relics=expedition_state().relics
 var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(dim)
 var pw=minf(860,vs.x-32); var px=(vs.x-pw)/2; var py=maxf(48,vs.y*.06); var ph=minf(900,vs.y-py-24)
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.04,.08,.98))); overlay.add_child(panel)
 overlay_label("RELIQUIE TEMPORANEE (%d) · illimitate · solo Fiume"%relics.size(),Vector2(px+20,py+10),Vector2(pw-40,46),27)
 overlay_label("Attive solo in questa discesa: a uscita/sconfitta/fine discesa si perdono tutte.",Vector2(px+20,py+56),Vector2(pw-40,36),17)
 var row_h=88.0; var per_page=maxi(3,int((ph-264)/row_h)); var pages=maxi(1,int(ceil(float(relics.size())/per_page)))
 river_relic_page=clampi(river_relic_page,0,pages-1)
 if relics.is_empty():
  overlay_label("Nessuna reliquia temporanea: completa un piano per sceglierne 1 su 3.",Vector2(px+24,py+120),Vector2(pw-48,90),21)
 for j in per_page:
  var idx=river_relic_page*per_page+j
  if idx>=relics.size(): break
  var id=relics[idx]; var y=py+100+j*row_h
  var row=Panel.new(); row.position=Vector2(px+16,y); row.size=Vector2(pw-32,row_h-8); row.mouse_filter=Control.MOUSE_FILTER_IGNORE
  var rs=gold_panel(Color(.05,.06,.10,.96)); rs.border_color=relic_rarity_color(id); rs.set_border_width_all(3); row.add_theme_stylebox_override("panel",rs); overlay.add_child(row)
  add_relic_icon(id,Vector2(px+24,y+8),Vector2(64,row_h-24))
  var txt=overlay_label("%d. %s · %s\n%s"%[idx+1,RELICS[id].name,relic_rarity_label(id),RELICS[id].desc],Vector2(px+100,y+6),Vector2(pw-132,row_h-16),18,HORIZONTAL_ALIGNMENT_LEFT); txt.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var nav_y=py+ph-72
 var prev=overlay_button("← Pagina",Vector2(px+16,nav_y),Vector2(170,56),func(): river_relic_page=maxi(0,river_relic_page-1); redraw_fn.call(),20); prev.disabled=river_relic_page<=0
 overlay_label("Pagina %d/%d"%[river_relic_page+1,pages],Vector2(px+196,nav_y+8),Vector2(pw-392,40),19)
 var nxt=overlay_button("Pagina →",Vector2(px+pw-186,nav_y),Vector2(170,56),func(): river_relic_page=mini(pages-1,river_relic_page+1); redraw_fn.call(),20); nxt.disabled=river_relic_page>=pages-1
 overlay_button("Chiudi",Vector2(px+pw/2-140,nav_y-66),Vector2(280,56),func(): river_relics_open=false; close_fn.call(),23)
func show_river_relics(back_fn):
 river_relics_back=back_fn; screen="river_relics"; begin_overlay("res://assets/backgrounds/river_of_life.jpg",.60); play_music("portal")
 draw_river_relics_panel(func(): show_river_relics(back_fn),back_fn)
const ABILITIES={
 "julian":"Marchio -10% HP/-15% danni · Arsené","altair":"Combo · invisibilità · critico x2","dante":"Pistole/spada · Stile · Devil Trigger","nix":"Supporto · Reazioni 20% · Catalizzatore","malenia":"Marcescenza Scarlatta · contrattacco",
 "deathwing":"Furia +5%/attacco · sacrificio HP · lifesteal","cassia":"Distorsione · Paradosso anti-wipe","wraith":"Ampolla 0-100 · soglie · Seconda Vita",
 "pharos":"Contatore 6 party · Orso 180% puro","tribilion":"Orchestra +5→+30% · cura party 10%","tyrande":"Cura party 10% · Mass Resurrect 100%","vesper":"Marchio +15% · Comunione · Patto +15%"}
func fade_to(fn):
 if transitioning: return
 transitioning=true; fade_rect.mouse_filter=Control.MOUSE_FILTER_STOP
 var tw=create_tween(); tw.tween_property(fade_rect,"color:a",1.0,.18); tw.tween_callback(fn); tw.tween_property(fade_rect,"color:a",0.0,.18); tw.tween_callback(func(): transitioning=false; fade_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE)
func start_draft():
 draft_role=0; party=[]; draft_choices=[]; draft_saved_choices={}; show_draft()
func draft_back():
 # Torna al ruolo precedente e riseleziona (30 dicembre 2026): finche' il
 # draft non e' concluso si puo' cambiare idea. Le 3 scelte di ogni ruolo
 # restano le stesse (draft_saved_choices), party preview sempre coerente,
 # nessun duplicato: il party viene troncato al ruolo a cui si torna.
 if draft_role<=0 or transitioning: return
 draft_role-=1; party.resize(draft_role)
 fade_to(func(): show_draft(false))
func show_draft(new_choices=true):
 var confirming=draft_role>=3
 screen="draft_confirm" if confirming else "draft"; begin_overlay("res://assets/backgrounds/draft_portal.jpg",.62); play_music("portal")
 var roles=["Tank","DPS","Supporto"]; var role=roles[min(draft_role,2)]
 var choices_ok=draft_choices.size()==3 and draft_choices.all(func(id): return HEROES.has(id) and HEROES[id].role==role)
 if not confirming and (new_choices or not choices_ok):
  if draft_saved_choices.has(draft_role) and not new_choices:
   draft_choices=draft_saved_choices[draft_role].duplicate()
  else:
   var pool=[]
   for id in HEROES:
    if HEROES[id].role==role: pool.append(id)
   pool.shuffle(); draft_choices=pool.slice(0,3); draft_saved_choices[draft_role]=draft_choices.duplicate()
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 overlay_label("DRAFT · FIUME DELLA VITA · 100 PIANI" if draft_mode=="river" else "DRAFT · LORDRAN · RUN DA MACROAREA 1 · EROI LV 1",Vector2(0,10),Vector2(vs.x,52),36 if land else 34)
 overlay_label(("Confermi la discesa? Ecco gli eroi" if draft_mode=="river" else "Confermi spedizione? Ecco gli eroi") if confirming else "Scegli il tuo %s  ·  %d/3"%[role,draft_role+1],Vector2(0,62),Vector2(vs.x,58),42 if land else 36)
 var top=126.0; var bottom=118.0
 var iw=minf(vs.x-24,(vs.y-top-bottom)*16.0/9.0); var ih=iw*9.0/16.0
 var img_rect=Rect2(Vector2((vs.x-iw)/2,top+maxf(0,(vs.y-top-bottom-ih)/2)),Vector2(iw,ih))
 var chamber=TextureRect.new(); chamber.texture=load("res://assets/backgrounds/draft_portal.jpg"); chamber.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; chamber.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; chamber.position=img_rect.position; chamber.size=img_rect.size; overlay.add_child(chamber)
 var pedestal_x=[.235,.50,.765]
 for i in 3:
  var id=party[i].id if confirming else draft_choices[i]; var cx=img_rect.position.x+pedestal_x[i]*img_rect.size.x
  var card_w=minf(img_rect.size.x*.30,360); var hero_h=img_rect.size.y*.48; var hero_w=card_w*.82
  sprite_backdrop(Vector2(cx-hero_w/2-8,img_rect.position.y+img_rect.size.y*.14),Vector2(hero_w+16,hero_h+14))
  hero_front_sprite(id,Vector2(cx-hero_w/2,img_rect.position.y+img_rect.size.y*.16),Vector2(hero_w,hero_h))
  var info_y=img_rect.position.y+img_rect.size.y*.665
  var panel=Panel.new(); panel.position=Vector2(cx-card_w/2,info_y); panel.size=Vector2(card_w,maxf(126,img_rect.size.y*.24)); panel.mouse_filter=Control.MOUSE_FILTER_IGNORE; panel.add_theme_stylebox_override("panel",panel_style(Color(.08,.07,.11,.90))); overlay.add_child(panel)
  overlay_label(HEROES[id].name,Vector2(cx-card_w/2+8,info_y+4),Vector2(card_w-16,44),30 if land else 25)
  overlay_label("%s · Lv %d · HP %d · ATK %d"%[HEROES[id].role,hero_level(id),hero_base_maxhp(id),int(round(hero_atk(id)))],Vector2(cx-card_w/2+8,info_y+48),Vector2(card_w-16,34),20 if land else 15)
  overlay_label(ABILITIES[id],Vector2(cx-card_w/2+12,info_y+82),Vector2(card_w-24,panel.size.y-88),19 if land else 14)
  var b=Button.new(); b.position=Vector2(cx-card_w/2,img_rect.position.y+img_rect.size.y*.13); b.size=Vector2(card_w,img_rect.size.y*.85); b.tooltip_text="Scegli "+HEROES[id].name
  b.add_theme_stylebox_override("normal",panel_style(Color(0,0,0,0))); b.add_theme_stylebox_override("hover",panel_style(Color(1,.75,.25,.16))); b.add_theme_stylebox_override("pressed",panel_style(Color(1,.75,.25,.34))); b.add_theme_stylebox_override("focus",panel_style(Color(1,.85,.4,.20)))
  if confirming: b.disabled=true; b.mouse_filter=Control.MOUSE_FILTER_IGNORE
  else: b.pressed.connect(choose_hero.bind(id))
  overlay.add_child(b)
 if confirming:
  var bw=minf(300,(vs.x-64)/2); var by=vs.y-104
  overlay_button("← Indietro · cambia Supporto",Vector2(vs.x/2-bw-10,by),Vector2(bw,76),draft_back,26)
  overlay_button("Conferma discesa ✓" if draft_mode=="river" else "Conferma spedizione ✓",Vector2(vs.x/2+10,by),Vector2(bw,76),confirm_expedition,28)
  return
 var py=vs.y-104; var pw=minf(860,vs.x-32); var px=(vs.x-pw)/2
 if draft_role>0:
  overlay_button("← Indietro · cambia %s"%roles[draft_role-1],Vector2(px,py-70),Vector2(minf(380,pw*.52),60),draft_back,23)
 var preview=Panel.new(); preview.position=Vector2(px,py); preview.size=Vector2(pw,88); preview.add_theme_stylebox_override("panel",panel_style(Color(.08,.07,.11,.92))); overlay.add_child(preview)
 overlay_label("PARTY",Vector2(px+18,py+8),Vector2(110,70),22,HORIZONTAL_ALIGNMENT_LEFT)
 for i in 3:
  var slot_x=px+132+i*((pw-150)/3)
  var txt="— %s —"%roles[i]
  if i<party.size(): txt="%s\n%s"%[HEROES[party[i].id].name,roles[i]]
  elif i==draft_role: txt="▶ %s"%roles[i]
  overlay_label(txt,Vector2(slot_x,py+8),Vector2((pw-150)/3-8,70),21 if land else 18)
func area_bg():
 if state.floor>=35: return "res://assets/backgrounds/throne.jpg"
 if state.floor>=18: return "res://assets/backgrounds/lordran2.jpg"
 return "res://assets/backgrounds/lordran1.jpg"
func show_dungeon():
 clear_screen("Lordran · Piano %d/50"%state.floor,area_bg()); play_music("lordran"); save_game()
 label("Party: "+party_text()+"\nOro permanente %d · Schegge permanenti %d · Estus %d\n%s · %s"%[state.gold,state.shards,state.estus,pact_name(),loot_text()])
 if state.floor in [1,18,35]:
  label("CHECKPOINT",32); button("Torna a Veyrath (spedizione salvata)",show_town)
 if state.floor in [17,34,50]:
  button("Affronta il boss",func(): start_combat(true))
 elif state.floor%7==0:
  button("Stanza del tesoro (+140 oro · +4 Schegge non assicurati)",func(): var got=add_loot(140,4); label("+%d oro, +%d Schegge non assicurati"%got); advance())
 elif state.floor%5==0:
  button("Stanza del tesoro",func(): var got=add_loot(120,3); label("+%d oro, +%d Schegge non assicurati"%got); advance())
 elif state.floor%6==0:
  button("Area ristorativa (cura 35%, Estus NON ricaricata: solo a Veyrath)",func(): heal_party(.35); advance())
 else:
  button("Combatti",func(): start_combat(false))
 ensure_estus(); var eb=button("Estus %d/%d · cura/rianima 1 eroe del 75%% HP max"%[int(state.estus),int(state.estus_max)] if state.get("estus_unlocked",false) and int(state.estus)>0 else "Estus 0/%d · esaurita (ricarica solo a Veyrath)"%int(state.estus_max) if state.get("estus_unlocked",false) else "Estus 🔒 non ancora ottenuta (regalo del fabbro)",func(): estus_menu_open=true; estus_return=show_dungeon; estus_message=""; show_dungeon()); eb.disabled=not state.get("estus_unlocked",false) or int(state.estus)<=0
 button("Usa Pozione Cura 25%",func(): use_heal("potions"))
 button("Usa Pozione Grande 50% (x%d)"%item_count("large_potion"),func(): use_item("large_potion","dungeon"))
 button("Usa Pozione Suprema 90% (x%d)"%item_count("supreme_potion"),func(): use_item("supreme_potion","dungeon"))
 button("Usa Elisir 35% + purifica (x%d)"%item_count("elixir"),func(): use_item("elixir","dungeon"))
 button("Usa Osso del Ritorno (x%d)"%item_count("return_bone"),func(): use_item("return_bone","dungeon"))
 if estus_menu_open: show_estus_menu()

# Estus fuori dal combattimento (30 dicembre 2026): tasto sulle mappe
# macroarea 1/2/3 e nelle aree sicure dei dungeon (ingresso caverna/castelli,
# piani sicuri, villaggio). NON in combattimento (li' esiste gia' con la
# regola "chi la usa perde il dado"). Qui: 1 carica, cura/rianima 75% HP max
# di 1 eroe scelto, morti inclusi. Numeri sempre visibili.
func estus_button(pos,size,return_fn,font=22):
 ensure_estus()
 var unlocked=state.get("estus_unlocked",false); var charges=int(state.estus); var maxc=int(state.estus_max)
 var txt="Estus %d/%d · cura 75%%"%[charges,maxc] if unlocked and charges>0 else "Estus 0/%d · esaurita"%maxc if unlocked else "Estus 🔒 non ottenuta"
 var b=overlay_button(txt,pos,size,func(): estus_menu_open=true; item_panel_open=false; estus_return=return_fn; estus_message=""; return_fn.call(),font)
 b.disabled=not unlocked or charges<=0 or party.is_empty()
 b.tooltip_text="Cura/rianima 1 eroe del 75% HP max, consuma 1 carica. Ricarica solo a Veyrath." if unlocked else "Non ancora ottenuta: e' un regalo del fabbro Garron (consegna del martello)."
 return b
func show_estus_menu():
 if not estus_menu_open: return
 overlay.visible=true
 var vs=get_viewport_rect().size
 var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(dim)
 var pw=minf(680,vs.x-40); var ph=minf(560,vs.y-48); var px=(vs.x-pw)/2; var py=(vs.y-ph)/2
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.07,.07,.11,.97))); overlay.add_child(panel)
 ensure_estus()
 overlay_label("ESTUS %d/%d"%[int(state.estus),int(state.estus_max)],Vector2(px+24,py+14),Vector2(pw-48,50),32)
 overlay_label("Consuma 1 carica · cura/rianima 1 eroe del 75% HP max · ricarica solo a Veyrath",Vector2(px+24,py+64),Vector2(pw-48,44),19)
 if estus_message!="": overlay_label(estus_message,Vector2(px+24,py+106),Vector2(pw-48,44),20)
 var y=py+156; var bh=minf(84.0,(ph-248)/3.0)
 for i in party.size():
  var h=party[i]; var amount=int(ceil(h.maxhp*.75*heal_mult()))
  var healed=mini(h.maxhp,maxi(0,h.hp)+amount)
  var status="MORTO · rianima a %d HP"%healed if h.hp<=0 else "HP %d/%d · cura a %d HP"%[h.hp,h.maxhp,healed]
  var b=overlay_button("%s · %s\n%s (+%d HP, 75%% HP max)"%[HEROES[h.id].name,HEROES[h.id].role,status,healed-maxi(0,h.hp)],Vector2(px+32,y+i*(bh+12)),Vector2(pw-64,bh),use_estus_expedition.bind(i),22)
  b.disabled=int(state.estus)<=0 or (h.hp>0 and h.hp>=h.maxhp)
  if h.hp>0 and h.hp>=h.maxhp: b.text="%s · %s\nHP %d/%d · già al massimo"%[HEROES[h.id].name,HEROES[h.id].role,h.hp,h.maxhp]
 overlay_button("Chiudi",Vector2(px+pw/2-160,py+ph-76),Vector2(320,60),func(): estus_menu_open=false; estus_message=""; estus_return.call(),25)
func use_estus_expedition(idx):
 ensure_estus()
 if idx<0 or idx>=party.size() or not state.get("estus_unlocked",false) or int(state.estus)<=0: return
 var h=party[idx]
 if h.hp>0 and h.hp>=h.maxhp: return
 var was_dead=h.hp<=0; var amount=int(ceil(h.maxhp*.75*heal_mult()))
 state.estus=int(state.estus)-1
 if river_run_active(): river_run()["estus"]=int(state.estus)
 h.hp=mini(h.maxhp,maxi(0,h.hp)+amount)
 estus_message="Estus: %s %s a %d/%d HP (75%% HP max). Cariche rimaste %d/%d."%[HEROES[h.id].name,"rianimato" if was_dead else "curato",h.hp,h.maxhp,int(state.estus),int(state.estus_max)]
 play_sfx("heal"); save_game(); estus_return.call()

# Tasto Party in spedizione (Fase 1): team, HP, abilita' con numeri reali,
# livello eroe di run e salita con Stelle Gialle (costo = livello attuale).
var party_return=Callable()
func party_button(pos,size,return_fn,font=21):
 var b=overlay_button("Party · Gialle %d"%run_yellow(),pos,size,func(): party_return=return_fn; estus_menu_open=false; item_panel_open=false; show_party(),font)
 b.disabled=party.is_empty() or not expedition_active_now()
 b.tooltip_text="Party della spedizione: livelli eroe di run, salita con Stelle Gialle (costo = livello attuale)."
 return b
func show_party():
 screen="party"; begin_overlay("res://assets/backgrounds/draft_portal.jpg",.82); play_music("lordran")
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 overlay_label("PARTY · SPEDIZIONE LORDRAN",Vector2(0,10),Vector2(vs.x,50),34 if land else 30)
 overlay_label("Stelle Gialle: %d · Drop 2 a nodo vinto prima volta nella run (+1 elite/miniboss/boss) · Salire costa il livello attuale · Fine run: livelli e Gialle azzerati"%run_yellow(),Vector2(16,60),Vector2(vs.x-32,64),18)
 var scroll=ScrollContainer.new(); scroll.position=Vector2(14,128); scroll.size=Vector2(vs.x-28,vs.y-128-92)
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; overlay.add_child(scroll)
 var body=VBoxContainer.new(); body.add_theme_constant_override("separation",12); body.custom_minimum_size=Vector2(vs.x-52,0); body.size_flags_horizontal=Control.SIZE_EXPAND_FILL; scroll.add_child(body)
 for h in party:
  var id=h.id; var hero=HEROES[id]; var detail=HERO_DETAILS[id]; var lv=hero_level(id); var cost=hero_level_cost(id)
  var card=sheet_card(body,"%s · %s · %s · Lv %d (run)"%[hero.name,hero.role,detail.class,lv],lodgings_role_color(hero.role))
  sheet_label(card,"HP %d/%d%s · ATK %d · Prossimo livello: +%d HP max circa, ATK %d · Costo %d Stelle Gialle (hai %d)"%[maxi(0,int(h.hp)),int(h.maxhp)," · MORTO" if h.hp<=0 else "",int(round(hero_atk(id))),int(round(HEROES[id].hp*.03)),int(round(HEROES[id].atk*(1.0+lv*.025))),cost,run_yellow()],19)
  sheet_label(card,"Attacco: "+detail.attack,18)
  sheet_label(card,"Difendi: "+detail.defend,18)
  sheet_label(card,"Cura: "+detail.heal,18)
  sheet_label(card,"Abilità: "+detail.ability,18)
  if id in ["nix","malenia","deathwing","cassia","wraith","pharos","tribilion","tyrande","vesper"]: sheet_label(card,"Stato kit: "+kit_text(h),18)
  var up=Button.new(); up.text="Sali a Lv %d · %d Stelle Gialle"%[lv+1,cost] if can_level_hero(id) else "Sali a Lv %d · servono %d Stelle Gialle (hai %d)"%[lv+1,cost,run_yellow()]
  up.custom_minimum_size=Vector2(0,58); up.add_theme_font_size_override("font_size",21); up.disabled=not can_level_hero(id)
  var hid=id; up.pressed.connect(func(): level_up_hero(hid); show_party()); card.add_child(up)
 overlay_button("← Indietro",Vector2((vs.x-320)/2,vs.y-82),Vector2(320,64),func(): party_return.call() if party_return.is_valid() else show_continent_map(),25)
# Conferma avanzamento semplice (punto 8): niente spoiler su nemici/ricompense.
func ask_advance(text,yes_fn,return_fn):
 advance_confirm_text=text; advance_confirm=yes_fn; advance_return=return_fn; return_fn.call()
func draw_advance_confirm():
 if advance_confirm_text=="": return
 var vs=get_viewport_rect().size
 var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(dim)
 var dw=minf(620,vs.x-48); var dh=270.0; var dp=Vector2((vs.x-dw)/2,(vs.y-dh)/2)
 var dlg=Panel.new(); dlg.position=dp; dlg.size=Vector2(dw,dh); dlg.mouse_filter=Control.MOUSE_FILTER_STOP; dlg.add_theme_stylebox_override("panel",gold_panel(Color(.07,.07,.11,.97))); overlay.add_child(dlg)
 overlay_label(advance_confirm_text,dp+Vector2(24,28),Vector2(dw-48,110),29)
 var bw=(dw-72)/2
 overlay_button("Sì",dp+Vector2(24,dh-104),Vector2(bw,72),func(): var fn=advance_confirm; advance_confirm_text=""; fn.call(),28)
 overlay_button("No",dp+Vector2(48+bw,dh-104),Vector2(bw,72),func(): advance_confirm_text=""; advance_return.call(),28)
func party_text():
 var a=[]
 for h in party: a.append("%s %d/%d"%[HEROES[h.id].name,h.hp,h.maxhp])
 return " · ".join(a)
func heal_party(p):
 var tear=1.25 if has_relic("tear_of_eternity") else 1.0
 for i in party.size():
  var h=party[i]
  if h.hp>0 and i!=swallowed_idx: h.hp=min(h.maxhp,h.hp+int(h.maxhp*p*heal_mult()*tear))
func use_heal(kind):
 if kind=="large": use_item("large_potion","dungeon"); return
 if kind=="estus":
  ensure_estus()
  if not state.get("estus_unlocked",false) or int(state.estus)<=0: return
  var best=-1
  for i in party.size():
   if best<0 or float(maxi(0,party[i].hp))/maxf(1.0,float(party[i].maxhp))<float(maxi(0,party[best].hp))/maxf(1.0,float(party[best].maxhp)): best=i
  if best<0: return
  state.estus=int(state.estus)-1
  party[best].hp=mini(party[best].maxhp,maxi(0,party[best].hp)+int(ceil(party[best].maxhp*.75*heal_mult())))
  save_game(); show_dungeon(); return
 if state[kind]>0: state[kind]-=1; heal_party(.25); show_dungeon()
func advance():
 state.floor+=1
 if state.floor>50: victory()
 else: show_dungeon()
func start_combat(is_boss,is_miniboss=false):
 combat_round=1; victory_active=false; victory_loot=[]; enemies=[]; boss_index=-1; combat_is_miniboss=is_miniboss; reset_devil()
 if is_boss:
  boss_index=0 if state.floor==17 else 1 if state.floor==34 else 2; var b=BOSSES[boss_index].duplicate(); b["maxhp"]=b.hp; b["status"]={}; enemies=[b]
  if boss_index==1: b["sacerdotessa"]=true; b["pose"]="idle"
  if boss_index==0: b["campanaro"]=true; b["pose"]="idle"
  if boss_index==2: b["aurelian"]=true; b["pose"]="idle"
  if boss_index==0: for i in 2: var g=ENEMIES[2].duplicate(); g.hp=126; g.maxhp=126; g.status={}; enemies.append(g)
  play_music(BOSSES[boss_index].music)
 else:
  state.fight_alt+=1; play_music("fight1" if state.fight_alt%2==1 else "fight2")
  var count=randi_range(1,3)
  for i in count:
   var e=ENEMIES[randi()%4].duplicate(); var scale=.90+state.floor*.004; e.hp=int(e.hp*scale); e.maxhp=e.hp; e.atk=int(e.atk*(1+state.floor*.012)); e.status={}; enemies.append(e)
 start_combat_relics(); roll_dice(); show_combat()
func fortune_chance():
 var c=0.0
 if has_relic("fortune"): c+=.10
 return minf(.60,c)
func reroll_limit():
 var n=0
 if has_relic("loaded_die"): n+=1
 n+=int(rune_sum("reroll"))+extra_rerolls
 return n
func roll_dice():
 dice=[]; dice_ids=[]; assigned={}; selected_die=-1; eternity_choosing=false; estus_users={}; estus_pick_user=false; estus_pick_target=-1; ensure_dice()
 for id in state.equipped_dice:
  dice_ids.append(id); dice.append(roll_one_die(id))
 if has_relic("joker"):
  var lowest=-1; var lowest_val=99
  for i in dice.size():
   if dice[i] in ["1","2","3","4","5","6"] and int(dice[i])<lowest_val: lowest_val=int(dice[i]); lowest=i
  var joker_val=3
  if lowest>=0 and lowest_val<joker_val: dice[lowest]=str(joker_val)
 for transform in [["face2","2","3"],["skip3","Salta","3"],["face6","","6"]]:
  if rune_sum(transform[0])>0:
   for i in dice.size():
    if transform[1]=="" and dice[i] in ["2","3","4","5"]: dice[i]=transform[2]; break
    if dice[i]==transform[1]: dice[i]=transform[2]; break
 if reality_pending and combat_round==1 and dice.size()>=3:
  dice[0]="4"; dice[1]="4"; dice[2]="4"; assigned={}
  var rf_die=0
  for hi in party.size():
   if party[hi].hp>0 and hi!=swallowed_idx and rf_die<3: assigned[hi]=rf_die; rf_die+=1
  reality_pending=false; log_lines.append("Reality Fracture: Tris di 4 già assegnato")
func combat_bg():
 if combat_context=="river": return "res://assets/backgrounds/river_of_life_combat.jpg"
 if combat_context=="palude" or (combat_context=="macro2" and macro2_node=="palude_verde"): return "res://assets/backgrounds/palude_combat_topdown.jpg"
 if combat_context=="cave": return "res://assets/backgrounds/cave_combat_topdown.jpg"
 if combat_context=="macro2_castle": return "res://assets/backgrounds/castle2_floor%d.jpg"%castle2_floor
 if combat_context=="castle": return "res://assets/backgrounds/castle_combat_topdown.jpg"
 if combat_context=="macro2" and macro2_node=="ponte": return "res://assets/backgrounds/bridge_combat_topdown.jpg"
 if combat_context=="macro2": return "res://assets/backgrounds/lordran2.jpg"
 if combat_context=="macro3": return "res://assets/backgrounds/throne.jpg" if aurelian_floor==20 else "res://assets/backgrounds/castle_combat_topdown.jpg"
 if boss_index>=0: return "res://assets/backgrounds/throne.jpg" if boss_index==2 else "res://assets/backgrounds/lordran2.jpg"
 return "res://assets/backgrounds/lordran2.jpg" if loc_by_id(current_location).danger>=4 else "res://assets/backgrounds/lordran1.jpg"
func is_pharos_bear(id):
 return id=="pharos" and pharos_bear_active()
func reset_devil():
 dante_devil=false; dante_devil_used=false; dante_devil_immune=0; dante_devil_immune_used=false; dante_devil_immune_round=-1; swallowed_idx=-1; swallowed_until_round=-1; swallowed_pct=0; swallow_action_round=-1; spit_action_round=-1; palude_attack_count=0
# --- Mostri della Palude (Salvatore 30 dicembre 2026) ---
# Rospo Gigante: inghiotte 1 eroe per 2 turni (turni 1-2), sputo a inizio
# turno 3 con -30% HP massimi, libero 3-5, inghiotte di nuovo turno 6 (periodo 5).
# Verme Quadrupede: inghiotte per 3 turni (1-3), sputo inizio turno 4 -40% HP
# massimi, libero 4-6, inghiotte turno 7 (periodo 6) + Sputo Velenoso ricarica 5.
# Inghiottimento/sputo avvengono a inizio turno, prima dell'assegnazione dadi;
# nel turno di inghiottimento il boss non fa altra azione.
func swallow_boss():
 for e in enemies:
  if e.hp>0 and (e.get("palude",false) or e.get("palude2",false)): return e
 return null
func swallow_params(e):
 # [durata turni dentro, % HP massimi allo sputo, periodo ciclo]
 return [3,40,6] if e.get("palude2",false) else [2,30,5]
func is_swallow_round(e):
 return (combat_round-1)%int(swallow_params(e)[2])==0
func next_swallow_round(e):
 var period=int(swallow_params(e)[2])
 var offset=(combat_round-1)%period
 return combat_round+period if offset==0 else combat_round+(period-offset)
func swallowed_turns_left():
 return maxi(0,swallowed_until_round-combat_round)
func process_swallow_start_round():
 # Ritorna true se il combattimento e' finito (vittoria/sconfitta allo sputo).
 var e=swallow_boss()
 if e==null: return false
 var params=swallow_params(e); var duration=int(params[0]); var pct=int(params[1])
 if swallowed_idx>=0 and combat_round>=swallowed_until_round:
  var idx=swallowed_idx; var spit_pct=swallowed_pct
  swallowed_idx=-1; swallowed_until_round=-1; swallowed_pct=0; spit_action_round=combat_round
  var dmg=maxi(1,int(party[idx].maxhp*spit_pct/100.0))
  queue_fx("hero_%d"%idx,"-%d SPUTO!"%dmg,Color(2,.6,.25),"devour","enemy_0",true)
  var dealt=damage_hero(idx,dmg,e,false)
  log_lines.append("SPUTO! %s sputa %s: perde %d HP (%d%% HP massimi) e torna attivo questo turno (HP %d/%d)"%[e.name,HEROES[party[idx].id].name,dealt,spit_pct,maxi(0,party[idx].hp),party[idx].maxhp])
  maybe_trigger_devil(party[idx]); grant_devil_immune_if_alone()
  if alive_enemies().is_empty(): combat_won(); return true
  if not party.any(func(h): return h.hp>0):
   log_lines.append("Lo sputo ha ucciso l'ultimo eroe: sconfitta.")
   defeat(); return true
 if swallowed_idx<0 and is_swallow_round(e):
  swallow_action_round=combat_round # azione del boss di questo turno, anche se fallisce
  var candidates=[]
  for i in party.size():
   if party[i].hp>0 and not (is_dante_devil(party[i].id) and dante_devil_immune>0) and not (party[i].id=="altair" and altair_invisible()): candidates.append(i)
  if candidates.is_empty():
   log_lines.append("INGHIOTTIMENTO fallisce: nessun eroe inghiottibile"); return false
  if has_relic("talisman") and randf()<.20:
   queue_fx("enemy_0","TALISMANO!",Color(.7,1.6,2),"defend","",true); log_lines.append("Talismano: INGHIOTTIMENTO evitato (20%)"); return false
  swallowed_idx=candidates[randi()%candidates.size()]; swallowed_until_round=combat_round+duration; swallowed_pct=pct
  assigned.erase(swallowed_idx); party[swallowed_idx]["defend"]=false # veleni NON rimossi: in pausa finche' e' dentro
  queue_fx("hero_%d"%swallowed_idx,"INGHIOTTITO!",Color(2,.6,.25),"devour","enemy_0",true)
  log_lines.append("INGHIOTTIMENTO! %s inghiotte %s per %d turni: niente dado, cure o bersagli, veleni in pausa; sputo a inizio turno %d con -%d%% HP massimi"%[e.name,HEROES[party[swallowed_idx].id].name,duration,swallowed_until_round,pct])
 return false
func palude_intent():
 var e=enemies[0] if enemies.size()>0 else null
 if e==null: return ""
 if swallow_action_round==combat_round and swallowed_idx>=0:
  return "INGHIOTTIMENTO: %s dentro %d turni · sputo turno %d (-%d%% HP max)"%[HEROES[party[swallowed_idx].id].name,swallowed_turns_left(),swallowed_until_round,swallowed_pct]
 if swallow_action_round==combat_round:
  return "INGHIOTTIMENTO fallito/evitato · niente altra azione · prossimo turno %d"%next_swallow_round(e)
 var atk=["Morso Devastante 27","Colpo di Zampa 24 (HP più bassi)","Carica Brutale 32"][palude_attack_count%3]
 if swallowed_idx>=0:
  return "%s · %s sputo tra %d turn%s (-%d%% HP max)"%[atk,HEROES[party[swallowed_idx].id].name,swallowed_turns_left(),"o" if swallowed_turns_left()==1 else "i",swallowed_pct]
 return "%s · inghiotte turno %d (2 turni, sputo -30%% HP max)"%[atk,next_swallow_round(e)]
func palude_pose():
 if swallow_action_round==combat_round or spit_action_round==combat_round: return "devour"
 return "attack"
func palude2_intent(e):
 var cooldown=int(e.get("heavy_spit_cooldown",0))
 if swallow_action_round==combat_round and swallowed_idx>=0:
  return "INGHIOTTIMENTO: %s dentro %d turni · sputo turno %d (-%d%% HP max)%s"%[HEROES[party[swallowed_idx].id].name,swallowed_turns_left(),swallowed_until_round,swallowed_pct," · Sputo Velenoso slitta" if cooldown<=0 else ""]
 if swallow_action_round==combat_round:
  return "INGHIOTTIMENTO fallito/evitato · niente altra azione · prossimo turno %d"%next_swallow_round(e)
 var action="☠ SPUTO VELENOSO: 1 Pesante · altri Veleno" if cooldown<=0 else "Morso 33 · Sputo Velenoso tra %d turn%s"%[cooldown,"o" if cooldown==1 else "i"]
 if swallowed_idx>=0:
  return "%s · %s sputo tra %d turn%s (-%d%% HP max)"%[action,HEROES[party[swallowed_idx].id].name,swallowed_turns_left(),"o" if swallowed_turns_left()==1 else "i",swallowed_pct]
 return "%s · inghiotte turno %d (3 turni, sputo -40%% HP max)"%[action,next_swallow_round(e)]
func is_dante_devil(id):
 return id=="dante" and dante_devil
func face_pose(face):
 return "heal" if face=="Cura" else "defense" if face=="Difendi" else "idle" if face=="Salta" else "attack"
func hero_pose(idx):
 # Selection phase always shows idle; action poses appear only while resolving.
 return "idle"
func hero_combat_flip(id,idx,pose="idle"):
 # Enemies are on the left: heroes must face left. New hero sprites (29 Dec),
 # Dante Devil Trigger included, already attack toward the left, so they
 # are not mirrored.
 if is_pharos_bear(id): return false
 if is_dante_devil(id): return false
 if id in ["altair","cassia","dante","deathwing","julian","malenia","nix","pharos","tribilion","tyrande","vesper","wraith"]: return false
 return true
func maybe_trigger_devil(h):
 if h.id!="dante" or dante_devil_used: return
 if not is_boss_combat(): return # Devil Trigger SOLO boss, niente miniboss (Salvatore 1 gennaio 2027)
 if h.hp>=h.maxhp*0.50: return
 dante_devil_used=true; dante_devil=true; dante_devil_film=true
 dante_devil_base_maxhp=h.maxhp; var devil_heal=int(round(h.maxhp*.30)); h.maxhp=int(round(h.maxhp*1.30))
 h.hp=mini(h.maxhp,maxi(1,h.hp)+devil_heal)
 dante_devil_immune=3 if firma("dante",0) else 1; dante_devil_immune_used=true; dante_devil_immune_round=combat_round
 log_lines.append("DEVIL TRIGGER! Dante sotto il 50%% HP si trasforma: cura 30%% HP max base (HP %d/%d), +50%% ATK, +30%% HP max, immune %d turn%s"%[h.hp,h.maxhp,dante_devil_immune,"o" if dante_devil_immune==1 else "i"])
 for di in party.size(): if party[di].id=="dante": queue_fx("hero_%d"%di,"DEVIL TRIGGER!",Color(2,.35,.2),"heavy","",true)
 play_music("devil")
func end_devil_form():
 if not dante_devil: return
 dante_devil=false; dante_devil_immune=0; dante_devil_film=false
 var di=party_index("dante")
 if di>=0 and dante_devil_base_maxhp>0:
  party[di].maxhp=dante_devil_base_maxhp; party[di].hp=mini(party[di].hp,party[di].maxhp)
 dante_devil_base_maxhp=0
func grant_devil_immune_if_alone():
 if not dante_devil or dante_devil_immune_used: return
 var living=[]
 for i in party.size():
  if party[i].hp>0 and i!=swallowed_idx: living.append(party[i])
 if living.size()==1 and living[0].id=="dante":
  dante_devil_immune=3; dante_devil_immune_used=true; dante_devil_immune_round=combat_round
  log_lines.append("Dante è l'ultimo eroe: immune per 3 turni")
func hero_combat_sprite(id,idx,pose="idle"):
 # Idle during die selection; attack/defense/heal only during resolution fx.
 if id in ["altair","cassia","dante","deathwing","julian","malenia","nix","pharos","tribilion","tyrande","vesper","wraith"]:
  if is_dante_devil(id):
   var devil_path="res://assets/heroes/dante_devil_%s.png"%pose
   if ResourceLoader.exists(devil_path): return devil_path
  if is_pharos_bear(id):
   # Bear form rounds 4-7: no heal pose (Cura is ineffective), attack/defense/idle only.
   if pose=="heal": pose="idle"
   var bear_path="res://assets/heroes/pharos_bear_%s.png"%pose
   if ResourceLoader.exists(bear_path): return bear_path
  var path="res://assets/heroes/%s_%s.png"%[id,pose]
  if ResourceLoader.exists(path): return path
 return "res://assets/heroes/%s_back.webp"%id
func enemy_combat_sprite(e):
 if e.get("river",false): return "res://assets/heroes/%s_front.webp"%e.hero_id
 if e.get("palude",false): return "res://assets/enemies/palude_monster_%s.png"%e.get("pose","idle")
 var pose_prefix=enemy_pose_prefix(e)
 if pose_prefix!="":
  if e.get("pose_prefix","")!="" and e.get("pose","idle")=="idle": return "res://assets/enemies/"+e.img
  return "res://assets/enemies/%s_%s.png"%[pose_prefix,e.get("pose","idle")]
 return "res://assets/enemies/"+e.img
func tris_info():
 var counts={}
 for hi in assigned.keys():
  var f=dice[assigned[hi]]; counts[f]=counts.get(f,0)+1
 for f in counts.keys():
  if counts[f]>=3:
   var bonus=.15 if f=="6" else .10
   if has_relic("arcane_battery"): bonus+=.10
   if has_relic("trinity"): bonus+=.25
   if has_pact("chaos"): bonus+=.50
   if has_relic("gamblers_hand"): bonus+=.20
   if has_relic("primordial_die") and f=="6": bonus+=.15
   if f=="6" and has_relic("royal_die"): bonus+=.25
   if has_relic("spiral"): bonus+=expedition_state().tris_count*.10
   bonus+=party_talent_sum("tris")+rune_sum("tris")+(rune_sum("tris6") if f=="6" else 0.0)
   return [1.0+bonus,("TRIS DI 6! +%d%% danni" if f=="6" else "TRIS! +%d%% danni")%int(round(bonus*100))]
 if assigned.size()>=3 and has_relic("paradox"):
  var vals={}
  for hi in assigned.keys(): vals[dice[assigned[hi]]]=true
  if vals.size()>=3: return [1.30,"PARADOX! +30% danni"]
 return [1.0,""]
func reroll_selected_die():
 if reroll_limit()<=0 or combat_loaded_used>=reroll_limit() or selected_die<0 or selected_die>=dice.size(): return
 combat_loaded_used+=1; var face=roll_one_die(dice_ids[selected_die] if selected_die<dice_ids.size() else "ivory")
 dice[selected_die]=face
 for k in assigned.keys():
  if assigned[k]==selected_die: assigned.erase(k)
 log_lines.append("Ritiro %s: → %s (%d/%d)"%[die_name(dice_ids[selected_die]),face,combat_loaded_used,reroll_limit()]); play_sfx("dice"); show_combat()
func kings_transform():
 if not has_relic("kings_die") or kings_used or selected_die<0 or selected_die>=dice.size(): return
 kings_used=true; dice[selected_die]="6"; log_lines.append("The King's Die: dado trasformato in 6"); play_sfx("dice"); show_combat()
func show_combat():
 screen="combat"; fx_units={}; begin_overlay(combat_bg(),.16)
 var vs=get_viewport_rect().size; var land=vs.x>vs.y
 var place=("Fiume della Vita · Piano %d/100%s · Echi Lv %d"%[river_combat_floor," · ECO BOSS" if river_combat_floor%10==0 else "",river_echo_level(river_combat_floor)]) if combat_context=="river" else "Giga Castello di Aurelian · Piano %d/20"%aurelian_floor if combat_context=="macro3" else "Castello Piccolo · Piano %d/7"%castle2_floor if combat_context=="macro2_castle" else "Chiesa Grande · Piano %d/15"%church_floor if combat_context=="macro2" and macro2_node=="cattedrale" else "Lordran Macroarea 2 · "+MACRO2_POIS.filter(func(x): return x.id==macro2_node)[0].name if combat_context=="macro2" else "Palude — Boss" if combat_context=="palude" else "Caverna — %s stanza"%["Prima","Seconda","Terza","Quarta","Quinta","Sesta","Ultima"][cave_room-1] if combat_context=="cave" else loc_by_id(current_location).name if combat_context!="dungeon" else "Piano %d"%state.floor
 var title_bar=Panel.new(); title_bar.position=Vector2(8,6); title_bar.size=Vector2(vs.x-16,54); title_bar.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.05,.72))); overlay.add_child(title_bar)
 overlay_label("Vittoria!" if victory_active else "Turno %d · "%combat_round+place,Vector2(24,10),Vector2(vs.x-(510 if combat_context=="river" else 360),46),30 if victory_active else 27,HORIZONTAL_ALIGNMENT_LEFT)
 var hud_h=348.0 if land else 452.0
 var field=Rect2(24,62,vs.x-48,vs.y-hud_h-78)
 var ground=Polygon2D.new(); ground.polygon=PackedVector2Array([field.position+Vector2(field.size.x*.08,field.size.y*.32),field.position+Vector2(field.size.x*.92,field.size.y*.32),field.end,Vector2(field.position.x,field.end.y)]); ground.color=Color(.03,.025,.06,.20); overlay.add_child(ground)
 var uw=field.size.x*(.15 if land else .22); var uh=minf(field.size.y*.46,uw*1.55)
 if boss_index>=0 or combat_context=="palude" or (combat_context=="macro2" and macro2_node=="palude_verde") or (enemies.size()==1 and enemies[0].get("river_boss",false)): # Eco Boss taglia boss (fix v91)
  var bw=field.size.x*.34; var bh=minf(field.size.y*.86,bw*1.35)
  if enemies[0].get("sacerdotessa",false): bh=minf(field.size.y*.86,field.size.x*.475); bw=bh*1.054 # sprite largo (spirale viola): box più larga, piedi a terra
  if enemies[0].get("campanaro",false): bh=minf(field.size.y*.86,field.size.x*.46); bw=bh*1.029 # canvas 720x700 (scudo+scia): box più larga, piedi a terra
  if enemies[0].get("aurelian",false): bh=minf(field.size.y*.86,field.size.x*.44); bw=bh*.947 # canvas 720x760 (trono+alone): box su misura, piedi a terra
  var ename=enemies[0].name
  var boss_lives_total=int(enemies[0].get("lives_total",1)); var boss_lives_left=(int(enemies[0].get("revives_left",0))+1) if enemies[0].hp>0 else 0
  if boss_lives_total>1 and not victory_active: ename+="\nBarra vita %d/%d"%[boss_lives_total-boss_lives_left+1,boss_lives_total]
  if combat_context=="palude":
   enemies[0]["pose"]=palude_pose(); ename+=("" if victory_active else "\n"+palude_intent()+" · Corazza -35% fisici")
  if enemies[0].get("palude2",false) and not victory_active:
   ename+="\n"+palude2_intent(enemies[0])
  add_combat_unit(overlay,enemy_combat_sprite(enemies[0]),Vector2(field.position.x+field.size.x*(.01 if (combat_context=="palude" and palude_pose()=="devour") or enemies[0].get("sacerdotessa",false) or enemies[0].get("campanaro",false) or enemies[0].get("aurelian",false) else .03),field.end.y-bh),Vector2(bw*(1.45 if combat_context=="palude" and palude_pose()=="devour" else 1.0),bh),ename+enemy_status_text(enemies[0]),enemies[0].hp,enemies[0].maxhp,false if combat_context=="palude" and palude_pose()=="devour" else enemies[0].get("flip",false),"enemy_0",boss_lives_total,boss_lives_left)
  for i in range(1,enemies.size()):
   add_combat_unit(overlay,enemy_combat_sprite(enemies[i]),Vector2(field.position.x+field.size.x*.34,field.position.y+(i-1)*field.size.y*.48),Vector2(uw*.8,uh*.8),enemies[i].name+enemy_status_text(enemies[i]),enemies[i].hp,enemies[i].maxhp,enemies[i].get("flip",false),"enemy_%d"%i)
 else:
  var es=[Vector2(.03,.02),Vector2(.20,.30),Vector2(.03,.55)]
  for i in enemies.size():
   var pos=field.position+Vector2(es[i].x*field.size.x,es[i].y*(field.size.y-uh))
   var usize=Vector2(uw,uh)
   if enemies[i].get("palude2",false): pos.x=field.position.x+field.size.x*.005; usize=Vector2(uw*1.55,uw*1.42)
   var e_lives_total=int(enemies[i].get("lives_total",1)); var e_lives_left=(int(enemies[i].get("revives_left",0))+1) if enemies[i].hp>0 else 0
   var e_name=enemies[i].name+(("\nBarra vita %d/%d"%[e_lives_total-e_lives_left+1,e_lives_total]) if e_lives_total>1 and not victory_active else "")
   add_combat_unit(overlay,enemy_combat_sprite(enemies[i]),pos,usize,e_name+enemy_status_text(enemies[i]),enemies[i].hp,enemies[i].maxhp,enemies[i].get("flip",false),"enemy_%d"%i,e_lives_total,e_lives_left)
 # Ordine fisso dall'alto: Tank (davanti, verso i nemici) -> DPS -> Supporto (dietro)
 var hs=[Vector2(.58,0),Vector2(.70,.28),Vector2(.82,.56)] if land else [Vector2(.56,0),Vector2(.66,.28),Vector2(.76,.56)]
 for i in party.size():
  var h=party[i]; var pos=field.position+Vector2(hs[i].x*field.size.x,hs[i].y*(field.size.y-uh))
  if i==swallowed_idx:
   overlay_label("🌀 %s\nINGHIOTTITO\nsputo tra %d turn%s · -%d%% HP max"%[HEROES[h.id].name,swallowed_turns_left(),"o" if swallowed_turns_left()==1 else "i",swallowed_pct],pos+Vector2(0,uh*.30),Vector2(uw,110),20)
   var dummy=Control.new(); dummy.position=pos; dummy.size=Vector2(uw,uh); dummy.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(dummy); dummy.set_meta("base_pos",pos); dummy.set_meta("base_modulate",Color.WHITE); fx_units["hero_%d"%i]=dummy
  else:
   if h.id=="julian": ensure_arsene(); add_arsene_unit(overlay,pos,Vector2(uw,uh))
   add_combat_unit(overlay,hero_combat_sprite(h.id,i),pos,Vector2(uw,uh),"Pharos Orso" if is_pharos_bear(h.id) else "Dante · Devil Trigger" if is_dante_devil(h.id) else "Altair · INVISIBILE" if h.id=="altair" and altair_invisible() else HEROES[h.id].name,h.hp,h.maxhp,hero_combat_flip(h.id,i),"hero_%d"%i)
 # HUD pulita (28 dicembre): carte essenziali, dadi, Tris a destra, azioni.
 var hud=Panel.new(); hud.position=Vector2(8,vs.y-hud_h-8); hud.size=Vector2(vs.x-16,hud_h); hud.add_theme_stylebox_override("panel",gold_panel(Color(.07,.07,.11,.94))); overlay.add_child(hud)
 var inner_w=hud.size.x-32; var card_w=(inner_w-16)/3.0
 for i in party.size():
  var h=party[i]; var card=Label.new(); card.position=hud.position+Vector2(16+i*(card_w+8),10); card.size=Vector2(card_w,72 if land else 84); card.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; card.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
  var action="ESTUS (niente dado)" if estus_users.has(i) else "Dado: "+(dice[assigned[i]] if assigned.has(i) else "—")
  var poison_text=""
  if int(h.get("poison_rounds",0))>0: poison_text+=" · ☠ Veleno %d"%int(h.get("poison_rounds",0))
  if int(h.get("heavy_poison_rounds",0))>0: poison_text+=" · ☠☠ Pesante %d"%int(h.get("heavy_poison_rounds",0))
  card.text=("🌀 %s INGHIOTTITO\nHP %d/%d · sputo tra %d turn%s -%d%% HP max"%[HEROES[h.id].name,max(h.hp,0),h.maxhp,swallowed_turns_left(),"o" if swallowed_turns_left()==1 else "i",swallowed_pct]) if i==swallowed_idx else ("%s · %s%s\nHP %d/%d · %s%s%s"%[HEROES[h.id].role,HEROES[h.id].name," · Orso" if is_pharos_bear(h.id) else " · DEVIL" if is_dante_devil(h.id) else "",max(h.hp,0),h.maxhp,action,poison_text,("\n"+kit_text(h)) if h.id in ["altair","dante","nix","malenia","deathwing","cassia","wraith","pharos","tribilion","tyrande","vesper"] else ""])
  card.add_theme_font_size_override("font_size",20); card.add_theme_stylebox_override("normal",gold_panel(Color(.10,.03,.04,.96) if h.hp<=0 else Color(.07,.07,.12,.96))); overlay.add_child(card)
  if assigned.has(i): ui_icon(face_icon_name(dice[assigned[i]]),card.position+Vector2(6,6),Vector2(34,34))
  elif estus_users.has(i): ui_icon("heal",card.position+Vector2(6,6),Vector2(34,34))
 if victory_active:
  var vicons=victory_icons if not victory_icons.is_empty() else ["yellow_star"]
  var vix=vs.x/2-float(vicons.size())*30.0
  for vi in vicons.size(): ui_icon(vicons[vi],Vector2(vix+vi*60,hud.position.y+(92 if land else 104)),Vector2(56,56))
  # Fix v91: pannello vittoria scorrevole e piu' alto, nessuna riga tagliata
  # (la runa River era l'ultima riga e spariva). Portrait e landscape.
  var vp_y=140.0 if land else 156.0; var vp_h=hud_h-vp_y-92.0
  var vscroll=ScrollContainer.new(); vscroll.position=hud.position+Vector2(24,vp_y); vscroll.size=Vector2(hud.size.x-48,vp_h); vscroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED; vscroll.add_theme_stylebox_override("panel",gold_panel(Color(.08,.07,.12,.96))); overlay.add_child(vscroll)
  var vp=Label.new(); vp.custom_minimum_size=Vector2(hud.size.x-72,0); vp.size_flags_horizontal=Control.SIZE_EXPAND_FILL; vp.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; vp.vertical_alignment=VERTICAL_ALIGNMENT_TOP; vp.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; vp.text="Hai ottenuto:\n"+"\n".join(victory_loot); vp.add_theme_font_size_override("font_size",17 if victory_loot.size()>5 else 21); vscroll.add_child(vp)
  overlay_button("Continua",Vector2(vs.x/2-170,hud.position.y+hud_h-82),Vector2(340,66),func(): victory_active=false; victory_continue.call(),30)
  play_pending_fx(); return
 if combat_context=="river": overlay_button("Reliquie (%d)"%expedition_state().relics.size(),Vector2(vs.x-486,12),Vector2(142,44),func(): river_relics_open=true; river_relic_page=0; show_combat(),20)
 overlay_button("Dadi",Vector2(vs.x-330,12),Vector2(142,44),func(): dice_panel_open=true; show_combat(),22)
 overlay_button("Oggetti",Vector2(vs.x-176,12),Vector2(152,44),func(): item_panel_open=true; show_combat(),22)
 var tris=tris_info()
 var dice_y=hud.position.y+(84 if land else 106)
 var dw=minf(104,(inner_w-150)/6.0); var total=dw*6+50; var dx=24.0
 for i in dice.size():
  var owner=-1
  for hi in assigned.keys():
   if assigned[hi]==i: owner=hi
  var b=overlay_button("\n"+dice[i]+((" · "+HEROES[party[owner].id].name) if owner>=0 else ""),Vector2(dx+i*(dw+10),dice_y),Vector2(dw,82),func():
   if selected_die==i and i<dice_ids.size() and dice_ids[i]=="eternity" and not eternity_used: eternity_choosing=true
   selected_die=i; show_combat(),19)
  var dtint=Color.WHITE
  if owner>=0: dtint.a=.55
  ui_icon(face_icon_name(dice[i]),Vector2(dx+i*(dw+10)+dw/2-22,dice_y+3),Vector2(44,44),dtint)
  if i<dice_ids.size() and dice_ids[i]!="ivory":
   ui_icon(die_body_icon(dice_ids[i]),Vector2(dx+i*(dw+10)+2,dice_y+2),Vector2(34,34),dtint)
   var bs=gold_panel(Color(.10,.08,.14,.95)); bs.border_color=die_rarity_color(dice_ids[i]); bs.set_border_width_all(3); b.add_theme_stylebox_override("normal",bs)
   b.tooltip_text=die_name(dice_ids[i])+" — "+UNIQUE_DICE[dice_ids[i]].effect
  if dice[i]=="Cura": b.add_theme_color_override("font_color",Color(.35,1,.45))
  elif dice[i]=="Difendi": b.add_theme_color_override("font_color",Color(.65,.85,1))
  if i==selected_die:
   var sel_style=gold_panel(Color(.42,.28,.07,.98)); sel_style.border_color=Color(1,.85,.35); sel_style.set_border_width_all(4); b.add_theme_stylebox_override("normal",sel_style)
 # Logo Tris a destra, vicino ai dadi: sempre visibile, acceso quando attivo.
 var tris_x=dx+total+14
 ui_icon("dice_trio",Vector2(tris_x,dice_y),Vector2(64,64),Color.WHITE if tris[1]!="" else Color(1,1,1,.38))
 overlay_label(tris[1] if tris[1]!="" else "TRIS\n+10% danni\n(3 uguali)",Vector2(tris_x-8,dice_y+64),Vector2(92,54),15)
 var ay=dice_y+(90 if land else 96); var aw=(inner_w-16)/3.0
 if estus_pick_user or estus_pick_target>=0:
  overlay_label("Estus: scegli chi la usa (perde il dado di questo round)" if estus_pick_user else "Estus: %s cura/rianima chi? (75%% HP, 1 solo eroe)"%HEROES[party[estus_pick_target].id].name,Vector2(24,ay-28),Vector2(vs.x-48,28),20)
  for hi in party.size():
   var hb=overlay_button(HEROES[party[hi].id].name+("\nHP %d/%d"%[max(party[hi].hp,0),party[hi].maxhp]),Vector2(32+hi*(aw+8),ay),Vector2(aw,58),estus_choose_hero.bind(hi),20)
   hb.disabled=hi==swallowed_idx or (estus_pick_user and (party[hi].hp<=0 or estus_users.has(hi))) or (estus_pick_target>=0 and party[hi].hp>=party[hi].maxhp)
 elif eternity_choosing and selected_die>=0 and selected_die<dice_ids.size() and dice_ids[selected_die]=="eternity" and not eternity_used:
  var efaces=["Cura","Difendi","Salta","2","3","4","5","6"]; var ew=(inner_w-70)/8.0
  for fi in efaces.size():
   overlay_button(efaces[fi],Vector2(32+fi*(ew+5),ay),Vector2(ew,58),func(): dice[selected_die]=efaces[fi]; eternity_used=true; eternity_choosing=false; log_lines.append("Dado dell'Eternità: faccia scelta %s (una volta per combattimento)"%efaces[fi]); play_sfx("dice"); show_combat(),20)
 else:
  for hi in party.size():
   var label_text=HEROES[party[hi].id].name+(" · ESTUS" if estus_users.has(hi) else " · "+dice[assigned[hi]] if assigned.has(hi) else " · scegli dado")
   var ab=overlay_button(label_text,Vector2(32+hi*(aw+8),ay),Vector2(aw,58),assign_die.bind(hi),21); ab.disabled=hi==swallowed_idx or party[hi].hp<=0 or estus_users.has(hi) or selected_die<0
 var cy=ay+(64 if land else 68)
 var required=0
 for i in party.size():
  if party[i].hp>0 and i!=swallowed_idx and not estus_users.has(i): required+=1
 var confirm_btn=overlay_button("Conferma round (%d/%d)"%[assigned.size(),required],Vector2(24,cy),Vector2(minf(360,vs.x*.42),64),resolve_round,25)
 confirm_btn.disabled=assigned.size()<required or estus_pick_user or estus_pick_target>=0
 var action_x=24+minf(360,vs.x*.42)+12
 if has_relic("kings_die"):
  var kb=overlay_button("King → 6",Vector2(action_x,cy),Vector2(150,64),kings_transform,21); kb.disabled=kings_used or selected_die<0
 elif reroll_limit()>0:
  var rb=overlay_button("Ritira %d/%d"%[combat_loaded_used,reroll_limit()],Vector2(action_x,cy),Vector2(150,64),reroll_selected_die,21); rb.disabled=combat_loaded_used>=reroll_limit() or selected_die<0
 ensure_estus()
 var eb=overlay_button("Estus %d"%int(state.estus) if state.get("estus_unlocked",false) else "Estus 🔒",Vector2(vs.x-176,cy),Vector2(152,64),func(): use_heal_combat("estus"),23)
 eb.disabled=not state.get("estus_unlocked",false) or int(state.estus)<=0 or estus_pick_user or estus_pick_target>=0
 eb.tooltip_text="Regalo di Garron: un eroe la usa al posto del dado, cura/rianima 1 compagno del 75% HP" if state.get("estus_unlocked",false) else "Non ancora ottenuta: è un regalo del fabbro Garron"
 ui_icon("heal",Vector2(vs.x-170,cy+8),Vector2(48,48),Color.WHITE if state.get("estus_unlocked",false) and int(state.estus)>0 else Color(1,1,1,.35))
 if estus_pick_user or estus_pick_target>=0:
  overlay_button("Annulla Estus",Vector2(action_x,cy),Vector2(190,64),func(): estus_pick_user=false; estus_pick_target=-1; show_combat(),21)
 play_pending_fx()
 if dice_panel_open: show_combat_dice_panel()
 if item_panel_open: show_item_panel("combat")
 if river_relics_open and combat_context=="river": draw_river_relics_panel(show_combat,show_combat)
 if dante_devil_film:
  var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.88))); overlay.add_child(dim)
  if ResourceLoader.exists("res://assets/heroes/dante_devil_idle.png"):
   var dt=TextureRect.new(); dt.texture=load("res://assets/heroes/dante_devil_idle.png"); dt.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; dt.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; dt.mouse_filter=Control.MOUSE_FILTER_IGNORE; dt.position=Vector2(vs.x*.15,vs.y*.08); dt.size=Vector2(vs.x*.70,vs.y*.62); overlay.add_child(dt)
  overlay_label("DEVIL TRIGGER!",Vector2(24,vs.y*.72),Vector2(vs.x-48,64),48)
  overlay_label("Dante: +50% ATK · +30% HP max · immune %d turn%s"%[dante_devil_immune,"o" if dante_devil_immune==1 else "i"],Vector2(24,vs.y*.72+66),Vector2(vs.x-48,40),22)
  overlay_button("Salta >>",Vector2(vs.x-220,vs.y-92),Vector2(196,64),func(): dante_devil_film=false; show_combat(),26)
 elif not state.get("rules_seen",false): show_rules_panel()
 elif log_lines.size()>0 and not dice_panel_open and not item_panel_open: overlay_label(log_lines[-1],Vector2(24,cy+66),Vector2(vs.x-48,32),16)

func show_rules_panel():
 # Primo combattimento della partita: regole in 3 righe, Tris incluso.
 var vs=get_viewport_rect().size
 var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.66))); overlay.add_child(dim)
 var pw=minf(760,vs.x-40); var ph=360.0; var px=(vs.x-pw)/2; var py=(vs.y-ph)/2
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.025,.055,.98))); overlay.add_child(panel)
 overlay_label("Regole di DICES",Vector2(px+24,py+16),Vector2(pw-48,54),36)
 ui_icon("dice_trio",Vector2(px+pw-104,py+12),Vector2(76,76))
 overlay_label("Ogni round tiri 6 dadi: assegna 1 dado a Tank, DPS e Supporto. Numero = attacco, Cura = cura, Difendi = difesa, Salta = niente azione.\nTRIS: se i 3 eroi hanno la stessa faccia, +10% danni del party quel round (+15% con Tris di 6).\nChi usa l'Estus non usa un dado quel round: cura/rianima 1 solo compagno del 75% HP.",Vector2(px+30,py+84),Vector2(pw-60,180),23,HORIZONTAL_ALIGNMENT_LEFT)
 overlay_button("Ho capito",Vector2(px+pw/2-170,py+ph-86),Vector2(340,64),func(): state["rules_seen"]=true; save_game(); play_sfx("click"); show_combat(),27)
func show_combat_dice_panel():
 # Menu dadi in combattimento: i 6 dadi equipaggiati, faccia uscita, a chi
 # sono assegnati, facce possibili ed effetto. Ordinato, niente muro di testo.
 var vs=get_viewport_rect().size; var pw=minf(820,vs.x-32); var px=(vs.x-pw)/2; var py=maxf(64,vs.y*.07); var ph=minf(860,vs.y-py-24)
 var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(dim)
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.mouse_filter=Control.MOUSE_FILTER_STOP; panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.025,.055,.98))); overlay.add_child(panel)
 overlay_label("DADI EQUIPAGGIATI (6)",Vector2(px+24,py+10),Vector2(pw-48,48),30)
 overlay_label("Tocca un dado in basso, poi l'eroe a cui assegnarlo. Tris (3 facce uguali): +10% danni, Tris di 6: +15%.",Vector2(px+24,py+58),Vector2(pw-48,44),18)
 var row_h=(ph-190)/6.0
 for i in dice.size():
  var id=dice_ids[i] if i<dice_ids.size() else "ivory"; var y=py+108+i*row_h
  var owner=-1
  for hi in assigned.keys():
   if assigned[hi]==i: owner=hi
  var row=Panel.new(); row.position=Vector2(px+18,y); row.size=Vector2(pw-36,row_h-8); row.add_theme_stylebox_override("panel",gold_panel(Color(.16,.12,.04,.97) if i==selected_die else Color(.05,.05,.09,.96))); overlay.add_child(row)
  ui_icon(die_body_icon(id),Vector2(px+28,y+8),Vector2(row_h-24,row_h-24))
  ui_icon(face_icon_name(dice[i]),Vector2(px+row_h+16,y+8),Vector2(row_h-24,row_h-24))
  var effect=UNIQUE_DICE[id].effect if UNIQUE_DICE.has(id) else "Dado base evolutivo dal Fabbro."
  overlay_label("%s · %s\nUscito: %s%s · Facce: %s\n%s"%[die_name(id),die_rarity_label(id),dice[i],(" → "+HEROES[party[owner].id].name) if owner>=0 else " · libero",die_faces_text(id),effect],Vector2(px+row_h*2+18,y+6),Vector2(pw-row_h*2-54,row_h-14),17,HORIZONTAL_ALIGNMENT_LEFT)
 overlay_button("Chiudi",Vector2(px+pw/2-150,py+ph-72),Vector2(300,58),func(): dice_panel_open=false; show_combat(),25)

func panel_style(c):
 var s=StyleBoxFlat.new(); s.bg_color=c; s.set_corner_radius_all(14); s.corner_detail=8; s.anti_aliasing=true; s.shadow_color=Color(0,0,0,.65); s.shadow_size=9; s.shadow_offset=Vector2(0,4); s.content_margin_left=12; s.content_margin_right=12; s.content_margin_top=8; s.content_margin_bottom=8; return s
func gold_panel(c):
 var st=panel_style(c); st.border_color=Color(.82,.62,.25,.98); st.set_border_width_all(2); st.set_corner_radius_all(16); st.shadow_color=Color(0,0,0,.75); st.shadow_size=12; return st
func add_arsene_unit(parent,hero_pos,hero_size):
 # Arsené, il servo di Julian: sta davanti a lui, verso i nemici (sinistra).
 # Sprite nuovo (29 dic): attacca già verso sinistra, niente specchio.
 var usize=Vector2(hero_size.x*1.02,hero_size.y*.96)
 var pos=hero_pos+Vector2(-hero_size.x*.62,hero_size.y*.04)
 var shadow=Polygon2D.new(); var pts=PackedVector2Array()
 for i in 24:
  var a=TAU*i/24.0; pts.append(Vector2(pos.x+usize.x*.5+cos(a)*usize.x*.36,pos.y+usize.y-12+sin(a)*12))
 shadow.polygon=pts; shadow.color=Color(0,0,0,.55); parent.add_child(shadow)
 var t=TextureRect.new(); t.position=pos; t.size=usize; t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.flip_h=false
 if ResourceLoader.exists("res://assets/heroes/arsene_idle.png"): t.texture=load("res://assets/heroes/arsene_idle.png")
 parent.add_child(t)
 t.modulate=SPRITE_BRIGHT; t.set_meta("base_pos",pos); t.set_meta("base_modulate",SPRITE_BRIGHT); fx_units["arsene"]=t
 t.pivot_offset=Vector2(usize.x*.5,usize.y)
 var bt=create_tween(); bt.bind_node(t); bt.set_loops()
 bt.tween_property(t,"scale",Vector2(1.008,1.026),1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 bt.tween_property(t,"scale",Vector2.ONE,1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 var plate=Label.new(); var pw=maxf(usize.x*.84,140); plate.position=Vector2(pos.x+usize.x/2-pw/2,pos.y+usize.y-72); plate.size=Vector2(pw,72); plate.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; plate.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; plate.text="Arsené\nHP %d/%d · ATK %s\nassorbito +%d HP/+%s ATK"%[maxi(0,arsene_hp()),arsene_maxhp(),str(snappedf(arsene_atk(),.1)),int(round(arsene_absorbed_hp())),str(snappedf(arsene_absorbed_atk(),.1))]; plate.add_theme_font_size_override("font_size",16); plate.add_theme_color_override("font_color",Color(.97,.94,.88)); var aps=gold_panel(Color(0,0,0,.72)); aps.set_corner_radius_all(10); plate.add_theme_stylebox_override("normal",aps); parent.add_child(plate)
 var bar_bg=Panel.new(); bar_bg.position=Vector2(pos.x+usize.x/2-pw/2,pos.y+usize.y-14); bar_bg.size=Vector2(pw,12); bar_bg.add_theme_stylebox_override("panel",panel_style(Color(.12,.03,.05,.95))); parent.add_child(bar_bg)
 var bar_fg=Panel.new(); bar_fg.position=bar_bg.position; bar_fg.size=Vector2(pw*clampf(float(maxi(0,arsene_hp()))/maxf(1.0,float(arsene_maxhp())),0.0,1.0),12); bar_fg.add_theme_stylebox_override("panel",panel_style(Color(.75,.15,.35,.98))); parent.add_child(bar_fg)
 if arsene_hp()<=0: t.modulate=Color(1,1,1,.35)
func add_combat_unit(parent,img,pos,unit_size,unit_name,hp,maxhp,flip,key="",lives_total=1,lives_left=1):
 var shadow=Polygon2D.new(); var pts=PackedVector2Array()
 for i in 24:
  var a=TAU*i/24.0; pts.append(Vector2(pos.x+unit_size.x*.5+cos(a)*unit_size.x*.38,pos.y+unit_size.y-12+sin(a)*13))
 shadow.polygon=pts; shadow.color=Color(0,0,0,.55); parent.add_child(shadow)
 var t=TextureRect.new(); t.position=pos; t.size=unit_size; t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.flip_h=flip; t.modulate=Color(.55,.75,1.25,.55) if hp<=0 and (unit_name.begins_with("Eco di ") or unit_name.begins_with("Eco Boss di ")) else Color(.55,.78,1.30,1) if unit_name.begins_with("Eco di ") or unit_name.begins_with("Eco Boss di ") else Color(1,1,1,.35) if hp<=0 else SPRITE_BRIGHT
 if ResourceLoader.exists(img): t.texture=load(img)
 parent.add_child(t)
 if key!="": t.set_meta("base_pos",pos); t.set_meta("base_modulate",t.modulate); fx_units[key]=t
 if hp>0:
  # Breathing idle: gentle scale from the feet, desynced per unit; position stays
  # free for lunge/shake fx.
  t.pivot_offset=Vector2(unit_size.x*.5,unit_size.y)
  var bt=create_tween(); bt.bind_node(t); bt.set_loops()
  bt.tween_interval(float(abs(hash(key))%80)/100.0)
  var bd=1.55+float(abs(hash(key+"b"))%70)/100.0
  bt.tween_property(t,"scale",Vector2(1.008,1.026),bd).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
  bt.tween_property(t,"scale",Vector2.ONE,bd).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 var bar_w=unit_size.x*.72; var bar_x=pos.x+unit_size.x/2-bar_w/2; var bar_y=pos.y+unit_size.y-68
 var bar_bg=Panel.new(); bar_bg.position=Vector2(bar_x,bar_y); bar_bg.size=Vector2(bar_w,12); var bbs=panel_style(Color(.08,.02,.02,.94)); bbs.set_corner_radius_all(6); bbs.border_color=Color(.55,.42,.20,.90); bbs.set_border_width_all(1); bbs.shadow_size=3; bar_bg.add_theme_stylebox_override("panel",bbs); parent.add_child(bar_bg)
 var bar_fill=Panel.new(); bar_fill.position=Vector2(bar_x+1,bar_y+1); bar_fill.size=Vector2(maxf(0,(bar_w-2)*clampf(float(hp)/maxf(1.0,float(maxhp)),0,1)),10); var bfs=panel_style(Color(.92,.14,.14,1)); bfs.set_corner_radius_all(5); bfs.shadow_size=0; bar_fill.add_theme_stylebox_override("panel",bfs); parent.add_child(bar_fill)
 if lives_total>1:
  var seg_w=minf(46.0,(bar_w-6*(lives_total-1))/float(lives_total)); var seg_x=pos.x+unit_size.x/2-(seg_w*lives_total+6*(lives_total-1))/2
  for li in lives_total:
   var seg=Panel.new(); seg.position=Vector2(seg_x+li*(seg_w+6),bar_y-16); seg.size=Vector2(seg_w,9)
   var sgs=panel_style(Color(.92,.14,.14,1) if li<lives_left else Color(.12,.05,.05,.9)); sgs.set_corner_radius_all(4); sgs.border_color=Color(.85,.65,.25,.95); sgs.set_border_width_all(1); sgs.shadow_size=0
   seg.add_theme_stylebox_override("panel",sgs); parent.add_child(seg)
 var plate=Label.new(); var pw=maxf(unit_size.x*.84,150); plate.position=Vector2(pos.x+unit_size.x/2-pw/2,pos.y+unit_size.y-58); plate.size=Vector2(pw,50); plate.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; plate.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; plate.clip_text=true; plate.custom_minimum_size=Vector2(pw,0); plate.vertical_alignment=VERTICAL_ALIGNMENT_CENTER; plate.text="%s\n%d/%d"%[unit_name,max(hp,0),maxhp]; plate.add_theme_font_size_override("font_size",15); plate.add_theme_color_override("font_color",Color(.97,.94,.88)); var pls=gold_panel(Color(0,0,0,.68)); pls.set_corner_radius_all(10); plate.add_theme_stylebox_override("normal",pls); parent.add_child(plate); plate.size=Vector2(pw,50); plate.set_deferred("size",plate.size)
func add_sprite(parent,img,text):
 var v=VBoxContainer.new(); v.size_flags_horizontal=Control.SIZE_EXPAND_FILL; parent.add_child(v); var t=TextureRect.new(); t.custom_minimum_size=Vector2(180,230); t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 if ResourceLoader.exists(img): t.texture=load(img)
 t.modulate=SPRITE_BRIGHT; v.add_child(t); var l=Label.new(); l.text=text; l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size",20); v.add_child(l)
func use_heal_combat(kind):
 # Estus (Salvatore 28 dicembre): la usa UN eroe, che quel round NON usa un
 # dado; cura 75% HP di UN solo compagno e puo' rianimarlo.
 if kind!="estus": return
 ensure_estus()
 if not state.get("estus_unlocked",false) or int(state.estus)<=0 or victory_active: return
 estus_pick_user=true; estus_pick_target=-1; selected_die=-1; play_sfx("click"); show_combat()
func estus_choose_hero(idx):
 if estus_pick_user:
  if party[idx].hp<=0 or idx==swallowed_idx or estus_users.has(idx): return
  estus_pick_user=false; estus_pick_target=idx; play_sfx("click"); show_combat(); return
 if estus_pick_target>=0:
  var user=estus_pick_target
  if idx==swallowed_idx: return
  if party[idx].hp>0 and party[idx].hp>=party[idx].maxhp: return
  ensure_estus()
  if not state.get("estus_unlocked",false) or int(state.estus)<=0: estus_pick_target=-1; show_combat(); return
  state.estus=int(state.estus)-1
  if river_run_active(): river_run()["estus"]=int(state.estus)
  estus_users[user]=true; assigned.erase(user); selected_die=-1
  var was_dead=party[idx].hp<=0
  var amount=int(ceil(party[idx].maxhp*.75*heal_mult()))
  party[idx].hp=mini(party[idx].maxhp,maxi(0,party[idx].hp)+amount)
  queue_fx("hero_%d"%idx,("RIANIMATO +%d" if was_dead else "+%d ESTUS")%amount,Color(.45,2,.45),"heal","hero_%d"%user,was_dead)
  log_lines.append("Estus: %s la usa (niente dado questo round) e %s %s per %d HP (75%% HP max, 1 solo eroe). Cariche rimaste %d"%[HEROES[party[user].id].name,"rianima" if was_dead else "cura",HEROES[party[idx].id].name,amount,int(state.estus)])
  estus_pick_target=-1; save_game(); show_combat()
func alive_enemies(): return enemies.filter(func(e): return e.hp>0)
func party_can_fight():
 for i in party.size():
  if party[i].hp>0 and i!=swallowed_idx: return true
 return false
func maybe_boss_heal():
 # Cura a soglie: resta solo al Rospo Gigante. Campanaro,
 # Sacerdotessa e Aurelian usano invece le barre vita/rinascite (29 dicembre).
 if boss_heals_used>=3 or combat_context!="palude": return
 for e in enemies:
  if e.hp<=0: continue
  if not e.get("palude",false): continue
  var threshold=.75-.25*boss_heals_used
  if float(e.hp)<=float(e.maxhp)*threshold:
   boss_heals_used+=1; var amount=int(ceil(e.maxhp*.10)); e.hp=mini(e.maxhp,e.hp+amount)
   queue_fx("enemy_%d"%enemies.find(e),"+%d CURA BOSS %d/3"%[amount,boss_heals_used],Color(.45,2,.45),"heal","",true)
   log_lines.append("%s si cura +%d HP (10%% HP max, cura %d/3 alle soglie 75/50/25%% HP)"%[e.name,amount,boss_heals_used])
  return
func resolve_round():
 var required=0
 for i in party.size(): if party[i].hp>0 and i!=swallowed_idx and not estus_users.has(i): required+=1
 if assigned.size()<required: return
 pending_fx=[]; play_sfx("dice"); log_lines=[]; resolving=true; resolution_poses={}
 for ri in assigned.keys(): resolution_poses[ri]=face_pose(dice[assigned[ri]])
 var tris=tris_info(); var tris_mult=tris[0]
 if tris[1]!="": log_lines.append(tris[1])
 vesper_communion_healed=0
 var sixes=0
 for shi in assigned.keys():
  if party[shi].hp>0 and shi!=swallowed_idx and effective_face(shi,dice[assigned[shi]])=="6": sixes+=1
 if sixes>0 and pharos_alive() and not pharos_bear_active():
  pharos_lunar=mini(pharos_threshold(),pharos_lunar+sixes)
  log_lines.append("Contatore Lunare: +%d (risultati 6 assegnati dal party) = %d/%d"%[sixes,pharos_lunar,pharos_threshold()])
  if pharos_lunar>=pharos_threshold() and not pharos_bear_active():
   pharos_lunar=0; pharos_bear_turns=3
   queue_fx("hero_%d"%party_index("pharos"),"ORSO LUNARE!",Color(.75,.9,2),"heavy","",true)
   log_lines.append("TRASFORMAZIONE LUNARE: Pharos diventa Orso per 3 turni (attacco %d%% ATK danno puro%s, Cura self 15%%, Difendi -50%% self, niente buff druida)"%[210 if firma("pharos",1) else 180," +25% ATK Istinto Predatorio" if firma("pharos",3) else ""])
 var ally_sixes=0
 for shi in assigned.keys():
  if party[shi].id!="tribilion" and party[shi].hp>0 and shi!=swallowed_idx and effective_face(shi,dice[assigned[shi]])=="6": ally_sixes+=1
 if ally_sixes>0 and tribilion_alive():
  var bis_rounds=ally_sixes*(2 if firma("tribilion",2) else 1)
  tribilion_orchestra=minf(30.0,tribilion_orchestra+orchestra_growth()*bis_rounds)
  log_lines.append("Bis%s: %d risultati 6 degli alleati (non Tribilion), Orchestra +%s%% danni party (crescita extra %d round)"%[" Straordinario" if firma("tribilion",2) else "",ally_sixes,str(snappedf(tribilion_orchestra,.5)).replace(".",","),bis_rounds])
 if has_relic("unavoidable_fate") and not is_boss_combat() and assigned.size()>=3 and assigned.values().all(func(di): return dice[di]=="6"):
  for e in alive_enemies(): e.hp=0; on_enemy_killed(e)
  log_lines.append("Unavoidable Fate: tre 6, vittoria immediata (mai contro i boss)"); combat_won(); return
 if tris[1].begins_with("TRIS") and has_relic("divine_tris"):
  expedition_state().divine_tris_bonus=min(25,expedition_state().divine_tris_bonus+5); log_lines.append("Divine Tris: +%d%% danni per la spedizione"%expedition_state().divine_tris_bonus)
 if has_relic("six_faces"):
  for hi in assigned.keys():
   if dice[assigned[hi]]=="6" and party[hi].hp>0: party[hi].hp=min(party[hi].maxhp,party[hi].hp+int(party[hi].maxhp*.02*heal_mult()*(2.0 if has_relic("primordial_die") else 1.0)))
  log_lines.append("Six Faces: eroi con dado 6 curano 2% HP max")
 fate_bonus=0.0
 for hi in party.size():
  var h=party[hi]
  if h.hp<=0 or hi==swallowed_idx or not assigned.has(hi): continue
  var face=dice[assigned[hi]]; var hero=HEROES[h.id]; var bear=is_pharos_bear(h.id)
  if face=="Cura":
   if h.id=="altair": altair_expire_invis(face)
   # Cure riviste (Salvatore 28 dicembre): Supporto 10% a tutto il party,
   # Vesper 25% solo su Vesper, Tank/DPS 5% solo su se stessi.
   if h.id=="nix":
    for pi in party.size():
     if pi!=swallowed_idx: party[pi]["poison_rounds"]=0; party[pi]["heavy_poison_rounds"]=0
    heal_party(.08); log_lines.append("Nix Elisir Purificante: Cura party 8% HP max e rimuove Veleno/Veleno Pesante dagli alleati")
    var dead_nix=party.filter(func(x): return x.hp<=0)
    if dead_nix.size()>0 and state.revives<3: dead_nix[0].hp=int(dead_nix[0].maxhp*.5); state.revives+=1; log_lines.append("Nix rianima un compagno al 50% HP (rianimazioni %d/3)"%int(state.revives))
   elif h.id=="pharos" and bear:
    h.hp=min(h.maxhp,h.hp+int(h.maxhp*.15*heal_mult())); queue_fx("hero_%d"%hi,"+15% ORSO",Color(.45,2,.45),"heal","",false,"hero_%d"%hi)
    log_lines.append("Pharos Orso Cura: solo se stesso 15% HP max, niente party, niente rianimazioni")
   elif hero.role=="Supporto" and h.id!="vesper":
    var cure_pct=.13 if h.id=="tyrande" and firma("tyrande",0) else .10
    var revive_pct=.65 if h.id=="tyrande" and firma("tyrande",1) else .50
    if h.id=="tyrande" and firma("tyrande",3):
     for pi in party.size():
      if pi!=swallowed_idx: party[pi]["poison_rounds"]=0; party[pi]["heavy_poison_rounds"]=0
     log_lines.append("Grazia Celestiale: la Cura di Tyrande rimuove Veleno e Veleno Pesante dagli alleati")
    for pi in party.size():
     if party[pi].hp>0 and pi!=swallowed_idx: queue_fx("hero_%d"%pi,"+%d"%mini(party[pi].maxhp-party[pi].hp,int(party[pi].maxhp*cure_pct*heal_mult())),Color(.45,2,.45),"heal" if pi==0 else "","",false,"hero_%d"%hi)
    heal_party(cure_pct); log_lines.append("%s: Cura party %d%% HP max"%[hero.name,int(cure_pct*100)])
    var dead=party.filter(func(x): return x.hp<=0)
    if dead.size()>0 and state.revives<3: dead[0].hp=int(dead[0].maxhp*revive_pct); state.revives+=1; log_lines.append("%s rianima un compagno al %d%% HP (rianimazioni %d/3)"%[hero.name,int(revive_pct*100),state.revives])
   else:
    var self_pct=.25 if h.id=="vesper" else .05
    queue_fx("hero_%d"%hi,"+%d"%mini(h.maxhp-h.hp,int(h.maxhp*self_pct*heal_mult())),Color(.45,2,.45),"heal","",false,"hero_%d"%hi); h.hp=min(h.maxhp,h.hp+int(h.maxhp*self_pct*heal_mult())); log_lines.append("%s: Cura %d%% HP max su se stesso"%[hero.name,int(self_pct*100)])
    if h.id=="vesper":
     vesper_pact_until=combat_round+2
     queue_fx("hero_%d"%hi,"PATTO CREMISI +%d%%"%(20 if firma("vesper",2) else 15),Color(2,.4,.55),"heal","",true,"hero_%d"%hi)
     log_lines.append("Patto Cremisi: party +%d%% danni per 2 turni (turno corrente e prossimo, non cumulabile); Vesper non cura il party e non rianima"%(20 if firma("vesper",2) else 15))
    if h.id=="julian" and firma("julian",4) and not arsene_revive_used and arsene_hp()<=0:
     arsene_revive_used=true; expedition_state()["arsene_hp"]=maxi(1,int(round(arsene_maxhp()*.30)))
     queue_fx("arsene","RIANIMATO 30%",Color(.6,2,.8),"heal","hero_%d"%hi,true)
     log_lines.append("Rianimazione Demoniaca: la Cura di Julian rianima Arsené al 30%% HP max (%d/%d, 1 volta per combattimento)"%[arsene_hp(),arsene_maxhp()])
   if assigned_die_id(hi)=="tides" and h.hp>0:
    h.hp=min(h.maxhp,h.hp+int(h.maxhp*.10*heal_mult())); queue_fx("hero_%d"%hi,"+10% MAREE",Color(.45,1.6,2),"heal","",false,"hero_%d"%hi); log_lines.append("Dado delle Maree: %s cura extra +10%% HP max"%hero.name)
  elif face=="Difendi":
   h["defend"]=true; queue_fx("hero_%d"%hi,"DIFESA",Color(.55,.8,2),"defend","",false,"hero_%d"%hi)
   if h.id=="dante":
    dante_style=mini(10,dante_style+1); log_lines.append("Dante Difendi: subisce il 50%% dei danni, Stile %d/10 (+1 carica, +%d%% danni)"%[dante_style,int(round(dante_style*dante_style_pct()*100))])
   if h.id=="malenia": log_lines.append("Malenia Difendi · Contrattacco %s: %s, risponde al primo attaccante al %d%% ATK (1/round, contatore Marcescenza %d/%d invariato)"%["Completo" if firma("malenia",3) else "Incompleto","subisce il 50% dei danni" if firma("malenia",3) else "nessuna mitigazione, subisce il 100% dei danni",100 if firma("malenia",3) else 50,malenia_counter,malenia_threshold()])
   if h.id=="cassia": log_lines.append("Cassia Difendi · Regressione Temporale: attira i danni del party e li riduce del %d%% (subisce il %d%%)"%[75 if firma("cassia",3) else 50,25 if firma("cassia",3) else 50])
   if h.id=="wraith": log_lines.append("Wraith Difendi: attira i danni del party attenuati del 25%% (subisce il 75%%) · %s"%wraith_text())
   if h.id=="deathwing": log_lines.append("DeathWing Difendi · Furia del Drago: attira i danni del party, attenuati del 25% (subisce il 75%)")
   if h.id=="julian": log_lines.append("Julian Difendi: %s"%("Arsené prende il 100% dei danni diretti al posto di Julian, Julian subisce 0" if arsene_active() else "Arsené caduto: Difendi standard DPS, Julian subisce il 50% dei danni"))
   if h.id=="nix": log_lines.append("Nix Difendi: subisce il 60% dei danni; chi la attacca viene sempre avvelenato")
   if h.id=="pharos": log_lines.append("Pharos Difendi Orso: subisce il 50% dei danni su se stesso" if bear else "Pharos Difendi druido: alleati -15% danni subiti questo round")
   if h.id=="tribilion":
    h.hp=min(h.maxhp,h.hp+int(h.maxhp*.05*heal_mult()))
    log_lines.append("Tribilion Difendi: party -%d%% danni subiti questo round, Tribilion cura se stesso 5%% HP max (HP %d/%d)"%[15 if firma("tribilion",3) else 10,h.hp,h.maxhp])
   if h.id=="tyrande": log_lines.append("Tyrande Difendi: party -%d%% danni subiti questo round"%(15 if firma("tyrande",2) else 10))
   if h.id=="vesper":
    log_lines.append("Vesper Difendi: party -10% danni subiti questo round")
    var chain_target=null
    for e in alive_enemies(): if chain_target==null or e.atk>chain_target.atk: chain_target=e
    if chain_target!=null: apply_blood_chains(chain_target)
   if h.id=="altair":
    if altair_invis_attacks<1: altair_invis_attacks=1; altair_invis_expires=true
    queue_fx("hero_%d"%hi,"INVISIBILE",Color(.65,.85,2),"defend","",false,"hero_%d"%hi)
    log_lines.append("Altair Difendi: invisibile, attacchi diretti nemici a vuoto; prossimo attacco numerico critico x%s, poi visibile"%str(altair_crit_mult()).replace(".",","))
  elif face=="Salta":
   if h.id=="altair": altair_expire_invis(face)
   if assigned_die_id(hi)=="pact_die":
    var pcost=int(h.maxhp*.10); h.hp=max(1,h.hp-pcost); queue_fx("hero_%d"%hi,"-%d PATTO"%pcost,Color(2,.45,.85),"enemy_hit","",true,"hero_%d"%hi); log_lines.append("Dado del Patto: faccia Salta, %s perde %d HP (10%% HP max, minimo 1)"%[hero.name,pcost])
   if has_relic("cursed_dice"): h.hp=max(1,h.hp-5); queue_fx("hero_%d"%hi,"-5 maledizione",Color(1.4,.5,2),"enemy_hit","",false,"hero_%d"%hi); log_lines.append("Maledizione: %s perde 5 HP"%hero.name)
  elif face!="Salta":
   var eface=effective_face(hi,face)
   if eface!=face: log_lines.append("Intuizione Lunare: risultato numerico di Pharos %s diventa %s (+1, massimo 6)"%[face,eface])
   var mult=int(eface)/4.0; var targets=alive_enemies()
   if targets.is_empty(): break
   var action_mult=1.0+fate_bonus; expedition_state().attack_count+=1
   if has_relic("comet") and not combat_first_attack_used: action_mult+=.50; log_lines.append("Cometa: primo attacco +50% danni")
   combat_first_attack_used=true
   if has_relic("spider") and expedition_state().attack_count%3==0: action_mult+=.25; log_lines.append("Ragno: 3° attacco +25% danni")
   if has_relic("fates_die") and face=="6": fate_bonus+=.10; log_lines.append("Fate's Die: prossimo dado assegnato +10% danni")
   var dante_sword=h.id=="dante" and (dante_attack_seq+1)%3==0
   var n=(3 if firma("julian",0) else 2) if h.id=="julian" else 1 # Altair/Dante/Malenia/Nix e Tank/Supporto: bersaglio singolo
   if dante_sword and dante_devil and firma("dante",4): n=alive_enemies().size()
   var dante_factor=1.0
   if h.id=="dante": dante_factor=1.60 if dante_sword else (1.20 if firma("dante",3) else 1.0)
   var dante_turn_damage=0
   var altair_was_invis=h.id=="altair" and altair_invis_attacks>0
   var altair_first_dmg=0; var altair_first_target=null
   if h.id=="julian": julian_turn_damage=0
   var style_before=dante_style
   var deathwing_was_low=h.id=="deathwing" and h.hp<h.maxhp*.2
   if h.id=="deathwing":
    deathwing_fury=minf(deathwing_fury_cap(),deathwing_fury+deathwing_fury_step())
    log_lines.append("Furia Sanguinaria: DeathWing +%d%% danni cumulativi (tetto +%d%%), sacrificio 3%% HP max a fine attacco"%[int(round(deathwing_fury*100)),int(deathwing_fury_cap()*100)])
   var first_hit_target=null; var first_hit_actual=0; var cassia_was_slowed=false
   var volleys=1
   var distinct_hit={}
   for volley in volleys:
    targets=alive_enemies()
    for ti in min(n,targets.size()):
     var e=targets[ti]; var target_factor=1.0 if n==1 or ti==0 else .7
     if dante_sword and dante_devil and firma("dante",4): target_factor=1.0
     if volley==1: target_factor*=.5
     var altair_factor=1.0
     if h.id=="altair": altair_factor=1.10*(1.0+altair_combo*.02)*(altair_crit_mult() if altair_was_invis else 1.0)
     if h.id=="cassia" and cassia_slow_pct(e)>0: altair_factor*=1.40 if firma("cassia",2) else 1.25; cassia_was_slowed=true
     if h.id=="deathwing" and firma("deathwing",4) and h.hp<h.maxhp*.1: altair_factor*=2.0
     var support_factor=1.0
     if bear: support_factor=(2.10 if firma("pharos",1) else 1.80)*(1.25 if firma("pharos",3) else 1.0)
     elif h.id=="tribilion": support_factor=1.50 if tribilion_orchestra>=30.0 and firma("tribilion",4) else 1.30 if firma("tribilion",0) else 1.20
     var dmg=int(hero_atk(h.id)*mult*tris_mult*hero_damage_mult(eface,hi,e,action_mult)*target_factor*altair_factor*dante_factor*support_factor*(1.5 if is_dante_devil(h.id) else 1.0)*marked_mult(e))
     if h.id=="altair" and firma("altair",0) and e.hp>0 and e.hp<e.maxhp*.05 and not is_boss_combat() and not is_miniboss_combat() and not e.get("palude",false) and not e.get("palude2",false) and not e.get("river_boss",false) and int(e.get("revives_left",0))<=0:
      dmg=e.hp; log_lines.append("Esecuzione: Altair elimina %s sotto il 5%% HP massimi"%e.name)
     if e.status.get("fire",0)>0: dmg=int(dmg*(1.08 if firma("nix",1) and party_index("nix")>=0 else 1.05))
     if int(e.status.get("blood_mark",0))>0: dmg=int(dmg*(1.0+int(e.status.get("blood_mark_pct",15))/100.0))
     if e.get("palude",false) and not bear: dmg=max(1,int(dmg*.65))
     var hp_before=maxi(0,e.hp); e.hp-=dmg; wraith_charge_damage(mini(maxi(0,dmg),hp_before)); distinct_hit[enemies.find(e)]=true
     if first_hit_target==null: first_hit_target=e; first_hit_actual=mini(maxi(0,dmg),hp_before)
     if h.id=="deathwing" and deathwing_was_low and h.hp>0:
      var ls_pct=.35 if firma("deathwing",2) else .25; var ls_heal=int(mini(maxi(0,dmg),hp_before)*ls_pct)
      if ls_heal>0: h.hp=mini(h.maxhp,h.hp+ls_heal); log_lines.append("Fame di Sangue: DeathWing lifesteal %d%%, cura %d HP (HP %d/%d)"%[int(ls_pct*100),ls_heal,h.hp,h.maxhp])
     if talent_sum(h.id,"lifesteal")>0 and h.hp>0: h.hp=min(h.maxhp,h.hp+int(maxi(0,dmg)*talent_sum(h.id,"lifesteal")))
     if assigned_die_id(hi)=="vampiric" and h.hp>0:
      var vamp=mini(int(maxi(0,dmg)*.20),int(h.maxhp*.15)); h.hp=min(h.maxhp,h.hp+vamp); log_lines.append("Dado Vampirico: %s cura %d HP (20%% dei danni, max 15%% HP max)"%[hero.name,vamp])
     if assigned_die_id(hi)=="frost" and face=="6" and ti==0 and volley==0 and e.hp>0:
      e.status["frozen"]=1; queue_fx("enemy_%d"%enemies.find(e),"CONGELATO",Color(.55,1.5,2),"defend","hero_%d"%hi,true); log_lines.append("Dado del Gelo: %s Congelato (salta la prossima azione; boss/miniboss -30%% danni)"%e.name)
     if has_relic("eternal_ember") and e.hp>0: e.status["ember"]=2
     if h.id=="julian": julian_turn_damage+=mini(maxi(0,dmg),hp_before)
     if h.id=="altair" and ti==0: altair_first_dmg=maxi(0,dmg); altair_first_target=e
     if h.id=="dante": dante_turn_damage+=maxi(0,dmg)
     queue_fx("enemy_%d"%enemies.find(e),"-%d"%dmg,Color(2,.45,.3) if face=="6" else Color(2,.6,.45),"heavy" if face=="6" or dmg>=35 else "hit","hero_%d"%hi,face=="6"); log_lines.append("%s colpisce %s per %d%s%s%s"%[hero.name,e.name,dmg," (Corazza Naturale -35%)" if e.get("palude",false) and not bear else " (danno puro Orso, ignora Corazza)" if bear else ""," (Marchiato)" if is_marked(e) else ""," (Marchio Ematico +%d%%)"%int(e.status.get("blood_mark_pct",15)) if int(e.status.get("blood_mark",0))>0 else ""])
     if e.hp<=0: on_enemy_killed(e,hi)
     elif h.id=="nix" and volley==0: apply_nix(e,face)
     if h.id=="vesper" and e.hp>0: apply_blood_mark(e)
     if h.id=="cassia" and e.hp>0: apply_distortion(e,20 if firma("cassia",0) else 15,2,"atk")
   if h.id=="julian" and arsene_active():
    var marked_targets=alive_enemies().filter(func(x): return is_marked(x))
    if not marked_targets.is_empty():
     var at=marked_targets[0]
     for x in marked_targets: if x.hp<at.hp: at=x
     var admg=maxi(1,int(round(arsene_atk()*int(eface)/4.0*tris_mult)))
     if at.status.get("fire",0)>0: admg=int(admg*(1.08 if firma("nix",1) and party_index("nix")>=0 else 1.05))
     if int(at.status.get("blood_mark",0))>0: admg=int(admg*(1.0+int(at.status.get("blood_mark_pct",15))/100.0))
     if at.get("palude",false): admg=max(1,int(admg*.65))
     var arsene_hp_before=maxi(0,at.hp); at.hp-=admg; wraith_charge_damage(mini(admg,arsene_hp_before)); queue_fx("enemy_%d"%enemies.find(at),"-%d ARSENÉ"%admg,Color(1.5,.7,2),"hit","arsene")
     log_lines.append("Arsené attacca %s per %d danni (ATK reale %s, assorbito +%s, × faccia %s / 4; HP %d/%d)"%[at.name,admg,str(snappedf(arsene_atk(),.1)),str(snappedf(arsene_absorbed_atk(),.1)),eface,arsene_hp(),arsene_maxhp()])
     if at.hp<=0: on_enemy_killed(at,hi)
     nix_reaction_roll(at,"Arsené")
   if first_hit_target!=null: nix_reaction_roll(first_hit_target,hero.name)
   if h.id=="malenia" and first_hit_target!=null:
    malenia_counter+=1
    log_lines.append("Malenia contatore Marcescenza %d/%d"%[malenia_counter,malenia_threshold()])
    if malenia_counter>=malenia_threshold() and first_hit_target.hp>0:
     malenia_counter=0; apply_marcescenza(first_hit_target,hi)
    elif malenia_counter>=malenia_threshold(): log_lines.append("Marcescenza pronta: il bersaglio è morto, si applicherà al prossimo attacco a segno")
   if h.id=="cassia" and cassia_was_slowed: log_lines.append("Secondi Rubati: Cassia +%d%% danni contro nemico già rallentato"%(40 if firma("cassia",2) else 25))
   if h.id=="deathwing" and h.hp>0:
    var sacrifice=maxi(1,int(round(h.maxhp*.03))); h.hp-=sacrifice
    queue_fx("hero_%d"%hi,"-%d SACRIFICIO"%sacrifice,Color(2,.35,.3),"enemy_hit","",true,"hero_%d"%hi)
    log_lines.append("Furia Sanguinaria: DeathWing sacrifica %d HP (3%% HP max, costo volontario; HP %d/%d)%s"%[sacrifice,maxi(0,h.hp),h.maxhp," — muore per il sacrificio" if h.hp<=0 else ""])
    if h.hp<=0: on_hero_death(hi)
   if h.id=="altair":
    if altair_was_invis and firma("altair",4) and altair_first_dmg>0:
     var second_target=altair_first_target
     if second_target==null or second_target.hp<=0:
      var rest=alive_enemies(); second_target=null
      for x in rest: if second_target==null or x.hp<second_target.hp: second_target=x
     if second_target!=null:
      var dmg2=maxi(1,int(altair_first_dmg*.50)); second_target.hp-=dmg2; wraith_charge_damage(dmg2)
      queue_fx("enemy_%d"%enemies.find(second_target),"-%d MORTE SILENZIOSA"%dmg2,Color(1.2,.7,2),"heavy","hero_%d"%hi,true)
      log_lines.append("Morte Silenziosa: secondo attacco automatico su %s per %d danni (50%% del primo)"%[second_target.name,dmg2])
      if second_target.hp<=0: on_enemy_killed(second_target,hi)
    if altair_was_invis:
     altair_invis_attacks=maxi(0,altair_invis_attacks-1)
     if altair_invis_attacks<=0: altair_invis_expires=false; log_lines.append("Altair torna visibile dopo l'attacco critico")
    if not altair_was_invis: altair_combo=mini(12,altair_combo+int(face))
    log_lines.append("Altair Combo %d/%d (+%d%% danni)%s"%[altair_combo,altair_threshold(),altair_combo*2," (niente Combo da invisibile)" if altair_was_invis else ""])
    if altair_combo>=altair_threshold():
     altair_combo=0; altair_invis_attacks=maxi(altair_invis_attacks,2); altair_invis_expires=false
     queue_fx("hero_%d"%hi,"INVISIBILE · COMBO",Color(.65,.85,2),"defend","",true,"hero_%d"%hi)
     log_lines.append("Combo piena: Altair invisibile per 2 attacchi critici x%s, Combo azzerata"%str(altair_crit_mult()).replace(".",","))
   if h.id=="dante":
    dante_attack_seq+=1
    var style_gain=2 if not dante_sword and firma("dante",3) else 1
    dante_style=mini(10,dante_style+style_gain)
    log_lines.append("Dante %s: %d danni totali · Stile %d/10 (+%d carica, +%d%% danni) · prossimo: %s"%["SPADA PESANTE 160%" if dante_sword else "Corvo e Colomba",dante_turn_damage,dante_style,style_gain,int(round(dante_style*dante_style_pct()*100)),"spada 160%" if (dante_attack_seq+1)%3==0 else "pistole"])
    if dante_devil and firma("dante",1) and dante_turn_damage>0 and h.hp>0:
     var blood_heal=maxi(1,int(dante_turn_damage*.05)); h.hp=mini(h.maxhp,h.hp+blood_heal)
     log_lines.append("Blood Devil: Dante cura %d HP (5%% dei danni inflitti)"%blood_heal)
 if tris[1]!="" and has_relic("spiral"): expedition_state().tris_count+=1; log_lines.append("Spirale: prossimo Tris +%d%% danni extra"%(expedition_state().tris_count*10))
 maybe_boss_heal()
 if alive_enemies().is_empty(): combat_won(); return
 for hi2 in party.size():
  var hh=party[hi2]
  if hi2==swallowed_idx: continue
  if hh.hp>0 and int(hh.get("poison_rounds",0))>0:
   if antidote_rounds>0: hh["poison_rounds"]=0
   else:
    var pdmg2=maxi(1,int(hh.maxhp*.03)); hh.hp=maxi(1,hh.hp-pdmg2); hh["poison_rounds"]=int(hh.poison_rounds)-1
    queue_fx("hero_%d"%hi2,"-%d veleno"%pdmg2,Color(1.3,.5,2),"hit"); log_lines.append("Veleno: %s perde %d HP (3%% HP max, minimo 1 HP; restano %d round)"%[HEROES[hh.id].name,pdmg2,int(hh.poison_rounds)]); maybe_trigger_devil(hh)
  if hh.hp>0 and int(hh.get("heavy_poison_rounds",0))>0:
   if antidote_rounds>0: hh["heavy_poison_rounds"]=0
   else:
    var hdmg=maxi(1,int(hh.maxhp*.07)); hh.hp=maxi(1,hh.hp-hdmg); hh["heavy_poison_rounds"]=int(hh.heavy_poison_rounds)-1
    queue_fx("hero_%d"%hi2,"-%d VELENO PESANTE"%hdmg,Color(1.6,.35,2),"hit","",true); log_lines.append("Veleno Pesante: %s perde %d HP (7%% HP max, minimo 1 HP; restano %d round)"%[HEROES[hh.id].name,hdmg,int(hh.heavy_poison_rounds)]); maybe_trigger_devil(hh)
 for e in alive_enemies():
  if e.status.get("ember",0)>0:
   var edmg=int(e.maxhp*.03); e.hp-=edmg; wraith_charge_damage(edmg)
   if e.hp<=0: on_enemy_killed(e)
   queue_fx("enemy_%d"%enemies.find(e),"-%d brace"%edmg,Color(2,.55,.2),"hit"); e.status.ember-=1
  if e.hp<=0: continue
  if e.status.get("toxic",0)>0:
   var tdmg=int(e.maxhp*.05); e.hp-=tdmg; wraith_charge_damage(tdmg)
   if e.hp<=0: on_enemy_killed(e)
   queue_fx("enemy_%d"%enemies.find(e),"-%d tossico"%tdmg,Color(1.4,.5,2),"hit")
  if e.hp<=0: continue
  if e.status.get("item_poison",0)>0:
   var idmg=int(e.maxhp*.04); e.hp-=idmg; wraith_charge_damage(idmg)
   if e.hp<=0: on_enemy_killed(e)
   queue_fx("enemy_%d"%enemies.find(e),"-%d fiala tossica"%idmg,Color(1.3,.5,2),"hit"); e.status.item_poison-=1
  if e.hp<=0: continue
  if e.status.get("poison",0)>0:
   var pdmg=int(e.maxhp*(.04 if firma("nix",1) and party_index("nix")>=0 else .03)); e.hp-=pdmg; wraith_charge_damage(pdmg)
   if e.hp<=0: on_enemy_killed(e)
   queue_fx("enemy_%d"%enemies.find(e),"-%d veleno"%pdmg,Color(1.4,.5,2),"hit"); e.status.poison-=1
  if e.status.get("fire",0)>0: e.status.fire-=1
  if e.hp<=0: continue
  if combat_round==1 and has_relic("broken_clock"):
   log_lines.append("Orologio Rotto: %s salta il primo round"%e.name); continue
  if (e.get("palude",false) or e.get("palude2",false)) and swallow_action_round==combat_round:
   # Inghiottimento a inizio turno = azione del boss: niente attacco ne'
   # Sputo Velenoso questo turno (lo sputo pronto slitta al prossimo).
   if e.status.get("frozen",0)>0: e.status.frozen-=1
   if e.status.get("lightning",0)>0: e.status.lightning-=1
   log_lines.append("%s ha inghiottito: niente altra azione questo turno"%e.name)
   grant_devil_immune_if_alone(); continue
  if e.get("palude",false):
   palude_enemy_turn(e); grant_devil_immune_if_alone(); continue
  if e.get("palude2",false) and int(e.get("heavy_spit_cooldown",0))<=0:
   palude2_spit(e); grant_devil_immune_if_alone(); continue
  if e.status.get("frozen",0)>0:
   e.status.frozen-=1
   if is_boss_combat() or is_miniboss_combat() or e.get("palude",false):
    e["lightning_factor"]=.70; log_lines.append("Congelato: %s infligge -30%% danni questo turno (boss/miniboss)"%e.name)
   else: log_lines.append(e.name+" è Congelato e salta l'azione"); continue
  if e.status.get("lightning",0)>0:
   e.status.lightning-=1
   if is_boss_combat() or is_miniboss_combat():
    e["lightning_factor"]=.70
    log_lines.append("Elettro su boss/miniboss: %s infligge -30%% danni questo turno"%e.name)
   else: log_lines.append(e.name+" interrotto da Elettro: salta l'azione"); continue
  var living=[]
  for li in party.size():
   if party[li].hp>0 and li!=swallowed_idx and not (party[li].id=="altair" and altair_invisible()): living.append(li)
  if living.is_empty(): break
  var tank=party[0]; var dmg=int(e.atk*enemy_damage_factor(e))
  var hit_idx=-1
  if swallowed_idx!=0 and tank.hp>0 and tank.get("defend",false):
   hit_idx=0; dmg=apply_enemy_hit(0,dmg,e,true); log_lines.append("Tank assorbe %d danni attenuati"%dmg)
  else:
   var target_idx=living[randi()%living.size()]; hit_idx=target_idx
   dmg=apply_enemy_hit(target_idx,dmg,e); log_lines.append("%s colpisce %s per %d"%[e.name,HEROES[party[target_idx].id].name,dmg])
  if e.get("palude2",false):
   e["heavy_spit_cooldown"]=maxi(0,int(e.get("heavy_spit_cooldown",0))-1)
  if e.get("sacerdotessa",false) and hit_idx>=0 and dmg>0 and party[hit_idx].hp>0:
   if antidote_rounds>0: log_lines.append("Veleno Pesante: %s è immune (Antidoto attivo)"%HEROES[party[hit_idx].id].name)
   else:
    party[hit_idx]["heavy_poison_rounds"]=maxi(int(party[hit_idx].get("heavy_poison_rounds",0)),3)
    queue_fx("hero_%d"%hit_idx,"VELENO PESANTE 7%",Color(1.6,.35,2),"hit","enemy_%d"%enemies.find(e),true)
    log_lines.append("Veleno Pesante: %s avvelenato da %s (-7%% HP max a round per 3 round)"%[HEROES[party[hit_idx].id].name,e.name])
  grant_devil_immune_if_alone()
 if has_relic("candle") and combat_round%3==0 and party_can_fight():
  heal_party(.03); log_lines.append("Candela: party cura 3% HP max")
 if party_talent_sum("regen")>0 and party_can_fight():
  heal_party(party_talent_sum("regen")); log_lines.append("Talenti: party cura %s%% HP max"%str(party_talent_sum("regen")*100))
 if has_relic("regenerative_blood") and party_can_fight():
  heal_party(.01); log_lines.append("Regenerative Blood: party cura 1% HP max")
 for e in enemies:
  for dk in ["distortion_atk","distortion_hit","eternity_slow"]:
   var tk=dk+"_turns"
   if int(e.status.get(tk,0))>0 and not (dk=="distortion_hit" and int(e.status.get("distortion_hit_applied_round",-1))==combat_round):
    e.status[tk]=int(e.status[tk])-1
    if int(e.status[tk])<=0: e.status[dk]=0
 for e in enemies:
  for bk in ["blood_mark","blood_chains"]:
   if int(e.status.get(bk,0))>0:
    e.status[bk]=int(e.status[bk])-1
    if int(e.status[bk])<=0: e.status[bk+"_pct"]=0
 if tribilion_alive() and tribilion_orchestra<30.0:
  tribilion_orchestra=minf(30.0,tribilion_orchestra+orchestra_growth())
  log_lines.append("Orchestra Continua: +%s%% danni party dal prossimo round (crescita +%s%% a round, massimo +30%%)"%[str(snappedf(tribilion_orchestra,.5)).replace(".",","),str(orchestra_growth()).replace(".",",")])
 if pharos_bear_turns>0:
  pharos_bear_turns-=1
  if pharos_bear_turns<=0: log_lines.append("Pharos torna in forma druida (Orso finito, Contatore Lunare %d/%d)"%[pharos_lunar,pharos_threshold()])
  else: log_lines.append("Pharos Orso: restano %d turni di trasformazione"%pharos_bear_turns)
 wraith_consume(1.0 if firma("wraith",1) else 2.0,"a fine round")
 for h in party: h["defend"]=false
 for shi in shield_rounds.keys(): shield_rounds[shi]=maxi(0,int(shield_rounds[shi])-1)
 antidote_rounds=maxi(0,antidote_rounds-1)
 if dante_devil and party.any(func(h): return h.id=="dante" and h.hp<=0):
  end_devil_form()
  if boss_index>=0: play_music(BOSSES[boss_index].music)
  elif combat_context=="palude": play_music(palude_music)
  elif combat_context=="macro2" and macro2_node=="palude_verde": play_music("palude2_boss")
 if dante_devil_immune>0 and combat_round>dante_devil_immune_round: dante_devil_immune-=1
 maybe_boss_heal()
 if alive_enemies().is_empty(): combat_won(); return
 if not party.any(func(h): return h.hp>0):
  defeat(); return
 # Se resta vivo solo l'eroe inghiottito niente sconfitta: si arriva allo
 # sputo di inizio turno e l'eroe liberato continua da solo.
 combat_round+=1
 if process_swallow_start_round(): return
 if has_relic("blood_of_the_ancient_god"):
  for i in party.size():
   if party[i].hp>0 and i!=swallowed_idx: party[i].hp=max(1,party[i].hp-int(party[i].maxhp*.03))
  log_lines.append("Blood of the Ancient God: party -3% HP max · danni +%d%%"%int(min(.50,combat_round*.10)*100))
 if combat_context=="palude" and enemies.size()>0:
  enemies[0]["pose"]=palude_pose()
  log_lines.append("Rospo Gigante: "+palude_intent())
 if enemies.size()>0 and enemies[0].get("palude2",false):
  log_lines.append("Verme Quadrupede: "+palude2_intent(enemies[0]))
 roll_dice(); show_combat()
func palude_enemy_turn(e):
 # Rospo Gigante (Salvatore 30 dicembre): inghiottimento a inizio turno in
 # process_swallow_start_round (2 turni dentro, sputo -30% HP massimi,
 # ciclo 5 turni). Qui solo gli attacchi normali degli altri turni.
 var lightning_factor=1.0
 if e.status.get("frozen",0)>0:
  e.status.frozen-=1; lightning_factor*=.70; log_lines.append("Congelato: danni del Divoratore -30% questo turno (boss)")
 if e.status.get("lightning",0)>0:
  e.status.lightning-=1; lightning_factor*=.70; log_lines.append("Elettro sul boss: danni del Divoratore -30% questo turno")
 var cycle=palude_attack_count%3; palude_attack_count+=1
 var atk_name=["Morso Devastante","Colpo di Zampa","Carica Brutale"][cycle]
 var dmg=int([27,24,32][cycle]*lightning_factor*enemy_damage_factor(e))
 var living=[]
 for i in party.size(): if party[i].hp>0 and i!=swallowed_idx and not (party[i].id=="altair" and altair_invisible()): living.append(i)
 if living.is_empty():
  log_lines.append("Il Divoratore non ha bersagli fuori dallo stomaco"); return
 var target_idx=living[randi()%living.size()]
 if cycle==1:
  target_idx=living[0]
  for i in living: if party[i].hp<party[target_idx].hp: target_idx=i
 var tank_absorb=false
 if party[0].hp>0 and swallowed_idx!=0 and party[0].get("defend",false):
  target_idx=0; tank_absorb=true
 var target=party[target_idx]
 dmg=apply_enemy_hit(target_idx,dmg,e,tank_absorb); log_lines.append("%s: %s colpisce %s per %d"%[e.name,atk_name,HEROES[target.id].name,dmg])
func palude2_spit(e):
 # Verme Quadrupede (Salvatore 30 dicembre): inghiottimento 3 turni/sputo
 # -40% HP massimi (ciclo 6) PIU' Sputo Velenoso ricarica 5 round: 1 eroe a
 # caso Veleno Pesante 7% x3 round, gli altri fuori Veleno normale 3% x3.
 # Niente danno diretto; Antidoto/Elisir e immunita' bloccano. Se lo sputo
 # coincide col turno di inghiottimento slitta al turno successivo.
 var living=[]
 for i in party.size():
  if party[i].hp>0 and i!=swallowed_idx: living.append(i)
 if living.is_empty():
  log_lines.append("Sputo Velenoso: nessun eroe fuori bersagliabile, resta pronto"); return
 e["heavy_spit_cooldown"]=4
 var candidates=[]
 for i in living:
  if not (is_dante_devil(party[i].id) and dante_devil_immune>0): candidates.append(i)
 var heavy_idx=candidates[randi()%candidates.size()] if not candidates.is_empty() else -1
 queue_fx("enemy_%d"%enemies.find(e),"☠ SPUTO VELENOSO!",Color(1.5,.45,2),"heavy","",true)
 log_lines.append("SPUTO VELENOSO! %s sputa veleno sugli eroi fuori: 1 Veleno Pesante, gli altri Veleno normale (ricarica 5 round)"%e.name)
 for i in living:
  if antidote_rounds>0:
   log_lines.append("Sputo Velenoso: %s è immune (Antidoto attivo)"%HEROES[party[i].id].name); continue
  if is_dante_devil(party[i].id) and dante_devil_immune>0:
   log_lines.append("Sputo Velenoso: Dante è immune (Devil Trigger)"); continue
  if i==heavy_idx:
   party[i]["heavy_poison_rounds"]=maxi(int(party[i].get("heavy_poison_rounds",0)),3)
   queue_fx("hero_%d"%i,"VELENO PESANTE 7%",Color(1.6,.35,2),"hit","enemy_%d"%enemies.find(e),true)
   log_lines.append("Veleno Pesante: %s avvelenato (-7%% HP max a round per 3 round, minimo 1 HP)"%HEROES[party[i].id].name)
  else:
   party[i]["poison_rounds"]=maxi(int(party[i].get("poison_rounds",0)),3)
   queue_fx("hero_%d"%i,"VELENO 3%",Color(1.3,.5,2),"hit","enemy_%d"%enemies.find(e),true)
   log_lines.append("Veleno: %s avvelenato (-3%% HP max a round per 3 round, minimo 1 HP)"%HEROES[party[i].id].name)
func nix_charge(amount):
 var es=expedition_state(); es["nix_catalyst"]=int(es.get("nix_catalyst",0))+amount
 while int(es.nix_catalyst)>=5:
  es["nix_catalyst"]=int(es.nix_catalyst)-5
  var pct=1.8 if firma("nix",4) else 1.5
  log_lines.append("CATALIZZATORE! Esplosione su tutti i nemici: %d%% ATK di Nix, +10%% per effetto sul nemico (cariche residue %d/5)"%[int(pct*100),int(es.nix_catalyst)])
  var ni=party_index("nix")
  for other in alive_enemies():
   var effects=0
   for k in ["fire","poison","lightning"]:
    if other.status.get(k,0)>0: effects+=1
   var xdmg=int(hero_atk("nix")*pct*(1.0+.10*effects)*marked_mult(other))
   if other.get("palude",false): xdmg=max(1,int(xdmg*.65))
   other.hp-=xdmg; wraith_charge_damage(xdmg); queue_fx("enemy_%d"%enemies.find(other),"-%d CATALIZZATORE"%xdmg,Color(2,.8,.3),"heavy","hero_%d"%ni if ni>=0 else "",true)
   log_lines.append("Catalizzatore colpisce %s per %d danni (%d effetti sul nemico)"%[other.name,xdmg,effects])
   if other.hp<=0: on_enemy_killed(other,ni)
func apply_nix_effect(e,k,source):
 if e==null or e.hp<=0 or not nix_alive(): return
 e.status[k]=maxi(nix_duration(),int(e.status.get(k,0)))
 var detail="danni subiti +%d%%"%(8 if firma("nix",1) else 5) if k=="fire" else "-%d%% HP massimi a turno"%(4 if firma("nix",1) else 3) if k=="poison" else "salta azione, miniboss/boss -30%% danni"
 log_lines.append("%s: %s su %s per %d turni (%s)"%[source,nix_status_name(k),e.name,nix_duration(),detail])
 queue_fx("enemy_%d"%enemies.find(e),nix_status_name(k).to_upper(),Color(2,.65,.3) if k=="fire" else Color(1.3,2,.6) if k=="poison" else Color(.65,.9,2),"hit","hero_%d"%party_index("nix"))
 nix_charge(1)
 var es=expedition_state(); es["nix_effects"]=int(es.get("nix_effects",0))+1
 if firma("nix",2) and int(es.nix_effects)%2==0:
  log_lines.append("Catalizzatore Instabile: +1 carica extra (ogni 2 effetti alchemici applicati)"); nix_charge(1)
 log_lines.append("Catalizzatore: %d/5 cariche"%int(expedition_state().get("nix_catalyst",0)))
func nix_random_kind():
 return ["fire","poison","lightning"][randi()%3]
func nix_reaction_roll(e,source):
 if e==null or e.hp<=0 or not nix_alive(): return
 if randf()<.20: apply_nix_effect(e,nix_random_kind(),"Reazioni Alchemiche 20%% da attacco di %s"%source)
func apply_nix(e,face):
 var vials=3 if face=="6" and firma("nix",4) else 2 if face=="6" else 1
 for v in vials:
  if e.hp<=0 or not nix_alive(): return
  var roll=randf(); var triple_chance=.10 if firma("nix",3) else .01
  var applied=["fire","poison","lightning"] if roll<triple_chance else [nix_random_kind()]
  if applied.size()==3: log_lines.append("Reazione Tripla (%d%%): Fuoco, Veleno ed Elettro insieme su %s"%[int(triple_chance*100),e.name])
  for k in applied: apply_nix_effect(e,k,"Fiala di Nix")
  var es=expedition_state(); es["nix_vials"]=int(es.get("nix_vials",0))+1
# XP account Lordran tarata sul percorso: Caverna+quest -> Lv3, Palude1 Lv3, Campanaro Lv4 -> Lv5,
# Castello Piccolo -> Lv6, Palude2 Lv6, Chiesa -> Lv7, Sacerdotessa Lv7 -> Lv8, Ponte Lv8,
# Giga Castello -> Lv9, Aurelian Lv9 -> Lv10 (max Lordran). Ripetizioni: meta' XP.
func lordran_combat_xp(defeated,is_elite):
 if combat_context=="cave": return {2:18,3:20,4:22,5:24,6:26,7:40}.get(cave_room,20)
 if combat_context=="palude": return 55
 if combat_context=="castle": return {"combat1":20,"combat2":22,"elite":30,"combat3":24,"boss":65}.get(castle_node,20)
 if combat_context=="macro2_castle": return [15,16,17,18,19,20,28][castle2_floor-1]
 if combat_context=="macro2" and macro2_node=="cattedrale": return 85 if church_floor==15 else [9,9,10,10,16,10,11,11,11,18,11,12,12,13][church_floor-1]
 if combat_context=="macro2": return 45 if macro2_node=="palude_verde" else 40 if macro2_node=="ponte" else 25
 if combat_context=="macro3": return 130 if aurelian_floor==20 else [8,8,9,9,14,9,10,10,10,16,10,11,11,11,18,11,12,12,13][aurelian_floor-1]
 return 70 if is_boss_combat() else 45 if is_miniboss_combat() else 35 if is_elite else 15+defeated*5
func combat_won():
 if victory_active: return
 wraith_consume(2.0 if firma("wraith",1) else 5.0,"tra un combattimento e l'altro")
 end_devil_form()
 arsene_after_combat()
 if betrayal_active: betrayal_active=false; betrayal_heroes=[]; sync_relic_maxhp()
 if has_relic("phoenix_blessing"): heal_party(.20); log_lines.append("Phoenix Blessing: party cura 20% HP max")
 resolving=false; play_sfx("heavy"); var wt=create_tween(); wt.tween_interval(.18); wt.tween_callback(play_sfx.bind("win"))
 var cave_rewards={2:[60,1],3:[80,2],4:[100,2],5:[130,3],6:[160,4],7:[220,6]}
 var gold=river_floor_rewards(river_combat_floor,river_combat_first)[0] if combat_context=="river" else (600 if church_floor==15 else 70+church_floor*15) if combat_context=="macro2" and macro2_node=="cattedrale" else aurelian_reward(aurelian_floor)[0] if combat_context=="macro3" else CASTLE2_REWARDS[castle2_floor][0] if combat_context=="macro2_castle" else MACRO2_REWARDS.get(macro2_node,[120,3])[0] if combat_context=="macro2" else CASTLE_REWARDS.get(castle_node,[90,2])[0] if combat_context=="castle" else 350 if combat_context=="palude" else cave_rewards[cave_room][0] if combat_context=="cave" else randi_range(60,140)+state.floor*4; var shards=river_floor_rewards(river_combat_floor,river_combat_first)[1] if combat_context=="river" else (16 if church_floor==15 else 2+church_floor/3) if combat_context=="macro2" and macro2_node=="cattedrale" else aurelian_reward(aurelian_floor)[1] if combat_context=="macro3" else CASTLE2_REWARDS[castle2_floor][1] if combat_context=="macro2_castle" else MACRO2_REWARDS.get(macro2_node,[120,3])[1] if combat_context=="macro2" else CASTLE_REWARDS.get(castle_node,[90,2])[1] if combat_context=="castle" else 12 if combat_context=="palude" else cave_rewards[cave_room][1] if combat_context=="cave" else randi_range(1,4)
 var is_elite=is_elite_combat()
 var got=add_loot(gold,shards,true,is_boss_combat(),is_elite); gold=got[0]; shards=got[1]
 # Progressione account: XP account (mai in calo), Stelle Gialle di run 2/nodo (+1 speciale),
 # Stelle Nere: elite 0, miniboss 1, boss 2. Ripetizioni gia' completate: XP dimezzata.
 ensure_progression()
 var defeated=maxi(combat_kills,enemies.filter(func(e): return e.hp<=0).size())
 var repeat=(combat_context=="macro3" and aurelian_floor<=aurelian_cleared_upto()) or (combat_context=="macro2_castle" and castle2_floor<=castle2_cleared_upto()) or (combat_context=="cave" and state.get("cave_room%d_cleared"%cave_room,false)) or (combat_context=="castle" and state.get("castello_cleared",false) and castle_node!="boss") or (combat_context=="palude" and state.get("palude_cleared",false)) or (combat_context=="macro2" and (state.get("macro2_palude_cleared",false) if macro2_node=="palude_verde" else state.get("macro2_citta_cleared",false) if macro2_node=="citta" else state.get("macro2_ponte_cleared",false) if macro2_node=="ponte" else false)) or (combat_context=="macro2" and macro2_node=="cattedrale" and church_floor<=int(state.get("church_floor_cleared",0)))
 if repeat and combat_context in ["macro2","macro2_castle","macro3"]: gold=int(gold/2); shards=int(shards/2)
 var xp_gain=river_floor_rewards(river_combat_floor,river_combat_first)[2] if combat_context=="river" else lordran_combat_xp(defeated,is_elite)
 if repeat: xp_gain=int(xp_gain/2)
 var black_gain=2 if is_boss_combat() else 1 if is_miniboss_combat() else 0 # Gargouille Custode = miniboss ovunque
 # Stelle Nere permanenti SOLO prima vittoria assoluta (ever_cleared):
 # elite 0, miniboss 1, boss 2. I nodi si resettano a ogni run, le Nere no.
 var node_key=combat_node_key()
 if node_key!="" and ever_cleared().has(node_key): black_gain=0
 # Stelle Gialle SOLO in spedizione (Fase 1): 2 per nodo vinto la prima
 # volta NELLA RUN, +1 elite/miniboss/boss, 0 rivincendo lo stesso nodo
 # nella stessa run. Tasto Party per spenderle, azzerate a fine run.
 # Fiume: eroi a livello account, niente Gialle spendibili: le vecchie
 # Gialle del Fiume si convertono in oro permanente (50 l'una), dichiarato.
 var yellow_gain=0; var yellow_converted_gold=0
 if combat_context=="river":
  yellow_gain=(1 if river_combat_floor%5==0 else 0)+(1 if river_combat_floor%10==0 else 0) if river_combat_first else 0
  black_gain=(2 if river_combat_floor==100 else 1) if river_combat_first and river_combat_floor%10==0 else 0
  yellow_converted_gold=yellow_gain*50; state.gold=int(state.gold)+yellow_converted_gold
 elif node_key!="" and not expedition_state().yellow_nodes.has(node_key):
  yellow_gain=2+(1 if is_special_combat() else 0)
  expedition_state().yellow_nodes.append(node_key)
  expedition_state()["yellow_stars"]=run_yellow()+yellow_gain
 if black_gain>0 and node_key!="": ever_cleared()[node_key]=true
 state.black_stars=int(state.black_stars)+black_gain
 var xp_msgs=gain_account_xp(xp_gain,"combattimento"+(" ripetuto, XP dimezzata" if repeat else ""))
 victory_icons=(["yellow_star"] if yellow_gain>0 else [])+(["black_star"] if black_gain>0 else [])
 victory_loot=xp_msgs+([ "+%d Stelle Gialle di spedizione (totale run %d · tasto Party per salire di livello)"%[yellow_gain,run_yellow()]] if yellow_gain>0 else ["Stelle Gialle: 0 (nodo già vinto in questa spedizione)"])+(["+%d Stelle Nere (totale %d)"%[black_gain,int(state.black_stars)]] if black_gain>0 else [])+["+%d oro%s"%[gold,"" if combat_context=="river" else " non assicurato"],"+%d Schegge%s"%[shards,"" if combat_context=="river" else " non assicurate"],rune_text() if combat_context=="river" else loot_text(),pact_text()]
 if combat_context=="river":
  victory_loot=xp_msgs+["Piano %d/100 completato%s"%[river_combat_floor," (prima volta in questo ciclo)" if river_combat_first else " (gia' completato in questo ciclo: oro 25%, niente Schegge/XP/Stelle)"]]
  if yellow_gain>0: victory_loot.append("+%d Stelle Gialle convertite in +%d oro permanente (nel Fiume gli eroi sono a livello account, le Gialle si spendono solo in spedizione Lordran)"%[yellow_gain,yellow_converted_gold])
  if black_gain>0: victory_loot.append("+%d Stelle Nere (totale %d)"%[black_gain,int(state.black_stars)])
  victory_loot.append("+%d oro permanente · +%d Schegge permanenti%s"%[gold,shards," (premio piano 100 incluso: +1000 oro, +20 Schegge)" if river_combat_floor==100 and river_combat_first else ""])
  if river_rune_rarity(river_combat_floor)!="": victory_loot.append(roll_river_rune(river_combat_floor))
  elif river_combat_floor<100: victory_loot.append("Prossima runa: piano %d (%s, solo prima volta nel ciclo)"%[river_next_rune_floor(river_combat_floor+1),river_rune_rarity(river_next_rune_floor(river_combat_floor+1)).to_upper()])
  victory_loot.append("Reliquie temporanee: %d (illimitate, solo Fiume) · Patto: nessuno"%expedition_state().relics.size())
 var die_drop_msg=roll_unique_die_drop()
 if die_drop_msg!="":
  victory_loot.append(die_drop_msg)
  if die_drop_msg.begins_with("DADO UNICO"): victory_icons.append(die_body_icon(last_die_drop_id))
 if boss_index==2 and not (combat_context in ["castle","palude","cave","world","world_event","river","macro2"]):
  # Boss finale di Lordran (Aurelian): completa il continente e lascia la Scheggia di Estus (una sola volta).
  if not state.has("continents_completed") or not (state.continents_completed is Dictionary): state["continents_completed"]={}
  if not continent_completed("lordran"): state.continents_completed["lordran"]=true; victory_loot.append("Continente completato: Lordran ✓ (restauro Veyrath grado 2 sbloccabile in Guild Hall)"); victory_loot.append("NEW TOKYO SBLOCCATA al Portale ✓")
  var eshard_msg=grant_estus_shard("lordran")
  if eshard_msg!="": victory_loot.append(eshard_msg)
 if has_relic("amphora") and randf()<.20:
  var extra=add_loot(30,2,true,is_boss_combat(),is_elite); victory_loot.append("Anfora: ricompensa extra +%d oro · +%d Schegge"%extra)
 # Resta sulla scena del fight: nemici a 0 HP, eroi e musica del combattimento invariati.
 if swallowed_idx>=0:
  victory_loot.append("%s liberato dallo stomaco senza danno da sputo"%HEROES[party[swallowed_idx].id].name)
  swallowed_idx=-1; swallowed_until_round=-1; swallowed_pct=0
 if combat_context=="cave":
  state["cave_room%d_cleared"%cave_room]=true
  if cave_room==7 and not state.get("hammer_found",false) and not state.get("garron_in_veyrath",false): state.hammer_found=true; victory_loot.append("Martello di Garron"); victory_icons.append("hammer")
  save_game(); victory_continue=func(): show_cave()
 elif combat_context=="palude":
  # Solo se il Rospo Gigante era davvero in campo: niente Palude "liberata" per errore.
  if enemies.any(func(e): return e.get("palude",false)):
   state.palude_cleared=true
   if not state.get("teddy_found",false) and not state.get("teddy_returned",false):
    state.teddy_found=true; victory_loot.append("Orsetto di pezza (drop del Divoratore: riportalo alla bambina nel Villaggio)"); victory_icons.append("teddy_bear")
  selected_poi="palude"; save_game(); victory_continue=func(): show_continent_map()
 elif combat_context=="castle":
  castle_mark_done(castle_node)
  if castle_node=="boss": state.castello_cleared=true; victory_loot.append("Cavaliere Campanaro sconfitto — Castello liberato ✓ · Macroarea 2 aperta in questa spedizione (tasto sulla mappa Macroarea 1)")
  save_game(); victory_continue=func(): show_castle()
 elif combat_context=="macro2":
  if macro2_node=="palude_verde": state.macro2_palude_cleared=true
  elif macro2_node=="citta": state.macro2_citta_cleared=true
  elif macro2_node=="cattedrale":
   state.church_floor_cleared=maxi(int(state.get("church_floor_cleared",0)),church_floor)
   if church_floor==15: state.macro2_cleared=true; victory_loot.append("Sacerdotessa sconfitta — Chiesa Grande liberata ✓ · Macroarea 2 liberata ✓ · per la Macroarea 3 resta il Ponte a nord, in questa spedizione")
   else: victory_loot.append("Piano %d della Chiesa Grande liberato ✓ — piano %d sbloccato"%[church_floor,church_floor+1])
  elif macro2_node=="ponte": state.macro2_ponte_cleared=true; victory_loot.append("Élite del Ponte sconfitte — passaggio alla Macroarea 3 aperto ✓")
  save_game(); victory_continue=func(): show_church() if macro2_node=="cattedrale" else show_macro2_map()
 elif combat_context=="macro3":
  state.macro3_floor_cleared=maxi(int(state.get("macro3_floor_cleared",0)),aurelian_floor)
  if aurelian_floor==20: state.macro3_cleared=true; victory_loot.append("Aurelian, il Papa sconfitto — Giga Castello liberato ✓ · Macroarea 3 liberata ✓ · Lordran completata · New Tokyo sbloccata al Portale ✓")
  else: victory_loot.append("Piano %d/20 del Giga Castello liberato ✓ — piano %d sbloccato"%[aurelian_floor,aurelian_floor+1])
  save_game(); victory_continue=func(): show_aurelian_castle()
 elif combat_context=="macro2_castle":
  state.castle2_floor_cleared=maxi(int(state.get("castle2_floor_cleared",0)),castle2_floor)
  if castle2_floor==7: state.macro2_citta_cleared=true; victory_loot.append("Cima del Castello Piccolo liberata ✓ — Chiesa Grande sbloccata")
  else: victory_loot.append("Piano %d/7 del Castello Piccolo liberato ✓ — piano %d sbloccato"%[castle2_floor,castle2_floor+1])
  save_game(); victory_continue=func(): show_castle2()
 elif combat_context=="river":
  ensure_river(); var rf=river_combat_floor; var run=river_run()
  state.river_record=maxi(int(state.river_record),rf); state.river_cycle_cleared=maxi(int(state.river_cycle_cleared),rf)
  var heal_msg=""
  if rf%10==0:
   for h in party:
    h.hp=h.maxhp
   if julian_party_member()!=null: expedition_state()["arsene_hp"]=arsene_maxhp()
   heal_msg="Checkpoint piano %d: cura piena e rianima tutti. Estus non ricaricata (solo Veyrath)."%rf
  else:
   heal_party(.15)
   if arsene_active(): expedition_state()["arsene_hp"]=mini(arsene_maxhp(),arsene_hp()+int(round(arsene_maxhp()*.15)))
   heal_msg="Fine piano: eroi vivi curano 15%% HP max. I morti restano morti (Estus/supporto per rianimarli, checkpoint al piano %d)."%((rf/10+1)*10)
  victory_loot.append(heal_msg)
  run["last_cleared"]=rf; run["phase"]="relic"; run["last_loot"]=victory_loot.duplicate(); run["last_messages"]=[heal_msg]
  river_preview=[]; river_preview_floor=0; save_game(); victory_continue=func(): river_after_victory()
 elif combat_context=="world": complete_location(current_location); victory_continue=func(): show_continent_map()
 elif combat_context=="world_event": victory_continue=func(): resume_travel()
 else: victory_continue=func(): advance()
 # Niente scelta reliquia a fine combattimento Lordran (30 dicembre 2026):
 # le reliquie temporanee esistono solo nel River (river_offer_relic a fine piano).
 save_game(); victory_active=true; show_combat()
func defeat():
 if party.size()==3 and party_index("cassia")>=0 and not party.any(func(h): return h.hp>0) and not bool(expedition_state().get("cassia_paradox_used",false)):
  expedition_state()["cassia_paradox_used"]=true; resolving=false; resolution_poses={}; pending_fx=[]
  var pct=1.0 if firma("cassia",1) else .50
  for h in party: h.hp=maxi(1,int(round(h.maxhp*pct)))
  swallowed_idx=-1; swallowed_until_round=-1; swallowed_pct=0
  log_lines.append("PARADOSSO TEMPORALE! Cassia riavvolge il wipe: tutto il party rianima al %d%% HP massimi (1 volta per %s, anche con Cassia caduta)"%[int(pct*100),"discesa River" if combat_context=="river" else "spedizione"])
  if firma("cassia",4):
   for e in alive_enemies(): e.status["eternity_slow"]=30; e.status["eternity_slow_turns"]=2
   log_lines.append("Eternità: tutti i nemici infliggono -30% danni per 2 turni dopo il Paradosso")
  for i in party.size(): queue_fx("hero_%d"%i,"PARADOSSO %d%%"%int(pct*100),Color(.65,.9,2),"heal","",true)
  combat_round+=1; roll_dice(); show_combat(); return
 if party.size()==3 and party_index("tyrande")>=0 and not party.any(func(h): return h.hp>0) and not bool(expedition_state().get("tyrande_mass_used",false)):
  expedition_state()["tyrande_mass_used"]=true; resolving=false; resolution_poses={}; pending_fx=[]
  for h in party: h.hp=h.maxhp
  swallowed_idx=-1; swallowed_until_round=-1; swallowed_pct=0
  log_lines.append("MASS RESURRECT! Tyrande riporta tutto il party al 100%% HP massimi (1 volta per %s, anche con Tyrande caduta; Cassia ha priorità e il Paradosso non lo consuma)"%("discesa River" if combat_context=="river" else "spedizione"))
  if firma("tyrande",4):
   tyrande_shield_until=combat_round+3
   log_lines.append("Resurrezione Suprema: party -20% danni subiti per 2 turni dopo Mass Resurrect")
  for i in party.size(): queue_fx("hero_%d"%i,"MASS RESURRECT 100%",Color(1.6,1.8,2),"heal","",true)
  combat_round+=1; roll_dice(); show_combat(); return
 end_devil_form()
 if combat_context=="river":
  resolving=false; resolution_poses={}; pending_fx=[]; play_sfx("lose"); ensure_river()
  var run=river_run(); run["defeat_floor"]=river_combat_floor; run["defeat_relics"]=expedition_state().relics.size()
  end_river_run(); show_river_defeat(); return
 resolving=false; resolution_poses={}; pending_fx=[]; play_sfx("lose"); swallowed_idx=-1; swallowed_until_round=-1; swallowed_pct=0
 var es=expedition_state(); sync_relic_maxhp(true); var kept_gold=int(es.unsecured_gold); var kept_shards=int(es.unsecured_shards); state.gold+=kept_gold; state.shards+=kept_shards; es.unsecured_gold=0; es.unsecured_shards=0; es.relics=[]; es["pact"]=""; es["castle"]={}; es["nix_catalyst"]=0; es["nix_vials"]=0; es["nix_effects"]=0; clear_run_progression(es); es.active=false; state.expedition=false; state.floor=0; party=[]; betrayal_active=false; betrayal_heroes=[]; save_game()
 clear_screen("Sconfitta",city_bg()); play_music("veyrath"); label("La spedizione finisce qui: livelli eroe, Stelle Gialle e Patto azzerati, nodi Lordran da rigiocare dalla Macroarea 1.\nMantieni tutto: XP account, Stelle Nere, %d oro e %d Schegge guadagnati nella run."%[kept_gold,kept_shards]); button("Veyrath",show_town)
func victory():
 var got=extract_loot(); state.floor=0; save_game(); clear_screen("Lordran conquistata","res://assets/backgrounds/throne.jpg"); label("Aurelian è caduto."); button("Veyrath",show_town)

func buy_large_town():
 merchant_qty=1; buy_merchant_item("large_potion")
func upgrade_estus():
 if can_upgrade_estus(): state.estus_shards=int(state.estus_shards)-1; state.estus_upgrades=int(state.estus_upgrades)+1; state.estus_max=int(state.estus_max)+1; state.estus=state.estus_max; save_game(); show_blacksmith()
func choose_hero(chosen):
 if transitioning: return
 party.append({"id":chosen,"hp":hero_base_maxhp(chosen),"maxhp":hero_base_maxhp(chosen)}); draft_role+=1
 fade_to(func(): show_draft(false))
func confirm_expedition():
 if draft_mode=="river":
  fade_to(func(): start_river_run()); return
 fade_to(func():
  state.expedition=true; state.revives=0; expedition_start_macro=1; reset_run_nodes()
  var levels={}
  for h in party: levels[h.id]=1
  state["expedition_state"]={"active":true,"relics":[],"unsecured_gold":0,"unsecured_shards":0,"pact":"","macro":1,"hero_levels":levels,"yellow_stars":0,"yellow_nodes":[]}
  selected_pact=""; pact_offers=[]; save_game(); show_pacts())
func show_pacts():
 screen="pact"; begin_overlay("res://assets/backgrounds/draft_portal.jpg",.82); play_music("portal"); var vs=get_viewport_rect().size; var land=vs.x>vs.y
 if pact_offers.size()!=2:
  var all=PACTS.keys(); all.shuffle(); pact_offers=all.slice(0,2)
 overlay_label("😈 PATTI COL DIAVOLO",Vector2(0,8),Vector2(vs.x,50),38 if land else 36)
 overlay_label("Il Diavolo ti offre 2 patti casuali, oppure nessun patto. Dura tutta la spedizione.",Vector2(20,58),Vector2(vs.x-40,46),20 if land else 19)
 var gap=12.0; var grid_y=108.0; var grid_h=vs.y-grid_y-92.0
 var cw=(vs.x-32-gap*2)/3.0 if land else vs.x-32
 var ch=grid_h if land else (grid_h-gap*2)/3.0
 for i in pact_offers.size():
  var id=pact_offers[i]
  var x=16+i*(cw+gap) if land else 16
  var y=grid_y if land else grid_y+i*(ch+gap)
  var sel=selected_pact==id
  var panel=Panel.new(); panel.position=Vector2(x,y); panel.size=Vector2(cw,ch); panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
  var ps=gold_panel(Color(.30,.07,.09,.98) if sel else Color(.17,.06,.08,.96)); ps.border_color=Color(1,.18,.18,1) if sel else Color(.55,.10,.12,.95); ps.set_border_width_all(5 if sel else 3); panel.add_theme_stylebox_override("panel",ps); overlay.add_child(panel)
  var icon=TextureRect.new(); var ipath="res://assets/pacts/%s.png"%id
  if ResourceLoader.exists(ipath): icon.texture=load(ipath)
  icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; icon.mouse_filter=Control.MOUSE_FILTER_IGNORE; icon.modulate=PACT_BRIGHT
  var ih=minf(ch*.30,cw*.48) if land else minf(ch*.62,150)
  var ix=x+(cw-ih)/2 if land else x+14
  var iy=y+10 if land else y+(ch-ih)/2
  sprite_backdrop(Vector2(ix-6,iy-6),Vector2(ih+12,ih+12))
  icon.position=Vector2(ix,iy); icon.size=Vector2(ih,ih); overlay.add_child(icon)
  var tx=x+8 if land else x+ih+26
  var tw=cw-16 if land else cw-ih-40
  var ty=y+ih+14 if land else y+12
  var name_l=overlay_label(("✓ " if sel else "")+PACTS[id].name,Vector2(tx,ty),Vector2(tw,52),21 if land else 22)
  name_l.add_theme_color_override("font_color",Color(1,.82,.55))
  var desc_l=overlay_label(PACTS[id].desc,Vector2(tx,ty+52),Vector2(tw,34),16)
  desc_l.add_theme_color_override("font_color",Color(.85,.85,.90))
  var buff_l=overlay_label("BUFF: "+PACTS[id].buff,Vector2(tx,ty+88),Vector2(tw,(ch-(ty-y)-96)*.52),18)
  buff_l.add_theme_color_override("font_color",Color(.45,1,.55)); buff_l.vertical_alignment=VERTICAL_ALIGNMENT_TOP
  var deb_l=overlay_label("DEBUFF: "+PACTS[id].debuff,Vector2(tx,ty+88+(ch-(ty-y)-96)*.52),Vector2(tw,(ch-(ty-y)-96)*.48),18)
  deb_l.add_theme_color_override("font_color",Color(1,.38,.38)); deb_l.vertical_alignment=VERTICAL_ALIGNMENT_TOP
  var b=Button.new(); b.position=Vector2(x,y); b.size=Vector2(cw,ch); b.tooltip_text=PACTS[id].name+" — "+PACTS[id].desc
  b.add_theme_stylebox_override("normal",panel_style(Color(0,0,0,0))); b.add_theme_stylebox_override("hover",panel_style(Color(1,.15,.15,.14))); b.add_theme_stylebox_override("pressed",panel_style(Color(1,.15,.15,.28))); b.add_theme_stylebox_override("focus",panel_style(Color(1,.5,.2,.22)))
  b.pressed.connect(func(): selected_pact=id; play_sfx("click"); show_pacts()); overlay.add_child(b)
 var nx=16+2*(cw+gap) if land else 16
 var ny=grid_y if land else grid_y+2*(ch+gap)
 var nsel=selected_pact=="none"
 var npanel=Panel.new(); npanel.position=Vector2(nx,ny); npanel.size=Vector2(cw,ch); npanel.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var nps=gold_panel(Color(.20,.20,.24,.98) if nsel else Color(.12,.12,.16,.96)); nps.border_color=Color(.85,.85,.90,1) if nsel else Color(.45,.45,.52,.95); nps.set_border_width_all(5 if nsel else 3); npanel.add_theme_stylebox_override("panel",nps); overlay.add_child(npanel)
 var ntx=nx+8 if land else nx+26
 var ntw=cw-16 if land else cw-52
 var nty=ny+14
 var nname=overlay_label(("✓ " if nsel else "")+"NESSUN PATTO",Vector2(ntx,nty),Vector2(ntw,52),21 if land else 22)
 nname.add_theme_color_override("font_color",Color(.92,.92,.96))
 var ndesc=overlay_label("Rifiuta il Diavolo: nessun buff, nessun debuff per tutta la spedizione.",Vector2(ntx,nty+52),Vector2(ntw,ch-70),18)
 ndesc.add_theme_color_override("font_color",Color(.80,.80,.86)); ndesc.vertical_alignment=VERTICAL_ALIGNMENT_TOP
 var nb=Button.new(); nb.position=Vector2(nx,ny); nb.size=Vector2(cw,ch); nb.tooltip_text="Nessun patto"
 nb.add_theme_stylebox_override("normal",panel_style(Color(0,0,0,0))); nb.add_theme_stylebox_override("hover",panel_style(Color(.8,.8,.9,.12))); nb.add_theme_stylebox_override("pressed",panel_style(Color(.8,.8,.9,.25))); nb.add_theme_stylebox_override("focus",panel_style(Color(.9,.9,1,.2)))
 nb.pressed.connect(func(): selected_pact="none"; play_sfx("click"); show_pacts()); overlay.add_child(nb)
 var confirm=overlay_button("Parti senza patto" if selected_pact=="none" else ("Firma il patto selezionato" if selected_pact!="" else "Seleziona una delle 3 scelte"),Vector2(vs.x/2-minf(300,vs.x*.42),vs.y-80),Vector2(minf(600,vs.x*.84),64),confirm_pact,25)
 confirm.disabled=selected_pact==""
func confirm_pact():
 if selected_pact=="none":
  expedition_state()["pact"]="none"; save_game(); play_sfx("click"); proceed_after_pact(); return
 if not PACTS.has(selected_pact): return
 expedition_state()["pact"]=selected_pact; sync_relic_maxhp(); save_game(); play_sfx("devour")
 screen="pact_seal"; begin_overlay("res://assets/backgrounds/draft_portal.jpg",.88); var vs=get_viewport_rect().size
 var icon=TextureRect.new(); icon.texture=load("res://assets/pacts/%s.png"%selected_pact); icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; icon.mouse_filter=Control.MOUSE_FILTER_IGNORE; icon.modulate=PACT_BRIGHT
 var isz=minf(vs.x,vs.y)*.42; sprite_backdrop(Vector2((vs.x-isz)/2-10,vs.y*.18-10),Vector2(isz+20,isz+20)); icon.position=Vector2((vs.x-isz)/2,vs.y*.18); icon.size=Vector2(isz,isz); overlay.add_child(icon)
 overlay_label("SIGILLO DEMONIACO ATTIVATO",Vector2(0,vs.y*.18+isz+18),Vector2(vs.x,52),34)
 overlay_label(pact_name(),Vector2(24,vs.y*.18+isz+76),Vector2(vs.x-48,110),22)
 var tw=create_tween(); tw.tween_interval(1.0); tw.tween_callback(proceed_after_pact)
func proceed_after_pact():
 selected_pact=""; pact_offers=[]
 fade_to(func():
  combat_context="world"; state.floor=0; current_location="outpost"; selected_location="outpost"; marker_pos=loc_by_id("outpost").pos; discover_around("outpost")
  expedition_start_macro=1; expedition_state()["macro"]=1; save_game(); show_continent_map()) # mai dungeon legacy, anche vecchi save
func assign_die(idx):
 if estus_users.has(idx): return
 if selected_die>=0 and party[idx].hp>0 and idx!=swallowed_idx:
  for k in assigned.keys():
   if assigned[k]==selected_die: assigned.erase(k)
  assigned[idx]=selected_die; selected_die=-1; play_sfx("click"); show_combat()

# --- Continental exploration prototype (Veyrath) ---
func ensure_world():
 if not state.has("world") or not state.world is Dictionary:
  state["world"]={"discovered":["outpost","fields","shrine"],"explored":["outpost"],"completed":[],"unlocked":[],"hidden_found":[],"boss_defeated":false,"events_done":0}
 for k in ["discovered","explored","completed","unlocked","hidden_found"]:
  if not state.world.has(k): state.world[k]=[]
 if not world_restored and state.world.has("current"): world_restored=true; current_location=state.world.current; selected_location=current_location; marker_pos=loc_by_id(current_location).pos
func start_draft_world():
 if expedition_active_now(): show_expedition_active_block(); return # fix v91
 if river_run_active(): show_river(); return # prima concludi/abbandona la discesa: party e reliquie sono suoi
 expedition_start_macro=1 # Fase 1: niente partenze da Macroarea 2/3
 draft_mode="expedition"; combat_context="world"; start_draft()
func show_lordran_start_choice():
 # Schermata scelta start rimossa (Fase 1): Lordran = run da Macroarea 1.
 start_draft_world()
func choose_hero_world_entry():
 pass
func loc_by_id(id):
 for l in LOCATIONS:
  if l.id==id: return l
 return LOCATIONS[0]
func path_key(a,b): return a+"|"+b if a<b else b+"|"+a
func path_state(a,b):
 for e in PATHS:
  if (e[0]==a and e[1]==b) or (e[0]==b and e[1]==a):
   if e[2]=="open": return "open"
   if state.world.unlocked.has(path_key(a,b)): return "open"
   if e[2]=="hidden" and state.world.hidden_found.has(path_key(a,b)): return "open"
   return e[2]
 return "none"
func neighbors(id,only_open=false):
 var out=[]
 for e in PATHS:
  var other=""
  if e[0]==id: other=e[1]
  elif e[1]==id: other=e[0]
  if other!="":
   var st=path_state(id,other)
   if not only_open or st=="open": out.append(other)
 return out
func find_route(from_id,to_id):
 var queue=[from_id]; var prev={from_id:""}
 while queue.size()>0:
  var cur=queue.pop_front()
  if cur==to_id: break
  for n in neighbors(cur,true):
   if not prev.has(n): prev[n]=cur; queue.append(n)
 if not prev.has(to_id): return []
 var route=[]; var cur=to_id
 while cur!="": route.push_front(cur); cur=prev[cur]
 return route
func discover_around(id):
 ensure_world()
 for n in neighbors(id):
  if path_state(id,n)!="hidden" and not state.world.discovered.has(n): state.world.discovered.append(n)
 if id=="ruins" and not state.world.hidden_found.has(path_key("fields","boss")):
  state.world.hidden_found.append(path_key("fields","boss"))
  if not state.world.discovered.has("boss"): state.world.discovered.append("boss")
 save_game()
func map_symbol(l):
 if state.world.completed.has(l.id): return "✓"
 match l.type:
  "Insediamento": return "⌂"
  "Territorio pericoloso": return "⚔"
  "Luogo speciale": return "✦"
  "Rovine antiche": return "♜"
  "Dungeon maggiore": return "☠"
  "Boss regionale": return "♛"
 return "◆"
var selected_poi="portale"
var portal_confirm=false; var palude_confirm=false; var palude_music="fight1"
const POIS=[
 {"id":"portale","dy":-82,"name":"Portale","icon":"◉","pos":Vector2(.625,.605),"desc":"Arrivo a Lordran. Estrazione e ritorno a Veyrath."},
 {"id":"villaggio","dy":34,"name":"Villaggio","icon":"⌂","pos":Vector2(.855,.47),"desc":"Insediamento della macroarea 1. Dettagli in definizione."},
 {"id":"caverna","dy":34,"name":"Caverna","icon":"☠","pos":Vector2(.925,.325),"desc":"Ingresso oscuro sopra il villaggio. La prima stanza è sicura. Consigliato Account Lv 1-3."},
 {"id":"castello","dy":34,"name":"Castello dei Cavalieri","icon":"♜","pos":Vector2(.83,.14),"desc":"Dungeon a percorsi: santuario, tesoro, stanza maledetta, elite e Cavaliere Campanaro in cima. Consigliato Account Lv 3-4, boss al Lv 4."},
 {"id":"palude","dy":-82,"name":"Palude","icon":"⚔","pos":Vector2(.36,.42),"desc":"Rospo Gigante · combatte in solitaria · HP 210 · attacchi 27/24/32 · Corazza -35% danni fisici · si cura 3 volte (+10% HP max a 75/50/25% HP) · inghiotte 1 eroe a caso per 2 turni (turni 1-2, poi ogni 5 turni), lo sputa a inizio turno 3 con -30% HP massimi. 🔒 Richiede Account Lv 3: prima fai Caverna e quest del Villaggio."}]
func show_continent_map():
 expedition_state()["macro"]=1
 if expedition_active_now(): save_game()
 if state.get("palude_cleared",false) and not state.get("teddy_found",false) and not state.get("teddy_returned",false): state.palude_cleared=false # save buggato v72: Palude segnata liberata senza averla combattuta (niente orsetto)
 screen="map"; begin_overlay("",0); play_music("lordran")
 var vs=get_viewport_rect().size
 var bg=TextureRect.new(); bg.texture=load("res://assets/backgrounds/lordran_macro1.jpg"); bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.modulate=Color(.22,.22,.26); overlay.add_child(bg)
 # Mappa intera (niente crop laterale): regione dal Castello in alto al Portale in basso, tutti i POI visibili.
 var region=Rect2(430,35,1170,765)
 var atlas=AtlasTexture.new(); atlas.atlas=load("res://assets/backgrounds/lordran_macro1.jpg"); atlas.region=region
 var avail=Rect2(Vector2(0,92),Vector2(vs.x,vs.y-242))
 var scale=minf(avail.size.x/region.size.x,avail.size.y/region.size.y); var drawn=region.size*scale
 var origin=Vector2((vs.x-drawn.x)/2,avail.position.y+avail.size.y-drawn.y) # ancorata in basso: il Portale è il punto più basso
 var frame=Panel.new(); frame.position=origin-Vector2(4,4); frame.size=drawn+Vector2(8,8); frame.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.9))); overlay.add_child(frame)
 var img=TextureRect.new(); img.texture=atlas; img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; img.stretch_mode=TextureRect.STRETCH_SCALE; img.position=origin; img.size=drawn; overlay.add_child(img)
 var top=Panel.new(); top.size=Vector2(vs.x,92); top.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.58))); overlay.add_child(top)
 overlay_label("Lordran — Macroarea 1",Vector2(0,2),Vector2(vs.x,52),36)
 overlay_label(pact_name()+" · "+loot_text(),Vector2(16,54),Vector2(vs.x-32,34),17)
 for poi in POIS:
  var c=origin+Vector2((poi.pos.x*1600.0-region.position.x)/region.size.x*drawn.x,(poi.pos.y*1212.0-region.position.y)/region.size.y*drawn.y); var id=poi.id
  var bw2=minf(210.0,vs.x*.30)
  var b=overlay_button(poi.icon+" "+poi.name,Vector2(clampf(c.x-bw2/2,6,vs.x-bw2-6),clampf(c.y+poi.dy,96,vs.y-206)),Vector2(bw2,52),func(): selected_poi=id; portal_confirm=id=="portale"; palude_confirm=false; show_continent_map(),18 if bw2<200 else 21)
  if id==selected_poi: b.add_theme_stylebox_override("normal",panel_style(Color(.35,.24,.08,.96)))
 var sel=POIS[0]
 for poi in POIS:
  if poi.id==selected_poi: sel=poi
 var panel=Panel.new(); panel.position=Vector2(0,vs.y-150); panel.size=Vector2(vs.x,150); panel.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.78))); overlay.add_child(panel)
 overlay_button("Oggetti",Vector2(vs.x-176,100),Vector2(160,64),func(): item_panel_open=true; estus_menu_open=false; show_continent_map(),23)
 estus_button(Vector2(vs.x-246,172),Vector2(230,60),show_continent_map,21)
 party_button(Vector2(vs.x-246,240),Vector2(230,60),show_continent_map,21)
 var m2b=overlay_button("Macroarea 2 →" if state.get("castello_cleared",false) else "🔒 Macroarea 2 · sconfiggi il Cavaliere Campanaro",Vector2(16,100),Vector2(minf(520,vs.x*.62),68),func(): selected_macro2_poi="palude_verde"; show_macro2_map(),23)
 m2b.disabled=not state.get("castello_cleared",false)
 overlay_label(sel.name+"\n"+(map_item_message if map_item_message!="" else "Rospo Gigante sconfitto." if sel.id=="palude" and state.get("palude_cleared",false) else sel.desc),Vector2(20,vs.y-142),Vector2(vs.x-40,66),21)
 var bw=minf(360,(vs.x-48)/2); var bx=(vs.x-(bw*2+12))/2
 if sel.id=="portale": overlay_button("Torna a Veyrath",Vector2(bx,vs.y-72),Vector2(bw,58),func(): portal_confirm=true; show_continent_map(),21)
 elif sel.id=="villaggio": overlay_button("Entra nel Villaggio",Vector2(bx,vs.y-72),Vector2(bw,58),show_village,21)
 elif sel.id=="caverna": overlay_button("Entra nella Caverna",Vector2(bx,vs.y-72),Vector2(bw,58),func(): cave_room=1; cave_continue_note=false; show_cave(),21)
 elif sel.id=="palude":
  var pb=overlay_button("Palude liberata ✓" if state.get("palude_cleared",false) else "Entra nella Palude" if account_level()>=3 else "🔒 Palude · Account Lv 3 (sei Lv %d)"%account_level(),Vector2(bx,vs.y-72),Vector2(bw,58),func(): palude_confirm=true; show_continent_map(),21)
  pb.disabled=state.get("palude_cleared",false) or account_level()<3
 elif sel.id=="castello": overlay_button("Castello liberato ✓ — rientra" if state.get("castello_cleared",false) else "Entra nel Castello",Vector2(bx,vs.y-72),Vector2(bw,58),enter_castle,21)
 overlay_button("Portale / Veyrath",Vector2(bx+bw+12,vs.y-72),Vector2(bw,58),func(): selected_poi="portale"; portal_confirm=true; show_continent_map(),21)
 if portal_confirm:
  var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(dim)
  var dw=minf(620,vs.x-48); var dh=270.0; var dp=Vector2((vs.x-dw)/2,(vs.y-dh)/2)
  var dlg=Panel.new(); dlg.position=dp; dlg.size=Vector2(dw,dh); dlg.mouse_filter=Control.MOUSE_FILTER_STOP; dlg.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.97))); overlay.add_child(dlg)
  overlay_label("Sei sicuro di voler tornare a Veyrath?\nEstrazione: assicuri %d oro · %d Schegge."%[expedition_state().unsecured_gold,expedition_state().unsecured_shards],dp+Vector2(24,24),Vector2(dw-48,110),25)
  var bw2=(dw-72)/2
  overlay_button("Sì",dp+Vector2(24,dh-104),Vector2(bw2,72),confirm_return_veyrath,28)
  overlay_button("No",dp+Vector2(48+bw2,dh-104),Vector2(bw2,72),func(): portal_confirm=false; show_continent_map(),28)
 if palude_confirm:
  var dim2=Panel.new(); dim2.size=vs; dim2.mouse_filter=Control.MOUSE_FILTER_STOP; dim2.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(dim2)
  var dw3=minf(640,vs.x-48); var dh3=270.0; var dp3=Vector2((vs.x-dw3)/2,(vs.y-dh3)/2)
  var dlg3=Panel.new(); dlg3.position=dp3; dlg3.size=Vector2(dw3,dh3); dlg3.mouse_filter=Control.MOUSE_FILTER_STOP; dlg3.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.97))); overlay.add_child(dlg3)
  overlay_label("Qui è presente un mostro molto potente, sei sicuro di voler continuare?",dp3+Vector2(24,24),Vector2(dw3-48,118),29)
  var bw3=(dw3-72)/2
  overlay_button("Continua",dp3+Vector2(24,dh3-104),Vector2(bw3,72),start_palude_combat,28)
  overlay_button("Indietro",dp3+Vector2(48+bw3,dh3-104),Vector2(bw3,72),func(): palude_confirm=false; show_continent_map(),28)
 if item_panel_open and not portal_confirm and not palude_confirm: show_item_panel("map")
 if estus_menu_open and not portal_confirm and not palude_confirm: show_estus_menu()

# --- Lordran Macroarea 2 (mappa di Salvatore, 28 dicembre 2026) ---
# Sbloccata sconfiggendo il Cavaliere Campanaro (Macroarea 1).
# Boss finale: Sacerdotessa (dadi unici solo da lei, come da canon).
var selected_macro2_poi="palude_verde"; var macro2_node=""; var macro2_confirm=false
const MACRO2_POIS=[
 {"id":"palude_verde","name":"Verme Quadrupede","icon":"⚔","pos":Vector2(.245,.34),"desc":"Miniboss: Verme Quadrupede, il mostro della Palude 2 · combatte in solitaria · HP 540 · Morso 33 · inghiotte 1 eroe a caso per 3 turni (turni 1-3, poi ogni 6 turni), lo sputa a inizio turno 4 con -40% HP massimi · Sputo Velenoso ricarica 5 round: 1 eroe Veleno Pesante (-7% HP max a round per 3 round), gli altri Veleno normale (-3% HP max a round per 3 round). Consigliato Account Lv 6. Ricompensa 260 oro · 7 Schegge. Ripetibile a ricompensa dimezzata."},
 {"id":"citta","name":"Castello Piccolo","icon":"♜","pos":Vector2(.845,.55),"desc":"Castello a 7 piani da salire, un combattimento per piano, sempre più difficile. In cima (piano 7) la guarnigione elite: Guardiano, Inquisitore e Corista potenziati · Consigliato Account Lv 5-6. Liberando la cima sblocchi la Chiesa Grande in questa spedizione. I piani si rigiocano a ogni run."},
 {"id":"cattedrale","name":"Chiesa Grande","icon":"♛","pos":Vector2(.875,.20),"desc":"Dungeon verticale di 15 piani: sali piano dopo piano, élite ai piani 5 e 10, Sacerdotessa al piano 15 · HP 200 x3 barre vita (rinasce 2 volte a HP pieni) · ATK 29 · consigliato Account Lv 6-7, boss al Lv 7. Ricompensa finale 600 oro · 16 Schegge · dadi unici solo da lei."},
 {"id":"ponte","name":"Ponte per la Macroarea 3","icon":"⚔","pos":Vector2(.615,.07),"desc":"⚠ BLOCCO: 2 élite sbarrano il ponte per la Macroarea 3 — Guardiano del Ponte HP 210 · ATK 30 e Inquisitore del Ponte HP 190 · ATK 28. Combattimento molto difficile: consigliato Account Lv 8. Ricompensa 500 oro · 12 Schegge. Vincendo apri il passaggio alla Macroarea 3."}]
const MACRO2_REWARDS={"palude_verde":[260,7],"citta":[320,9],"cattedrale":[600,16],"ponte":[500,12]}
func macro2_poi_done(id):
 if id=="palude_verde": return state.get("macro2_palude_cleared",false)
 if id=="citta": return state.get("macro2_citta_cleared",false)
 if id=="cattedrale": return state.get("macro2_cleared",false)
 if id=="ponte": return state.get("macro2_ponte_cleared",false)
 return false
func show_macro2_map():
 expedition_state()["macro"]=2
 if expedition_active_now(): save_game()
 screen="map2"; begin_overlay("",0); play_music("lordran")
 var vs=get_viewport_rect().size
 var bg=TextureRect.new(); bg.texture=load("res://assets/backgrounds/lordran_macro2.jpg"); bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.modulate=Color(.22,.22,.26); overlay.add_child(bg)
 var avail=Rect2(Vector2(0,92),Vector2(vs.x,vs.y-242)); var aspect=2560.0/1111.0
 var iw=minf(avail.size.x,avail.size.y*aspect); var ih=iw/aspect
 var origin=Vector2((vs.x-iw)/2,avail.position.y+(avail.size.y-ih)/2)
 var frame=Panel.new(); frame.position=origin-Vector2(4,4); frame.size=Vector2(iw,ih)+Vector2(8,8); frame.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.9))); overlay.add_child(frame)
 var img=TextureRect.new(); img.texture=load("res://assets/backgrounds/lordran_macro2.jpg"); img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; img.stretch_mode=TextureRect.STRETCH_SCALE; img.position=origin; img.size=Vector2(iw,ih); overlay.add_child(img)
 var top=Panel.new(); top.size=Vector2(vs.x,92); top.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.58))); overlay.add_child(top)
 overlay_label("Lordran — Macroarea 2",Vector2(0,2),Vector2(vs.x,52),36)
 overlay_label(pact_name()+" · "+loot_text(),Vector2(16,54),Vector2(vs.x-32,34),17)
 for poi in MACRO2_POIS:
  var c=origin+poi.pos*Vector2(iw,ih); var id=poi.id; var bw2=minf(230.0,vs.x*.32)
  var label=("✓ " if macro2_poi_done(id) else "")+poi.icon+" "+poi.name
  var b=overlay_button(label,Vector2(clampf(c.x-bw2/2,6,vs.x-bw2-6),clampf(c.y-26,96,vs.y-206)),Vector2(bw2,52),func(): selected_macro2_poi=id; macro2_confirm=false; show_macro2_map(),17 if bw2<200 else 20)
  if id==selected_macro2_poi: b.add_theme_stylebox_override("normal",panel_style(Color(.35,.24,.08,.96)))
 var sel=MACRO2_POIS[0]
 for poi in MACRO2_POIS:
  if poi.id==selected_macro2_poi: sel=poi
 var panel=Panel.new(); panel.position=Vector2(0,vs.y-150); panel.size=Vector2(vs.x,150); panel.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.78))); overlay.add_child(panel)
 overlay_button("Oggetti",Vector2(vs.x-176,100),Vector2(160,64),func(): item_panel_open=true; estus_menu_open=false; show_macro2_map(),23)
 estus_button(Vector2(vs.x-246,172),Vector2(230,60),show_macro2_map,21)
 party_button(Vector2(vs.x-246,240),Vector2(230,60),show_macro2_map,21)
 overlay_button("← Macroarea 1",Vector2(16,100),Vector2(250,68),show_continent_map,23)
 var macro3_open=state.get("macro2_ponte_cleared",false)
 var m3b=overlay_button("Macroarea 3 →" if macro3_open else "🔒 Macroarea 3 · Ponte",Vector2(278,100),Vector2(minf(300,maxf(180,vs.x-470)),68),show_macro3_map,22)
 m3b.disabled=not macro3_open
 var desc=sel.desc
 if sel.id=="cattedrale" and not state.get("macro2_citta_cleared",false): desc="🔒 Prima libera il Castello Piccolo: la sua guarnigione chiude la strada per la Chiesa Grande.\n"+desc
 if sel.id=="citta": desc="Piani liberati: %d/7. "%castle2_cleared_upto()+desc
 if macro2_poi_done(sel.id): desc="✓ Completato. "+desc
 overlay_label(sel.name+"\n"+(map_item_message if map_item_message!="" else desc),Vector2(20,vs.y-142),Vector2(vs.x-40,66),20)
 var bw=minf(360,(vs.x-48)/2); var bx=(vs.x-(bw*2+12))/2
 if sel.id=="cattedrale":
  var cb=overlay_button("Entra nella Chiesa Grande · 15 piani" if not macro2_poi_done("cattedrale") else "Chiesa Grande ✓ — rientra (15 piani)",Vector2(bx,vs.y-72),Vector2(bw,58),func(): macro2_node="cattedrale"; macro2_confirm=true; show_macro2_map(),20)
  cb.disabled=not state.get("macro2_citta_cleared",false)
 elif sel.id=="citta": overlay_button("Entra nel Castello Piccolo · 7 piani" if not macro2_poi_done("citta") else "Castello Piccolo ✓ — rientra (7 piani)",Vector2(bx,vs.y-72),Vector2(bw,58),func(): macro2_node="citta"; macro2_confirm=true; show_macro2_map(),19)
 else: overlay_button("Combatti",Vector2(bx,vs.y-72),Vector2(bw,58),func(): macro2_node=sel.id; macro2_confirm=true; show_macro2_map(),21)
 overlay_button("Portale / Veyrath",Vector2(bx+bw+12,vs.y-72),Vector2(bw,58),func(): selected_macro2_poi="palude_verde"; macro2_node="portale"; macro2_confirm=true; show_macro2_map(),21)
 if macro2_confirm:
  var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(dim)
  var dw=minf(640,vs.x-48); var dh=280.0; var dp=Vector2((vs.x-dw)/2,(vs.y-dh)/2)
  var dlg=Panel.new(); dlg.position=dp; dlg.size=Vector2(dw,dh); dlg.mouse_filter=Control.MOUSE_FILTER_STOP; dlg.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.97))); overlay.add_child(dlg)
  var txt="Sei sicuro di voler tornare a Veyrath?\nEstrazione: assicuri %d oro · %d Schegge."%[expedition_state().unsecured_gold,expedition_state().unsecured_shards] if macro2_node=="portale" else "Il castello continua, sei sicuro di volerti addentrare?" if macro2_node in ["citta","cattedrale"] else "Qui è presente un mostro molto potente, sei sicuro di voler continuare?"
  overlay_label(txt,dp+Vector2(24,24),Vector2(dw-48,118),26)
  var bw3=(dw-72)/2
  overlay_button("Sì",dp+Vector2(24,dh-104),Vector2(bw3,72),func():
   macro2_confirm=false
   if macro2_node=="portale": confirm_return_veyrath()
   elif macro2_node=="cattedrale": show_church()
   elif macro2_node=="citta": enter_castle2()
   else: start_macro2_combat(),28)
  overlay_button("No",dp+Vector2(48+bw3,dh-104),Vector2(bw3,72),func(): macro2_confirm=false; show_macro2_map(),28)
 if item_panel_open and not macro2_confirm: show_item_panel("map2")
 if estus_menu_open and not macro2_confirm: show_estus_menu()

# --- Castello Piccolo (Macroarea 2): 7 piani da salire, elite in cima ---
var castle2_floor=1
const CASTLE2_ENEMIES={1:[0,1],2:[1,4],3:[3,5],4:[2,6],5:[5,6,0],6:[7,4,1],7:[7,6,5]}
const CASTLE2_REWARDS={1:[70,2],2:[90,3],3:[110,3],4:[140,4],5:[170,5],6:[210,6],7:[320,9]}
const CASTLE2_NAMES=["Ingresso","Sala delle Guardie","Biblioteca","Cappella","Camera del Tesoro","Corridoio Superiore","Terrazza della Torre — Guarnigione Elite"]
func castle2_cleared_upto():
 # Vecchi save col Castello gia' liberato (vecchio combattimento singolo): cima conta liberata.
 return maxi(int(state.get("castle2_floor_cleared",0)),7 if state.get("macro2_citta_cleared",false) else 0)
func castle2_make_enemy(idx):
 var e=ENEMIES[idx].duplicate()
 e.hp=int(e.hp*(.88+castle2_floor*.008)); e.atk+=(castle2_floor-1)/2
 if castle2_floor==7: e.name="Elite "+e.name
 e.maxhp=e.hp; e.status={}; return e
func castle2_enemy_text():
 var parts=[]; var hp=0; var atk=0
 for idx in CASTLE2_ENEMIES[castle2_floor]:
  var e=castle2_make_enemy(idx); parts.append(e.name); hp+=e.hp; atk+=e.atk
 return " + ".join(parts)+" · HP totali %d · ATK totale %d"%[hp,atk]
func enter_castle2():
 macro2_node="citta"; castle2_floor=mini(castle2_cleared_upto()+1,7); show_castle2()
func show_castle2():
 screen="castle2"; begin_overlay("res://assets/backgrounds/castle2_floor%d.jpg"%castle2_floor,.45); play_music("lordran")
 var vs=get_viewport_rect().size
 var top=Panel.new(); top.size=Vector2(vs.x,84); top.add_theme_stylebox_override("panel",gold_panel(Color(0,0,0,.72))); overlay.add_child(top)
 overlay_label("Castello Piccolo — Piano %d/7 · %s"%[castle2_floor,CASTLE2_NAMES[castle2_floor-1]],Vector2(0,4),Vector2(vs.x,48),32)
 var cleared=castle2_floor<=castle2_cleared_upto()
 overlay_label("Piani liberati %d/7"%castle2_cleared_upto(),Vector2(0,50),Vector2(vs.x,30),18)
 # Torre: 7 piani impilati, piano 7 in alto. Cliccabili i piani raggiunti.
 var landscape=vs.y<560
 var tw=minf(430,vs.x-64) if not landscape else minf(430,vs.x*.46)
 var tx=(vs.x-tw)/2 if not landscape else 24.0
 var avail_h=vs.y-84-(238 if not landscape else 24)
 var rh=clampf(avail_h/7.0,30,58)
 var ty=84+maxf(0,(avail_h-rh*7)/2)
 for i in range(7):
  var f=7-i; var reachable=f<=castle2_cleared_upto()+1
  var label=("✓ " if f<=castle2_cleared_upto() else "🔒 " if not reachable else "⚔ ")+"Piano %d · %s"%[f,CASTLE2_NAMES[f-1]]
  var b=overlay_button(label,Vector2(tx,ty+i*rh),Vector2(tw,rh-6),func(): castle2_floor=f; show_castle2(),18)
  b.disabled=not reachable
  if f==castle2_floor: b.add_theme_stylebox_override("normal",panel_style(Color(.35,.24,.08,.96)))
 var pw=minf(700,vs.x-48) if not landscape else vs.x-tw-72
 var px=(vs.x-pw)/2 if not landscape else tx+tw+24
 var py=vs.y-238 if not landscape else 96.0
 var ph=214.0 if not landscape else vs.y-120
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.94))); overlay.add_child(panel)
 var msg="Il castello continua, sei sicuro di volerti addentrare?"
 if cleared and castle2_floor>=7: msg="Cima liberata ✓ La strada per la Chiesa Grande è aperta."
 overlay_label(msg,Vector2(px+24,py+14),Vector2(pw-48,ph-118),24)
 var bw=(pw-72)/2
 if not cleared:
  overlay_button("Sì",Vector2(px+24,py+ph-92),Vector2(bw,70),start_castle2_combat,26)
  overlay_button("No",Vector2(px+48+bw,py+ph-92),Vector2(bw,70),show_macro2_map,26)
 elif castle2_floor<7:
  overlay_button("Sì",Vector2(px+24,py+ph-92),Vector2(bw,70),func(): castle2_floor+=1; show_castle2(),26)
  overlay_button("No",Vector2(px+48+bw,py+ph-92),Vector2(bw,70),show_macro2_map,26)
 else:
  overlay_button("Chiesa Grande →",Vector2(px+24,py+ph-92),Vector2(bw,70),func(): selected_macro2_poi="cattedrale"; show_macro2_map(),22)
  overlay_button("Esci alla mappa",Vector2(px+48+bw,py+ph-92),Vector2(bw,70),show_macro2_map,22)
 if landscape: estus_button(Vector2(vs.x-246,14),Vector2(230,56),show_castle2,20); party_button(Vector2(vs.x-246,78),Vector2(230,56),show_castle2,20)
 else: estus_button(Vector2(vs.x-246,92),Vector2(230,56),show_castle2,20); party_button(Vector2(vs.x-246,156),Vector2(230,56),show_castle2,20)
 if estus_menu_open: show_estus_menu()
func start_castle2_combat():
 combat_round=1; victory_active=false; victory_loot=[]; combat_context="macro2_castle"; macro2_node="citta"; boss_index=-1; combat_is_miniboss=false; reset_devil(); enemies=[]
 state.fight_alt+=1; play_music("fight1" if state.fight_alt%2==1 else "fight2")
 for idx in CASTLE2_ENEMIES[castle2_floor]: enemies.append(castle2_make_enemy(idx))
 log_lines=["Castello Piccolo · Piano %d/7 · %s · Ricompensa %d oro · %d Schegge"%[castle2_floor,CASTLE2_NAMES[castle2_floor-1],CASTLE2_REWARDS[castle2_floor][0],CASTLE2_REWARDS[castle2_floor][1]]]
 start_combat_relics(); roll_dice(); show_combat()

var church_floor=1; var church_selected=1
const CHURCH_FLOOR_NAMES=["Navata d'Ingresso","Cappella delle Candele","Chiostro Basso","Confessionali","Altare delle Campane","Galleria dei Coristi","Biblioteca Sacra","Scala delle Reliquie","Cappella dell'Inquisizione","Coro Maggiore","Vetrate Spezzate","Cripta Alta","Campanile Interno","Soglia della Sacerdotessa","Cattedra della Sacerdotessa"]
func church_reward(f): return [600,16] if f==15 else [70+f*15,2+f/3]
func show_church():
 screen="church"; begin_overlay("res://assets/backgrounds/lordran2.jpg",.35); play_music("lordran")
 var vs=get_viewport_rect().size; var cleared=maxi(int(state.get("church_floor_cleared",0)),15 if state.get("macro2_cleared",false) else 0)
 church_selected=clampi(church_selected,1,15)
 overlay_label("Chiesa Grande — 15 piani",Vector2(0,4),Vector2(vs.x,52),38)
 overlay_label("Sali piano dopo piano · progresso nella run (%d/15)"%cleared,Vector2(16,56),Vector2(vs.x-32,36),19)
 party_button(Vector2(vs.x-246,92),Vector2(230,52),show_church,20)
 var top=104.0; var bottom=vs.y-196.0; var cols=3 if vs.x<700 else 5; var rows=int(ceil(15.0/cols))
 var bw=(vs.x-32-(cols-1)*10)/cols; var bh=minf(86.0,(bottom-top-(rows-1)*10)/rows)
 for i in 15:
  var f=15-i; var col=i%cols; var row=i/cols
  var locked=f>cleared+1; var done=f<=cleared
  var label=("✓ " if done else "🔒 " if locked else "")+"Piano %d"%f
  var b=overlay_button(label,Vector2(16+col*(bw+10),top+row*(bh+10)),Vector2(bw,bh),func(): church_selected=f; show_church(),20)
  b.disabled=locked
  if f==church_selected and not locked: b.add_theme_stylebox_override("normal",panel_style(Color(.35,.24,.08,.96)))
 var panel=Panel.new(); panel.position=Vector2(0,vs.y-188); panel.size=Vector2(vs.x,188); panel.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.82))); overlay.add_child(panel)
 var desc="Piano %d — %s\nIl castello continua, sei sicuro di volerti addentrare?"%[church_selected,CHURCH_FLOOR_NAMES[church_selected-1]]
 if church_selected<=cleared: desc="Piano %d — %s (già liberato)\nIl castello continua, sei sicuro di volerti addentrare?"%[church_selected,CHURCH_FLOOR_NAMES[church_selected-1]]
 overlay_label(desc,Vector2(20,vs.y-180),Vector2(vs.x-40,92),22)
 var bw2=minf(340,(vs.x-72)/3); var bx=(vs.x-(bw2*3+24))/2
 overlay_button("Sì · Piano %d"%church_selected,Vector2(bx,vs.y-76),Vector2(bw2,64),func(): start_church_combat(church_selected),22)
 overlay_button("No · Macroarea 2",Vector2(bx+bw2+12,vs.y-76),Vector2(bw2,64),show_macro2_map,22)
 estus_button(Vector2(bx+2*(bw2+12),vs.y-76),Vector2(bw2,64),show_church,20)
 if estus_menu_open: show_estus_menu()
func start_church_combat(f):
 church_floor=f; church_selected=f; macro2_node="cattedrale"; combat_round=1; victory_active=false; victory_loot=[]; combat_context="macro2"; reset_devil(); enemies=[]
 if f==15:
  boss_index=1; combat_is_miniboss=true; var b=BOSSES[1].duplicate(); b.maxhp=b.hp; b.status={}; b["sacerdotessa"]=true; b["pose"]="idle"; enemies=[b]; play_music("boss2")
  log_lines=["Piano 15 — Sacerdotessa · HP 200 x3 barre vita (rinasce 2 volte) · ATK 29 · Veleno Pesante: ogni suo colpo avvelena l'eroe colpito (-7% HP max a round per 3 round, minimo 1 HP) · dadi unici solo da lei"]
 else:
  boss_index=-1; combat_is_miniboss=false; state.fight_alt+=1; play_music("fight1" if state.fight_alt%2==1 else "fight2")
  var patterns=[[0,1],[1,3],[0,4],[3,5],[6,5],[4,5,0],[3,4,5],[2,5],[4,6],[7,6,5],[5,6,3],[2,4,6],[7,5,6],[7,6,4]]
  var picks=patterns[f-1]
  for idx in picks:
   var e=ENEMIES[idx].duplicate(); e.hp=int(e.hp*(.86+f*.006)); e.atk+=(f-1)/4
   if f in [5,10]: e.name="Elite "+e.name; e.hp=int(e.hp*1.10); e.atk+=2
   e.maxhp=e.hp; e.status={}; enemies.append(e)
  log_lines=["Chiesa Grande · Piano %d/15 — %s · ricompensa %d oro · %d Schegge"%[f,CHURCH_FLOOR_NAMES[f-1],church_reward(f)[0],church_reward(f)[1]]]
 start_combat_relics(); roll_dice(); show_combat()
func start_macro2_combat():
 combat_round=1; victory_active=false; victory_loot=[]; combat_context="macro2"; reset_devil(); enemies=[]
 if macro2_node=="cattedrale":
  boss_index=1; combat_is_miniboss=true; var b=BOSSES[1].duplicate(); b.maxhp=b.hp; b.status={}; b["sacerdotessa"]=true; b["pose"]="idle"; enemies=[b]; play_music("boss2")
  log_lines=["Sacerdotessa · HP 200 x3 barre vita (rinasce 2 volte) · ATK 29 · ricompensa 600 oro · 16 Schegge · dadi unici solo da lei"]
 else:
  boss_index=-1; combat_is_miniboss=macro2_node=="palude_verde"
  if macro2_node=="palude_verde": play_music("palude2_boss") # OST Verme Quadrupede (beneath_the_peat, Salvatore 29 dicembre)
  else: state.fight_alt+=1; play_music("fight1" if state.fight_alt%2==1 else "fight2")
  var picks=[2] if macro2_node=="palude_verde" else [7,6] if macro2_node=="ponte" else [7,6,5]
  for idx in picks:
   var e=ENEMIES[idx].duplicate(); e.hp=int(e.hp*.95); e.atk-=1
   if macro2_node=="palude_verde" and idx==2: e.name="Verme Quadrupede"; e.hp=540; e.atk=33; e["palude2"]=true; e["heavy_spit_cooldown"]=0; e["pose"]="idle"; e.img="palude2_monster_idle.png"
   if macro2_node=="citta": e.name="Elite "+e.name; e.hp=int(e.hp*1.20); e.atk+=2
   if macro2_node=="ponte": e.name=("Guardiano del Ponte" if idx==7 else "Inquisitore del Ponte"); e.hp=210 if idx==7 else 190; e.atk=30 if idx==7 else 28
   e.maxhp=e.hp; e.status={}; enemies.append(e)
  log_lines=[MACRO2_POIS.filter(func(x): return x.id==macro2_node)[0].desc]
 start_combat_relics(); process_swallow_start_round(); roll_dice(); show_combat()


# --- Lordran Macroarea 3: un solo POI, il Giga Castello di Aurelian ---
# Accesso solo dal Ponte della Macroarea 2 (macro2_ponte_cleared), nella run.
var macro3_confirm=false; var macro3_node=""; var aurelian_floor=1; var aurelian_selected=1
const AURELIAN_FLOOR_NAMES=["Porta delle Mura","Corte Bassa","Scuderie di Pietra","Cappella dei Pellegrini","Torre delle Guardie","Galleria dei Vessilli","Archivio del Papa","Cripta dei Cardinali","Sala delle Udienze","Torre degli Inquisitori","Chiostro Alto","Biblioteca Proibita","Cappella delle Reliquie","Scala dei Penitenti","Torre dei Guardiani","Galleria delle Vetrate","Anticamera del Trono","Coro del Giudizio","Soglia di Aurelian","Sala del Trono di Aurelian"]
func aurelian_reward(f): return [1000,25] if f==20 else [120+f*20,3+f/3]
func aurelian_cleared_upto():
 return maxi(int(state.get("macro3_floor_cleared",0)),20 if state.get("macro3_cleared",false) else 0)
func aurelian_enemy_text(f):
 if f==20: return "Aurelian, il Papa · HP 165 x4 barre vita (rinasce 3 volte a HP pieni) · ATK 38"
 var patterns=[[0,1],[1,4],[3,5],[4,6],[7,6],[5,6,0],[3,4,5],[2,5,6],[4,6,7],[7,6,5],[5,6,3],[2,4,6],[7,5,6],[7,6,4],[7,6,5],[6,5,4],[7,4,6],[7,6,3],[7,6,5]]
 var parts=[]; var hp=0; var atk=0
 for idx in patterns[f-1]:
  var e=ENEMIES[idx].duplicate(); e.hp=int(e.hp*(.88+f*.004)); e.atk+=2+(f-1)/4
  if f in [5,10,15]: e.name="Elite "+e.name; e.hp=int(e.hp*1.10); e.atk+=2
  parts.append(e.name); hp+=e.hp; atk+=e.atk
 return "%s · HP totali %d · ATK totale %d"%[", ".join(parts),hp,atk]
func show_macro3_map():
 if not state.get("macro2_ponte_cleared",false): show_macro2_map(); return
 expedition_state()["macro"]=3
 if expedition_active_now(): save_game()
 screen="map3"; begin_overlay("",0); play_music("lordran")
 var vs=get_viewport_rect().size
 var bg=TextureRect.new(); bg.texture=load("res://assets/backgrounds/lordran_macro3.jpg"); bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.modulate=Color(.22,.22,.26); overlay.add_child(bg)
 var avail=Rect2(Vector2(0,92),Vector2(vs.x,vs.y-242)); var aspect=1599.0/1071.0
 var iw=minf(avail.size.x,avail.size.y*aspect); var ih=iw/aspect
 var origin=Vector2((vs.x-iw)/2,avail.position.y+(avail.size.y-ih)/2)
 var frame=Panel.new(); frame.position=origin-Vector2(4,4); frame.size=Vector2(iw,ih)+Vector2(8,8); frame.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.9))); overlay.add_child(frame)
 var img=TextureRect.new(); img.texture=load("res://assets/backgrounds/lordran_macro3.jpg"); img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; img.stretch_mode=TextureRect.STRETCH_SCALE; img.position=origin; img.size=Vector2(iw,ih); overlay.add_child(img)
 var top=Panel.new(); top.size=Vector2(vs.x,92); top.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.58))); overlay.add_child(top)
 overlay_label("Lordran — Macroarea 3",Vector2(0,2),Vector2(vs.x,52),36)
 overlay_label(pact_name()+" · "+loot_text(),Vector2(16,54),Vector2(vs.x-32,34),17)
 var c=origin+Vector2(.52,.40)*Vector2(iw,ih); var bw2=minf(340.0,vs.x*.58)
 var poi_b=overlay_button(("✓ " if state.get("macro3_cleared",false) else "")+"♛ Giga Castello di Aurelian",Vector2(clampf(c.x-bw2/2,6,vs.x-bw2-6),clampf(c.y-26,96,vs.y-206)),Vector2(bw2,52),func(): macro3_confirm=false; show_macro3_map(),20)
 poi_b.add_theme_stylebox_override("normal",panel_style(Color(.35,.24,.08,.96)))
 var panel=Panel.new(); panel.position=Vector2(0,vs.y-150); panel.size=Vector2(vs.x,150); panel.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.78))); overlay.add_child(panel)
 overlay_button("Oggetti",Vector2(vs.x-176,100),Vector2(160,64),func(): item_panel_open=true; estus_menu_open=false; show_macro3_map(),23)
 estus_button(Vector2(vs.x-246,172),Vector2(230,60),show_macro3_map,21)
 party_button(Vector2(vs.x-246,240),Vector2(230,60),show_macro3_map,21)
 overlay_button("← Macroarea 2",Vector2(16,100),Vector2(250,68),show_macro2_map,23)
 var desc="Unico POI della Macroarea 3. Dungeon verticale di 20 piani: élite ai piani 5, 10 e 15, Aurelian, il Papa al piano 20 · HP 165 x4 barre vita (rinasce 3 volte a HP pieni) · ATK 38 · consigliato Account Lv 8-9, boss al Lv 9. Ricompensa finale 1000 oro · 25 Schegge · dadi unici solo da lui. Piani liberati: %d/20."%aurelian_cleared_upto()
 if state.get("macro3_cleared",false): desc="✓ Completato. "+desc
 overlay_label("Giga Castello di Aurelian\n"+(map_item_message if map_item_message!="" else desc),Vector2(20,vs.y-142),Vector2(vs.x-40,66),20)
 var bw=minf(360,(vs.x-48)/2); var bx=(vs.x-(bw*2+12))/2
 overlay_button("Entra nel Giga Castello · 20 piani" if not state.get("macro3_cleared",false) else "Giga Castello ✓ — rientra (20 piani)",Vector2(bx,vs.y-72),Vector2(bw,58),func(): macro3_node="castello"; macro3_confirm=true; show_macro3_map(),19)
 overlay_button("Portale / Veyrath",Vector2(bx+bw+12,vs.y-72),Vector2(bw,58),func(): macro3_node="portale"; macro3_confirm=true; show_macro3_map(),21)
 if macro3_confirm:
  var dim=Panel.new(); dim.size=vs; dim.mouse_filter=Control.MOUSE_FILTER_STOP; dim.add_theme_stylebox_override("panel",panel_style(Color(0,0,0,.62))); overlay.add_child(dim)
  var dw=minf(640,vs.x-48); var dh=280.0; var dp=Vector2((vs.x-dw)/2,(vs.y-dh)/2)
  var dlg=Panel.new(); dlg.position=dp; dlg.size=Vector2(dw,dh); dlg.mouse_filter=Control.MOUSE_FILTER_STOP; dlg.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.97))); overlay.add_child(dlg)
  var txt="Sei sicuro di voler tornare a Veyrath?\nEstrazione: assicuri %d oro · %d Schegge."%[expedition_state().unsecured_gold,expedition_state().unsecured_shards] if macro3_node=="portale" else "Il castello continua, sei sicuro di volerti addentrare?"
  overlay_label(txt,dp+Vector2(24,24),Vector2(dw-48,118),26)
  var bw3=(dw-72)/2
  overlay_button("Sì",dp+Vector2(24,dh-104),Vector2(bw3,72),func():
   macro3_confirm=false
   if macro3_node=="portale": confirm_return_veyrath()
   else: aurelian_selected=mini(aurelian_cleared_upto()+1,20); show_aurelian_castle(),28)
  overlay_button("No",dp+Vector2(48+bw3,dh-104),Vector2(bw3,72),func(): macro3_confirm=false; show_macro3_map(),28)
 if item_panel_open and not macro3_confirm: show_item_panel("map3")
 if estus_menu_open and not macro3_confirm: show_estus_menu()
func show_aurelian_castle():
 screen="aurelian_castle"; begin_overlay("res://assets/backgrounds/lordran_macro3.jpg",.35); play_music("lordran")
 var vs=get_viewport_rect().size; var cleared=aurelian_cleared_upto()
 aurelian_selected=clampi(aurelian_selected,1,20)
 overlay_label("Giga Castello di Aurelian — 20 piani",Vector2(0,4),Vector2(vs.x,52),36)
 overlay_label("Sali piano dopo piano · progresso nella run (%d/20)"%cleared,Vector2(16,56),Vector2(vs.x-32,36),19)
 party_button(Vector2(vs.x-246,92),Vector2(230,52),show_aurelian_castle,20)
 var top=104.0; var bottom=vs.y-196.0; var cols=4 if vs.x<700 else 5; var rows=int(ceil(20.0/cols))
 var bw=(vs.x-32-(cols-1)*10)/cols; var bh=minf(86.0,(bottom-top-(rows-1)*10)/rows)
 for i in 20:
  var f=20-i; var col=i%cols; var row=i/cols
  var locked=f>cleared+1; var done=f<=cleared
  var label=("✓ " if done else "🔒 " if locked else "")+"Piano %d"%f
  var b=overlay_button(label,Vector2(16+col*(bw+10),top+row*(bh+10)),Vector2(bw,bh),func(): aurelian_selected=f; show_aurelian_castle(),20)
  b.disabled=locked
  if f==aurelian_selected and not locked: b.add_theme_stylebox_override("normal",panel_style(Color(.35,.24,.08,.96)))
 var panel=Panel.new(); panel.position=Vector2(0,vs.y-188); panel.size=Vector2(vs.x,188); panel.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.82))); overlay.add_child(panel)
 var desc="Piano %d — %s\nIl castello continua, sei sicuro di volerti addentrare?"%[aurelian_selected,AURELIAN_FLOOR_NAMES[aurelian_selected-1]]
 if aurelian_selected<=cleared: desc="Piano %d — %s (già liberato)\nIl castello continua, sei sicuro di volerti addentrare?"%[aurelian_selected,AURELIAN_FLOOR_NAMES[aurelian_selected-1]]
 overlay_label(desc,Vector2(20,vs.y-180),Vector2(vs.x-40,92),22)
 var bw2=minf(340,(vs.x-72)/3); var bx=(vs.x-(bw2*3+24))/2
 overlay_button("Sì · Piano %d"%aurelian_selected,Vector2(bx,vs.y-76),Vector2(bw2,64),func(): start_aurelian_combat(aurelian_selected),22)
 overlay_button("No · Macroarea 3",Vector2(bx+bw2+12,vs.y-76),Vector2(bw2,64),show_macro3_map,22)
 estus_button(Vector2(bx+2*(bw2+12),vs.y-76),Vector2(bw2,64),show_aurelian_castle,20)
 if estus_menu_open: show_estus_menu()
func start_aurelian_combat(f):
 aurelian_floor=f; aurelian_selected=f; combat_round=1; victory_active=false; victory_loot=[]; combat_context="macro3"; reset_devil(); enemies=[]
 if f==20:
  boss_index=2; combat_is_miniboss=false; var b=BOSSES[2].duplicate(); b.maxhp=b.hp; b.status={}; b["aurelian"]=true; b["pose"]="idle"; enemies=[b]; play_music("boss3")
  log_lines=["Piano 20 — Aurelian, il Papa · HP 165 x4 barre vita (rinasce 3 volte) · ATK 38 · ricompensa 1000 oro · 25 Schegge · dadi unici solo da lui"]
 else:
  boss_index=-1; combat_is_miniboss=false; state.fight_alt+=1; play_music("fight1" if state.fight_alt%2==1 else "fight2")
  var patterns=[[0,1],[1,4],[3,5],[4,6],[7,6],[5,6,0],[3,4,5],[2,5,6],[4,6,7],[7,6,5],[5,6,3],[2,4,6],[7,5,6],[7,6,4],[7,6,5],[6,5,4],[7,4,6],[7,6,3],[7,6,5]]
  for idx in patterns[f-1]:
   var e=ENEMIES[idx].duplicate(); e.hp=int(e.hp*(.88+f*.004)); e.atk+=2+(f-1)/4
   if f in [5,10,15]: e.name="Elite "+e.name; e.hp=int(e.hp*1.10); e.atk+=2
   e.maxhp=e.hp; e.status={}; enemies.append(e)
  log_lines=["Giga Castello · Piano %d/20 — %s · %s · ricompensa %d oro · %d Schegge"%[f,AURELIAN_FLOOR_NAMES[f-1],aurelian_enemy_text(f),aurelian_reward(f)[0],aurelian_reward(f)[1]]]
 start_combat_relics(); roll_dice(); show_combat()

var village_building=""
const VILLAGE_BUILDINGS=[
 {"id":"fabbro","name":"Fabbro","rect":Rect2(.11,.27,.32,.36),"img":"res://assets/backgrounds/village_blacksmith_interior.jpg","desc":"La forgia del villaggio. Dettagli in definizione."},
 {"id":"casa","name":"Casa","rect":Rect2(.39,.17,.21,.25),"img":"res://assets/backgrounds/village_house_interior.jpg","desc":"Una casa del villaggio. Dettagli in definizione."},
 {"id":"casa_abbandonata","name":"Casa abbandonata","rect":Rect2(.31,.63,.18,.20),"img":"res://assets/backgrounds/village_abandoned_house_interior.jpg","desc":"Ruderi di una casa abbandonata. Dettagli in definizione."},
 {"id":"chiesa","name":"Piccola chiesa","rect":Rect2(.64,.17,.21,.36),"img":"res://assets/backgrounds/village_church_interior.jpg","desc":"La piccola chiesa del villaggio. Dettagli in definizione."}]
func show_village():
 screen="village"; village_prompt_suppress=""; begin_overlay("res://assets/backgrounds/lordran_village_ground.jpg",.10); play_music("lordran")
 preload_bgs(["res://assets/backgrounds/village_blacksmith_interior.jpg","res://assets/backgrounds/village_house_interior.jpg","res://assets/backgrounds/village_abandoned_house_interior.jpg","res://assets/backgrounds/village_church_interior.jpg"])
 var vs=get_viewport_rect().size
 var iw=minf(vs.x,vs.y*4.0/3.0); var ih=iw*3.0/4.0; var rect=Rect2(Vector2((vs.x-iw)/2,(vs.y-ih)/2),Vector2(iw,ih))
 var img=TextureRect.new(); img.texture=load("res://assets/backgrounds/lordran_village.jpg"); img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; img.position=rect.position; img.size=rect.size; overlay.add_child(img)
 var top=Panel.new(); top.size=Vector2(vs.x,84); top.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.62))); overlay.add_child(top)
 overlay_label("Villaggio — Lordran, Macroarea 1",Vector2(0,4),Vector2(vs.x,48),34)
 overlay_label("Tocca un edificio",Vector2(0,50),Vector2(vs.x,30),19)
 for bld in VILLAGE_BUILDINGS:
  var id=bld.id
  city_hotspot(bld.name,rect,bld.rect,func(): village_building=id; show_village_interior())
 overlay_button("← Indietro alla mappa",Vector2((vs.x-360)/2,vs.y-78),Vector2(360,62),show_continent_map,23)
 estus_button(Vector2(vs.x-246,92),Vector2(230,60),show_village,21)
 party_button(Vector2(vs.x-246,160),Vector2(230,60),show_village,21)
 var qx=vs.x-330
 if state.get("hammer_found",false) and not state.get("garron_in_veyrath",false): ui_icon("hammer",Vector2(qx,92),Vector2(68,68)); qx-=76
 if state.get("teddy_found",false) and not state.get("teddy_returned",false): ui_icon("teddy_bear",Vector2(qx,92),Vector2(68,68))
 if estus_menu_open: show_estus_menu()
 if not bool(state.get("garron_first_dialogue_seen",false)) and not state.get("garron_in_veyrath",false): show_garron_welcome(0)
func show_village_interior():
 screen="village_interior"
 var bld=VILLAGE_BUILDINGS[0]
 for b in VILLAGE_BUILDINGS:
  if b.id==village_building: bld=b
 if bld.img!="" and ResourceLoader.exists(bld.img): begin_overlay(bld.img,.15)
 else: begin_overlay("res://assets/backgrounds/lordran_village.jpg",.55)
 play_music("lordran")
 var vs=get_viewport_rect().size; var pw=minf(700,vs.x-48); var px=(vs.x-pw)/2; var py=maxf(vs.y*.58,vs.y-300); var ph=vs.y-py-24
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.90))); overlay.add_child(panel)
 overlay_label(bld.name,Vector2(px+24,py+10),Vector2(pw-48,54),36)
 var desc=bld.desc
 if bld.id=="casa": desc="La famiglia povera vive qui. La madre ha perso il marito, ucciso dai cavalieri del Papa; il bambino è muto."
 if bld.id=="fabbro": desc="Garron Ironhand è qui, davanti alla forgia devastata. I cavalieri del Castello gli hanno preso il martello e lo hanno portato nella Caverna: senza, non può aiutarvi." if not state.get("garron_in_veyrath",false) else "Garron si è spostato a Veyrath: lo trovi al Fabbro."
 overlay_label(desc,Vector2(px+34,py+66),Vector2(pw-68,64),22)
 if bld.id=="fabbro" and state.get("hammer_found",false) and not state.get("garron_in_veyrath",false): ui_icon("hammer",Vector2(px+pw-92,py+12),Vector2(76,76))
 if bld.id=="casa" and state.get("teddy_found",false) and not state.get("teddy_returned",false): ui_icon("teddy_bear",Vector2(px+pw-92,py+12),Vector2(76,76))
 if bld.id=="casa":
  var ft=TextureRect.new(); ft.texture=load("res://assets/npc/poor_family.png"); ft.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; ft.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; ft.position=Vector2(px+24,py-390); ft.size=Vector2(260,390); ft.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(ft)
  overlay_button("Parla con la famiglia",Vector2(px+(pw-440)/2,py+ph-164),Vector2(440,64),show_family_talk,24)
 if bld.id=="fabbro" and not state.get("garron_in_veyrath",false):
  garron_sprite(Vector2(px+24,py-360),Vector2(240,360))
  overlay_button("Parla con Garron Ironhand",Vector2(px+(pw-440)/2,py+ph-164),Vector2(440,64),show_garron_talk,24)
 overlay_button("← Indietro al Villaggio",Vector2(px+(pw-360)/2,py+ph-84),Vector2(360,64),show_village,23)
 estus_button(Vector2(px+pw-260,py-66),Vector2(244,56),show_village_interior,20)
 party_button(Vector2(px+pw-516,py-66),Vector2(244,56),show_village_interior,20)
 if estus_menu_open: show_estus_menu()
 if bld.id=="casa" and state.get("garron_met",false) and not state.get("family_met",false): show_family_welcome()
 elif bld.id=="casa" and state.get("family_met",false) and not state.get("teddy_asked",false) and village_prompt_suppress!="casa": show_girl_teddy()
 elif bld.id=="casa" and state.get("teddy_asked",false) and not state.get("teddy_returned",false) and village_prompt_suppress!="casa": show_family_talk()
 elif bld.id=="fabbro" and state.get("garron_met",false) and not state.get("garron_in_veyrath",false): show_garron_talk()
func start_palude_combat():
 if account_level()<3: palude_confirm=false; show_continent_map(); return # gate: Divoratore = boss Account Lv 3, niente farm da Lv 1
 palude_confirm=false; combat_round=1; victory_active=false; victory_loot=[]; combat_context="palude"; boss_index=-1; combat_is_miniboss=true; reset_devil()
 palude_music="palude_boss"; play_music(palude_music)
 enemies=[{"name":"Rospo Gigante","hp":210,"maxhp":210,"atk":27,"mag":5,"def":18,"vel":4,"img":"palude_monster_idle.png","status":{},"palude":true,"pose":"devour","flip":true}]
 log_lines=["Rospo Gigante · combatte in solitaria · HP 210 · Corazza Naturale -35% danni fisici · Account Lv 3","Inghiotte 1 eroe a caso per 2 turni (turni 1-2), lo sputa a inizio turno 3 con -30% HP massimi; ciclo ogni 5 turni (inghiotte turni 1, 6, 11...)"]
 start_combat_relics(); process_swallow_start_round(); roll_dice(); show_combat()
func confirm_return_veyrath():
 portal_confirm=false; var got=extract_loot(); save_game(); show_town()
var cave_room=1; var cave_continue_note=false
const CAVE_ENEMIES={2:[0,0],3:[0,1],4:[1,1],5:[3,2],6:[2,1,0],7:[2]}
const CAVE_REWARDS={2:[60,1],3:[80,2],4:[100,2],5:[130,3],6:[160,4],7:[220,6]}
func cave_bg(): return "res://assets/backgrounds/cave_room%d.jpg"%[1,2,3,2,3,2,4][cave_room-1]
func cave_enemy_text():
 if cave_room==7: return "Gargouille Custode · HP 200 · ATK 22"
 var parts=[]; var hp=0; var atk=0
 for idx in CAVE_ENEMIES[cave_room]: parts.append(ENEMIES[idx].name); hp+=ENEMIES[idx].hp; atk+=ENEMIES[idx].atk
 return " + ".join(parts)+" · HP totali %d · ATK totale %d"%[hp,atk]
func show_cave():
 screen="cave"; begin_overlay("",1.0); play_music("lordran")
 var vs=get_viewport_rect().size
 var black=ColorRect.new(); black.color=Color.BLACK; black.set_anchors_preset(Control.PRESET_FULL_RECT); overlay.add_child(black)
 var avail_h=maxf(240.0,vs.y-84-238); var iw=minf(vs.x,avail_h*4.0/3.0); var ih=iw*3.0/4.0
 var img=TextureRect.new(); img.texture=load(cave_bg()); img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; img.position=Vector2((vs.x-iw)/2,84+maxf(0,(avail_h-ih)/2)); img.size=Vector2(iw,ih); overlay.add_child(img)
 var top=Panel.new(); top.size=Vector2(vs.x,84); top.add_theme_stylebox_override("panel",gold_panel(Color(0,0,0,.72))); overlay.add_child(top)
 var cleared=state.get("cave_room%d_cleared"%cave_room,false) # flag di run: la Caverna si rigioca ogni spedizione
 overlay_label("Caverna — Stanza %d/7 · %s"%[cave_room,["Prima","Seconda","Terza","Quarta","Quinta","Sesta","Ultima"][cave_room-1]],Vector2(0,4),Vector2(vs.x,48),34)
 overlay_label("Stanza sicura" if cave_room==1 else "Stanza ripulita" if cleared else "Stanza %d/7"%cave_room,Vector2(0,50),Vector2(vs.x,30),19)
 var pw=minf(700,vs.x-48); var px=(vs.x-pw)/2; var py=vs.y-238; var ph=214.0
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,ph); panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.94))); overlay.add_child(panel)
 var msg="La caverna continua, sei sicuro di volerti addentrare?"
 if cave_room==7 and cleared: msg="Stanza ripulita in questa spedizione."
 overlay_label(msg,Vector2(px+24,py+16),Vector2(pw-48,62),30)
 var bw=(pw-72)/2
 if cave_room==1:
  overlay_button("Sì",Vector2(px+24,py+ph-96),Vector2(bw,72),func(): cave_room=2; cave_continue_note=false; show_cave(),27)
  overlay_button("No",Vector2(px+48+bw,py+ph-96),Vector2(bw,72),func(): cave_continue_note=false; show_continent_map(),27)
 elif not cleared:
  overlay_button("Sì",Vector2(px+24,py+ph-96),Vector2(bw,72),start_cave_combat,27)
  overlay_button("No",Vector2(px+48+bw,py+ph-96),Vector2(bw,72),func(): cave_room-=1; show_cave(),27)
 elif cave_room<7:
  overlay_button("Sì",Vector2(px+24,py+ph-96),Vector2(bw,72),func(): cave_room+=1; cave_continue_note=false; show_cave(),27)
  overlay_button("No",Vector2(px+48+bw,py+ph-96),Vector2(bw,72),func(): cave_room=1; cave_continue_note=false; show_continent_map(),27)
 else:
  overlay_button("Indietro",Vector2(px+24,py+ph-96),Vector2(bw,72),func(): cave_room=6; show_cave(),27)
  overlay_button("Esci",Vector2(px+48+bw,py+ph-96),Vector2(bw,72),func(): cave_room=1; cave_continue_note=false; show_continent_map(),27)
 estus_button(Vector2(px+pw-260,py-66),Vector2(244,56),show_cave,20)
 party_button(Vector2(px+pw-516,py-66),Vector2(244,56),show_cave,20)
 if estus_menu_open: show_estus_menu()
func start_cave_combat():
 combat_round=1; victory_active=false; victory_loot=[]; combat_context="cave"; boss_index=-1; combat_is_miniboss=cave_room==7; reset_devil(); enemies=[]
 state.fight_alt+=1; play_music("fight1" if state.fight_alt%2==1 else "fight2")
 for idx in CAVE_ENEMIES[cave_room]:
  var e=ENEMIES[idx].duplicate()
  if cave_room==7: e.name="Gargouille Custode"; e.hp=200; e.atk=22
  e.maxhp=e.hp; e.status={}; enemies.append(e)
 log_lines=[cave_enemy_text()+" · Ricompensa %d oro · %d Schegge"%[CAVE_REWARDS[cave_room][0],CAVE_REWARDS[cave_room][1]]]
 start_combat_relics(); roll_dice(); show_combat()
# --- Castello dei Cavalieri: dungeon branching (POI persistente, percorso temporaneo) ---
var castle_node=""
const CASTLE_NODES={
 "start":{"name":"Ingresso","type":"start","icon":"◉","pos":Vector2(.50,.93),"next":["shrine1","combat1"],"desc":"Scegli la prima strada."},
 "shrine1":{"name":"Santuario","type":"shrine","icon":"","pos":Vector2(.17,.73),"next":["treasure1","combat2"],"desc":"Offerta o sacrificio."},
 "combat1":{"name":"Guardie","type":"combat","icon":"⚔","pos":Vector2(.83,.69),"next":["combat2","merchant1"],"desc":"2 nemici · ricompensa 90 oro · 2 Schegge"},
 "treasure1":{"name":"Tesoro","type":"treasure","icon":"","pos":Vector2(.14,.53),"next":["elite"],"desc":"Una cassa tra le pietre."},
 "combat2":{"name":"Cavalieri","type":"combat","icon":"⚔","pos":Vector2(.50,.56),"next":["elite","cursed1"],"desc":"3 nemici · ricompensa 130 oro · 3 Schegge"},
 "merchant1":{"name":"Tesoro","type":"treasure","icon":"","pos":Vector2(.84,.48),"next":["cursed1"],"desc":"Una cassa dimenticata dai cavalieri."},
 "elite":{"name":"Elite","type":"elite","icon":"☠","pos":Vector2(.24,.34),"next":["combat3"],"desc":"Guardiano + Inquisitore potenziati · 220 oro · 6 Schegge"},
 "cursed1":{"name":"Stanza Maledetta","type":"cursed","icon":"","pos":Vector2(.79,.29),"next":["combat3"],"desc":"Potere in cambio di sangue."},
 "combat3":{"name":"Anticamera","type":"combat","icon":"⚔","pos":Vector2(.50,.20),"next":["boss"],"desc":"3 nemici · ricompensa 170 oro · 4 Schegge"},
 "boss":{"name":"Cavaliere Campanaro","type":"boss","icon":"♜","pos":Vector2(.50,.07),"next":[],"desc":"Boss Macroarea 1 · HP 280 x2 barre vita (rinasce 1 volta a HP pieni) · ATK 34 · consigliato Account Lv 4 · ricompensa 400 oro · 10 Schegge"}}
const CASTLE_REWARDS={"combat1":[90,2],"combat2":[130,3],"elite":[220,6],"combat3":[170,4],"boss":[400,10]}
func castle_state():
 var es=expedition_state()
 if not es.has("castle") or not es.castle is Dictionary or es.castle.is_empty(): es["castle"]={"current":"start","done":["start"]}
 return es.castle
func enter_castle():
 show_castle() # boss gia' sconfitto nella run: percorso resta completato, niente farm
func castle_mark_done(id):
 var cs=castle_state(); cs.current=id
 if not cs.done.has(id): cs.done.append(id)
 save_game()
func castle_available():
 var cs=castle_state(); var out=[]
 for id in CASTLE_NODES[cs.current].next:
  if not cs.done.has(id): out.append(id)
 return out
func show_castle():
 screen="castle"; begin_overlay("",0); play_music("lordran")
 var vs=get_viewport_rect().size; var cs=castle_state(); var avail=castle_available()
 var bg=TextureRect.new(); bg.texture=load("res://assets/backgrounds/castle_map.jpg"); bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; bg.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED; bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.modulate=Color(.35,.35,.4); overlay.add_child(bg)
 var avail_h=vs.y-190; var iw=minf(vs.x,avail_h*630.0/948.0); var ih=iw*948.0/630.0
 if ih>avail_h: ih=avail_h; iw=ih*630.0/948.0
 var origin=Vector2((vs.x-iw)/2,96)
 var img=TextureRect.new(); img.texture=load("res://assets/backgrounds/castle_map.jpg"); img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; img.stretch_mode=TextureRect.STRETCH_SCALE; img.position=origin; img.size=Vector2(iw,ih); overlay.add_child(img)
 for id in CASTLE_NODES:
  for nxt in CASTLE_NODES[id].next:
   var line=Line2D.new(); line.points=PackedVector2Array([origin+CASTLE_NODES[id].pos*Vector2(iw,ih),origin+CASTLE_NODES[nxt].pos*Vector2(iw,ih)]); line.width=4; line.default_color=Color(.95,.78,.3,.9) if id==cs.current and avail.has(nxt) else Color(1,1,1,.35); overlay.add_child(line)
 var top=Panel.new(); top.size=Vector2(vs.x,92); top.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.72))); overlay.add_child(top)
 overlay_label("Castello dei Cavalieri — scegli il percorso",Vector2(0,2),Vector2(vs.x,50),33)
 overlay_label(pact_name()+" · "+loot_text(),Vector2(16,54),Vector2(vs.x-32,34),17)
 for id in CASTLE_NODES:
  var n=CASTLE_NODES[id]; var c=origin+n.pos*Vector2(iw,ih); var done=cs.done.has(id); var open=avail.has(id)
  var label=("✓ " if done else "")+(n.icon+" " if n.icon!="" else "")+n.name
  var bw=minf(190.0,vs.x*.34)
  var node_id=id
  var b=overlay_button(label,Vector2(clampf(c.x-bw/2,4,vs.x-bw-4),clampf(c.y-26,96,vs.y-150)),Vector2(bw,52),func(): castle_node=node_id; ask_advance("Il castello continua, sei sicuro di volerti addentrare?",enter_castle_node,show_castle),17)
  b.disabled=not open
  if open: b.add_theme_stylebox_override("normal",gold_panel(Color(.35,.24,.08,.96)))
  if n.type in ["shrine","treasure","cursed"]:
   var ic=TextureRect.new(); ic.texture=load("res://assets/icons/castle_%s.png"%n.type); ic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; ic.position=Vector2(c.x-34,c.y-96); ic.size=Vector2(68,68); ic.mouse_filter=Control.MOUSE_FILTER_IGNORE; ic.modulate=Color.WHITE if open or done else Color(1,1,1,.45); overlay.add_child(ic)
 var panel=Panel.new(); panel.position=Vector2(0,vs.y-96); panel.size=Vector2(vs.x,96); panel.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.82))); overlay.add_child(panel)
 overlay_label("Boss liberato ✓" if cs.done.has("boss") else "Nodi dorati = strade disponibili · "+party_text(),Vector2(16,vs.y-92),Vector2(vs.x-32,36),18)
 overlay_button("Oggetti",Vector2(vs.x-176,100),Vector2(160,64),func(): item_panel_open=true; estus_menu_open=false; show_castle(),23)
 estus_button(Vector2(vs.x-246,172),Vector2(230,60),show_castle,21)
 party_button(Vector2(vs.x-246,240),Vector2(230,60),show_castle,21)
 overlay_button("← Esci alla mappa (percorso salvato)",Vector2((vs.x-440)/2,vs.y-56),Vector2(440,50),show_continent_map,20)
 if item_panel_open: show_item_panel("castle")
 if estus_menu_open: show_estus_menu()
 draw_advance_confirm()
func enter_castle_node():
 var t=CASTLE_NODES[castle_node].type
 if t in ["combat","elite","boss"]: start_castle_combat()
 else: show_castle_event()
func castle_event_done(msg):
 castle_mark_done(castle_node); save_game(); show_castle()
func show_castle_event():
 screen="castle_event"; var n=CASTLE_NODES[castle_node]
 begin_overlay("res://assets/backgrounds/castle_map.jpg",.68); play_music("lordran")
 var vs=get_viewport_rect().size; var pw=minf(680,vs.x-40); var px=(vs.x-pw)/2; var py=vs.y*.30
 var ic=TextureRect.new(); ic.texture=load("res://assets/icons/castle_%s.png"%n.type); ic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; ic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED; ic.position=Vector2(vs.x/2-90,py-190); ic.size=Vector2(180,180); ic.mouse_filter=Control.MOUSE_FILTER_IGNORE; overlay.add_child(ic)
 var panel=Panel.new(); panel.position=Vector2(px,py); panel.size=Vector2(pw,vs.y-py-28); panel.add_theme_stylebox_override("panel",gold_panel(Color(.03,.03,.06,.94))); overlay.add_child(panel)
 overlay_label(n.name+"\n"+n.desc+"\n"+loot_text(),Vector2(px+24,py+14),Vector2(pw-48,104),25)
 var y=py+128; var bw=pw-64
 if n.type=="shrine":
  overlay_button("Offerta 50 oro → party cura 40% HP",Vector2(px+32,y),Vector2(bw,64),func():
   if spend_gold(50): heal_party(.40); castle_event_done("cura")
   else: show_castle_event(),22); y+=76
  overlay_button("Sacrificio party -10% HP → +150 oro · +4 Schegge",Vector2(px+32,y),Vector2(bw,64),func():
   for h in party: if h.hp>0: h.hp=max(1,h.hp-int(h.maxhp*.10))
   add_loot(150,4); castle_event_done("sacrificio"),22); y+=76
 elif n.type=="treasure":
  overlay_button("Prendi 120 oro · 4 Schegge (non assicurati)",Vector2(px+32,y),Vector2(bw,64),func(): add_loot(120,4); castle_event_done("tesoro"),22); y+=76
  overlay_button("Cassa sigillata: party -10% HP → +220 oro · +6 Schegge",Vector2(px+32,y),Vector2(bw,64),func():
   for h in party: if h.hp>0: h.hp=max(1,h.hp-int(h.maxhp*.10))
   add_loot(220,6); castle_event_done("sigillata"),22); y+=76
  var kb=overlay_button("Kit da Scasso x%d → cassa chiusa: +180 oro · +6 Schegge extra"%item_count("lockpick_kit"),Vector2(px+32,y),Vector2(bw,64),func():
   if consume_item("lockpick_kit"): add_loot(180,6); save_game(); castle_event_done("scasso")
   else: show_castle_event(),22); kb.disabled=item_count("lockpick_kit")<=0; y+=76
 elif n.type=="cursed":
  overlay_button("Accetta: party -15% HP → +200 oro · +5 Schegge",Vector2(px+32,y),Vector2(bw,64),func():
   for h in party: if h.hp>0: h.hp=max(1,h.hp-int(h.maxhp*.15*heal_mult()))
   add_loot(200,5); castle_event_done("maledetta"),22); y+=76
  overlay_button("Rifiuta → 60 oro non assicurato",Vector2(px+32,y),Vector2(bw,64),func(): add_loot(60,0); castle_event_done("rifiuta"),22); y+=76
 overlay_button("Lascia (nodo completato)",Vector2(px+32,y),Vector2(bw,64),func(): castle_event_done("lascia"),22)
 estus_button(Vector2(vs.x-246,16),Vector2(230,56),show_castle_event,20)
 party_button(Vector2(vs.x-246,80),Vector2(230,56),show_castle_event,20)
 if estus_menu_open: show_estus_menu()
func start_castle_combat():
 combat_round=1; victory_active=false; victory_loot=[]; combat_context="castle"; reset_devil(); enemies=[]
 if castle_node=="boss":
  boss_index=0; combat_is_miniboss=true; var b=BOSSES[0].duplicate(); b.maxhp=b.hp; b.status={}; b["campanaro"]=true; b["pose"]="idle"; enemies=[b]; play_music("boss1")
  log_lines=["Cavaliere Campanaro · HP 280 x2 barre vita (rinasce 1 volta) · ATK 34 · consigliato Account Lv 4 · ricompensa 400 oro · 10 Schegge"]
 else:
  boss_index=-1; combat_is_miniboss=castle_node=="elite"
  state.fight_alt+=1; play_music("fight1" if state.fight_alt%2==1 else "fight2")
  var picks={"combat1":[3,1],"combat2":[6,3,1],"elite":[7,6],"combat3":[7,4,2]}[castle_node]
  for idx in picks:
   var e=ENEMIES[idx].duplicate()
   e.hp=int(e.hp*.90)
   if castle_node=="elite": e.name="Elite "+e.name; e.hp=int(e.hp*1.20); e.atk+=2
   e.maxhp=e.hp; e.status={}; enemies.append(e)
  log_lines=[CASTLE_NODES[castle_node].name+" · "+CASTLE_NODES[castle_node].desc]
 start_combat_relics(); roll_dice(); show_combat()
func show_location_panel(vs,panel_h):
 var l=loc_by_id(selected_location); var route=find_route(current_location,selected_location)
 var status="Completata" if state.world.completed.has(l.id) else "Esplorata" if state.world.explored.has(l.id) else "Scoperta"
 var panel=Panel.new(); panel.position=Vector2(0,vs.y-panel_h); panel.size=Vector2(vs.x,panel_h); panel.add_theme_stylebox_override("panel",gold_panel(Color(.02,.02,.04,.62))); overlay.add_child(panel)
 overlay_label("%s · %s · Pericolo %d/5 · %s
%s"%[l.name,l.type,l.danger,status,l.desc],panel.position+Vector2(20,8),Vector2(panel.size.x-40,74),21)
 var bw=minf(430,(panel.size.x-64)/3.0); var by=panel.position.y+panel_h-82; var bx=(vs.x-(bw*3+24))/2
 if selected_location==current_location: overlay_button("Entra",Vector2(bx,by),Vector2(bw,66),enter_location,23)
 elif route.size()>1: overlay_button("Viaggia (%d tappe)"%(route.size()-1),Vector2(bx,by),Vector2(bw,66),start_travel,23)
 else: overlay_label("Non raggiungibile",Vector2(bx,by),Vector2(bw,66),21)
 overlay_button("Estrazione / Osso",Vector2(bx+bw+12,by),Vector2(bw,66),extract_world,23)
 overlay_button("Portale / Veyrath",Vector2(bx+2*(bw+12),by),Vector2(bw,66),show_town,23)

func start_travel():
 travel_route=find_route(current_location,selected_location); travel_index=0; travel_event_done=false
 if travel_route.size()>1: travel_step()
func travel_step():
 travel_index+=1
 var dest=travel_route[travel_index]; var from=loc_by_id(travel_route[travel_index-1]).pos; var to=loc_by_id(dest).pos
 var tw=create_tween(); tw.tween_property(self,"marker_pos",to,.65)
 await tw.finished
 current_location=dest; selected_location=dest
 if not travel_event_done and travel_index<travel_route.size()-1 and randf()<(.60 if has_relic("compass") else .45):
  travel_event_done=true; show_travel_event(); return
 if travel_index<travel_route.size()-1: travel_step(); return
 arrive_location()
func arrive_location():
 if not state.world.explored.has(current_location): state.world.explored.append(current_location)
 discover_around(current_location); show_continent_map()
func show_travel_event():
 clear_screen("Evento di viaggio","res://assets/backgrounds/lordran1.jpg")
 var kinds=["Imboscata","Sorgente","Tesoro nascosto","Straniero","Anomalia","Sopravvissuto"]
 var kind=kinds[randi()%kinds.size()]; state.world.events_done+=1; label(kind,34)
 if kind=="Imboscata":
  label("Nemici sul sentiero!"); button("Combatti",func(): combat_context="world_event"; start_world_combat(2,false))
 elif kind=="Sorgente":
  label("Acqua chiara tra le rovine."); button("Bevi (party cura 25% HP max)",func(): heal_party(.25); resume_travel()); button("Prosegui",resume_travel)
 elif kind=="Tesoro nascosto":
  label("Una cassa tra le rovine."); button("Apri (+90 oro non assicurato)",func(): add_loot(90,0); resume_travel())
 elif kind=="Anomalia":
  label("Il Velo sussurra: potere o dolore."); button("Accetta (+5 Schegge non assicurate, party -10% HP)",func():
   add_loot(0,5)
   for h in party: h.hp=max(1,h.hp-int(h.maxhp*.1))
   resume_travel()); button("Allontanati",resume_travel)
 else:
  label("Una figura chiede aiuto e indica una scorciatoia.")
  button("Aiuta (+40 oro non assicurato, scopri dintorni)",func(): add_loot(40,0); discover_around(current_location); resume_travel()); button("Prosegui",resume_travel)
 save_game()
func resume_travel():
 if travel_index<travel_route.size()-1: travel_step()
 else: arrive_location()
func enter_location():
 var l=loc_by_id(current_location); clear_screen(l.name,"res://assets/backgrounds/guild.webp" if l.id=="outpost" else "res://assets/backgrounds/lordran1.jpg")
 label(l.desc+"\n"+("Obiettivo completato: contenuti ripetibili ridotti." if state.world.completed.has(l.id) else "Obiettivo principale disponibile."),22)
 if l.id=="outpost":
  button("Riposa (Estus ricarica solo a Veyrath)",func(): heal_party(1); enter_location())
  button("Estrazione sicura",extract_world)
 elif l.id=="shrine":
  button("Bevi dal Fiume (cura 50%, chiave del percorso bloccato)",func():
   heal_party(.5)
   if not state.world.unlocked.has(path_key("fortress","depths")): state.world.unlocked.append(path_key("fortress","depths"))
   complete_location(l.id); save_game(); show_continent_map())
 elif l.id=="boss":
  button("Affronta il Guardiano di Cenere",func(): combat_context="world"; start_world_combat(1,true))
 else:
  button("Esplora / Combatti",func(): combat_context="world"; start_world_combat(1+l.danger/2,false))
  if l.type=="Luogo speciale": button("Interagisci (tesoro/lore +70 oro non assicurato)",func(): add_loot(70,0); complete_location(l.id); show_continent_map())
 button("Torna alla mappa",show_continent_map)
func start_world_combat(count,is_boss,is_miniboss=false):
 combat_round=1; victory_active=false; victory_loot=[]; combat_is_miniboss=is_miniboss; reset_devil()
 if combat_context=="dungeon": combat_context="world"
 enemies=[]; boss_index=0 if is_boss else -1; state.floor=5
 if is_boss:
  var b=BOSSES[0].duplicate(); b.hp=430; b.maxhp=430; b.status={}; enemies=[b]; play_music("boss1") # Guardiano di Cenere: HP invariati, barre corte solo per Campanaro/Sacerdotessa/Aurelian
 else:
  state.fight_alt+=1; play_music("fight1" if state.fight_alt%2==1 else "fight2")
  for i in count:
   var e=ENEMIES[randi()%4].duplicate(); var sc=1.0; e.hp=int(e.hp*sc); e.maxhp=e.hp; e.atk=int(e.atk*sc); e.status={}; enemies.append(e)
 start_combat_relics(); roll_dice(); show_combat()
func complete_location(id):
 if not state.world.completed.has(id):
  state.world.completed.append(id); add_loot(100,4)
  if id=="boss": state.world.boss_defeated=true
 discover_around(id); save_game()
func extract_world():
 var got=extract_loot(); save_game(); clear_screen("Estrazione riuscita",city_bg()); label("Loot assicurato: %d oro · %d Schegge. Scoperte e percorsi restano permanenti."%got); button("Veyrath",show_town)
