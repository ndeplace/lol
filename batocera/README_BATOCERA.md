# Port Batocera — Chroniques de Valombre

Ce dossier contient le lanceur pour intégrer **Chroniques de Valombre** dans la section **Ports** de Batocera.

## 1. Exporter depuis Godot 4

1. Dans Godot 4 : **Projet → Exporter...**
2. Ajoutez le preset **Linux** (x86_64 pour PC/mini-PC, ou arm64 pour Raspberry Pi).
3. Exportez le binaire sous :
   - `ChroniquesDeValombre.x86_64` (PC / Steam Deck / NUC)
   - ou `ChroniquesDeValombre.arm64` (Raspberry Pi 4/5 / Odroid)

## 2. Copier sur Batocera

Placez les fichiers suivants dans `/userdata/roms/ports/` :

```
/userdata/roms/ports/
├── ChroniquesDeValombre.sh
└── chroniques_de_valombre/
    ├── ChroniquesDeValombre.x86_64
    └── ChroniquesDeValombre.pck   (si non embarqué dans le binaire)
```

Rendez les scripts exécutables (via SSH) :

```bash
chmod +x /userdata/roms/ports/ChroniquesDeValombre.sh
chmod +x /userdata/roms/ports/chroniques_de_valombre/ChroniquesDeValombre.*
```

## 3. Gestion automatique des sauvegardes

Le jeu sauvegarde automatiquement à la fin de chaque chapitre au format JSON (`save_XXX.json`, où `XXX` est le nom en 3 lettres choisi au début de la partie).

Ordre de résolution du dossier de sauvegarde :
1. Flag CLI `--save-dir=<chemin>`
2. Variable d'environnement `VALOMBRE_SAVE_DIR` (définie par `ChroniquesDeValombre.sh` sur `/userdata/saves/chroniques_de_valombre`)
3. Variable d'environnement `BATOCERA_SAVE_DIR` (sous-dossier `chroniques_de_valombre`)
4. Détection automatique de `/userdata/saves` sous Linux → `/userdata/saves/chroniques_de_valombre`
5. Mode portable (fichier `.portable` ou dossier `saves/` à côté de l'exécutable)
6. Fallback standard Godot : `user://saves`

Toutes les parties sont ainsi conservées dans `/userdata/saves/chroniques_de_valombre/` et survivent aux mises à jour de Batocera et du jeu.
