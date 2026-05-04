# Terraformer - Desert Top-Down 2D

Jeu 2D top-down avec génération de map désertique en pixel art.

## 🎮 Lancer le jeu

1. Ouvrir **Godot 4.5**
2. Importer `project.godot`
3. Appuyer sur **F5**

## 📁 Structure

```
terraformer/
├── assets/              ← vos tiles ici (floor1-5.png, rock1.png)
├── scenes/
│   ├── Main.tscn        ← scène principale + caméra
│   └── World.tscn       ← génération du monde
├── scripts/
│   └── world.gd         ← logique de génération
└── project.godot
```

## ⚙️ Configuration

Dans `scripts/world.gd` :
- `TILE_SIZE = 64` → taille des tiles
- `WORLD_WIDTH = 30` → largeur grille
- `WORLD_HEIGHT = 20` → hauteur grille
- `ROCK_SPAWN_CHANCE = 0.08` → densité rochers (8%)

## 🎨 Assets attendus

Placez dans `assets/` :
- `floor1.png` à `floor5.png` (variantes sol)
- `rock1.png` (rocher)

Format recommandé : PNG, 64×64 pixels (ou adaptez TILE_SIZE)
