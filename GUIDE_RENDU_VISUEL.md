# Guide : Rendu Visuel Professionnel - Terraformer

## ✅ Améliorations apportées

### 1. **Mélange naturel du sol** (DRASTIQUEMENT amélioré)

**Nouveau système à 4 couches de bruit** :
- **Couche ultra-large** (35%) : cohésion globale, zones vastes
- **Couche large** (30%) : patches moyens naturels
- **Couche moyenne** (20%) : variations locales
- **Couche fine** (15%) : détails, casse la répétition

**Répartition optimisée** :
- `floor1` : **60%** (base dominante, sol principal)
- `floor2` : **18%** (variation principale)
- `floor3` : **12%** (variation secondaire)
- `floor4` : **10%** (accent subtil)

**Résultat** :
- ✅ Sol beaucoup plus naturel et organique
- ✅ Dominance claire de floor1
- ✅ Variations subtiles et crédibles
- ✅ Plus de gros blocs visibles
- ✅ Transitions douces entre tiles
- ✅ Rendu professionnel, pas prototype

### 2. **Transparence des rochers** (CORRIGÉE)

**Problème** : Fond blanc sur les rochers
**Cause** : Paramètre `detect_3d/compress_to=1` qui supprimait l'alpha
**Solution** : Changé à `detect_3d/compress_to=0`

**Configuration sprite rocher** :
- `texture_filter = NEAREST` pour pixel art net
- Position centrée sur la tile
- Transparence préservée

---

## 🔧 Configuration Godot 4 - Vérifications

### ✅ 1. Vérifier que vos assets sont bien en 64×64

**Dans Godot** :
1. Sélectionnez `assets/floor1.png` dans le panneau "Système de fichiers"
2. En bas, dans les propriétés, vérifiez : **64 x 64**
3. Répétez pour floor2, floor3, floor4, rock1

Si ce n'est PAS 64×64, vos assets doivent être redimensionnés avant import.

### ✅ 2. Configuration pixel art (déjà active)

**Projet** → **Paramètres du projet** → **Rendering** → **Textures** :
```
Canvas Textures > Default Texture Filter: Nearest
```

Ceci évite le flou sur vos sprites pixel art. ✅ Déjà configuré dans votre `project.godot`.

### ✅ 3. Import PNG avec transparence

Pour **rock1.png** (et tout futur sprite avec transparence) :

1. **Sélectionnez** `assets/rock1.png`
2. **Onglet "Importer"** (en haut à gauche)
3. **Vérifiez ces paramètres** :

```
Compress > Mode: Lossless (ou VRAM Compressed)
Mipmaps > Generate: false
Process > Fix Alpha Border: true          ← IMPORTANT
Process > Premult Alpha: false
Detect 3D > Compress To: Disabled         ← CRITIQUE pour transparence
```

4. **Cliquez "Réimporter"**
5. **Fermez et relancez** le jeu (F5)

### ✅ 4. Import PNG pour tiles de sol

Pour **floor1-4.png** :

1. Même configuration que ci-dessus
2. La transparence n'est pas nécessaire pour le sol
3. Mais gardez `Compress Mode: Lossless` pour qualité pixel art

---

## 🎨 Si le rocher a ENCORE un fond blanc

### Problème 1 : Le PNG n'a pas de canal alpha

Votre fichier `rock1.png` a été exporté avec un **fond blanc réel** au lieu de transparent.

**Solution** :
1. Ouvrez `rock1.png` dans **GIMP** / **Photoshop** / **Aseprite**
2. **Ajoutez canal alpha** :
   - GIMP : `Calque` → `Transparence` → `Ajouter canal alpha`
   - Photoshop : Créez un nouveau calque avec fond transparent
3. **Supprimez le fond blanc** :
   - Utilisez la **baguette magique** pour sélectionner le blanc
   - Appuyez sur **Suppr** ou **Delete**
4. **Vérifiez** : vous devez voir un damier gris/blanc (= transparent)
5. **Exportez en PNG** :
   - Cochez "Sauvegarder la transparence" / "Save transparency"
6. **Remplacez** le fichier dans `assets/rock1.png`
7. Dans Godot : clic droit sur rock1.png → **"Réimporter"**

### Problème 2 : Canvas background visible

Si vous voyez un damier blanc/gris dans le jeu (pas dans l'éditeur) :

**Dans Godot** → **Projet** → **Paramètres du projet** → **Rendering** → **Environment** :
```
Default Clear Color: Couleur de votre choix (noir, beige désert, etc.)
```

---

## 📊 Structure des couches

```
Main.tscn
└── World (Node2D)
    ├── GroundContainer (Node2D)     ← Sol (Z-index bas)
    │   └── Sprite2D × 600           (30×20 tiles)
    └── PropsContainer (Node2D)      ← Décors/rochers (Z-index haut)
        └── Sprite2D × ~36           (rochers)
```

**Ordre d'affichage** :
1. Sol en dessous (GroundContainer)
2. Rochers au-dessus (PropsContainer)
3. Futur joueur au-dessus des rochers

---

## 🔄 Remplacer facilement les assets plus tard

### Pour changer les tiles de sol :

1. **Remplacez** les fichiers dans `assets/` :
   - `floor1.png` → nouvelle tile principale
   - `floor2.png` → nouvelle variante 1
   - `floor3.png` → nouvelle variante 2
   - `floor4.png` → nouvelle variante 3
2. **Dans Godot** : les imports se mettent à jour automatiquement
3. **Relancez** (F5)

**Critères** :
- Taille : **64×64 pixels**
- Format : **PNG**
- Style : pixel art cohérent
- Variantes : couleurs/textures similaires pour transitions douces

### Pour ajouter plus de variantes :

1. Ajoutez `floor5.png`, `floor6.png`, etc. dans `assets/`
2. Dans `world.gd` ligne 24, changez :
```gdscript
for i in range(1, 5):  # → for i in range(1, 7):  # pour 6 variantes
```
3. Ajustez la répartition ligne 115-126 selon vos besoins

### Pour changer le rocher :

1. **Remplacez** `assets/rock1.png`
2. **Vérifiez** : fond transparent (damier dans l'éditeur)
3. **Réimportez** dans Godot
4. **Relancez** (F5)

Pour **plusieurs types de rochers** :
1. Ajoutez `rock2.png`, `rock3.png`, etc.
2. Modifiez `load_assets()` pour charger plusieurs rochers
3. Dans `create_rock()`, choisissez aléatoirement parmi les variantes

---

## 🎯 Paramètres de génération

**Dans `world.gd` lignes 3-7** :

```gdscript
const TILE_SIZE = 64              # Taille des tiles (doit correspondre à vos PNG)
const WORLD_WIDTH = 30            # Largeur map en tiles
const WORLD_HEIGHT = 20           # Hauteur map en tiles
const ROCK_SPAWN_CHANCE = 0.12    # 12% de chance de rocher par tile
const ROCK_MIN_DISTANCE = 2.0     # Distance min entre rochers (en tiles)
```

**Ajuster le mélange du sol** (lignes 115-126) :

```gdscript
# Pour plus de floor1 (dominance accrue)
if combined < 0.70:  # 70% au lieu de 60%
    variant_index = 0

# Pour répartition totalement équilibrée
if combined < 0.25:
    variant_index = 0  # 25%
elif combined < 0.50:
    variant_index = 1  # 25%
elif combined < 0.75:
    variant_index = 2  # 25%
else:
    variant_index = 3  # 25%
```

---

## 🚀 Test rapide

1. **Ouvrez Godot 4**
2. **Importez** le projet
3. **Appuyez sur F5**

**Vous devriez voir** :
- ✅ Sol désertique naturel avec floor1 dominant
- ✅ Variations subtiles de floor2-4 dispersées organiquement
- ✅ Rochers sans fond blanc, posés naturellement
- ✅ Rendu professionnel, pas prototype
- ✅ Pas de gros blocs ou damier visible

Si ce n'est pas le cas, vérifiez la section "Si le rocher a ENCORE un fond blanc" ci-dessus.

---

## 📝 Résumé des fichiers modifiés

### `scripts/world.gd`
- **Nouveau** : Système 4 couches de bruit
- **Nouveau** : Répartition optimisée 60/18/12/10
- **Nouveau** : `texture_filter = NEAREST` sur sprites
- **Amélioré** : Transitions douces, rendu naturel

### `assets/rock1.png.import`
- **Modifié** : `detect_3d/compress_to=0` pour préserver transparence

### `GUIDE_RENDU_VISUEL.md`
- **Nouveau** : Ce guide complet

---

**Résultat final** : Map professionnelle, naturelle, prête pour le gameplay ! 🎮
