# Contexte projet — Chroniques de Valombre

## Projet & Cible
- **Jeu** : *Chroniques de Valombre* (Godot 4.8, coop locale de **1 à 4 joueurs**).
- **Contrôles cibles** : manettes **4 boutons + joystick/D-pad** (avec fallback clavier).
- **Plateforme de destination** : **Batocera** (section Ports), en plus du lancement local macOS/Linux.

## Règle de fin de chapitre & Sauvegarde automatique
- **À la fin de chaque nouveau chapitre `n`**, toujours appeler `complete_chapter(n)` dans `scripts/game.gd` (référence actuelle : ramassage du reliquaire `chapter1_castle` dans `_interact()`).
- Ce que fait `complete_chapter(n)` :
  - Met à jour `completed_chapter = maxi(completed_chapter, n)` et `current_chapter = n + 1`.
  - Sauvegarde atomiquement au format JSON (`save_<XXX>.json`, versionné) via `SaveManager` (`scripts/save_manager.gd`).
  - Rafraîchit `saved_games_cache` et déclenche le toast visuel de sauvegarde dans le HUD (`save_toast_text`, `save_toast_timer`).
- **Lors de l'ajout du Chapitre 2+** : brancher `_start_from_save(save_data)` dans `scripts/game.gd` sur `current_chapter` pour charger directement la carte/le contenu du chapitre concerné tout en conservant les classes, niveaux, améliorations et reliquaires déjà restaurés.

## Support Batocera (Sauvegardes)
- Ordre de résolution du dossier de sauvegarde dans `scripts/save_manager.gd` :
  1. Override de test (`save_manager.set_override_dir(...)`) ou flag CLI `--save-dir=<chemin>`
  2. Variables d'environnement `VALOMBRE_SAVE_DIR` ou `BATOCERA_SAVE_DIR` (sous-dossier `chroniques_de_valombre`)
  3. Détection automatique de `/userdata/saves` sous Linux → `/userdata/saves/chroniques_de_valombre`
  4. Mode portable (fichier `.portable` ou dossier `saves/` à côté de l'exécutable)
  5. Fallback Godot : `user://saves`
- Lanceur et guide de déploiement Batocera : `batocera/ChroniquesDeValombre.sh` et `batocera/README_BATOCERA.md`.

## Architecture & Conventions rapides
- **États principaux (`scripts/game.gd`)** : `title` → `new_name` (3 lettres `A-Z`/`0-9`) → `player_count` (`1..4`) → `hero_select` (cadre coloré par joueur, validation `✕` qui grise la case, blocage des classes prises) → `ready_confirm` (`PRÊT ?`) → `intro_story` (4 slides animées dans `scripts/intro_renderer.gd`) → `game` / `pause` (plus `load_game` depuis `title`).
- **Contrôles 4 boutons** :
  - `✕` (`JOY_BUTTON_A`) : valider / attaque
  - `○` (`JOY_BUTTON_B`) : retour / esquive
  - `□` (`JOY_BUTTON_X`) : spéciale
  - `△` (`JOY_BUTTON_Y`) : ulti / action secondaire (supprimer sauvegarde, passer intro)
  - Stick / D-pad : déplacement et navigation dans les menus
- **Assets** : catalogue complet dans `ASSETS_CATALOG.md`. Ne pas modifier les chapitres existants sans demande explicite.

## Banques d'assets (Tilesets, Sprites, FX & Audio pour Chapitres 3+)
- Consulter `ASSETS_CATALOG.md` (dimensions de frames, mappings déjà câblés) et toujours charger/mettre en cache les nouvelles textures via `scripts/sprite_bank.gd` (`SpriteBank`).
- **Tilesets & Décors** :
  - `assets/tiny_swords/` : `Terrain/Tileset/` (`Tilemap_color1..5.png` `64×64`, eau), `Terrain/Decorations/`, `Terrain/Resources/` (arbres, buissons, rochers, or, nuages), `Buildings/`.
  - `assets/0x72_DungeonTilesetII_v1.7/` : `frames/` (sols, murs, portes, bannières, fontaines, leviers, boutons, pics, coffres animés, caisses) et atlases donjon (`atlas_*`, `16×16` / `16×32`).
  - `assets/kenney_tinyDungeon/` : `Tilemap/` et `Tiles/` (`tile_0000..png`, tuiles `16×16` pour donjons, grottes et intérieurs).
  - `assets/Ninja Adventure - Asset Pack/Backgrounds/` :
    - `Tilesets/` : thèmes prêts pour les prochains chapitres (`TilesetDungeon.png`, `TilesetNature.png`, `TilesetTemple.png`, `TilesetDesert.png`, `TilesetVolcan.png`, `TilesetVolcano.png`, `TilesetVillageAbandoned.png`, `TilesetField.png`, `TilesetHouse.png`, `TilesetTowers.png`, `TilesetWater.png`, `Interior/`).
    - `Animated/` (drapeaux, fleurs, cascades, moulins, vagues) et `Vehicles/`.
- **Sprites (Héros, Monstres, Boss, PNJ, Animaux)** :
  - `assets/custom_heroes/{mage,assassin,druid,barbarian}/` et `assets/tiny_swords/Units/{Blue,Red,Yellow,Purple,Black} Units/`.
  - `assets/0x72_DungeonTilesetII_v1.7/frames/` : monstres et PNJ pixel-art (`16×16` / `32×36` : `goblin`, `skelet`, `chort`, `imp`, `tiny_zombie`, `orc_*`, `wogol`, `ogre`, `big_demon`, `big_zombie`, etc.).
  - `assets/Ninja Adventure - Asset Pack/Actor/` : `Boss/` (boss géants : `GiantRedSamurai`, `DragonGreen/Blue`, `DemonCyclop`, `GiantFlam`, `TenguRed/Blue`, `GiantSlime`, `GiantFrog`, `GiantBamboo`, `Squid`, etc.), `Monster/`, `Animal/`, `Character/`, `CharacterAnimated/`.
  - `assets/Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc/` (`Soldier`, `Orc`, strips `100×100`) et `assets/Tiny RPG Character Asset Pack 02 -Free Demon_A&Blood Monster_A/` (`Demon_A`, `Blood Monster_A`, strips `100×100`).
- **FX & UI** :
  - `assets/Ninja Adventure - Asset Pack/FX/` (élémentaires, magie, slash, fumée, explosions) et `Ui/Skill Icon/`.
  - `assets/tiny_swords/Particle FX/` & `UI Elements/`, et `assets/ui/` (carte du monde).
- **Audio (SFX actifs, réserve locale & musiques)** :
  - `assets/sfx/` : SFX actifs (98 `.wav` câblés dans `scripts/sound_manager.gd`, suivis par Git et exportés sur Batocera).
  - `assets/sfx_bank/` : banque locale de réserve (302 `.wav`, ignorée par Git et Godot via `.gdignore`). Pour utiliser un nouveau son dans un futur chapitre, le **déplacer** de `assets/sfx_bank/<categorie>/` vers `assets/sfx/<categorie>/` puis l'ajouter dans `SOUNDS` (`scripts/sound_manager.gd`).
  - `assets/musics/` : musiques actives en `.ogg` (`-q 7`) + sources `.mid` ; réserve audio tiers locale (non suivie) dans `assets/Ninja Adventure - Asset Pack/Audio/`.

## Performances & Batocera (règles pour Chapitre 2+)
- **Résolution de rendu** : garder `window/stretch/mode="viewport"` dans `project.godot` (`1280×720` rendu natif puis upscalé par le GPU vers le `1080p` des TV sur Raspberry Pi).
- **Batching GPU & sprites** : ne jamais appeler `draw_set_transform` par sprite (casse le batching OpenGL ES). Utiliser `SpriteBank.draw_sheet_frame()` et `SpriteBank.draw_tex()`, qui gèrent le flip horizontal via des `ImageTexture` retournées mises en cache (`_flipped_tex_cache`) avec des `Rect2` strictement positifs (ne jamais passer une largeur négative à `Rect2`, qui casse le rendu sous `gl_compatibility`).
- **Tuiles pré-calculées** : dans tout nouveau générateur de chapitre (`scripts/world_gen.gd`), appeler `_bake_tile_columns()` pour pré-calculer les rects 9-slice et falaises (`walk_tiles_by_col`, `cliff_tiles_by_col`) une seule fois au chargement — jamais de lookups de voisins dans `_draw()`. Utiliser un simple `canvas.draw_rect` pour le fond uni (pas de grille de tuiles cachées).
- **Frustum culling & ombres** : filtrer systématiquement les décors, torches, trésors, nuages, pièges, tourelles, particules, textes flottants et entités hors écran avant dessin ; pré-calculer `var screen_off: Vector2 = game._screen(Vector2.ZERO)` une fois par frame. Éviter d'intercaler `draw_circle` entre les arbres de bordure (`"is_border": true`).
- **Ordre des manettes Batocera (P1–P4)** : toujours utiliser `_get_ordered_joypads()` (et non `Input.get_connected_joypads()` directement) pour la sélection des joueurs/héros. `_load_batocera_controller_order()` lit `SDL_GAMECONTROLLERCONFIG`, applique `Input.add_joy_mapping(line, true)` et conserve l'ordre exact défini par Batocera.

## Gameplay, Combat & Progression (règles pour Chapitre 2+)
- **Courbe d'XP** : viser ~**1 niveau par chapitre** (`next_xp: 1800`, multiplicateur `×1.45` par niveau).
- **Mort / Réanimation coop & Wipe** : un joueur à terre (`downed`) doit être réanimé par un allié vivant restant dans un rayon de `68px` pendant **5 secondes** (la progression décroît à `0.6/s` sans allié). Chaque chapitre définit **2 à 3 checkpoints calmes** (`checkpoints` dans `scripts/world_gen.gd`, activés automatiquement au passage via `_check_checkpoints()`). Si tous les joueurs sont à terre, le décompte de wipe (`wipe_timer = 2.2s`) appelle `_respawn_at_checkpoint()`, qui réanime le groupe au dernier checkpoint atteint (sans sauvegarder sur disque ; la sauvegarde JSON reste strictement à `complete_chapter(n)`), ou relance le début du chapitre (`_restart_chapter(false)`) si aucun checkpoint n'a encore été atteint.
- **Dialogues & Panneaux** : réserver les dialogues plein écran bloquants à l'**histoire principale** et au **tutoriel de départ**. Les événements mineurs utilisent `"silent_toast": true` (toast HUD / bulle PNJ). Les indices tactiques passent par les panneaux interactifs `zone_signs` (`title` + `detail: Array[String]`, lus avec `✕` / RB à proximité).
- **Sélection de chapitres en fin de chapitre** : après `complete_chapter(n)`, un **portail de sortie lumineux** (`_open_chapter_exit_portal()`) s'ouvre devant le château. Entrer dans le portail déclenche l'animation de victoire (`state = "chapter_clear"`), puis ouvre la **carte du monde 7 chapitres** (`state = "chapter_select"`, rendue par `scripts/chapter_map_renderer.gd`) avec déplacement animé de l'équipe sur le parcours (`1: Forêt → 2: Château → 3: Donjon → 4: Jungle → 5: Désert → 6: Enfer/Lave → 7: Plaines/Village`). `_restart_chapter()` efface la clé du boss courant de `cleared_dungeons` pour que le boss réapparaisse toujours en rejouant un chapitre. Pour activer le Chapitre `k`, passer `playable: true` dans `CHAPTERS` et brancher `_launch_chapter(k)` / `_start_from_save()`.
- **Mécaniques de combat monstres & effets réutilisables** :
  - `hazard_zones` télégraphiées : `fire_bomb` (brûlure + recul), `rock_slam` (secousse + étourdissement), `frost_nova` (ralentissement).
  - `poison_pools` : flaques persistantes DoT + poison (`_spawn_poison_pool()`).
  - `enemy_charges` : couloir de charge télégraphié avec étourdissement à l'impact (`_spawn_enemy_charge()`).
  - `enemy_projectiles` : `chain_orb` (se propage entre joueurs proches, jusqu'à 3 rebonds dans `175px`), `venom_spit` (flaque de poison à l'impact), `frost_bolt` (ralentissement).
  - `heavy_walker` / `boss` : tremblements de caméra, vibration et `dust_stomp` à chaque pas lourd.
  - `stun_time` joueur : bloque déplacements/actions (purgé par `Lumiere` / `Sanctuaire` du Prêtre).
  - Mines explosives de l'Ingénieur (`traps` avec `detect_radius` / `blast_radius`, brûlure + étourdissement + recul + `explosion2`).
  - Nouveaux FX `SpriteBank` (déjà en cache `_sheet_cache`) : `rock_spike`, `plant`, `flam`, `explosion_sm`, `claw_double`, `slash_circular`, `slash_arc`, `circle_orange`, `spark`, `smoke_ring`, `dust2`, `explosion2`.
- **Musiques de fond douces (`SoundManager` + `_desired_music_track()`)** : 3 thèmes avec crossfade dans `assets/musics/` (`village` = `animal_village.ogg`, `overworld` = `overworld.ogg` + `overworld_2.ogg` en alternance, `dungeon` = `dungeon_1.ogg`). Routage automatique : menus / carte du monde / villages (`is_inside_town()`) / départ calme Ch.1 → `village` ; chapitres intérieurs Ch.2–3 (Château, Donjon), grottes et cour du château Ch.1 → `dungeon` ; zones extérieures → `overworld`. Attenuation auto (`set_music_ducked(true)`) pendant pause, level-up, dialogues bloquants, jingles et victoire.

## Vérification (tests headless Godot)
Après toute modification de logique ou d'interface, lancer :
```bash
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/role_mechanics_test.gd
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s res://tests/menu_and_save_test.gd
```
