# Guide : Système de Sol à 5 Tiles

## ✅ Système implémenté

Votre map utilise maintenant **5 tiles de sol** avec une répartition naturelle et organique.

### Répartition actuelle (configurable)

- **floor1** : 75% - Tile principale dominante
- **floor2** : 10% - Variante principale
- **floor3** : 7% - Variante secondaire
- **floor4** : 5% - Accent subtil
- **floor5** : 3% - Variante rare

---

## 🎨 Logique de génération

### Système multi-couches de bruit

Le sol utilise **4 couches de bruit** à différentes échelles pour créer des zones organiques :

#### 1. **Bruit ultra-large** (40% d'influence)
- Échelle : `/10.0`
- Effet : Grandes zones cohérentes, cohésion globale
- Crée des nappes larges de sol similaire

#### 2. **Bruit large** (30% d'influence)
- Échelle : `/5.0`
- Effet : Zones moyennes
- Définit des patches de taille intermédiaire

#### 3. **Bruit moyen** (20% d'influence)
- Échelle : `×1.5`
- Effet : Petites nappes locales
- Ajoute de la variation à échelle réduite

#### 4. **Bruit fin** (10% d'influence)
- Échelle : `×8.0`
- Effet : Tiles isolées, détails
- Casse les patterns, ajoute du "bruit" naturel

### Combinaison

```gdscript
combined = (ultra_noise * 0.40) + (large_noise * 0.30) + 
           (medium_noise * 0.20) + (fine_noise * 0.10)
```

**Résultat** : Une valeur entre 0.0 et 1.0 utilisée pour sélectionner la tile.

### Sélection des tiles

Les **seuils cumulatifs** définissent quelle tile utiliser :

```gdscript
if combined < 0.75:     # 75% → floor1
elif combined < 0.85:   # 10% → floor2
elif combined < 0.92:   #  7% → floor3
elif combined < 0.97:   #  5% → floor4
else:                   #  3% → floor5
```

### Variation ultra-fine (2%)

```gdscript
if fine_noise > 0.98:
    variant_index = (variant_index + randi_range(1, 2)) % 5
```

**Effet** : 2% des tiles changent vers une variante adjacente pour casser les patterns visibles.

---

## ⚙️ Comment modifier les pourcentages

### Option 1 : Modifier les seuils directement

**Dans `world.gd` lignes 128-142**, changez les seuils :

#### Exemple : Plus de floor1 (85%)

```gdscript
if combined < 0.85:      # 85% floor1
    variant_index = 0
elif combined < 0.92:    #  7% floor2
    variant_index = 1
elif combined < 0.96:    #  4% floor3
    variant_index = 2
elif combined < 0.99:    #  3% floor4
    variant_index = 3
else:                    #  1% floor5
    variant_index = 4
```

#### Exemple : Répartition équilibrée (20% chacune)

```gdscript
if combined < 0.20:
    variant_index = 0
elif combined < 0.40:
    variant_index = 1
elif combined < 0.60:
    variant_index = 2
elif combined < 0.80:
    variant_index = 3
else:
    variant_index = 4
```

#### Exemple : floor1 dominant à 60%, floor2 à 20%

```gdscript
if combined < 0.60:      # 60% floor1
    variant_index = 0
elif combined < 0.80:    # 20% floor2
    variant_index = 1
elif combined < 0.90:    # 10% floor3
    variant_index = 2
elif combined < 0.95:    #  5% floor4
    variant_index = 3
else:                    #  5% floor5
    variant_index = 4
```

### Option 2 : Utiliser FLOOR_WEIGHTS (futur)

Les constantes `FLOOR_WEIGHTS` (lignes 10-16) sont documentatives pour l'instant, mais vous pouvez les utiliser pour calculer automatiquement les seuils.

---

## 🎯 Ajuster l'échelle des zones

### Pour des zones plus grandes (moins fragmentées)

**Dans `world.gd` lignes 110-119**, **réduisez** les multiplicateurs :

```gdscript
var ultra_noise = simple_noise(grid_x / 15.0, grid_y / 15.0)  # Plus large
var large_noise = simple_noise(grid_x / 8.0, grid_y / 8.0)    # Plus large
var medium_noise = simple_noise(grid_x * 1.0, grid_y * 1.0)   # Plus large
var fine_noise = simple_noise(grid_x * 5.0, grid_y * 5.0)     # Plus large
```

**Effet** : Zones plus vastes, transitions plus douces.

### Pour des zones plus petites (plus mélangées)

**Augmentez** les multiplicateurs :

```gdscript
var ultra_noise = simple_noise(grid_x / 6.0, grid_y / 6.0)    # Plus petit
var large_noise = simple_noise(grid_x / 3.0, grid_y / 3.0)    # Plus petit
var medium_noise = simple_noise(grid_x * 3.0, grid_y * 3.0)   # Plus petit
var fine_noise = simple_noise(grid_x * 12.0, grid_y * 12.0)   # Plus petit
```

**Effet** : Plus de mélange, zones plus fragmentées.

---

## 🔧 Ajuster la pondération des couches

**Dans `world.gd` ligne 122**, modifiez les coefficients :

### Pour plus de cohésion (grandes zones)

```gdscript
var combined = (ultra_noise * 0.60) + (large_noise * 0.30) + 
               (medium_noise * 0.05) + (fine_noise * 0.05)
```

**Effet** : Ultra et large dominent → zones plus vastes.

### Pour plus de variation (petites nappes)

```gdscript
var combined = (ultra_noise * 0.20) + (large_noise * 0.25) + 
               (medium_noise * 0.30) + (fine_noise * 0.25)
```

**Effet** : Moyen et fin dominent → plus de mélange local.

---

## 📐 Configuration de la map

**Dans `world.gd` lignes 4-6** :

```gdscript
const WORLD_WIDTH = 30   # Largeur en tiles
const WORLD_HEIGHT = 20  # Hauteur en tiles
const TILE_SIZE = 64     # Taille d'une tile (doit correspondre aux PNG)
```

### Exemples de tailles

- **Petite map** : 20×15 (1280×960 pixels)
- **Moyenne map** : 30×20 (1920×1280 pixels) ← actuelle
- **Grande map** : 50×35 (3200×2240 pixels)

---

## 🔄 Seed aléatoire

**Dans `world.gd` ligne 31** :

```gdscript
noise_seed = randi()  # Différent à chaque lancement
```

### Pour une seed fixe (toujours la même map)

```gdscript
noise_seed = 12345  # Map toujours identique
```

### Pour générer une nouvelle map

Relancez simplement le jeu (F5) avec `randi()`.

---

## 📊 Structure des fichiers

```
terraformer/
├── assets/
│   ├── floor1.png  ← Tile principale (75%)
│   ├── floor2.png  ← Variante 1 (10%)
│   ├── floor3.png  ← Variante 2 (7%)
│   ├── floor4.png  ← Variante 3 (5%)
│   ├── floor5.png  ← Variante 4 (3%)
│   └── rock1.png
├── scenes/
│   ├── Main.tscn
│   └── World.tscn
├── scripts/
│   └── world.gd    ← Logique de génération
└── project.godot
```

---

## ✅ Vérifications dans Godot

### 1. Vérifier que les 5 tiles sont bien en 64×64

1. Dans Godot, sélectionnez `assets/floor1.png`
2. En bas, vérifiez : **64 x 64** ✅
3. Répétez pour floor2, floor3, floor4, floor5

### 2. Vérifier l'import pixel art

**Déjà configuré** dans `project.godot` :
```
textures/canvas_textures/default_texture_filter=0  (= Nearest)
```

### 3. Paramètres d'import PNG

Pour chaque PNG, vérifiez dans l'onglet "Importer" :
- **Compress Mode** : Lossless (qualité maximale)
- **Mipmaps** : false
- **Fix Alpha Border** : true

---

## 🎮 Résultat attendu

**En lançant le jeu (F5)**, vous devriez voir :

- ✅ Sol dominé par **floor1** (75%)
- ✅ **floor2** en zones moyennes diffuses (10%)
- ✅ **floor3** en petites nappes (7%)
- ✅ **floor4** par touches subtiles (5%)
- ✅ **floor5** en tiles rares isolées (3%)
- ✅ **Pas de damier** ni de blocs carrés
- ✅ **Transitions naturelles** entre zones
- ✅ **Rendu organique** et vivant

---

## 🚀 Exemples de configurations

### Configuration "Sol uniforme" (90% floor1)

```gdscript
if combined < 0.90:
    variant_index = 0
elif combined < 0.95:
    variant_index = 1
elif combined < 0.97:
    variant_index = 2
elif combined < 0.99:
    variant_index = 3
else:
    variant_index = 4
```

### Configuration "Très mélangé" (40% floor1)

```gdscript
if combined < 0.40:
    variant_index = 0
elif combined < 0.60:
    variant_index = 1
elif combined < 0.75:
    variant_index = 2
elif combined < 0.87:
    variant_index = 3
else:
    variant_index = 4
```

### Configuration "Deux dominantes" (45% floor1, 35% floor2)

```gdscript
if combined < 0.45:
    variant_index = 0
elif combined < 0.80:
    variant_index = 1
elif combined < 0.90:
    variant_index = 2
elif combined < 0.95:
    variant_index = 3
else:
    variant_index = 4
```

---

## 📝 Notes importantes

- Les seuils sont **cumulatifs** : chaque seuil s'ajoute au précédent
- La somme des pourcentages doit toujours faire **100%**
- Les couches de bruit créent des **zones organiques**, pas du random pur
- Le `noise_seed` change la map à chaque lancement (ou fixez-le pour une map stable)

---

**Votre sol est maintenant naturel, vivant et facilement configurable !** 🎮
