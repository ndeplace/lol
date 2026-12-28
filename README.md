# Chroniques de Valombre

Prototype Godot 4 d'un jeu d'aventure medieval fantastique en coopération locale.

## Présentation

Le prototype propose un lobby local, puis une exploration coopérative de 1 à 4 joueurs sur une grande carte. La caméra reste partagée et le groupe reste à l'écran. Les héros affrontent des gobelins, des squelettes et des loups, gagnent de l'expérience, montent en niveau et peuvent obtenir une amélioration au choix. L'entrée du donjon déclenche l'apparition d'un gardien : l'Ogre de Valombre. Vaincre ce boss et ramasser son reliquaire termine l'objectif du prototype.

L'expérience des ennemis normaux est attribuée selon la menace accumulée envers l'ennemi ; l'expérience du boss est répartie entre les joueurs. À chaque niveau, les PV maximum augmentent automatiquement de 16. Le choix de maîtrise augmente de 20 % la puissance de l'action spéciale ; le choix de vitalité augmente les PV maximum de 20 % et rend 35 PV. Les choix restent facultatifs pendant le combat : ils ne bloquent pas les attaques.

Le jeu dessine ses personnages, décorations, ennemis et interfaces directement avec Godot : aucune ressource graphique externe n'est nécessaire.

## Lancement

Ouvrez ce dossier comme projet dans Godot 4, puis lancez `main.tscn` avec F6 ou lancez le projet avec F5.

## Choix des héros

Dans le lobby, jusqu'à quatre héros peuvent rejoindre la partie. Les neuf classes sont disponibles :

| Touche / numéro | Classe | Rôle et capacité prévue ou en cours |
|---|---|---|
| `1` | Archer | DPS physique à distance ; pluie de flèches autour du héros |
| `2` | Mage | DPS magique à distance ; nova arcanique offensive |
| `3` | Assassin | DPS physique de mêlée ; dégâts élevés sur une cible |
| `4` | Prêtre | Healer ; ressource, soigne automatiquement l'allié le plus en danger, HoT, bouclier et dispel |
| `5` | Ingénieur | Support à distance ; tourelle et piège de contrôle |
| `6` | Druide | Support ; vigueur des alliés et racines pour contrôler les ennemis |
| `7` | Guerrier | Tank ; armure, menace élevée, taunt et garde de groupe |
| `8` | Paladin | Tank/healer ; taunt, garde, soins aux alliés et bouclier |
| `9` | Barbare | Tank/robustesse ; rage augmentant les dégâts temporaires |

Les tanks disposent d'une armure réduisant les dégâts reçus, d'une menace renforcée et de techniques de provocation. Leur placement au centre du groupe permet de maintenir les ennemis proches d'eux, tout en laissant les DPS à distance et les soigneurs en retrait.

## Sélection des actions

Chaque héros commence sur `Attaque`. Les boutons d'épaule gauche/droite (LB/RB) ou les touches `A`/`D` font défiler ses actions ; le bouton du bas (`✕` sur PlayStation, `A` sur Xbox) ou `Espace` les exécute. Maintenir l'action permet d'attaquer en boucle ou de garder la posture de blocage. L'action sélectionnée et son temps de recharge sont visibles dans l'interface.

| Classe | Actions disponibles |
|---|---|
| Archer | Attaque, Volée |
| Mage | Attaque, Nova |
| Assassin | Attaque, Frappe fatale |
| Prêtre | Attaque, Soin sacré (soigne l'allié le plus en danger, applique un soin continu, un bouclier et dissipe les effets négatifs) |
| Ingénieur | Attaque, Tourelle piégée |
| Druide | Attaque, Racines et vigueur |
| Guerrier | Attaque, Bloquer (maintenir pour réduire les dégâts et attirer les ennemis), Provocation |
| Paladin | Attaque, Bloquer, Cri sacré |
| Barbare | Attaque, Rage, Bloquer |

## Commandes

### Clavier

| Action | Commande |
|---|---|
| Choisir une classe dans le lobby | `1` à `9` |
| Lancer la partie / interagir avec le butin | `Entrée` |
| Se déplacer | Flèches directionnelles |
| Action sélectionnée (attaquer, bloquer, soin ou sort) | Maintenir `Espace` ou `J` |
| Action précédente / suivante | `A` / `D` |
| Esquiver | `Maj` |
| Potion de soin | `H` |
| Niveau : maîtrise / vitalité | `1` / `2` |

### Manette

| Action | Commande |
|---|---|
| Choisir une classe dans le lobby | D-pad gauche / droite |
| Rejoindre dans le lobby | Bouton du bas (`✕` PlayStation / `A` Xbox) |
| Interagir en jeu | Bouton gauche (`□` PlayStation / `X` Xbox) |
| Lancer la partie | `Start` |
| Se déplacer | Stick gauche ou D-pad |
| Action sélectionnée (attaquer, bloquer, soin ou sort) | Maintenir le bouton du bas (`✕` PlayStation / `A` Xbox) |
| Action précédente / suivante | `LB` / `RB` |
| Interagir | Bouton gauche (`□` PlayStation / `X` Xbox) |
| Esquiver | Bouton droit (`○` PlayStation / `B` Xbox) |
| Potion de soin | Bouton haut (`△` PlayStation / `Y` Xbox) |
| Niveau : maîtrise / vitalité | Bouton du bas (`✕` / `A`) / bouton droit (`○` / `B`) |

Le Mage et l'Assassin sont avant tout des classes de dégâts. Le contrôle est surtout assuré par le Prêtre, l'Ingénieur et le Druide. Le jeu utilise des animations dessinées en code pour les attaques, les capacités, l'esquive et le blocage.
