# Catalogue des Assets — Chroniques de Valombre

Référence rapide de tous les packs présents dans `assets/` pour les prochaines sessions de développement.

---

## 1. Tiny Swords (`res://assets/tiny_swords/`)
- **Usage principal** : héros, bâtiments, terrains 9-slice, arbres/buissons/rochers, ressources, moutons, canard, interfaces.
- **Terrains** (`Terrain/Tileset/Tilemap_color1..5.png`, `576×384`, tuiles `64×64`) :
  - `color1` : herbe verte (Clairière, chemins faciles)
  - `color2` : herbe chaude/dorée (Village de Valombre, Cour du Château)
  - `color3` : herbe automnale/hauts plateaux (raccourcis nord difficiles)
  - `color4` : variante alternative
  - `color5` : vert-gris foncé / montagnes (fond de sous-bois & falaises)
  - **Disposition interne** :
    - Bloc gauche (`cols 0..2`, `rows 0..2`) : sol plat 9-slice
    - Bloc droit (`cols 5..7`, `rows 0..2`) : plateau rocheux surélevé (`col 5` gauche, `col 6` centre, `col 7` droite)
    - `row 3` (`y = 192`) : bord herbeux de falaise
    - `row 4` (`y = 256`) : **mur rocheux vertical de falaise**
- **Eau** : `Water Background color.png` (`64×64`), `Water Foam.png` (`192×192`, 16 frames), `Water Rocks_01..04.png` (`64×64`, 16 frames).
- **Nature & ressources** :
  - `Trees/Tree1..2.png` (`192×256`, 8 frames), `Tree3..4.png` (`192×192`, 8 frames), `Stump 1..4.png` (`192×256`)
  - `Bushes/Bushe1..4.png` (`128×128`, 8 frames), `Rocks/Rock1..4.png` (`64×64`)
  - `Gold/Gold Stones/Gold Stone 1..6.png` (`128×128`)
  - `Meat/Sheep/Sheep_Idle/Move/Grass.png` (`128×128`), `Rubber Duck/Rubber duck.png`
  - `Clouds/Clouds_01..08.png` (`576×256`)
- **Unités** (`Units/{Blue,Red,Yellow,Purple,Black} Units/`) :
  - `Warrior`, `Archer`, `Monk`, `Pawn` (`192×192` par frame) ; `Lancer` (`320×320` par frame)
- **Bâtiments** : `House1..3`, `Archery`, `Barracks`, `Monastery`, `Tower`, `Castle`.
- **FX** : `Fire_01.png` (`64×64`, 8 frames), `Dust_01.png` (`64×64`, 8 frames), `Explosion_01.png` (`192×192`, 8 frames), `Heal_Effect.png` (`192×192`, 11 frames).
- **UI** : `UI Elements/Papers/SpecialPaper.png` (`320×320`), `UI Elements/Human Avatars/Avatars_01..12.png` (`256×256`).

---

## 2. 0x72 DungeonTileset II v1.7 (`res://assets/0x72_DungeonTilesetII_v1.7/`)
- **Usage principal** : monstres variés pixel-art (`16×16` ou `32×36`), coffres animés, futurs donjons/grottes (Niveau -1).
- **Frames individuelles** (`frames/<prefix>_<idle|run>_anim_f0..3.png`) — **pas** d'animation `_attack_anim` (on réutilise `idle` avec lunge).
  - Monstres `16×16` / `16×23` : `goblin`, `skelet`, `chort`, `imp`, `tiny_zombie`, `orc_shaman`, `orc_warrior`, `masked_orc`, `wogol`, `pumpkin_dude`, `doc`
  - Grands monstres `32×36` : `ogre`, `big_demon`, `big_zombie`
  - Héros / PNJ : `knight_m/f`, `wizzard_m/f`, `elf_m/f`, `dwarf_m/f`, `lizard_m/f`, `angel`
- **Objets & Donjon** : `chest_full_open_anim_f0..2.png`, `chest_empty_open_anim_f0..2.png`, `chest_mimic_open_anim_f0..2.png`, `coin_anim_f0..3.png`, `flask_*`, `doors_*`, `floor_spikes_anim_f0..3.png`, `atlas_floor-16x16.png`, `atlas_walls_high-16x32.png`, `atlas_walls_low-16x16.png`.

---

## 3. Ninja Adventure - Asset Pack (`res://assets/Ninja Adventure - Asset Pack/`)
- **Usage principal** : boss géants, animaux de village, FX élémentaires/magiques, intérieurs et animations d'environnement.
- **Boss** (`Actor/Boss/`) : `GiantRedSamurai` (`Idle.png`, `Walk.png`, `576×48` → `48×48`, 12 frames), `GiantBlueSamurai`, `DragonGreen`, `DragonBlue`, `DemonCyclop`, `DemonCyclop2`, `GiantSlime`, `GiantSlime2`, `GiantFrog`, `GiantFrog2`, `GiantBamboo`, `GiantFlam`, `GiantRacoon`, `GiantSpirit`, `SquidGreen/Red`, `TenguBlue/Red`.
- **Monstres** (`Actor/Monster/`) : `Slime`, `Slime2..4`, `Beast`, `Beast2`, `BlueBat`, `YellowsBat`, `SpiderRed`, `SpiderYellow`, `Dragon`, `Snake`, `Skull`, `Cyclope`, `Eye`, `Flam`, `Mushroom`, `TRex`, `Octopus`, etc.
- **Animaux** (`Actor/Animal/`) : `Cat` (+ variantes), `Dog` (+ variantes), `Chicken`, `Pig`, `Cow`, `Donkey`, `Horse`, `Frog`, `Lion`, `Monkey`, `Parrot`, `Racoon`, `WildBoar`, etc. (`SpriteSheet.png` `32×16` → `16×16`, 2 frames).
- **FX** (`FX/`) :
  - `Elemental/Thunder/SpriteSheet.png` (`160×28` → `20×28`, 8 frames)
  - `Elemental/Ice/SpriteSheet.png` (`320×32` → `32×32`, 10 frames)
  - `Elemental/{Flam,Plant,Rock,RockSpike,Water,WaterPillar}`
  - `Magic/Circle/SpriteSheetSpark.png` (`192×32` → `32×32`, 6 frames), `Magic/{Aura,Boost,Shield,Spark,Spirit}`
  - `Slash`, `Smoke`, `Explosion`, `Attack`, `Particle`, `Projectile`
- **Décors animés & intérieurs** (`Backgrounds/`) : drapeaux (`Flag/`), fleurs (`Flower/`), moulins (`WaterMill/`, `MillPropeller/`), cascades (`Waterfall/`), vagues (`Water Ripples/`), meubles & sols d'intérieur (`Tilesets/Interior/`).

---

## 4. Kenney Tiny Dungeon (`res://assets/kenney_tinyDungeon/`)
- **Usage prévu** : futurs donjons/grottes souterraines (Niveau -1) et intérieurs de maisons.
- **Contenu** : `Tilemap/tilemap.png`, `Tilemap/tilemap_packed.png`, `Tiles/` (tuiles `16×16` individuelles).

---

## 5. Tiny RPG Character Asset Pack 01 v2.0 - Free Soldier&Orc
Chemin : `res://assets/Tiny RPG Character Asset Pack 01 v2.0 -Free Soldier&Orc/`
- **Format** : strips horizontaux, frames **`100×100`** (personnage centré avec marge transparente autour → afficher avec `dest` autour de `210–240 px`).
- **Dossiers** : `Characters(100x100 split)/<Name>/<Name>/` (existe aussi en version `with shadows` + `Aseprite file/`).
- **Soldier** (`Soldier_<Anim>.png`) :
  - `Idle` (`600×100`, 6 frames), `Walk`, `Attack01`, `Attack02`, `Attack03`, `Hurt`, `Death`
- **Orc** (`Orc_<Anim>.png`) :
  - `Idle` (`600×100`, 6 frames), `Walk` (`800×100`, 8 frames), `Attack01` (`600×100`, 6 frames), `Attack02`, `Hurt`, `Death`
- **Projectile** : `Arrow(Projectile)/`.

---

## 6. Tiny RPG Character Asset Pack 02 - Free Demon_A&Blood Monster_A
Chemin : `res://assets/Tiny RPG Character Asset Pack 02 -Free Demon_A&Blood Monster_A/`
- **Format** : strips horizontaux, frames **`100×100`** (marge transparente autour → `dest` autour de `225–240 px`).
- **Dossiers** : `Characters(100x100 split)/<Name>/<Name>/` (existe aussi `with shadows` + `Aseprite file/`).
- **Demon_A** (`Demon_A_<Anim>.png`) :
  - `Idle` (`600×100`, 6 frames), `Walk`, `Attack01` (`700×100`, 7 frames), `Attack02`, `Hurt`, `Death`
- **Blood Monster_A** (`Blood Monster_A_<Anim>.png`) :
  - `Idle` (`600×100`, 6 frames), `Walk`, `Attack01` (`800×100`, 8 frames), `Attack02`, `Hurt`, `Death`

---

## Tableau de correspondance actuellement câblé en jeu

| Rôle en jeu | Pack | Sprite / Ressource |
|---|---|---|
| Héros (9 classes) | Tiny Swords | `Units/{Blue,Red,Yellow,Purple}/*` |
| Garde Yvon (PNJ `variant=1`) | Tiny RPG 01 | `Soldier` (`Idle/Walk/Attack01`) |
| Autres PNJ (`variant=0, 2`) | Tiny Swords | `Monk` / `Warrior` / `Pawn` |
| Gobelin / Gobelin furtif | 0x72 | `goblin` (`idle/run`) |
| Squelette | 0x72 | `skelet` (`idle/run`) |
| Mage sombre | 0x72 | `orc_shaman` (`idle/run`) |
| Golem Ogre / Golem ancien | 0x72 | `ogre` (`idle/run`) |
| Orc guerrier | Tiny RPG 01 | `Orc` (`Idle/Walk/Attack01`) |
| Demon rapide (`loup`) | Tiny RPG 02 | `Demon_A` (`Idle/Walk/Attack01`) |
| Monstre de sang (`blood_monster`) | Tiny RPG 02 | `Blood Monster_A` (`Idle/Walk/Attack01`) |
| Archer brigand | Tiny Swords | Black `Archer` |
| Chevalier noir | Tiny Swords | Black `Lancer` |
| Boss (*Capitaine Noir*) | Ninja Adventure | `GiantRedSamurai` (`Idle/Walk`) |
| Moutons / Canards | Tiny Swords | `Sheep_*` / `Rubber duck.png` |
| Chats / Chiens (Valombre) | Ninja Adventure | `Animal/Cat`, `Animal/Dog` |
| Coffre reliquaire | 0x72 | `chest_full_open_anim_f0..2` |
| FX Foudre / Glace / Cercle | Ninja Adventure | `FX/Elemental/{Thunder,Ice}`, `FX/Magic/Circle` |
| FX Feu / Explosion / Poussière / Soin | Tiny Swords | `Particle FX/*`, `Heal_Effect.png` |
| Sols, falaises, arbres, bâtiments | Tiny Swords | `Tilemap_color1..3,5.png`, `Trees/`, `Buildings/` |
| Non encore exploités | Kenney Tiny Dungeon, 0x72 atlases, Ninja Interior/Bosses | Prêts pour **Niveau -1 (grottes/donjons)** & **Chapitre 2+** |

---

## 7. Effets sonores (`res://assets/sfx/`)

Les **400 fichiers `.wav`** du pack d'origine (`400 Sounds Pack`, supprimé après migration) ont été réorganisés en dossiers `snake_case` sans espaces par rôle gameplay.
Pour alléger le dépôt Git et l'export Batocera sans perdre de sons pour les futurs chapitres :
- **`assets/sfx/`** contient uniquement les **98 SFX actifs** référencés par `scripts/sound_manager.gd` (suivis par Git et importés par Godot).
- **`assets/sfx_bank/`** conserve en local les **302 SFX de réserve** (avec `.gdignore`, ignorés par Git et exclus de l'export Batocera). Pour activer un son dans un futur chapitre, le déplacer vers `assets/sfx/` en gardant le sous-dossier.

Catégories d'origine :

- `assets/sfx/ui/` (36 fichiers) : navigation, validation, annulation, clics, pop, pause, verrouillage héros.
- `assets/sfx/weapons/` (19 fichiers) : épées, arcs (`elastic_twang`), whooshs, impacts lourds, tirs étouffés, améliorations d'arme.
- `assets/sfx/combat/` (19 fichiers) : coups (`punch*`), os brisés (`bone_snap`), splats/slime (`splat_*`, `squelching_*`), croquements (`crunch*`), `hurt`, `swipe`, `retro_punch`.
- `assets/sfx/magic/` (43 fichiers) : explosions (`explosion_*`), feu (`fire_lighting`), glace (`ice_in_water`), furtif (`ghost`), aura/boost (`power_up*`, `grow_big`), statuts (`undesired_effect`), foudre (`wobble`), sons Match Three.
- `assets/sfx/footsteps/` (33 fichiers) : sous-dossiers `grass/`, `gravel/`, `stone/`, `wood/`, `snow/`, `indoor/`.
- `assets/sfx/jingles/` (111 fichiers) : `horror_sting.wav`, `brass/`, `harpsichord/`, `vibraphone/`, `other/`.
- `assets/sfx/items/` (30 fichiers) : `drink_slurp`, `heart_collect`, `gem_collect`, `book_open`, `page_turn`, pièces, clochettes, balai.
- `assets/sfx/environment/` (20 fichiers) : portes, serrures, eau, vent, horloge.
- `assets/sfx/materials/` (33 fichiers) : métal, verre, pierre, bois, papier, céramique.
- `assets/sfx/machines/` (7 fichiers) : hydraulique, perceuse, portes industrielles.
- `assets/sfx/voices/` (18 fichiers) : cris/voix humaines et applaudissements.
- `assets/sfx/misc/` (31 fichiers) : effets divers + `board/` (cartes, dés, jetons).

### Gestionnaire audio (`scripts/sound_manager.gd`)
- Instancié dans `game.gd` (`sfx = SoundManager.new()`), avec un **pool fixe de 20 `AudioStreamPlayer`** (zéro allocation dynamique en combat coop 4 joueurs sur Batocera/Raspberry Pi) et un **`JinglePlayer` dédié** pour éviter que les fanfares soient coupées par le combat.
- Cache paresseux `_stream_cache` (`ResourceLoader.exists` + `load`, fallback `AudioStreamWAV.load_from_file`).
- Anti-spam par ID via `cooldown`, anti-répétition des variantes et légère variation de pitch.

### Correspondances principales animations → sons

| Catégorie | Événement en jeu | IDs `SoundManager` |
|---|---|---|
| Menus & narration | Navigation, valider, retour, erreur, suppression, verrouillage héros, pause, intro, dialogues, ciblage | `ui_move`, `ui_confirm`, `ui_back`, `ui_error`, `ui_delete`, `hero_lock`, `pause_open`, `pause_close`, `intro_page`, `intro_raid`, `story_open`, `story_next`, `target_lock` |
| Déplacements | Pas par biome, esquive, pas lourd de boss/golem | `footstep_grass`, `footstep_gravel`, `footstep_stone`, `footstep_wood`, `dash`, `heavy_stomp` |
| Attaques (9 classes) | Archer, Mage, Assassin, Prêtre, Ingénieur, Druide, Guerrier, Paladin, Barbare, critique furtif | `attack_bow`, `attack_magic`, `attack_dagger`, `attack_holy`, `attack_engineer`, `attack_nature`, `attack_sword`, `attack_paladin`, `attack_axe`, `crit_hit` |
| Spéciales (9 classes) | Perforante, Boule de feu, Entaille, Lumière, Mine, Ronces, Bouclier, Jugement, Tourbillon | `skill_pierce_arrow`, `skill_fireball_cast`, `skill_bleed_slash`, `skill_heal`, `skill_mine_drop`, `skill_vines`, `skill_shield_bash`, `skill_judgement`, `skill_whirlwind` |
| Ultis (9 classes) | Salve, Nova, Disparition, Sanctuaire, Méga-Tourelle, Fureur, Bastion, Égide, Rage | `ulti_arrow_cone`, `ulti_arcane_nova`, `ulti_stealth`, `ulti_sanctuary`, `ulti_turret_deploy`, `ulti_forest_fury`, `ulti_bastion`, `ulti_aegis`, `ulti_berserk` |
| Combat & ennemis | Impacts (normal/os/slime/armure), mort, aggro, attaques, charge, explosions, séisme, gel, chaîne d'éclairs, poison, tourelle, caisses | `enemy_hit*`, `enemy_death`, `enemy_aggro`, `enemy_attack_*`, `enemy_charge`, `explosion_*`, `rock_slam`, `rock_rumble`, `frost_nova`, `frost_hit`, `chain_lightning`, `poison_splat`, `turret_shot`, `crate_hit`, `crate_break` |
| Joueurs & objets | Dégâts, blocage, statuts, KO, réanimation, potion, soin continu | `player_hurt`, `player_block`, `status_poison`, `status_burn`, `status_stun`, `player_downed`, `player_revive`, `potion_drink`, `heal_tick` |
| Progression & jingles | Niveau supérieur, amélioration, reliquaire, début/fin chapitre, mort boss, wipe, alertes, événement, grotte | `level_up`, `upgrade_pick`, `reliquary_pickup`, `chapter_start`, `chapter_complete`, `boss_death`, `party_wipe`, `alert_boss`, `alert_horde`, `event_clear`, `village_heal`, `cave_enter` |
